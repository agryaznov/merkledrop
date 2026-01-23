// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

contract ExpensiveAirdrop {
    mapping(address => uint256) public holders;

    struct Allocation {
        address holder;
        uint256 amount;
    }

    constructor(Allocation[] memory allocs) {
        for (uint256 i = 0; i < allocs.length; ++i) {
            holders[allocs[i].holder] = allocs[i].amount;
        }
    }

    function claim() public {
        uint256 amount = holders[msg.sender];
        require(amount != 0, "not a holder");
        holders[msg.sender] = 0;

        (bool success,) = msg.sender.call{value: amount}("");

        require(success, "transfer failed");
    }
}
