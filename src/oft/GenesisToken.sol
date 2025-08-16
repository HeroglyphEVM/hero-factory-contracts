// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IGenesisToken} from "./interfaces/IGenesisToken.sol";
import {IGenesisHub} from "./interfaces/IGenesisHub.sol";
import {OFT20Ticker} from "./OFT20Ticker.sol";
import {Math} from "../utils/Math.sol";
import {MetadataStorage} from "../utils/MetadataStorage.sol";
import {BaseTemplate} from "../templates/BaseTemplate.sol";

contract GenesisToken is OFT20Ticker, IGenesisToken, MetadataStorage, BaseTemplate {
    uint256 public constant SECOND_PER_BLOCK = 12;
    bytes32 public constant templateId = keccak256("GenesisToken");

    address public genesisHub;
    uint32 public lastMintTriggered;

    GenesisConfiguration private configuration;

    function initTemplate(bytes calldata _data) public override {
        super.initTemplate(_data);
        (
            GenesisConstructor memory _args,
            HeroOFTXOperatorArgs memory _heroArgs
        ) = abi.decode(_data, (GenesisConstructor, HeroOFTXOperatorArgs));
        _initToken(_args, _heroArgs);
    }

    function _initToken(
        GenesisConstructor memory _args,
        HeroOFTXOperatorArgs memory _heroArgs
    ) internal {
        initOFT20Ticker(
            _args.name,
            _args.symbol,
            _heroArgs.treasury,
            _args.crossChainFee,
            _heroArgs
        );
        lastMintTriggered = uint32(block.timestamp);
        genesisHub = _args.genesisHub;
        configuration = _args.configuration;
        uint256 preMint = _args.preMintAmount;
        if (preMint > 0) {
            _mint(_heroArgs.treasury, preMint);
            totalMintedSupply += preMint;
        }
    }

    function _onValidatorSameChain(
        address _to
    ) internal override returns (uint256) {
        return _executeMint(_to, true, 1);
    }
    function _onValidatorCrossChain(
        address
    )
        internal
        override
        returns (uint256 tokenIdOrAmount_, uint256 totalMinted_, bool success_)
    {
        tokenIdOrAmount_ = _executeMint(address(0), true, 1);
        return (tokenIdOrAmount_, tokenIdOrAmount_, tokenIdOrAmount_ != 0);
    }
    function redeem(
        address _to,
        uint256 _multiplier
    ) external override returns (uint256 rewardMinted_) {
        if (msg.sender != genesisHub) revert NotgenesisHub();
        if (address(key) != address(0) && key.balanceOf(_to) == 0)
            revert NoKeyDetected();
        rewardMinted_ = _executeMint(address(0), false, _multiplier);
        totalMintedSupply += rewardMinted_;
        _mint(_to, rewardMinted_);
        emit TokenRedeemed(_to, rewardMinted_);
        return rewardMinted_;
    }
    function _executeMint(
        address _to,
        bool _isMining,
        uint256 _multiplier
    ) internal returns (uint256 reward_) {
        reward_ = _calculateTokensToEmit(
            uint32(block.timestamp),
            _isMining,
            _multiplier
        );
        lastMintTriggered = uint32(block.timestamp);
        if (_to != address(0)) _mint(_to, reward_);
        return reward_;
    }
    function getNextReward(
        uint256 _multiplier
    )
        external
        view
        override
        returns (uint256 redeemReward_, uint256 blockProducingReward_)
    {
        if (_multiplier == 0) _multiplier = 1;
        redeemReward_ = _calculateTokensToEmit(
            uint32(block.timestamp),
            false,
            _multiplier
        );
        blockProducingReward_ = _calculateTokensToEmit(
            uint32(block.timestamp),
            true,
            _multiplier
        );
        return (redeemReward_, blockProducingReward_);
    }
    function _calculateTokensToEmit(
        uint32 _timestamp,
        bool _withBonus,
        uint256 _multiplier
    ) internal view returns (uint256 minting_) {
        GenesisConfiguration memory config = configuration;
        uint256 bonus = 0;
        if (_withBonus) {
            uint256 bonusRate = config.maxBonusFullDay / 1 days;
            uint256 timePassed = (_timestamp - lastMintTriggered);
            bonus = timePassed * bonusRate;
        }
        minting_ = IGenesisHub(genesisHub).applyDifficulty(
            config.fixedRate * _multiplier
        );
        minting_ += Math.min(bonus, config.maxBonusFullDay);
        uint256 totalMintedSupplyCached = totalMintedSupply;
        uint256 maxSupplyCached = maxSupply;
        if (totalMintedSupplyCached >= maxSupplyCached) return 0;
        if (totalMintedSupplyCached + minting_ <= maxSupplyCached)
            return minting_;
        return maxSupplyCached - totalMintedSupplyCached;
    }
    function updateConfiguration(
        GenesisConfiguration calldata _configuration
    ) external onlyOwner {
        configuration = _configuration;
        emit ConfigurationUpdated(_configuration);
    }
    function updateGenesisHub(address _genesisHub) external onlyOwner {
        genesisHub = _genesisHub;
        emit genesisHubUpdated(_genesisHub);
    }
    function getConfiguration()
        external
        view
        override
        returns (GenesisConfiguration memory)
    {
        return configuration;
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
}
