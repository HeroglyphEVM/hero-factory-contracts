// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import { Test } from "forge-std/Test.sol";

contract Settings is Test {

    address deployer;

    function setUp() public virtual {
        deployer = makeAddr("deployer");

        vm.deal(deployer, 10 ether);
    }
}
