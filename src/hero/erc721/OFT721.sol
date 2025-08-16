// SPDX-License-Identifier: MIT

pragma solidity ^0.8.0;

import { HeroOFTX } from "../../oft/OFT20Ticker.sol";
import { ERC721T } from "../../tokens/ERC721T.sol";
import { IERC721Receiver } from "../../interfaces/IERC721Receiver.sol";

/**
 * @title OFT721
 * @notice ERC721 + LZv2
 */
abstract contract OFT721 is HeroOFTX, ERC721T, IERC721Receiver {
    error NFTOwnerIsNotContract();

    string internal contractURIJsonUTF8;
    function initOFT721(
        string memory _name,
        string memory _symbol,
        string memory _contractURI,
        address _owner,
        address _localLzEndpoint,
        uint32 _lzGasLimit
    ) internal {
        initHeroOFTX(_lzGasLimit);
        initOApp(_localLzEndpoint, _owner);
        ERC721T.initToken(_name, _symbol);
        contractURIJsonUTF8 = _contractURI;
    }

    function contractURI() public view returns (string memory) {
        return contractURIJsonUTF8;
    }

    function _baseURI() internal view override returns (string memory) {
        return contractURI();
    }

    function _debit(uint256 _amountOrId, uint256) internal override returns (uint256 _amountSendingOrId_) {
        _transfer(msg.sender, address(this), _amountOrId);

        return _amountOrId;
    }

    function _credit(address _to, uint256 _value, bool) internal override returns (uint256) {
        bool exists = _exists(_value);

        if (exists && _ownerOf(_value) != address(this)) revert NFTOwnerIsNotContract();

        if (!exists) {
            _safeMint(_to, _value);
        } else {
            _transfer(address(this), _to, _value);
        }

        return _value;
    }

    function _exists(uint256 _tokenId) internal view returns (bool) {
        return _ownerOf(_tokenId) != address(0);
    }

    function onERC721Received(address, address, uint256, bytes calldata) external pure override returns (bytes4) {
        return IERC721Receiver.onERC721Received.selector;
    }
}