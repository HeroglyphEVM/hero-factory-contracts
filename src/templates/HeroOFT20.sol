// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {OFT20Ticker} from "../hero/erc20/OFT20Ticker.sol";
import {IHeroERC20} from "../interfaces/IHeroERC20.sol";
import {MetadataStorage} from "../utils/MetadataStorage.sol";
import {ITrigger} from "./interfaces/ITrigger.sol";
import {IHeroToken} from "./interfaces/IHeroToken.sol";
import {BaseTemplate} from "./BaseTemplate.sol";

/**
 * @title HeroOFT20
 * @notice An ERC20 token contract with LayerZero cross-chain functionality and heroglyph trigger-based minting
 * @dev Extends OFT20Ticker to enable cross-chain token transfers and implements a trigger-based minting mechanism
 */
contract HeroOFT20 is OFT20Ticker, IHeroERC20, MetadataStorage, BaseTemplate {
    error OnlyTrigger();

    /// @notice Unique identifier for this template
    bytes32 public constant templateId = keccak256("HeroOFT20");

    /// @notice Trigger contract that manages minting logic
    ITrigger public trigger;

    /// @notice Ensures the caller is the trigger contract
    modifier onlyTrigger() {
        if (msg.sender != address(trigger)) revert OnlyTrigger();
        _;
    }

    /**
     * @notice Triggers minting of a token on the same chain
     * @param _to Token recipient address
     * @return uint256 Minted token amount
     * @dev Called by validator when lzEndpoint is not set or on the same chain
     */
    function _onValidatorSameChain(
        address _to
    ) internal override returns (uint256) {
        return trigger.onTrigger(_to); // TODO: can trigger be null?
    }

    /**
     * @notice Triggers minting of a token on a different chain
     * @param _to Token recipient address
     * @return tokenIdOrAmount_ Total amount minted
     * @return totalMinted_ Total amount minted
     * @return success_ True if minting was successful
     * @dev Called by validator for cross-chain minting
     */
    function _onValidatorCrossChain(
        address _to
    )
        internal
        override
        returns (uint256 tokenIdOrAmount_, uint256 totalMinted_, bool success_)
    {
        // if (address(trigger) == address(0)) return (0, 0, false);
        uint256 amount = trigger.onTrigger(_to);
        return (amount, amount, amount != 0);
    }

    /**
     * @notice Mints tokens to a specified address
     * @param _to Address to mint tokens to
     * @param _amount Amount of tokens to mint
     * @return uint256 Minted token amount
     * @dev Called by the trigger contract, respects max supply
     */
    function redeem(
        address _to,
        uint256 _amount
    ) external onlyTrigger returns (uint256) {
        // TODO: Test totalMintedSupply and maxSupply
        uint256 maxSupplyCached = maxSupply;
        uint256 totalMintedCached = totalMintedSupply;

        if (
            maxSupplyCached != 0 &&
            totalMintedCached + _amount > maxSupplyCached
        ) {
            _amount = maxSupplyCached - totalMintedCached;
        }

        _mint(_to, _amount);
        totalMintedSupply += _amount;
        return _amount;
    }

    /**
     * @notice Updates the trigger contract address
     * @param _trigger New trigger contract address
     */
    function setTriggerContract(address _trigger) external onlyOwner {
        trigger = ITrigger(_trigger);
    }

    /**
     * @notice Updates the image URI for the token
     * @param _image New image URI
     */
    function setImageURI(string memory _image) external onlyOwner {
        _setImageURI(_image);
    }

    /**
     * @notice Updates the metadata configuration
     * @param _metadata The new metadata configuration
     */
    function setMetadata(Metadata memory _metadata) external onlyOwner {
        _setMetadata(_metadata);
    }

    /**
     * @return address Current trigger contract address
     */
    function getTriggerContract() external view returns (address) {
        return address(trigger);
    }

    /**
     * @notice Initializes the contract from template data
     * @param _data Encoded initialization parameters
     */
    function initTemplate(bytes calldata _data) public override {
        super.initTemplate(_data);
        (
            IHeroToken.HeroTokenConfiguration memory _args,
            HeroOFTXOperatorArgs memory _heroArgs,
            Metadata memory metadata,
            address _trigger
        ) = abi.decode(
                _data,
                (
                    IHeroToken.HeroTokenConfiguration,
                    HeroOFTXOperatorArgs,
                    Metadata,
                    address
                )
            );
        initHeroOFT20(_args, _heroArgs, metadata, _trigger);
    }

    /**
     * @notice Initializes the HeroOFT20 contract
     * @param _args Token configuration parameters
     * @param _heroArgs Additional arguments for the HeroOFTX operator
     * @param metadata Metadata configuration for the token
     * @param _trigger Address of the trigger contract
     */
    function initHeroOFT20(
        IHeroToken.HeroTokenConfiguration memory _args,
        HeroOFTXOperatorArgs memory _heroArgs,
        Metadata memory metadata,
        address _trigger
    ) internal {
        initOFT20Ticker(
            _args.name,
            _args.symbol,
            _heroArgs.treasury,
            _args.crossChainFee,
            _heroArgs
        );
        _setMetadata(metadata);
        trigger = ITrigger(_trigger);
        uint256 preMint = _args.preMintAmount;
        if (preMint > 0) {
            _mint(_heroArgs.treasury, preMint);
            totalMintedSupply += preMint;
        }
    }
}
