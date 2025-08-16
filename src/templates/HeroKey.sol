// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {OFT721Ticker} from "../hero/erc721/OFT721Ticker.sol";
import {IERC20Metadata} from "../interfaces/IERC20Metadata.sol";
import {Strings} from "../utils/Strings.sol";
import {IHeroOFTXOperator} from "../hero/extension/IHeroOFTXOperator.sol";
import {SendNativeHelper} from "../utils/SendNativeHelper.sol";
import {IHeroKeyTrigger} from "../interfaces/IHeroKeyTrigger.sol";
import {MetadataStorage} from "../utils/MetadataStorage.sol";
import {IKey} from "../hero/extension/IHeroOFTXOperator.sol";
import {BaseTemplate} from "./BaseTemplate.sol";

/**
 * @title HeroKey
 * @notice ERC721 + LZv2 + Ticker
 */
contract HeroKey is
    OFT721Ticker,
    SendNativeHelper,
    MetadataStorage,
    BaseTemplate
{
    using Strings for uint256;

    error InvalidAmount();
    error FailedToTransfer();
    error MaxSupplyReached();
    error AlreadyInitialized();
    error NotTrigger();
    error NoKeyDetected();

    /// @notice Unique identifier for this template
    bytes32 public constant templateId = keccak256("HeroKey");

    /// @notice Address of the trigger contract that controls minting
    address public trigger;
    /// @notice Timestamp of the last triggered mint
    uint32 public lastMintTriggered;
    string internal displayName;

    /// @notice Emitted when the trigger contract address is updated
    event TriggerUpdated(address indexed trigger);
    /// @notice Emitted when a key is redeemed
    event Redeemed(
        address indexed to,
        uint256 indexed tokenId,
        uint32 timestamp
    );
    /// @notice Emitted when the key contract address is updated
    event KeyUpdated(address indexed key);

    /**
     * @notice Updates the image URI for all tokens
     * @param _newImageURI The new image URI to set
     */
    function setImageURI(string memory _newImageURI) external onlyOwner {
        _setImageURI(_newImageURI);
    }

    /** 
     * @notice Updates the base URI for token metadata
     * @param _newBaseURI The new base URI to set
     */
    function setBaseURI(string memory _newBaseURI) external onlyOwner {
        baseURI = _newBaseURI;
    }

    /**
     * @notice Updates the display name for all tokens
     * @param _newDisplayName The new display name to set
     */
    function setDisplayName(string memory _newDisplayName) external onlyOwner {
        displayName = _newDisplayName;
    }

    /**
     * @notice Updates the descriptor URI
     * @param _descriptorURI The new descriptor URI to set
     */
    function setDescriptorURI(string memory _descriptorURI) external onlyOwner {
        _setDescriptorURI(_descriptorURI);
    }

    /**
     * @notice Updates the metadata configuration
     * @param _metadata The new metadata configuration
     */
    function setMetadata(Metadata memory _metadata) external onlyOwner {
        _setMetadata(_metadata);
    }

    /**
     * @notice Updates the trigger contract address
     * @param _trigger The new trigger contract address
     */
    function setTrigger(address _trigger) external onlyOwner {
        trigger = _trigger;
        emit TriggerUpdated(_trigger);
    }

    /**
     * @notice Updates the key contract address
     * @param _key The new key contract address
     */
    function setKey(address _key) external onlyOwner {
        key = IKey(_key);
        emit KeyUpdated(_key);
    }

    /**
     * @notice Redeems a token for the specified address
     * @param _to Address to mint the token to
     * @return The minted token ID, or 0 if redemption failed
     * @dev Only callable by the trigger contract
     */
    function redeem(address _to) external returns (uint256) {
        if (msg.sender != trigger) revert NotTrigger();
        if (address(key) != address(0) && key.balanceOf(_to) == 0) return 0;
        uint256 tokenId = _mintAndTrack(_to);
        emit Redeemed(_to, tokenId, uint32(block.timestamp));
        return tokenId;
    }

    /**
     * @notice Triggers minting of a key on the same chain
     * @param _to Key recipient address
     * @return totalMinted_ Number of tokens that can be minted (0 or 1)
     * @dev Called by heroglyph relay for same-chain minting
     */
    function _onValidatorSameChain(
        address _to
    ) internal override returns (uint256 totalMinted_) {
        return IHeroKeyTrigger(trigger).onTrigger(_to) != 0 ? 1 : 0;
    }

    /**
     * @notice Triggers minting of a key on a different chain
     * @return tokenId_ Minted token ID, 0 if failed
     * @return totalMinted_ Number of tokens that can be minted (0 or 1)
     * @return success_ True if minting was successful
     * @dev Called by heroglyph relay for cross-chain minting
     */
    function _onValidatorCrossChain(
        address /*_to*/
    )
        internal
        override
        returns (uint256 tokenId_, uint256 totalMinted_, bool success_)
    {
        tokenId_ = IHeroKeyTrigger(trigger).onTrigger(address(this));
        success_ = tokenId_ != 0;
        return (tokenId_, success_ ? 1 : 0, success_);
    }

    /// @notice Returns the total supply of keys
    function totalSupply() external view returns (uint256) {
        return totalMintedSupply;
    }

    /**
     * @notice Returns the token URI for a given token ID
     * @param tokenId The ID of the token to get the URI for
     * @return The token URI as a string
     */
    function tokenURI(
        uint256 tokenId
    ) public view override returns (string memory) {
        _requireOwned(tokenId);

        string memory image;

        if (bytes(baseURI).length == 0) {
            image = imageURI();
        } else {
            image = string.concat(baseURI, tokenId.toString());
        }

        string memory data = string(
            abi.encodePacked(
                '{"name":"',
                displayName,
                '","description":"Heroglyph Key #',
                Strings.toString(tokenId),
                '","image":"',
                image,
                '"}'
            )
        );

        return string(abi.encodePacked("data:application/json;utf8,", data));
    }

    /**
     * @notice Initializes the HeroKey contract
     * @param _name Key name
     * @param _symbol Key symbol
     * @param _displayName Key display name
     * @param _imageURI URI for the key image
     * @param _maxSupply Maximum number of keys that can be minted
     * @param _trigger Address of the trigger contract
     * @param _heroArgs Additional arguments for the HeroOFTX operator
     */
    function initHeroKey(
        string memory _name,
        string memory _symbol,
        string memory _displayName,
        string memory _imageURI,
        uint256 _maxSupply,
        address _trigger,
        IHeroOFTXOperator.HeroOFTXOperatorArgs memory _heroArgs
    ) public {
        lastMintTriggered = uint32(block.timestamp);
        initOFT721Ticker(_name, _symbol, "", _heroArgs);
        _setImageURI(_imageURI);
        displayName = _displayName;
        trigger = _trigger;
        maxSupply = _maxSupply;
        treasury = _heroArgs.treasury;
    }

    /**
     * @notice Initializes the contract from template data
     * @param _data Encoded initialization parameters
     */
    function initTemplate(bytes calldata _data) public override {
        super.initTemplate(_data);
        (
            string memory _name,
            string memory _symbol,
            string memory _displayName,
            string memory _imageURI,
            uint256 _maxSupply,
            address _trigger,
            IHeroOFTXOperator.HeroOFTXOperatorArgs memory _heroArgs
        ) = abi.decode(
                _data,
                (
                    string,
                    string,
                    string,
                    string,
                    uint256,
                    address,
                    IHeroOFTXOperator.HeroOFTXOperatorArgs
                )
            );
        initHeroKey(
            _name,
            _symbol,
            _displayName,
            _imageURI,
            _maxSupply,
            _trigger,
            _heroArgs
        );
    }
}
