// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {BaseHeroERC20} from "./BaseHeroERC20.sol";
import {MetadataStorage} from "../utils/MetadataStorage.sol";
import {BaseTemplate} from "../templates/BaseTemplate.sol";

/**
 * @title HeroERC20Fixed
 * @author 0xAtum (https://x.com/0xAtum)
 * @notice ERC20 that rewards a fixed amount for each valid block, with an additional
 * bonus (optional) if the token has not been emitted for a certain period.
 * @dev We use uint32 for the block number since we are tracking Ethereum blocks. It is
 * estimated that this will overflow in the year 3663.
 * @dev We also use uint32 for the timestamp, which will overflow in approximately 81
 * years.
 */
contract HeroERC20Fixed is BaseHeroERC20, MetadataStorage, BaseTemplate {

    error IncorrectMaxSupply();

    uint256 public rewardPerBlock;
    uint256 public maxBonusRewardAfterOneDay;

    uint256 public maxSupply;
    uint32 public lastEthereumMintedBlock;
    uint32 public lastUnixTimeRewarded;
    bytes32 public immutable templateId = keccak256("HeroTokenFixed");

    function initHeroERC20(
        uint256 _rewardPerBlock,
        uint256 _maxBonusRewardAfterOneDay,
        TokenSettings memory _erc20Settings,
        TickerOperatorSettings memory _tickerOperatorSettings,
        Metadata memory _tokenMetadata
    ) public {
        if (_erc20Settings.maxSupply == 0) revert IncorrectMaxSupply();

        initBaseHero(_erc20Settings, _tickerOperatorSettings);
        rewardPerBlock = _rewardPerBlock;
        maxBonusRewardAfterOneDay = _maxBonusRewardAfterOneDay;
        maxSupply = _erc20Settings.maxSupply;
        lastUnixTimeRewarded = uint32(block.timestamp);
        _setMetadata(_tokenMetadata);
    }

    function onValidatorTriggered(
        uint32 /*_lzEndpointSelected*/,
        uint32 _blockNumber,
        address _identityReceiver,
        uint128 _heroglyphFee
    ) external override onlyRelay {
        // Repay Heroglyph for the executed code. As of now, the fee is zero, but if it's
        // become non-zero, we need to repay it. We keep the function call to ensure
        // compatibility with future changes.
        _repayHeroglyph(_heroglyphFee);
        uint256 rewardToMind = _calculateTokensToEmit(uint32(block.timestamp));

        // Using `return` instead of `revert` to optimize gas usage on Heroglyph Protocol.
        if (_blockNumber <= lastEthereumMintedBlock) return;
        if (rewardToMind == 0) return;

        lastEthereumMintedBlock = _blockNumber;
        lastUnixTimeRewarded = uint32(block.timestamp);

        _mint(_identityReceiver, rewardToMind);
    }

    function getPendingReward() external view returns (uint256) {
        return _calculateTokensToEmit(uint32(block.timestamp));
    }

    function _calculateTokensToEmit(
        uint32 _timestamp
    ) internal view returns (uint256 rewardToMint_) {
        uint256 bonus = 0;

        if (_timestamp > lastUnixTimeRewarded) {
            uint256 timePassed = (_timestamp - lastUnixTimeRewarded);
            bonus = (timePassed * maxBonusRewardAfterOneDay) / 1 days;

            if (bonus > maxBonusRewardAfterOneDay) {
                bonus = maxBonusRewardAfterOneDay;
            }
        }

        rewardToMint_ = rewardPerBlock + bonus;

        if (totalSupply() + rewardToMint_ > maxSupply) {
            rewardToMint_ = maxSupply - totalSupply();
        }

        return rewardToMint_;
    }

    function setTokenImage(string memory _imageURI) external onlyOwner {
        _setImageURI(_imageURI);
    }

    function setTokenMetadata(
        string memory _imageURI,
        string memory _descriptorURI
    ) external onlyOwner {
        _setMetadata(Metadata(_imageURI, _descriptorURI));
    }

    ///--------------------------------------------------------
    /// Factory
    ///--------------------------------------------------------

    function initTemplate(bytes calldata _data) public override {
        super.initTemplate(_data);
        (
            string memory _name,
            string memory _symbol,
            Metadata memory _metadata,
            uint256 _maxSupply,
            address _creator,
            address _preMintTo,
            uint256 _preMintAmount,
            uint256 _rewardPerBlock,
            uint256 _maxBonusRewardAfterOneDay,
            address _heroglyphRelay,
            address _feePayer
        ) = abi.decode(
                _data,
                (
                    string,
                    string,
                    Metadata,
                    uint256,
                    address,
                    address,
                    uint256,
                    uint256,
                    uint256,
                    address,
                    address
                )
            );
        initHeroERC20(
            _rewardPerBlock,
            _maxBonusRewardAfterOneDay,
            TokenSettings(
                _name,
                _symbol,
                _maxSupply,
                _preMintAmount,
                _preMintTo
            ),
            TickerOperatorSettings(_creator, _heroglyphRelay, _feePayer),
            _metadata
        );
    }

    function getInitData(
        string memory _name,
        string memory _symbol,
        string memory _tokenImage,
        string memory _tokenExternalMetadata,
        uint256 _maxSupply,
        address _creator,
        address _preMintTo,
        uint256 _preMintAmount,
        uint256 _rewardPerBlock,
        uint256 _maxBonusRewardAfterOneDay,
        address _heroglyphRelay,
        address _feePayer
    ) external pure returns (bytes memory _data) {
        return
            abi.encode(
                _name,
                _symbol,
                _tokenImage,
                _tokenExternalMetadata,
                _maxSupply,
                _creator,
                _preMintTo,
                _preMintAmount,
                _rewardPerBlock,
                _maxBonusRewardAfterOneDay,
                _heroglyphRelay,
                _feePayer
            );
    }
}
