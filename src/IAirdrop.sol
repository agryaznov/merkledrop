// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

struct Allocation {
    address holder;
    uint256 amount;
}

interface IAirdrop {
    function claim(bytes32[] calldata proof) external;
}
