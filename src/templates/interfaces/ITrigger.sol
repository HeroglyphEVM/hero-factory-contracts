// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ITrigger {
    function onTrigger(address to) external returns (uint256);
}