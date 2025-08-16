// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20Metadata} from "../interfaces/IERC20Metadata.sol";
import {IERC721} from "../interfaces/IERC721.sol";
import {SendNativeHelper} from "../utils/SendNativeHelper.sol";
import {IHeroKeyTrigger} from "../interfaces/IHeroKeyTrigger.sol";
import {IHeroKey} from "./interfaces/IHeroKey.sol";
import {BaseTemplate} from "./BaseTemplate.sol";

/**
 * @title HeroKeyTrigger
 * @notice Contract that manages the minting and payment logic for HeroKey NFTs
 * @dev Triggers minting of HeroKey NFTs
 */
contract HeroKeyTrigger is IHeroKeyTrigger, SendNativeHelper, BaseTemplate {
    error InvalidAmount();
    error FailedToTransfer();
    error MaxSupplyReached();
    error NotTrigger();
    error NoKeyDetected();
    error OnlyHeroKey();

    /// @notice Unique identifier for this template
    bytes32 public constant templateId = keccak256("HeroKeyTrigger");

    /// @notice Token used for payments (address(0) for native currency)
    IERC20Metadata public paymentToken;

    /// @notice HeroKey contract for minting
    IHeroKey public heroKey;
    /// @notice Base cost for minting a key
    uint256 public baseCost;
    /// @notice Cost increment for each additional key
    uint256 public costIncrement;
    /// @notice Address where minting payments are sent
    address public treasury;

    /**
     * @notice Initializes the HeroKeyTrigger contract
     * @param _heroToken Address of the HeroKey NFT contract
     * @param _treasury Address to receive minting payments
     * @param _paymentToken Address of the token used for payments
     * @param _baseCost Initial cost for minting
     * @param _costIncrement Cost increment amount
     */
    function initHeroKeyTrigger(
        address _heroToken,
        address _treasury,
        address _paymentToken,
        uint256 _baseCost,
        uint256 _costIncrement
    ) public {
        heroKey = IHeroKey(_heroToken);
        baseCost = _baseCost;
        costIncrement = _costIncrement;
        treasury = _treasury;
        if (address(_paymentToken) != address(0)) {
            paymentToken = IERC20Metadata(_paymentToken);
        }
    }

    /**
     * @notice Triggers minting of a HeroKey NFT
     * @param _to Address to mint the token to
     * @return uint256 Returns 1 if minting succeeded, 0 otherwise
     * @dev HeroKey triggers this function
     */
    function onTrigger(address _to) external override returns (uint256) {
        if (msg.sender != address(heroKey)) revert OnlyHeroKey();

        if (heroKey.redeem(_to) > 0) return 1;
        return 0;
    }

    /**
     * @notice Calculates the current cost to mint a key
     * @return Current minting cost
     */
    function getCurrentCost() public view returns (uint256) {
        return baseCost + (heroKey.totalSupply() * costIncrement);
    }

    /**
     * @notice Gets the current cost in WEI, accounting for token decimals
     * @return uint256 Current cost in WEI
     */
    function getCostInWEI() external view returns (uint256) {
        uint256 currentCost = getCurrentCost();
        if (address(paymentToken) == address(0)) return currentCost;

        uint8 decimals = paymentToken.decimals();
        if (decimals < 18) return currentCost / (10 ** (18 - decimals));

        return currentCost;
    }

    /**
     * @notice Allows users to purchase and mint a key
     */
    function buy() external payable {
        uint256 currentCost = getCurrentCost();
        if (address(paymentToken) == address(0) && msg.value >= currentCost)
            revert InvalidAmount();
        if (
            address(paymentToken) != address(0) &&
            !paymentToken.transferFrom(msg.sender, treasury, currentCost)
        ) {
            revert FailedToTransfer();
        }
        heroKey.redeem(msg.sender);
        _sendNative(treasury, msg.value, true);
    }

    /**
     * @notice Initializes the contract from template data
     * @param _data Encoded initialization parameters
     */
    function initTemplate(bytes calldata _data) public override {
        super.initTemplate(_data);
        (
            address _heroToken,
            address _treasury,
            address _paymentToken,
            uint256 _baseCost,
            uint256 _costIncrement
        ) = abi.decode(_data, (address, address, address, uint256, uint256));
        initHeroKeyTrigger(
            _heroToken,
            _treasury,
            _paymentToken,
            _baseCost,
            _costIncrement
        );
    }
}
