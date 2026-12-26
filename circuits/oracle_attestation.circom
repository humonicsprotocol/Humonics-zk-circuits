pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/comparators.circom";
include "../node_modules/circomlib/circuits/eddsaposeidon.circom";

// Hardcoded BabyJubJub (BN254) public key (Ax, Ay) for the Humonics oracle.
// Replace with production oracle pubkey and re-run trusted setup before mainnet.
template OracleAttestation() {
    var ORACLE_AX = 1120771572304984668855649788542860110303223894298952018121329196339919157573;
    var ORACLE_AY = 20197087425205130352574209034729275460185533126585197591053247747830393653846;
    // Private inputs (never exposed)
    signal input attestationHash;      // Poseidon commitment signed by oracle
    signal input oracleSignatureR8[2]; // BabyJubJub EdDSA R8 point (R8x, R8y)
    signal input oracleSignatureS;     // BabyJubJub EdDSA S scalar
    signal input timestamp;            // Unix timestamp of attestation

    // Public signals (outputs visible to verifier — no PII)
    signal output validAttestation;    // 1 if EdDSA signature is valid
    signal output oracleId;            // Which oracle signed (1 = primary Humonics oracle)
    signal output timestampHash;       // Poseidon(attestationHash, timestamp)

    // 1. attestationHash must be non-zero
    component hashCheck = IsZero();
    hashCheck.in <== attestationHash;
    hashCheck.out === 0;

    // 2. Verify BabyJubJub EdDSA-Poseidon signature against hardcoded oracle pubkey
    component sigVerifier = EdDSAPoseidonVerifier();
    sigVerifier.enabled <== 1;
    sigVerifier.Ax <== ORACLE_AX;
    sigVerifier.Ay <== ORACLE_AY;
    sigVerifier.R8x <== oracleSignatureR8[0];
    sigVerifier.R8y <== oracleSignatureR8[1];
    sigVerifier.S <== oracleSignatureS;
    sigVerifier.M <== attestationHash;

    // 3. timestampHash = Poseidon(attestationHash, timestamp)
    component poseidon = Poseidon(2);
    poseidon.inputs[0] <== attestationHash;
    poseidon.inputs[1] <== timestamp;
    timestampHash <== poseidon.out;

    // 4. Oracle ID is a circuit constant — primary oracle = 1
    oracleId <== 1;
    validAttestation <== 1;
}

component main = OracleAttestation();
