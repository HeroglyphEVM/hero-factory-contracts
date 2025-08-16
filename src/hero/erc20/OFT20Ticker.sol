// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {HeroOFTXOperator} from "../extension/HeroOFTXOperator.sol";
import {BaseOFT20, ERC20T} from "./BaseOFT20.sol";

import {Math} from "../../utils/Math.sol";

/**
 * @title OFT20Ticker
 * @notice ERC20 + LZv2 + TickerOperator
 * @dev You will need to implements the following functions
 * - _onValidatorSameChain(address _to)
 * - _onValidatorCrossChain(address _to)
 */
abstract contract OFT20Ticker is BaseOFT20, HeroOFTXOperator {
    error FeeTooHigh();
    error EmptyFeeCollector();

    uint256 public constant MAX_BPS = 10_000;

    uint32 public crossChainFee;
    address public feeCollector;

    function initOFT20Ticker(
        string memory _name,
        string memory _symbol,
        address _feeCollector,
        uint32 _crossChainFee,
        HeroOFTXOperatorArgs memory _heroArgs
    ) internal {
        initToken(_name, _symbol);
        initHeroOFTXOperator(_heroArgs);
        initBaseOFT20(18);
        crossChainFee = _crossChainFee;
        feeCollector = _feeCollector;
        if (_feeCollector == address(0)) revert EmptyFeeCollector();
    }

    function _onValidatorCrossChainFailed(
        address _to,
        uint256 _amount
    ) internal override {
        _mint(_to, _amount);
    }

    function _toLocalDecimals(
        uint64 _value
    ) internal view override returns (uint256) {
        return _toLD(_value);
    }

    function _toSharedDecimals(
        uint256 _value
    ) internal view override returns (uint64) {
        return _toSD(_value);
    }

    function _credit(
        address _to,
        uint256 _value,
        bool _isFrozen
    ) internal override returns (uint256) {
        if (_isFrozen) return _value;

        _mint(_to, _value);

        return _value;
    }

    function _debit(
        uint256 _amountIn,
        uint256 _minAmountOut
    ) internal virtual override returns (uint256 amountReceiving_) {
        (uint256 amountSentLD, uint256 amountReceivedLD) = _debitView(
            _amountIn,
            _minAmountOut
        );

        if (amountReceivedLD < amountSentLD) {
            _mint(feeCollector, amountSentLD - amountReceivedLD);
        }

        _burn(msg.sender, amountSentLD);

        return amountReceivedLD;
    }

    function _debitView(
        uint256 _amountLD,
        uint256 _minAmountLD
    )
        internal
        view
        override
        returns (uint256 amountSentLD, uint256 amountReceivedLD)
    {
        amountSentLD = _removeDust(_amountLD);
        amountReceivedLD =
            amountSentLD -
            Math.mulDiv(amountSentLD, crossChainFee, MAX_BPS);

        if (amountReceivedLD < _minAmountLD) {
            revert SlippageExceeded(amountReceivedLD, _minAmountLD);
        }

        return (amountSentLD, amountReceivedLD);
    }

    function updateCrossChainFee(uint32 _fee) external onlyOwner {
        if (_fee > 1000) revert FeeTooHigh();
        crossChainFee = _fee;
    }

    function updateFeeCollector(address _feeCollector) external onlyOwner {
        if (_feeCollector == address(0)) revert EmptyFeeCollector();
        feeCollector = _feeCollector;
    }
}
