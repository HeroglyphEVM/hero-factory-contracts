//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./Base.s.sol";
import {MockRelay} from "../src/mocks/MockRelay.sol";

contract TriggerRedeem is BaseScript {
    MockRelay public mockRelay =
        MockRelay(0xA243fb38AaD0d31c65e73C4f2e15A25A8E577515);

    function run() external {
        initializeDeployer();
        vm.startBroadcast(deployerPrivateKey);

        triggerGraffiti();

        vm.stopBroadcast();
    }

    function triggerGraffiti() public {
        address keyContract = 0xAB8e951F8D2b49320cF07F1eBb0D0fCac4dB44B4;
        mockRelay.triggerGraffiti(deployer, keyContract);
    }
}
