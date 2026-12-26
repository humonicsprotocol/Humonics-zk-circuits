pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/comparators.circom";

template ContentBinding() {
    // Private inputs (never exposed)
    signal input did;                // Creator's Stellar DID (as field element)
    signal input humanCommitment;    // From human_auth.circom output

    // Semi-public inputs (provided by client, constrained by circuit)
    signal input contentHash;        // SHA-256 / C2PA manifest hash of the content
    signal input timestamp;          // Unix timestamp of binding

    // Public signals (outputs visible to verifier — no PII)
    signal output out_contentHash;   // Content hash being certified
    signal output certCommitment;    // Poseidon(contentHash, humanCommitment, timestamp, did)
    signal output out_timestamp;     // Unix timestamp of binding

    // 1. contentHash must be non-zero
    component contentCheck = IsZero();
    contentCheck.in <== contentHash;
    contentCheck.out === 0;

    // 2. humanCommitment must be non-zero
    component commitCheck = IsZero();
    commitCheck.in <== humanCommitment;
    commitCheck.out === 0;

    // 3. did must be non-zero
    component didCheck = IsZero();
    didCheck.in <== did;
    didCheck.out === 0;

    // 4. certCommitment = Poseidon(contentHash, humanCommitment, timestamp, did)
    component poseidon = Poseidon(4);
    poseidon.inputs[0] <== contentHash;
    poseidon.inputs[1] <== humanCommitment;
    poseidon.inputs[2] <== timestamp;
    poseidon.inputs[3] <== did;
    certCommitment <== poseidon.out;

    // 5. Pass through content hash and timestamp as public signals
    out_contentHash <== contentHash;
    out_timestamp <== timestamp;
}

component main = ContentBinding();
