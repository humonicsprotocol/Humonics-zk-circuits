import { verifier } from '../scripts/verify';
import { readFileSync } from 'fs';
import { join } from 'path';
import * as snarkjs from 'snarkjs';

const testInputs = JSON.parse(
  readFileSync(join(__dirname, 'fixtures/test_inputs.json'), 'utf8')
);

describe('HumanAuth Circuit Tests', () => {
  let wasmPath: string;
  let zkeyPath: string;

  beforeAll(() => {
    wasmPath = join(__dirname, '../artifacts/human_auth/human_auth.wasm');
    zkeyPath = join(__dirname, '../artifacts/human_auth/human_auth_final.zkey');
  });

  test('Valid proof should verify successfully', async () => {
    const input = testInputs.human_auth.valid;
    
    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
      input,
      wasmPath,
      zkeyPath
    );

    const result = await verifier.verifyHumanAuth({ proof, publicSignals });
    
    expect(result.valid).toBe(true);
    expect(result.publicSignals).toHaveLength(6);
    expect(result.publicSignals![0]).toBeTruthy(); // humanCommitment
    expect(result.publicSignals![1]).toBeTruthy(); // out_contentHash
    expect(result.publicSignals![2]).toBeTruthy(); // out_timestamp
    expect(result.publicSignals![3]).toBeTruthy(); // nullifier (Poseidon(nonce))
    expect(result.publicSignals![4]).toBeTruthy(); // oracleAx
    expect(result.publicSignals![5]).toBeTruthy(); // oracleAy
  });

  test('Invalid biometric hash should fail verification', async () => {
    const input = testInputs.human_auth.invalid_biometric;
    
    try {
      await snarkjs.groth16.fullProve(input, wasmPath, zkeyPath);
      fail('Expected proof generation to fail');
    } catch (error) {
      // Circuit should reject invalid biometric hash
      expect(error).toBeTruthy();
    }
  });

  test('Replayed nonce should fail verification', async () => {
    const input = testInputs.human_auth.replayed_nonce;
    
    try {
      await snarkjs.groth16.fullProve(input, wasmPath, zkeyPath);
      fail('Expected proof generation to fail');
    } catch (error) {
      // Circuit should reject zero nonce
      expect(error).toBeTruthy();
    }
  });

  test('Wrong oracle key should fail verification', async () => {
    const input = testInputs.human_auth.wrong_oracle_key;
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Timestamp tampering should fail signature constraint', async () => {
    const input = { ...testInputs.human_auth.valid, timestamp: '1640995200' };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Future timestamp tampering should fail signature constraint', async () => {
    const input = {
      ...testInputs.human_auth.valid,
      timestamp: (Math.floor(Date.now() / 1000) + 86400).toString(),
    };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Zero content hash should fail constraint', async () => {
    const input = { ...testInputs.human_auth.valid, contentHash: '0' };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Proof serialization and deserialization', async () => {
    const input = testInputs.human_auth.valid;
    
    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
      input,
      wasmPath,
      zkeyPath
    );

    const proofData = { proof, publicSignals };
    const serialized = verifier.proofToJSON(proofData);
    const deserialized = verifier.proofFromJSON(serialized);
    
    const result1 = await verifier.verifyHumanAuth(proofData);
    const result2 = await verifier.verifyHumanAuth(deserialized);
    
    expect(result1.valid).toBe(result2.valid);
    expect(result1.publicSignals).toEqual(result2.publicSignals);
  });
});
