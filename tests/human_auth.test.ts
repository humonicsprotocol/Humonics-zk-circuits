import { verifier } from '../scripts/verify';
import { readFileSync } from 'fs';
import { join } from 'path';
import * as snarkjs from 'snarkjs';
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { buildEddsa, buildPoseidon } = require('circomlibjs');

const testInputs = JSON.parse(
  readFileSync(join(__dirname, 'fixtures/test_inputs.json'), 'utf8')
);

async function buildFreshValidInput() {
  const eddsa = await buildEddsa('bn128');
  const poseidon = await buildPoseidon('bn128');
  const F = poseidon.F;

  const privKey = Buffer.alloc(32, 7);
  const pubKey = eddsa.prv2pub(privKey);
  const nonce = BigInt('12345678901234567890123456789');
  const timestamp = BigInt(Math.floor(Date.now() / 1000));
  const providerCode = 4n; // sep12
  const msg = poseidon([nonce, timestamp, providerCode]);
  const sig = eddsa.signPoseidon(privKey, msg);

  return {
    oracleAx: F.toObject(pubKey[0]).toString(),
    oracleAy: F.toObject(pubKey[1]).toString(),
    biometricHash: '987654321',
    deviceBinding: '555555555',
    oracleSignatureR8: [
      F.toObject(sig.R8[0]).toString(),
      F.toObject(sig.R8[1]).toString(),
    ],
    oracleSignatureS: sig.S.toString(),
    did: '112233445566778899',
    nonce: nonce.toString(),
    providerCode: providerCode.toString(),
    contentHash: '42424242424242424242',
    timestamp: timestamp.toString(),
  };
}

describe('HumanAuth Circuit Tests', () => {
  let wasmPath: string;
  let zkeyPath: string;
  let freshValidInput: Record<string, unknown>;

  beforeAll(async () => {
    wasmPath = join(__dirname, '../artifacts/human_auth/human_auth.wasm');
    zkeyPath = join(__dirname, '../artifacts/human_auth/human_auth_final.zkey');
    freshValidInput = await buildFreshValidInput();
  });

  test('Valid proof should verify successfully', async () => {
    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
      freshValidInput,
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
    const input = { ...freshValidInput, biometricHash: '0' };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Replayed nonce should fail verification', async () => {
    const input = { ...freshValidInput, nonce: '0' };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Wrong oracle key should fail verification', async () => {
    const input = testInputs.human_auth.wrong_oracle_key;
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Timestamp tampering should fail signature constraint', async () => {
    const input = { ...freshValidInput, timestamp: '1640995200' };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Future timestamp tampering should fail signature constraint', async () => {
    const input = {
      ...freshValidInput,
      timestamp: (Math.floor(Date.now() / 1000) + 86400).toString(),
    };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Zero content hash should fail constraint', async () => {
    const input = { ...freshValidInput, contentHash: '0' };
    await expect(snarkjs.groth16.fullProve(input, wasmPath, zkeyPath)).rejects.toThrow();
  });

  test('Proof serialization and deserialization', async () => {
    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
      freshValidInput,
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
