# Humonics zk-Circuits

Zero-knowledge circuits for the Humonics protocol — proving human KYC attestation and content binding on Stellar/Soroban without revealing PII.

---

## Circuits

| Circuit | Constraints | Proving System | Purpose |
|---|---|---|---|
| `circuits/human_auth.circom` | ~9,300 | Groth16 (BN254) | Verifies BabyJubJub `EdDSAPoseidonVerifier` over `Poseidon(nonce, timestamp, providerCode)` and outputs `Poseidon(did, nonce, deviceBinding)` |
| `circuits/oracle_attestation.circom` | ~8,606 | Groth16 (BN254) | Verifies an oracle BabyJubJub EdDSA-Poseidon signature against rotatable public inputs `(oracleAx, oracleAy)` |
| `circuits/content_binding.circom` | ~739 | Groth16 (BN254) | Binds `contentHash`, `humanCommitment`, `timestamp`, and `did` via `Poseidon(4)` |

---

## Key Security Properties

- **Zero PII Exposure**: Biometric hash, device binding, DID, nonce, and EdDSA signature remain private inputs.
- **Real In-Circuit Signature Verification**: Uses `circomlib`'s `EdDSAPoseidonVerifier` + `Poseidon`.
- **Rotatable Oracle Keys**: `oracleAx` and `oracleAy` are public inputs (verified on-chain against `CertificateRegistry::is_trusted_oracle`), allowing key rotation without re-running the trusted setup.
- **Replay Protection**: Enforces non-zero `nonce`, `biometricHash`, `deviceBinding`, and `contentHash`.

---

## Prerequisites

- Node.js ≥ 18
- Circom 2.0+ (`circom`)
- `snarkjs` + `circomlib` + `circomlibjs`

---

## Build, Setup & Test

```bash
npm install

# Compile all 3 circuits to R1CS, WASM, and SYM
npm run compile

# Run tests (16 tests across 3 suites)
npm test
```

> **Trusted Setup Note:** `human_auth` has ~9,300 constraints and requires at least a **2¹⁴ (`pot14`)** Powers of Tau file. Development `.zkey` artifacts are for local/testnet testing only; run a multi-party ceremony before mainnet.

---

## Signal Specifications

### `HumanAuth` (`human_auth.circom`)

- **Public Inputs**: `oracleAx`, `oracleAy`
- **Private Inputs**: `biometricHash`, `deviceBinding`, `oracleSignatureR8[2]`, `oracleSignatureS`, `did`, `nonce`, `providerCode`, `contentHash`, `timestamp`
- **Public Outputs**: `humanCommitment`, `out_contentHash`, `out_timestamp`

### `OracleAttestation` (`oracle_attestation.circom`)

- **Public Inputs**: `oracleAx`, `oracleAy`
- **Private Inputs**: `attestationHash`, `oracleSignatureR8[2]`, `oracleSignatureS`, `timestamp`
- **Public Outputs**: `validAttestation`, `oracleId`, `timestampHash`

### `ContentBinding` (`content_binding.circom`)

- **Private Inputs**: `did`, `humanCommitment`, `contentHash`, `timestamp`
- **Public Outputs**: `out_contentHash`, `certCommitment`, `out_timestamp`

---

## Soroban Integration

Generated Groth16 proofs (`pi_a`, `pi_b`, `pi_c`) are serialized via `@humonics/sdk` (`encodeGroth16ProofToBytes`) and verified on-chain by the Soroban [`groth16-verifier`](../Humonics-contracts/contracts/groth16_verifier/README.md) contract using Stellar Protocol 25+ native BN254 pairing host functions.

---

## License

MIT License — see [LICENSE](./LICENSE).
