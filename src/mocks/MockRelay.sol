// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IHeroTriggered {
    function onValidatorTriggered(
        uint32 lzEndpointSelected,
        uint32 blockMinted,
        address validatorWithdrawer,
        uint128 feeToRepay
    ) external;
}

contract MockRelay {
    uint32 public lzEndpointSelected;
    uint128 public feeToRepay;

    constructor(
        uint32 _lzEndpointSelected,
        uint128 _feeToRepay
    ) {
        lzEndpointSelected = _lzEndpointSelected;
        feeToRepay = _feeToRepay;
    }

    function triggerGraffiti(address _validatorWithdrawer, address _operatorContract) external {
        IHeroTriggered(_operatorContract).onValidatorTriggered(
            lzEndpointSelected,
            uint32(block.number),
            _validatorWithdrawer,
            feeToRepay
        );
    }
}
