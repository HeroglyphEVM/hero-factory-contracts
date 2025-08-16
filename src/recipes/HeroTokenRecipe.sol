pragma solidity 0.8.20;

import "../interfaces/IFactory.sol";
import "../interfaces/IFactoryTemplate.sol";
import {MetadataStorage} from "../utils/MetadataStorage.sol";
import {IGenesisToken} from "../oft/interfaces/IGenesisToken.sol";
import {IHeroOFTXOperator} from "../oft/interfaces/IHeroOFT.sol";
import {IHeroToken} from "../templates/interfaces/IHeroToken.sol";

/**
 * @title HeroTokenRecipe
 * @notice A factory contract for creating and initializing Hero tokens and their triggers
 * @dev Uses template factory pattern for deploying new token instances
 */
contract HeroTokenRecipe {
    /// @notice Template ID for the HeroOFT20 token contract
    bytes32 public constant heroTokenTemplateId = keccak256("HeroOFT20");
    /// @notice Template ID for the HeroTrigger contract
    bytes32 public constant triggerTemplateId = keccak256("HeroTrigger");

    /// @notice Template factory contract
    IFactory public templateFactory;
    /// @notice LayerZero endpoint for cross-chain functionality
    address lzEndpoint;
    /// @notice Heroglyph relay contract address
    address heroglyphRelay;
    /// @notice Wrapped native token address
    address wrappedNative;
    /// @notice Contract handling reward distributions
    address rewardContract;
    /// @notice Chain-specific LayerZero endpoint identifier
    uint32 lzEndpointID;

    /// @notice Emitted when a new Hero token is created
    event HeroTokenCreated(
        address indexed _clone,
        address indexed _owner,
        uint256 _maxSupply
    );

    /**
     * @notice Initializes the recipe with required addresses and parameters
     * @param _templateFactory Address of the template factory
     * @param _lzEndpoint Address of the LayerZero endpoint
     * @param _heroglyphRelay Address of the Heroglyph relay
     * @param _wrappedNative Address of the wrapped native token
     * @param _lzEndpointID Chain-specific LayerZero endpoint ID
     */ constructor(
        address _templateFactory,
        address _lzEndpoint,
        address _heroglyphRelay,
        address _wrappedNative,
        uint32 _lzEndpointID
    ) {
        templateFactory = IFactory(_templateFactory);
        lzEndpoint = _lzEndpoint;
        heroglyphRelay = _heroglyphRelay;
        wrappedNative = _wrappedNative;
        lzEndpointID = _lzEndpointID;
    }

    /**
     * @notice Creates a new Hero token with standard configuration
     * @param tokenName The name of the token
     * @param tokenSymbol The symbol of the token
     * @param maxSupply Maximum supply cap for the token
     * @param preMintAmount Initial amount to mint
     * @param rewardPerBlock Reward rate per block
     * @param maxBonusRewardAfterOneDay Maximum bonus reward for 24 hours
     * @param owner Address that will own the token contract
     * @param imageURI URI for token metadata image
     * @return Address of the newly created token contract
     */
    function createHeroToken(
        string memory tokenName,
        string memory tokenSymbol,
        uint256 maxSupply,
        uint256 preMintAmount,
        uint256 rewardPerBlock,
        uint256 maxBonusRewardAfterOneDay,
        address owner,
        string memory imageURI
    ) external returns (address) {
        IHeroToken.HeroTokenConfiguration memory tokenConfig = IHeroToken
            .HeroTokenConfiguration({
                name: tokenName,
                symbol: tokenSymbol,
                crossChainFee: 0,
                preMintAmount: preMintAmount
            });

        IHeroOFTXOperator.HeroOFTXOperatorArgs
            memory heroArgs = IHeroOFTXOperator.HeroOFTXOperatorArgs({
                wrappedNative: wrappedNative,
                key: address(0),
                owner: owner,
                treasury: owner, // TODO: set actual value
                feePayer: owner, // TODO: set actual value
                heroglyphRelay: heroglyphRelay,
                localLzEndpoint: lzEndpoint,
                localLzEndpointID: lzEndpointID,
                lzGasLimit: 1, // TODO: set actual value
                maxSupply: maxSupply
            });

        return
            _createCustomHeroToken(
                rewardPerBlock,
                maxBonusRewardAfterOneDay,
                tokenConfig,
                heroArgs,
                imageURI
            );
    }

    /**
     * @notice Creates a new token with custom configuration
     * @param tokenName Token name
     * @param tokenSymbol Token symbol
     * @param crossChainFee Fee for cross-chain operations
     * @param lzGasLimit Gas limit for LayerZero operations
     * @param maxSupply Maximum token supply
     * @param preMintAmount Amount to mint at initialization
     * @param treasury Address to receive fees
     * @param feePayer Address that repays the HeroglyphRelay contract for executing code
     * @param rewardPerBlock Base reward rate per block
     * @param maxBonusRewardAfterOneDay Maximum bonus reward for 24 hours
     * @param owner Token contract owner
     * @param imageURI Token metadata image URI
     * @return Address of created token contract
     */
    function createCustomHeroToken(
        string memory tokenName,
        string memory tokenSymbol,
        uint32 crossChainFee,
        uint32 lzGasLimit,
        uint256 maxSupply,
        uint256 preMintAmount,
        address treasury,
        address feePayer,
        uint256 rewardPerBlock,
        uint256 maxBonusRewardAfterOneDay,
        address owner,
        string memory imageURI
    ) external returns (address) {
        IHeroToken.HeroTokenConfiguration memory tokenConfig = IHeroToken
            .HeroTokenConfiguration({
                name: tokenName,
                symbol: tokenSymbol,
                crossChainFee: crossChainFee,
                preMintAmount: preMintAmount
            });

        IHeroOFTXOperator.HeroOFTXOperatorArgs
            memory heroArgs = IHeroOFTXOperator.HeroOFTXOperatorArgs({
                wrappedNative: wrappedNative,
                key: address(0),
                owner: owner,
                treasury: treasury,
                feePayer: feePayer,
                heroglyphRelay: heroglyphRelay,
                localLzEndpoint: lzEndpoint,
                localLzEndpointID: lzEndpointID,
                lzGasLimit: lzGasLimit,
                maxSupply: maxSupply
            });

        return
            _createCustomHeroToken(
                rewardPerBlock,
                maxBonusRewardAfterOneDay,
                tokenConfig,
                heroArgs,
                imageURI
            );
    }

    /**
     * @notice Internal function to handle token creation and initialization
     * @param rewardPerBlock Base reward rate per block
     * @param maxBonusRewardAfterOneDay Maximum bonus reward after 24h
     * @param tokenConfig Basic token configuration parameters
     * @param heroArgs Additional configuration for HeroOFTX operator
     * @param imageURI Token metadata image URI
     * @return token Address of the deployed token contract
     * @dev Deploys both token and trigger contracts and initializes them
     */
    function _createCustomHeroToken(
        uint256 rewardPerBlock,
        uint256 maxBonusRewardAfterOneDay,
        IHeroToken.HeroTokenConfiguration memory tokenConfig,
        IHeroOFTXOperator.HeroOFTXOperatorArgs memory heroArgs,
        string memory imageURI
    ) internal returns (address) {
        address token = templateFactory.deployTemplate(heroTokenTemplateId, "");
        address trigger = templateFactory.deployTemplate(triggerTemplateId, "");

        MetadataStorage.Metadata memory metadata = MetadataStorage.Metadata({
            imageURI: imageURI,
            descriptorURI: ""
        });

        IFactoryTemplate(token).initTemplate(
            abi.encode(tokenConfig, heroArgs, metadata, trigger)
        );

        _initTrigger(trigger, token, rewardPerBlock, maxBonusRewardAfterOneDay);

        emit HeroTokenCreated(token, heroArgs.owner, heroArgs.maxSupply);
        return token;
    }

    /**
     * @notice Initializes the trigger contract for a token
     * @param trigger Address of the trigger contract
     * @param heroToken Address of the token
     * @param rewardPerBlock Base reward rate per block
     * @param maxBonusRewardAfterOneDay Maximum bonus reward for 24 hours
     * @return Trigger address of the initialized trigger contract
     */
    function _initTrigger(
        address trigger,
        address heroToken,
        uint256 rewardPerBlock,
        uint256 maxBonusRewardAfterOneDay
    ) internal returns (address) {
        IFactoryTemplate(trigger).initTemplate(
            abi.encode(heroToken, rewardPerBlock, maxBonusRewardAfterOneDay)
        );
        return trigger;
    }
}
