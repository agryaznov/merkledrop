pragma solidity ^0.8.13;

library MerkleTree {
    // NOTE we don't care about performance of this because it's only used as a test helper
    function posKey(uint256 level, uint256 index) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(level, index));
    }

    function build(bytes32[] memory leaves, mapping(bytes32 => bytes32) storage tree) external returns (bytes32 root) {
        uint256 n = leaves.length;
        require(n > 0, "empty tree");
        // Store leaves at level 0
        uint256 lvl;
        for (uint256 i = 0; i < n; i++) {
            tree[posKey(lvl, i)] = leaves[i];
        }
        // Go upwards building the tree
        while (n > 1) {
            uint256 nextN = 0;
            for (uint256 i = 0; i < n; i += 2) {
                bytes32 left = tree[posKey(lvl, i)];
                if (i + 1 < n) {
                    // Even nodes case: hash pair
                    bytes32 right = tree[posKey(lvl, i + 1)];
                    bytes32 parent = left < right
                        ? keccak256(abi.encodePacked(left, right))
                        : keccak256(abi.encodePacked(right, left));
                    tree[posKey(lvl + 1, nextN)] = parent;
                } else {
                    // Odd node: promote as-is
                    tree[posKey(lvl + 1, nextN)] = left;
                }
                nextN++;
            }

            lvl++;
            n = nextN;
        }
        root = tree[posKey(lvl, 0)];
    }

    // proof[0] is the allocation amount hashed, others are siblings along the path to the root
    function rootFromProof(bytes32[] calldata proof) public pure returns (bytes32 root) {
        root = proof[0];
        for (uint256 i = 1; i < proof.length; ++i) {
            // Sort pairs to make proofs order-independent
            root = root < proof[i]
                ? keccak256(abi.encodePacked(root, proof[i]))
                : keccak256(abi.encodePacked(proof[i], root));
        }
    }

    // Rolls up given hashes array (leaves) to a Merkle Tree root, bottom-up, in-place.
    // NOTE better use off-chain, otherwise too gas costly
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
