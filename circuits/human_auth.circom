pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/comparators.circom";
include "../node_modules/circomlib/circuits/eddsaposeidon.circom";

template HumanAuth() {
    // Public inputs (rotatable oracle BabyJubJub public key, verified on-chain against allowlist)
    signal input oracleAx;
    signal input oracleAy;

    // Private inputs (never exposed)
    signal input biometricHash;        // Salted hash of biometric probe
    signal input deviceBinding;        // Device keypair commitment
    signal input oracleSignatureR8[2]; // BabyJubJub EdDSA R8 point (R8x, R8y)
    signal input oracleSignatureS;     // BabyJubJub EdDSA S scalar
    signal input did;                  // Creator's Stellar DID (as field element)
    signal input nonce;                // One-time nonce — prevents replay
    signal input providerCode;         // Numeric provider code (1=persona, 2=jumio, 3=stripe, 4=sep12)
    signal input contentHash;          // Content hash (reduced to BN254 scalar field)
    signal input timestamp;            // Unix timestamp of attestation

    // Public outputs (visible to verifier — no PII)
    signal output humanCommitment;     // Poseidon(did, nonce, deviceBinding)
    signal output out_contentHash;     // Content hash being certified
    signal output out_timestamp;       // Unix timestamp of attestation
    signal output nullifier;           // Poseidon(nonce) — one-time per-receipt nullifier

    // 1. Nonce must be non-zero (replay protection)
    component nonceCheck = IsZero();
    nonceCheck.in <== nonce;
    nonceCheck.out === 0;

    // 2. biometricHash must be non-zero
    component bioCheck = IsZero();
    bioCheck.in <== biometricHash;
    bioCheck.out === 0;

    // 3. deviceBinding must be non-zero
    component devCheck = IsZero();
    devCheck.in <== deviceBinding;
    devCheck.out === 0;

    // 4. contentHash must be non-zero
    component contentCheck = IsZero();
    contentCheck.in <== contentHash;
    contentCheck.out === 0;

    // 5. Recompute oracle commitment = Poseidon(nonce, timestamp, providerCode)
    component oracleCommit = Poseidon(3);
    oracleCommit.inputs[0] <== nonce;
    oracleCommit.inputs[1] <== timestamp;
    oracleCommit.inputs[2] <== providerCode;

    // 6. Verify oracle BabyJubJub EdDSA-Poseidon signature over oracleCommit
    component sigVerifier = EdDSAPoseidonVerifier();
    sigVerifier.enabled <== 1;
    sigVerifier.Ax <== oracleAx;
    sigVerifier.Ay <== oracleAy;
    sigVerifier.R8x <== oracleSignatureR8[0];
    sigVerifier.R8y <== oracleSignatureR8[1];
    sigVerifier.S <== oracleSignatureS;
    sigVerifier.M <== oracleCommit.out;

    // 7. humanCommitment = Poseidon(did, nonce, deviceBinding)
    component poseidon = Poseidon(3);
    poseidon.inputs[0] <== did;
    poseidon.inputs[1] <== nonce;
    poseidon.inputs[2] <== deviceBinding;
    humanCommitment <== poseidon.out;

    // 8. Derive per-receipt nullifier = Poseidon(nonce)
    component nullifierHash = Poseidon(1);
    nullifierHash.inputs[0] <== nonce;
    nullifier <== nullifierHash.out;

    // 9. Pass through content hash and timestamp as public outputs
    out_contentHash <== contentHash;
    out_timestamp <== timestamp;
}

component main {public [oracleAx, oracleAy]} = HumanAuth();
