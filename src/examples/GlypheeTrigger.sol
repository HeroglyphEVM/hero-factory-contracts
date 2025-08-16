// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { IHeroKeyTrigger } from "../interfaces/IHeroKeyTrigger.sol";
import { IHeroKey } from "../interfaces/IHeroKey.sol";

contract Glyphee is IHeroKeyTrigger {
    error InvalidMintPass();

    IHeroKey public immutable glyphee;
    IHeroKey public immutable mintPass;

    address public immutable treasury;
    uint256 public constant MINTS_PER_TRIGGER = 5;
    uint256 public mintPassIndex;
    bool public isCreatorTurn = true;

    constructor(
        address _glypheeToken,
        address _treasury,
        address _mintPass
    ) {
        glyphee = IHeroKey(_glypheeToken);
        mintPass = IHeroKey(_mintPass);
        if (glyphee.key() != address(mintPass)) {
            revert InvalidMintPass();
        }
        treasury = _treasury;
    }

    function onTrigger(address _to) external override returns (uint256) {
        for (uint256 i = 0; i < 4; i++) {
            glyphee.redeem(_to);
        }
        
        if (isCreatorTurn) {
            glyphee.redeem(treasury);
        } else {
            address passHolder = nextInQueue();
            glyphee.redeem(passHolder != address(0) ? passHolder : treasury);
        }

        isCreatorTurn = !isCreatorTurn;
        return MINTS_PER_TRIGGER;
    }

    function nextInQueue() internal returns (address) {
        uint256 mintPassSupply = mintPass.totalSupply();
        if (mintPassSupply == 0) {
            return address(0);
        }

        address passHolder = mintPass.ownerOf(mintPassIndex);
        mintPassIndex = (mintPassIndex + 1) % mintPassSupply;
        return passHolder;
    }
}