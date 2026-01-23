// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {MerkleTree} from "../src/Lib.sol";
import {ExpensiveAirdrop, MerkleAirdropArr, MerkleAirdropMap, IAirdrop, Allocation} from "../src/Airdrop.sol";

import {Test} from "forge-std/Test.sol";

abstract contract AirdropTest is Test {
    IAirdrop public airdrop;
    mapping(bytes32 => bytes32) public tree;

    uint256 constant SIZE = 10000;

    function testFuzz_Claim(uint128 i) external {
        i = uint128(bound(i, 0, SIZE - 1));
        address holder = address(uint160(i) + 0xff + 1);
        uint128 amount = uint128((i + 1) * 1000);

        bytes32[] memory proof = MerkleTree.getProof(i, SIZE, tree);
        proof[0] = bytes32(uint256(i) << 128 | uint256(amount));

        // Claim works
        vm.startPrank(holder);
        airdrop.claim(proof);
        assertEq(holder.balance, amount);
        // Double claim fails
        vm.pauseGasMetering();
        vm.expectRevert();
        airdrop.claim(proof);
        vm.resumeGasMetering();
    }
}

contract ExpensiveAirdropTest is AirdropTest {
    function setUp() public {
        Allocation[] memory allocs = new Allocation[](SIZE);
        uint256 total;
        for (uint128 i = 0; i < allocs.length; ++i) {
            allocs[i] = Allocation({holder: address(uint160(i) + 0xff + 1), amount: (i + 1) * 1000});
            total += (i + 1) * 1000;
        }
        airdrop = new ExpensiveAirdrop(allocs);
        vm.deal(address(airdrop), total);
    }
}

contract MerkleAirdropArrTest is AirdropTest {
    function setUp() public {
        Allocation[] memory allocs = new Allocation[](SIZE);
        uint256 total;
        for (uint128 i = 0; i < allocs.length; ++i) {
            allocs[i] = Allocation({holder: address(uint160(i) + 0xff + 1), amount: uint128((i + 1) * 1000)});
            total += (i + 1) * 1000;
        }
        /* Build Merkle Tree */
        uint256 n = allocs.length;
        bytes32[] memory hashes = new bytes32[](n);
        // Calc leaves
        for (uint128 i = 0; i < n; ++i) {
            hashes[i] = keccak256(abi.encodePacked(i, allocs[i].holder, allocs[i].amount));
        }
        // Pack it all up to the root
        bytes32 root = MerkleTree.build(hashes, tree);

        airdrop = new MerkleAirdropArr(root, allocs.length);
        vm.deal(address(airdrop), total);
    }
}

contract MerkleAirdropMapTest is AirdropTest {
    function setUp() public {
        Allocation[] memory allocs = new Allocation[](SIZE);
        uint256 total;
        for (uint128 i = 0; i < allocs.length; ++i) {
            allocs[i] = Allocation({holder: address(uint160(i) + 0xff + 1), amount: uint128((i + 1) * 1000)});
            total += (i + 1) * 1000;
        }
        /* Build Merkle Tree */
        uint256 n = allocs.length;
        bytes32[] memory hashes = new bytes32[](n);
        // Calc leaves
        for (uint128 i = 0; i < n; ++i) {
            hashes[i] = keccak256(abi.encodePacked(i, allocs[i].holder, allocs[i].amount));
        }
        // Pack it all up to the root
        bytes32 root = MerkleTree.build(hashes, tree);

        airdrop = new MerkleAirdropMap(root);
        vm.deal(address(airdrop), total);
    }
}

contract MerkleLibTest is Test {
    mapping(bytes32 => bytes32) public tree;

    function test_SimpleTree() public {
        /* allocations:
         *  0, address(0xff + 1), 1000
         *  1, address(0xff + 2), 2000
         *  2, address(0xff + 3), 3000
         */
        bytes32[] memory hashes = new bytes32[](4);
        hashes[0] = keccak256(abi.encodePacked(uint128(0), address(0xff + 1), uint128(1000)));
        hashes[1] = keccak256(abi.encodePacked(uint128(1), address(0xff + 2), uint128(2000)));
        hashes[2] = keccak256(abi.encodePacked(uint128(2), address(0xff + 3), uint128(3000)));
        // Sort pairs to make proofs order-independent
        hashes[3] = hashes[0] < hashes[1]
            ? keccak256(abi.encodePacked(hashes[0], hashes[1]))
            : keccak256(abi.encodePacked(hashes[1], hashes[0]));
        bytes32 root = hashes[3] < hashes[2]
            ? keccak256(abi.encodePacked(hashes[3], hashes[2]))
            : keccak256(abi.encodePacked(hashes[2], hashes[3]));

        // Check that tree builds correctly
        bytes32[] memory leaves = new bytes32[](3);
        (leaves[0], leaves[1], leaves[2]) = (hashes[0], hashes[1], hashes[2]);
        assertEq(MerkleTree.build(leaves, tree), root);

        bytes32[] memory proof = new bytes32[](3);
        // proof for 0
        (proof[0], proof[1], proof[2]) = (hashes[0], hashes[1], hashes[2]);
        assertEq(MerkleTree.getProof(0, 3, tree), proof);
        assertEq(MerkleTree.rootFromProof(proof), root);
        // proof for 1
        (proof[0], proof[1], proof[2]) = (hashes[1], hashes[0], hashes[2]);
        assertEq(MerkleTree.getProof(1, 3, tree), proof);
        assertEq(MerkleTree.rootFromProof(proof), root);
        // proof for 2
        bytes32[] memory proof2 = new bytes32[](2);
        (proof2[0], proof2[1]) = (hashes[2], hashes[3]);
        assertEq(MerkleTree.getProof(2, 3, tree), proof2);
        assertEq(MerkleTree.rootFromProof(proof2), root);
    }
}
