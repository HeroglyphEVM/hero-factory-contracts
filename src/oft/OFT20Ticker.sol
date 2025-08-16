// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {ERC20T} from "../tokens/ERC20T.sol";
import {Math} from "../utils/Math.sol";
import {Ownable} from "../utils/Ownable.sol";
import {SafeCast} from "../utils/SafeCast.sol";
import {SafeERC20, IERC20} from "../utils/SafeERC20.sol";
import {BytesLib} from "../utils/BytesLib.sol";
import {ExecutorOptions} from "./libs/ExecutorOptions.sol";
import {DVNOptions} from "./libs/DVNOptions.sol";
import {OptionsBuilder} from "./libs/OptionsBuilder.sol";
import {HeroOFTErrors} from "../hero/HeroOFTErrors.sol";
import "../utils/BitMaps.sol";
import "./interfaces/IHeroOft.sol";
import "./oapp/OApp.sol";
import "../hero/TickerOperator.sol";

/**
 * @title BaseOFT20
 * @notice Copied some part of the OFTCore.sol logic from LZ Codebase
 */
abstract contract BaseOFT20 is ERC20T, HeroOFTErrors {
    error InvalidLocalDecimals();
    // @notice Provides a conversion rate when swapping between denominations of SD and LD
    //      - shareDecimals == SD == shared Decimals
    //      - localDecimals == LD == local decimals
    // @dev Considers that tokens have different decimal amounts on various chains.
    // @dev eg.
    //  For a token
    //      - locally with 4 decimals --> 1.2345 => uint(12345)
    //      - remotely with 2 decimals --> 1.23 => uint(123)
    //      - The conversion rate would be 10 ** (4 - 2) = 100
    //  @dev If you want to send 1.2345 -> (uint 12345), you CANNOT represent that value on the remote,
    //  you can only display 1.23 -> uint(123).
    //  @dev To preserve the dust that would otherwise be lost on that conversion,
    //  we need to unify a denomination that can be represented on ALL chains inside of the OFT mesh
    uint256 public decimalConversionRate;

    function initBaseOFT20(uint8 _decimals) internal {
        require(decimalConversionRate == 0, "ALREADY_INITIALIZED");
        if (_decimals < sharedDecimals()) revert InvalidLocalDecimals();
        decimalConversionRate = 10 ** (_decimals - sharedDecimals());
    }
    /**
     * @dev Retrieves the shared decimals of the OFT.
     * @return The shared decimals of the OFT.
     *
     * @dev Sets an implicit cap on the amount of tokens, over uint64.max() will need some sort of outbound cap /
     * totalSupply cap
     * Lowest common decimal denominator between chains.
     * Defaults to 6 decimal places to provide up to 18,446,744,073,709.551615 units (max uint64).
     * For tokens exceeding this totalSupply(), they will need to override the sharedDecimals function with something
     * smaller.
     * ie. 4 sharedDecimals would be 1,844,674,407,370,955.1615
     */
    function sharedDecimals() public pure virtual returns (uint8) {
        return 6;
    }
    function _debitView(
        uint256 _amountLD,
        uint256 _minAmountLD
    )
        internal
        view
        virtual
        returns (uint256 amountSentLD, uint256 amountReceivedLD)
    {
        amountSentLD = _removeDust(_amountLD);
        amountReceivedLD = amountSentLD;
        if (amountReceivedLD < _minAmountLD) {
            revert SlippageExceeded(amountReceivedLD, _minAmountLD);
        }
        return (amountSentLD, amountReceivedLD);
    }
    /**
     * @dev Internal function to remove dust from the given local decimal amount.
     * @param _amountLD The amount in local decimals.
     * @return amountLD The amount after removing dust.
     *
     * @dev Prevents the loss of dust when moving amounts between chains with different decimals.
     * @dev eg. uint(123) with a conversion rate of 100 becomes uint(100).
     */
    function _removeDust(
        uint256 _amountLD
    ) internal view virtual returns (uint256 amountLD) {
        return (_amountLD / decimalConversionRate) * decimalConversionRate;
    }
    /**
     * @dev Internal function to convert an amount from shared decimals into local decimals.
     * @param _amountSD The amount in shared decimals.
     * @return amountLD The amount in local decimals.
     */
    function _toLD(
        uint64 _amountSD
    ) internal view virtual returns (uint256 amountLD) {
        return _amountSD * decimalConversionRate;
    }
    /**
     * @dev Internal function to convert an amount from local decimals into shared decimals.
     * @param _amountLD The amount in local decimals.
     * @return amountSD The amount in shared decimals.
     */
    function _toSD(
        uint256 _amountLD
    ) internal view virtual returns (uint64 amountSD) {
        return uint64(_amountLD / decimalConversionRate);
    }
}

abstract contract HeroOFTXCallbacksOperator {
    function _onValidatorCrossChainFailed(
        address _to,
        uint256 _idOrAmount
    ) internal virtual;
    function _onValidatorSameChain(
        address _to
    ) internal virtual returns (uint256 totalMinted_);
    function _onValidatorCrossChain(
        address _to
    )
        internal
        virtual
        returns (uint256 tokenIdOrAmount_, uint256 totalMinted_, bool success_);
}

abstract contract HeroOFTXCallbacks {
    function _debit(
        uint256 _amountOrId,
        uint256 _minAmount
    ) internal virtual returns (uint256 _amountSendingOrId_);
    function _credit(
        address _to,
        uint256 _value,
        bool _isFrozen
    ) internal virtual returns (uint256 amountReceived_);
}

/**
 * @title HeroOFTX
 * @notice Base OFT LZv2 with TickerOperation support
 */
abstract contract HeroOFTX is
    IHeroOFTX,
    HeroOFTXCallbacks,
    OApp,
    HeroOFTErrors
{
    using OptionsBuilder for bytes;
    uint32 public lzGasLimit;
    bytes public defaultLzOption;

    function initHeroOFTX(uint32 _lzGasLimit) internal virtual {
        _updateLayerZeroGasLimit(_lzGasLimit);
    }

    function send(
        uint32 _dstEid,
        address _to,
        uint256 _amountIn,
        uint256 _minAmountOut
    ) external payable returns (MessagingReceipt memory msgReceipt) {
        bytes memory option = defaultLzOption;
        uint256 amountOrIdReceiving = _debit(_amountIn, _minAmountOut);
        if (amountOrIdReceiving < _minAmountOut) {
            revert SlippageExceeded(amountOrIdReceiving, _minAmountOut);
        }
        bytes memory payload = _generateMessage(_to, amountOrIdReceiving);
        MessagingFee memory fee = _estimateFee(_dstEid, payload, option);
        msgReceipt = _lzSend(
            _dstEid,
            payload,
            option,
            fee,
            payable(msg.sender)
        );
        emit OFTSent(msgReceipt.guid, _dstEid, msg.sender, amountOrIdReceiving);
        return msgReceipt;
    }
    function _lzReceive(
        Origin calldata _origin,
        bytes32 _guid,
        bytes calldata _message,
        address /*_executor*/, // @dev unused in the default implementation.
        bytes calldata /*_extraData*/ // @dev unused in the default implementation.
    ) internal virtual override {
        (address to, uint64 idOrAmount) = abi.decode(
            _message,
            (address, uint64)
        );
        uint256 amountReceivedLD = _credit(
            to,
            _toLocalDecimals(idOrAmount),
            false
        );
        emit OFTReceived(_guid, _origin.srcEid, to, amountReceivedLD);
    }
    /**
     * @notice _toLocalDecimals Scale back to local chain decimals
     * @param _value Value from the message
     * @dev This function must be overridden by ERCs that handle high balances
     * @dev For ERC721, this won't be an issue since there are no collections that reach uint64.max
     * @dev Refer to BaseERC20.sol for more details.
     */
    function _toLocalDecimals(
        uint64 _value
    ) internal view virtual returns (uint256) {
        return _value;
    }
    function estimateFee(
        uint32 _dstEid,
        address _to,
        uint256 _tokenId
    ) external view returns (uint256) {
        return
            _estimateFee(
                _dstEid,
                _generateMessage(_to, _tokenId),
                defaultLzOption
            ).nativeFee;
    }
    function _generateMessage(
        address _to,
        uint256 _amountOrId
    ) internal view virtual returns (bytes memory) {
        return abi.encode(_to, _toSharedDecimals(_amountOrId));
    }
    function _estimateFee(
        uint32 _dstEid,
        bytes memory _message,
        bytes memory _options
    ) internal view returns (MessagingFee memory fee_) {
        return _quote(_dstEid, _message, _options, false);
    }
    /**
     * @notice _toSharedDecimals Scale back to share chain decimals, some chains only support 6 decimals
     * @param _value Amount sending to another chain
     * @dev This function must be overridden by ERCs that handle high balances
     * @dev For ERC721, this won't be an issue since there are no collections that reach uint64.max
     * @dev Refer to BaseERC20.sol for more details.
     */
    function _toSharedDecimals(
        uint256 _value
    ) internal view virtual returns (uint64) {
        if (_value > type(uint64).max) revert ConversionOutOfBounds();
        return uint64(_value);
    }
    /**
     * @notice updateLayerZeroGasLimit Set a new gas limit for LZ
     * @param _lzGasLimit gas limit of a LZ Message execution
     */
    function updateLayerZeroGasLimit(
        uint32 _lzGasLimit
    ) external virtual onlyOwner {
        _updateLayerZeroGasLimit(_lzGasLimit);
    }
    function _updateLayerZeroGasLimit(uint32 _lzGasLimit) internal virtual {
        if (_lzGasLimit == 0) revert GasLimitCannotBeZero();
        lzGasLimit = _lzGasLimit;
        defaultLzOption = OptionsBuilder
            .newOptions()
            .addExecutorLzReceiveOption(lzGasLimit, 0);
    }
}

/**
 * @title OFT20Ticker
 * @notice ERC20 + LZv2 + TickerOperator
 * @dev You will need to implements the following functions
 * - _onValidatorSameChain(address _to)
 * - _onValidatorCrossChain(address _to)
 */
abstract contract OFT20Ticker is
    BaseOFT20,
    IHeroOFTXOperator,
    HeroOFTXCallbacksOperator,
    HeroOFTX,
    TickerOperator
{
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
    ) public {
        require(feeCollector == address(0), "Already initialized");
        initTickerOperator(
            _heroArgs.owner,
            _heroArgs.heroglyphRelay,
            _heroArgs.feePayer
        );
        initToken(_name, _symbol);
        initBaseOFT20(18);
        initHeroOFTX(_heroArgs.lzGasLimit);
        wrappedNative = _heroArgs.wrappedNative;
        key = IKey(_heroArgs.key);
        treasury = _heroArgs.treasury;
        maxSupply = _heroArgs.maxSupply;
        if (maxSupply == 0) maxSupply = type(uint256).max;
        localLzEndpointID = _heroArgs.localLzEndpointID;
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

    bytes public constant ERROR_LZ_RETURNED_FALSE = hex"29870d9e"; //NotEnoughToLayerZeroFee.selector
    IKey public key;
    address public wrappedNative;
    uint256 private latestBlockMinted;
    uint256 public totalMintedSupply;
    uint256 public maxSupply;
    address public treasury;
    uint32 public localLzEndpointID;
    mapping(uint32 srcLzEndpoint => mapping(address => RequireAction[]))
        private requireActions;

    function onValidatorTriggered(
        uint32 _lzEndpointSelected,
        uint32 _blockMinted,
        address _validatorWithdrawer,
        uint128 _feeToRepay
    ) external override onlyRelay {
        //Avoid People from multi-ticker with a graffiti
        if (_blockMinted <= latestBlockMinted) return;
        if (
            address(key) != address(0) &&
            key.balanceOf(_validatorWithdrawer) == 0
        ) return;
        latestBlockMinted = _blockMinted;
        uint256 totalMinted;
        if (_lzEndpointSelected != localLzEndpointID) {
            totalMinted = _validatorCrosschain(
                _lzEndpointSelected,
                _validatorWithdrawer
            );
        } else {
            totalMinted = _onValidatorSameChain(_validatorWithdrawer);
        }
        totalMintedSupply += totalMinted;
        _repayHeroglyph(_feeToRepay);
    }
    function _validatorCrosschain(
        uint32 _lzDstEndpointId,
        address _to
    ) internal virtual returns (uint256 totalMinted_) {
        (
            uint256 tokenIdOrAmount,
            uint256 totalMinted,
            bool success
        ) = _onValidatorCrossChain(_to);
        if (!success) return 0;
        bool lzSuccess;
        bytes memory error_;
        try
            this.validatorLZSend(_lzDstEndpointId, _to, tokenIdOrAmount)
        returns (bool success_) {
            lzSuccess = success_;
            if (!success_) {
                error_ = ERROR_LZ_RETURNED_FALSE;
            }
        } catch (bytes memory returnedError) {
            error_ = returnedError;
        }
        if (!lzSuccess) {
            _onValidatorCrossChainFailed(_to, tokenIdOrAmount);
            emit OnCrossChainCallFails(_to, tokenIdOrAmount, error_);
        }
        return totalMinted;
    }
    /**
     * @notice Allows for try-catch to prevent validators from missing their rewards due to fee/LZ issues.
     */
    function validatorLZSend(
        uint32 _lzDstEndpointId,
        address _to,
        uint256 _amount
    ) external returns (bool success_) {
        if (msg.sender != address(this)) revert NoPermission();
        bytes memory options = defaultLzOption;
        uint64 shareChainValue = _toSharedDecimals(_amount);
        bytes memory payload = abi.encode(_to, shareChainValue, 1e18);
        MessagingFee memory fee = _quote(
            _lzDstEndpointId,
            payload,
            options,
            false
        );
        payload = abi.encode(_to, shareChainValue, fee.nativeFee);
        //Returning false is cheaper than reverting
        if (!_askFeePayerToPay(address(this), uint128(fee.nativeFee)))
            return false;
        _lzSend(
            _lzDstEndpointId,
            payload,
            options,
            fee,
            payable(getFeePayer())
        );
        return true;
    }
    function _lzReceive(
        Origin calldata _origin,
        bytes32 _guid,
        bytes calldata _message,
        address /*_executor*/, // @dev unused in the default implementation.
        bytes calldata /*_extraData*/ // @dev unused in the default implementation.
    ) internal virtual override {
        (address to, uint64 idOrAmount, uint256 fee) = abi.decode(
            _message,
            (address, uint64, uint256)
        );
        uint256 amountLD = _toLocalDecimals(idOrAmount);
        if (fee != 0) {
            requireActions[_origin.srcEid][to].push(
                RequireAction(amountLD, uint128(fee))
            );
        }
        uint256 amountReceivedLD = _credit(to, amountLD, fee > 0);
        emit OFTReceived(_guid, _origin.srcEid, to, amountReceivedLD);
    }
    function claimAction(
        uint32 _srcLzEndpoint,
        uint256[] calldata _indexes
    ) external override {
        uint256 feeDue;
        for (uint256 i = 0; i < _indexes.length; i++) {
            feeDue += _executeAction(_srcLzEndpoint, msg.sender, _indexes[i]);
        }
        if (feeDue == 0) revert NoAction();
        if (!IERC20(wrappedNative).transferFrom(msg.sender, treasury, feeDue))
            revert FailedToSendWETH();
    }
    function forgiveDebt(
        uint32 _srcLzEndpoint,
        address _of,
        uint256[] calldata _indexes
    ) external override onlyOwner {
        uint256 feeDue;
        for (uint256 i = 0; i < _indexes.length; i++) {
            feeDue += _executeAction(_srcLzEndpoint, _of, _indexes[i]);
        }
        if (feeDue == 0) revert NoAction();
    }
    function _executeAction(
        uint32 _srcLzEndpoint,
        address _of,
        uint256 _index
    ) internal returns (uint256 amountDue_) {
        RequireAction[] storage allActions = requireActions[_srcLzEndpoint][
            _of
        ];
        uint256 totalActions = allActions.length;
        if (totalActions == 0 || _index >= totalActions) return 0;
        totalActions -= 1;
        RequireAction storage action = allActions[_index];
        uint256 idOrAmount = action.amountOrId;
        amountDue_ = action.fee;
        if (totalActions != _index) {
            allActions[_index] = allActions[totalActions];
        }
        allActions.pop();
        _credit(_of, idOrAmount, false);
        return amountDue_;
    }
    function getActionsFeeTotal(
        uint32 _srcLzEndpoint,
        address _of,
        uint256[] calldata _indexes
    ) external view returns (uint256 amountDue_) {
        RequireAction[] storage allActions = requireActions[_srcLzEndpoint][
            _of
        ];
        uint256 totalActions = allActions.length;
        if (totalActions == 0) return 0;
        uint256 index;
        for (uint256 i = 0; i < _indexes.length; ++i) {
            index = _indexes[i];
            if (index >= totalActions) continue;
            amountDue_ += allActions[index].fee;
        }
        return amountDue_;
    }
    function _generateMessage(
        address _to,
        uint256 _amountOrId
    ) internal view override returns (bytes memory) {
        return abi.encode(_to, _toSharedDecimals(_amountOrId), 0);
    }
    function _payNative(
        uint256 _nativeFee
    ) internal override returns (uint256 nativeFee) {
        uint256 balance = address(this).balance;
        if (msg.value != 0 && msg.value < _nativeFee)
            revert NotEnoughNative(msg.value);
        if (msg.value == 0 && balance < _nativeFee)
            revert NotEnoughNative(balance);
        return _nativeFee;
    }
    function retrieveNative(address _to) external onlyOwner {
        (bool success, ) = _to.call{value: address(this).balance}("");
        if (!success) revert FailedToSendEth();
    }
    function updateTreasury(address _treasury) external onlyOwner {
        treasury = _treasury;
        emit TreasuryUpdated(_treasury);
    }
    function updateNativeWrapper(address _wrapper) external onlyOwner {
        wrappedNative = _wrapper;
    }
    function getPendingActions(
        uint32 _lzEndpointID,
        address _user
    ) external view override returns (RequireAction[] memory) {
        return requireActions[_lzEndpointID][_user];
    }
    function getLatestBlockMinted() external view override returns (uint256) {
        return latestBlockMinted;
    }
    function cap() external view returns (uint256) {
        return maxSupply;
    }
}
