// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import { IERC20Metadata } from "../interfaces/IERC20Metadata.sol";
import { IERC721 } from "../interfaces/IERC721.sol";
import { SendNativeHelper } from "../utils/SendNativeHelper.sol";
import { IHeroKeyTrigger } from "../interfaces/IHeroKeyTrigger.sol";
import { IHeroKey } from "../interfaces/IHeroKey.sol";

contract MintPass is IHeroKeyTrigger, SendNativeHelper {
    error AlreadyInitialized();
    error InvalidAmount();
    error FailedToTransfer();
    error MaxSupplyReached();
    error NotTrigger();
    error NoKeyDetected();
    error InvalidMintPass();
    error AlreadyRedeemed();

    IERC20Metadata public paymentToken;
    IHeroKey public mintPass;
    IERC721 public genesisNft;
    uint256 public baseCost;
    uint256 public costIncrement;
    address public treasury;
    
    mapping(uint256 => bool) public genesisNftRedeemed;

    constructor(
        address _treasury,
        address _paymentToken,
        address _mintPass,
        address _genesisNft,
        uint256 _baseCost,
        uint256 _costIncrement
    ) {
        paymentToken = IERC20Metadata(_paymentToken);
        mintPass = IHeroKey(_mintPass);
        genesisNft = IERC721(_genesisNft);
        treasury = _treasury;
        baseCost = _baseCost;
        costIncrement = _costIncrement;
    }

    // triggers
    function onTrigger(address _to) external override returns (uint256) {
        if (mintPass.redeem(_to)) return 1;
        return 0;
    }

    function getCurrentCost() public view returns (uint256) {
        return baseCost + (mintPass.totalSupply() * costIncrement);
    }
    function getCostInWEI() external view returns (uint256) {
        uint256 currentCost = getCurrentCost();
        if (address(paymentToken) == address(0)) return currentCost;

        uint8 decimals = paymentToken.decimals();
        if (decimals < 18) return currentCost / (10 ** (18 - decimals));

        return currentCost;
    }
    function buy() external payable {
        uint256 currentCost = getCurrentCost();
        if (address(paymentToken) == address(0) && msg.value >= currentCost) revert InvalidAmount();
        if (address(paymentToken) != address(0) && !paymentToken.transferFrom(msg.sender, treasury, currentCost)) {
            revert FailedToTransfer();
        }
        if (!mintPass.redeem(msg.sender)) revert MaxSupplyReached();
        _sendNative(treasury, msg.value, true);
    }

    function redeemWithGenesisNft(uint256 tokenId) external {
        if (genesisNft.ownerOf(tokenId) != msg.sender) revert NoKeyDetected();
        if (genesisNftRedeemed[tokenId]) revert AlreadyRedeemed();
        
        genesisNftRedeemed[tokenId] = true;
        if (!mintPass.redeem(msg.sender)) revert MaxSupplyReached();
    }
}