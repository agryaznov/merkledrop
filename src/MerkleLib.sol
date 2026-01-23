pragma solidity ^0.8.13;

library MerkleTree {
    // proof[0] is the allocation hashed, others are siblings along the path to the root
    function rootFromProof(bytes32[] calldata proof) public pure returns (bytes32 root) {}

    // Rolls up given hashes array (leaves) to a Merkle Tree root, bottom-up, in-place.
    // NOTE better use offchain, otherwise too gas costly
    function rootFromLeaves(bytes32[] memory hashes) public pure returns (bytes32 root) {
        uint256 n = hashes.length;
        while (n > 1) {
            // Packing hashes, going bottom-up
            uint256 j = 0;
            for (uint256 i = 0; i < n; i += 2) {
                if (i + 1 < n) {
                    // Sort pairs to make proofs order-independent
                    hashes[j] = hashes[i] < hashes[i + 1]
                        ? keccak256(abi.encodePacked(hashes[i], hashes[i + 1]))
                        : keccak256(abi.encodePacked(hashes[i + 1], hashes[i]));
                } else {
                    // Promote odd node
                    hashes[j] = hashes[i];
                }
                ++j;
            }
            // Next level
            n = j;
        }
        root = hashes[0];
    }
}
