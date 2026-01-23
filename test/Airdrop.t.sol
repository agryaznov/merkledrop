// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {ExpensiveAirdrop} from "../src/Airdrop.sol";

contract AirdropTest is Test {
    ExpensiveAirdrop public expensiveAirdrop;

    uint256 constant SIZE = 10000;

    function setUp() public {
        ExpensiveAirdrop.Allocation[] memory allocs = new ExpensiveAirdrop.Allocation[](SIZE);
        uint256 total;
        for (uint160 i = 0; i < allocs.length; ++i) {
            allocs[i] = ExpensiveAirdrop.Allocation(address(i + 0xff + 1), (i + 1) * 1000);
            total += (i + 1) * 1000;
        }
        expensiveAirdrop = new ExpensiveAirdrop(allocs);
        vm.deal(address(expensiveAirdrop), total);
    }

    function test_Claim() external {
        for (uint160 i = 0; i < SIZE; ++i) {
            address holder = address(i + 0xff + 1);
            vm.startPrank(holder);
            expensiveAirdrop.claim();

            assertEq(holder.balance, (i + 1) * 1000);

            vm.pauseGasMetering();
            vm.expectRevert();
            expensiveAirdrop.claim();
            vm.resumeGasMetering();
        }
    }
}
