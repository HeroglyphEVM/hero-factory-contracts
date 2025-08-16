// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import { OFT721 } from "../hero/erc721/OFT721.sol";
import { IERC20Metadata } from "../interfaces/IERC20Metadata.sol";
import { SendNativeHelper } from "../utils/SendNativeHelper.sol";
import { Strings } from "../utils/Strings.sol";
import { BaseTemplate } from "../templates/BaseTemplate.sol";

/**
 * @title OFT721
 * @notice ERC721 + LZv2
 */
contract HeroKeyERC721 is OFT721, SendNativeHelper, BaseTemplate {
    error InvalidAmount();
    error FailedToTransfer();
    error MaxSupplyReached();
    error InvalidTreasury();

    bytes32 public immutable templateId = keccak256("HeroERC721");

    IERC20Metadata public  inputToken;
    uint256 public  maxSupply;
    address public  treasury;
    uint256 public  cost;
    uint256 public totalSupply;

    string internal displayName;
    string internal imageURI;
    bool public initalized;

    function initKeyOFT721(
        string memory _name,
        string memory _symbol,
        string memory _displayName,
        string memory _imageURI,
        string memory _contractURI,
        address _owner,
        address _localLzEndpoint,
        uint32 _lzGasLimit,
        uint256 _maxSupply,
        uint256 _cost,
        address _inputToken,
        address _treasury
    ) internal {
        if (_treasury == address(0)) revert InvalidTreasury();
        initOFT721(_name, _symbol, _contractURI, _owner, _localLzEndpoint, _lzGasLimit);
        displayName = _displayName;
        imageURI = _imageURI;
        maxSupply = _maxSupply;
        cost = _cost;
        inputToken = IERC20Metadata(_inputToken);
        treasury = _treasury;
    }

    function initTemplate(bytes calldata _data) public override {
        super.initTemplate(_data);
        (
            string memory _name,
            string memory _symbol,
            string memory _displayName,
            string memory _imageURI,
            string memory _contractURI,
            address _owner,
            address _localLzEndpoint,
            uint32 _lzGasLimit,
            uint256 _maxSupply,
            uint256 _cost,
            address _inputToken,
            address _treasury
        ) = abi.decode(
            _data,
            (
                string,
                string,
                string,
                string,
                string,
                address,
                address,
                uint32,
                uint256,
                uint256,
                address,
                address
            )
        );
        initKeyOFT721(
            _name,
            _symbol,
            _displayName,
            _imageURI,
            _contractURI,
            _owner,
            _localLzEndpoint,
            _lzGasLimit,
            _maxSupply,
            _cost,
            _inputToken,
            _treasury
        );
    }

    function buy() external payable {
        uint256 cacheTotalSupply = totalSupply + 1;

        if (address(inputToken) == address(0) && msg.value != cost) revert InvalidAmount();
        if (address(inputToken) != address(0) && !inputToken.transferFrom(msg.sender, treasury, cost)) {
            revert FailedToTransfer();
        }

        if (maxSupply != 0 && cacheTotalSupply > maxSupply) revert MaxSupplyReached();

        _mint(msg.sender, cacheTotalSupply);
        totalSupply = cacheTotalSupply;

        _sendNative(treasury, msg.value, true);
    }

    function getCostInWEI() external view returns (uint256) {
        if (address(inputToken) == address(0)) return cost;

        uint8 decimals = inputToken.decimals();
        if (decimals < 18) return cost / (10 ** (18 - decimals));

        return cost;
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);

        string memory data = string(
            abi.encodePacked(
                '{"name":"',
                displayName,
                Strings.toString(tokenId),
                '","description":"Unlock one of the Heroglyph`s tickers","image":"',
                imageURI,
                '"}'
            )
        );

        return string(abi.encodePacked("data:application/json;utf8,", data));
    }
}