// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {MerkleTree} from "../src/MerkleLib.sol";
import {ExpensiveAirdrop, MerkleAirdrop} from "../src/Airdrop.sol";
import {IAirdrop, Allocation} from "../src/IAirdrop.sol";

import {Test} from "forge-std/Test.sol";

abstract contract AirdropTest is Test {
    IAirdrop public airdrop;

    uint256 constant SIZE = 10000;

    function test_Claim() external {
        bytes32[] memory empty;

        for (uint160 i = 0; i < SIZE; ++i) {
            address holder = address(i + 0xff + 1);
            vm.startPrank(holder);
            airdrop.claim(empty);

            assertEq(holder.balance, (i + 1) * 1000);

            vm.pauseGasMetering();
            vm.expectRevert();
            airdrop.claim(empty);
            vm.resumeGasMetering();
        }
    }
}

contract ExpensiveAirdropTest is AirdropTest {
    function setUp() public {
        Allocation[] memory allocs = new Allocation[](SIZE);
        uint256 total;
        for (uint160 i = 0; i < allocs.length; ++i) {
            allocs[i] = Allocation({holder: address(i + 0xff + 1), amount: (i + 1) * 1000});
            total += (i + 1) * 1000;
        }
        airdrop = new ExpensiveAirdrop(allocs);
        vm.deal(address(airdrop), total);
    }
}

contract MerkleAirdropTest is AirdropTest {
    function setUp() public {
        Allocation[] memory allocs = new Allocation[](SIZE);
        uint256 total;
        for (uint160 i = 0; i < allocs.length; ++i) {
            allocs[i] = Allocation({holder: address(i + 0xff + 1), amount: (i + 1) * 1000});
            total += (i + 1) * 1000;
        }
        /* Calc Merkle Tree */
        uint256 n = allocs.length;
        bytes32[] memory hashes = new bytes32[](n);
        // Calc leaves
        for (uint256 i = 0; i < n; ++i) {
            hashes[i] = keccak256(abi.encodePacked(i, allocs[i].holder, allocs[i].amount));
        }
        // Pack it all up to the root
        bytes32 root = MerkleTree.rootFromLeaves(hashes);

        airdrop = new MerkleAirdrop(root);
        vm.deal(address(airdrop), total);
    }
}
