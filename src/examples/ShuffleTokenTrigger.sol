// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { IHeroKeyTrigger } from "../interfaces/IHeroKeyTrigger.sol";
import { IHeroKey } from "../interfaces/IHeroKey.sol";

contract ShuffleTokenTrigger is IHeroKeyTrigger   {
    IHeroKey public immutable shuffleToken;

    constructor(address _shuffleToken) {
        shuffleToken = IHeroKey(_shuffleToken);
    }

    // triggers
    function onTrigger(address ) external pure override returns (uint256) {
        return 0;
    }

}
