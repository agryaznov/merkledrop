// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {IAirdrop, Allocation} from "./IAirdrop.sol";

import {MerkleTree} from "./MerkleLib.sol";
import {BitMap} from "./BitMapLib.sol";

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

contract MerkleAirdrop is IAirdrop {
    using BitMap for uint256[];

    bytes32 public root;
    uint256[] public claimedBitMap;

    constructor(bytes32 _root) {
        root = _root;
    }

    // NOTE proof[0] contains two values encoded:
    //      0x00..0x0f: the amount allocated for the caller
    //      0x10..0x1f: index of the Merkle Tree leaf
    function claim(bytes32[] memory proof) external {
        uint128 index = uint128(uint256(proof[0] >> 128)); // takes highest 16 bytes
        //        require(!claimedBitMap.get(index), "already claimed");

        uint128 amount = uint128(uint256(proof[0])); // truncates to lowest 16 bytes
        // Produce allocation hash (leaf)
        proof[0] = keccak256(abi.encodePacked(index, msg.sender, amount));

        // Verify proof
        require(MerkleTree.rootFromProof(proof) == root, "bad proof");
        // Mark as claimed
        //        claimedBitMap.set(index);
        // Transfer allocation
        (bool success,) = msg.sender.call{value: amount}("");
        require(success, "transfer failed");
    }
}
