pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/comparators.circom";
include "../node_modules/circomlib/circuits/eddsaposeidon.circom";

template OracleAttestation() {
    // Public inputs (rotatable oracle BabyJubJub public key)
    signal input oracleAx;
    signal input oracleAy;

    // Private inputs (never exposed)
    signal input attestationHash;      // Poseidon commitment signed by oracle
    signal input oracleSignatureR8[2]; // BabyJubJub EdDSA R8 point (R8x, R8y)
    signal input oracleSignatureS;     // BabyJubJub EdDSA S scalar
    signal input timestamp;            // Unix timestamp of attestation

    // Public outputs (visible to verifier — no PII)
    signal output validAttestation;    // 1 if EdDSA signature is valid
    signal output oracleId;            // Which oracle signed (1 = primary Humonics oracle)
    signal output timestampHash;       // Poseidon(attestationHash, timestamp)

    // 1. attestationHash must be non-zero
    component hashCheck = IsZero();
    hashCheck.in <== attestationHash;
    hashCheck.out === 0;

    // 2. Verify BabyJubJub EdDSA-Poseidon signature against public oracle pubkey
    component sigVerifier = EdDSAPoseidonVerifier();
    sigVerifier.enabled <== 1;
    sigVerifier.Ax <== oracleAx;
    sigVerifier.Ay <== oracleAy;
    sigVerifier.R8x <== oracleSignatureR8[0];
    sigVerifier.R8y <== oracleSignatureR8[1];
    sigVerifier.S <== oracleSignatureS;
    sigVerifier.M <== attestationHash;

    // 3. timestampHash = Poseidon(attestationHash, timestamp)
    component poseidon = Poseidon(2);
    poseidon.inputs[0] <== attestationHash;
    poseidon.inputs[1] <== timestamp;
    timestampHash <== poseidon.out;

    // 4. Oracle ID = 1 (primary Humonics oracle)
    oracleId <== 1;
    validAttestation <== 1;
}

component main {public [oracleAx, oracleAy]} = OracleAttestation();
