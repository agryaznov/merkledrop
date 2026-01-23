// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {MerkleTree, BitMap} from "./Lib.sol";

struct Allocation {
    address holder;
    uint128 amount;
}

interface IAirdrop {
    function claim(bytes32[] memory proof) external;
}

contract ExpensiveAirdrop is IAirdrop {
    mapping(address => uint256) public holders;

    constructor(Allocation[] memory allocs) {
        for (uint256 i = 0; i < allocs.length; ++i) {
            holders[allocs[i].holder] = allocs[i].amount;
        }
    }

    function claim(bytes32[] memory) external {
        uint256 amount = holders[msg.sender];
        require(amount != 0, "not a holder");
        holders[msg.sender] = 0;

        (bool success,) = msg.sender.call{value: amount}("");
        require(success, "transfer failed");
    }
}

abstract contract MerkleAirdrop is IAirdrop {
    bytes32 public root;

    function getClaimed(uint256 index) internal view virtual returns (bool) {}

    function setClaimed(uint256 index) internal virtual {}

    // NOTE proof[0] contains two values encoded:
    //      0x00..0x0f: the amount allocated for the caller
    //      0x10..0x1f: index of the Merkle Tree leaf
    function claim(bytes32[] memory proof) external {
        uint128 index = uint128(uint256(proof[0] >> 128)); // takes highest 16 bytes
        require(!getClaimed(index), "already claimed");

        uint128 amount = uint128(uint256(proof[0])); // truncates to lowest 16 bytes
        // Produce allocation hash (leaf)
        proof[0] = keccak256(abi.encodePacked(index, msg.sender, amount));

        // Verify proof
        require(MerkleTree.rootFromProof(proof) == root, "bad proof");
        // Mark as claimed
        setClaimed(index);
        // Transfer allocation
        (bool success,) = msg.sender.call{value: amount}("");
        require(success, "transfer failed");
    }
}

contract MerkleAirdropArr is MerkleAirdrop {
    using BitMap for uint256[];

    uint256[] public claimedBitMap;

    constructor(bytes32 _root, uint256 allocationsNum) {
        root = _root;
        claimedBitMap = new uint256[](allocationsNum / 256 + 1);
    }

    function getClaimed(uint256 index) internal view override returns (bool claimed) {
        claimed = claimedBitMap.get(index);
    }

    function setClaimed(uint256 index) internal override {
        claimedBitMap.set(index);
    }
}

contract MerkleAirdropMap is MerkleAirdrop {
    using BitMap for mapping(uint256 => uint256);

    mapping(uint256 => uint256) public claimedBitMap;

    constructor(bytes32 _root) {
        root = _root;
    }

    function getClaimed(uint256 index) internal view override returns (bool claimed) {
        claimed = claimedBitMap.get(index);
    }

    function setClaimed(uint256 index) internal override {
        claimedBitMap.set(index);
    }
}
