pragma solidity ^0.8.13;

// inspired by OZ
library BitMap {
    function get(uint256[] storage bitmap, uint256 index) internal view returns (bool) {
        uint256 bucket = index >> 8;
        uint256 mask = 1 << (index & 0xff);
        return bitmap[bucket] & mask != 0;
    }

    function get(mapping(uint256 => uint256) storage bitmap, uint256 index) internal view returns (bool) {
        uint256 bucket = index >> 8;
        uint256 mask = 1 << (index & 0xff);
        return bitmap[bucket] & mask != 0;
    }

    function set(uint256[] storage bitmap, uint256 index) internal {
        uint256 bucket = index >> 8;
        uint256 mask = 1 << (index & 0xff);
        bitmap[bucket] |= mask;
    }

    function set(mapping(uint256 => uint256) storage bitmap, uint256 index) internal {
        uint256 bucket = index >> 8;
        uint256 mask = 1 << (index & 0xff);
        bitmap[bucket] |= mask;
    }
}

library MerkleTree {
    // NOTE we don't care about performance of this because it's only used as a test helper
    // DON'T use on-chain
    function posKey(uint256 level, uint256 index) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(level, index));
    }

    // NOTE we don't care about performance of this because it's only used as a test helper
    // DON'T use on-chain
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

    // NOTE we don't care about performance of this because it's only used as a test helper
    // DON'T use on-chain
    // Returns the proof for a leaf at the given index
    // proof[0] is the leaf itself, the rest are siblings from bottom to top
    function getProof(uint256 leafIndex, uint256 leavesCount, mapping(bytes32 => bytes32) storage tree)
        external
        view
        returns (bytes32[] memory)
    {
        require(leafIndex < leavesCount, "leaf index out of bounds");
        require(leavesCount > 0, "empty tree");
        // First pass: count proofs
        uint256 proofLen = 1; // leaf itself
        uint256 idx = leafIndex;
        uint256 n = leavesCount;
        while (n > 1) {
            uint256 siblingIdx = (idx % 2 == 0) ? idx + 1 : idx - 1;
            if (siblingIdx < n) {
                proofLen++;
            }
            idx /= 2;
            n = (n + 1) / 2;
        }
        // Second pass: collect proofs
        bytes32[] memory proof = new bytes32[](proofLen);
        uint256 pi = 0;
        proof[pi++] = tree[posKey(0, leafIndex)];

        idx = leafIndex;
        n = leavesCount;
        for (uint256 lvl = 0; n > 1; lvl++) {
            uint256 siblingIdx = (idx % 2 == 0) ? idx + 1 : idx - 1;
            if (siblingIdx < n) {
                proof[pi++] = tree[posKey(lvl, siblingIdx)];
            }
            idx /= 2;
            n = (n + 1) / 2;
        }

        return proof;
    }

    // proof[0] is the allocation amount hashed, others are siblings along the path to the root
    // NOTE this is `internal` to make it be inlined into AMerkleAirdrop's bytecode
    function rootFromProof(bytes32[] memory proof) internal pure returns (bytes32 root) {
        root = proof[0];
        for (uint256 i = 1; i < proof.length; ++i) {
            // Sort pairs to make proofs order-independent
            root = root < proof[i]
                ? keccak256(abi.encodePacked(root, proof[i]))
                : keccak256(abi.encodePacked(proof[i], root));
        }
    }

    // Rolls up given hashes array (leaves) to a Merkle Tree root, bottom-up, in-place.
    // DON'T use on-chain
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
