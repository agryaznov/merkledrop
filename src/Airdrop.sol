// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {IAirdrop, Allocation} from "./IAirdrop.sol";

import {MerkleTree} from "./MerkleLib.sol";

contract ExpensiveAirdrop is IAirdrop {
    mapping(address => uint256) public holders;

    constructor(Allocation[] memory allocs) {
        for (uint256 i = 0; i < allocs.length; ++i) {
            holders[allocs[i].holder] = allocs[i].amount;
        }
    }

    function claim(bytes32[] calldata) external {
        uint256 amount = holders[msg.sender];
        require(amount != 0, "not a holder");
        holders[msg.sender] = 0;

        (bool success,) = msg.sender.call{value: amount}("");

        require(success, "transfer failed");
    }
}

contract MerkleAirdrop is IAirdrop {
    bytes32 private root;
    uint256[] private claimedBitMap;

    constructor(bytes32 _root) {
        root = _root;
    }

    function claim(bytes32[] calldata proof) external {
        require(MerkleTree.rootFromProof(proof) == root, "bad proof");
    }
}
