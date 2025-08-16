pragma solidity 0.8.20;

import "../interfaces/IFactory.sol";
import "../interfaces/IFactoryTemplate.sol";
import {IHeroOFTXOperator} from "../oft/interfaces/IHeroOFT.sol";

/**
 * @title HeroKeyRecipe
 * @notice A factory contract for creating and initializing HeroKey contracts and its associated trigger
 * @dev Uses a template factory pattern for deploying new key instances
 */
contract HeroKeyRecipe {
    /// @notice Template ID for HeroKey NFT contract
    bytes32 public constant heroKeyTemplateId = keccak256("HeroKey");
    /// @notice Template ID for HeroKeyTrigger contract
    bytes32 public constant heroKeyTriggerTemplateId =
        keccak256("HeroKeyTrigger");

    /// @notice Template factory contract
    IFactory public templateFactory;

    /// @notice LayerZero endpoint address
    address lzEndpoint;
    /// @notice Heroglyph relay contract address
    address heroglyphRelay;
    /// @notice Wrapped native token address
    address wrappedNative;
    /// @notice Chain-specific LayerZero endpoint ID
    uint32 lzEndpointID;

    /// @notice Emitted when a new HeroKey contract is created
    event HeroKeyCreated(
        address indexed _clone,
        address indexed _owner,
        uint256 _maxSupply
    );

    /// @notice Parameters for creating a HeroKey NFT and its trigger
    struct HeroKeyParams {
        string tokenName;        // Name of the NFT token
        string tokenSymbol;      // Symbol of the NFT token
        uint256 maxSupply;       // Maximum supply of NFTs
        address treasury;        // Treasury address for fees
        address feePayer;        // Address that repays the HeroglyphRelay contract for executing code
        address owner;           // Owner of the HeroKey contract
        string displayName;      // Display name for the NFT
        string imageURI;         // URI for the NFT image
        address key;             // Key address to validate validatorWithdrawer (see  @src/hero/extension/HeroOFTXOperator.sol)
        address paymentToken;    // Token used for payments
        uint256 baseCost;        // Base cost for minting
        uint256 costIncrement;   // Cost increment per mint
        uint32 lzGasLimit;       // LayerZero gas limit
    }


    /**
     * @notice Initializes the HeroKeyRecipe contract
     * @param _templateFactory Address of the template factory
     * @param _lzEndpoint Address of the LayerZero endpoint
     * @param _heroglyphRelay Address of the Heroglyph relay
     * @param _wrappedNative Address of the wrapped native token
     * @param _lzEndpointID LayerZero endpoint ID
     */
    constructor(
        address _templateFactory,
        address _lzEndpoint,
        address _heroglyphRelay,
        address _wrappedNative,
        uint32 _lzEndpointID
    ) {
        require(address(templateFactory) == address(0));
        templateFactory = IFactory(_templateFactory);
        lzEndpoint = _lzEndpoint;
        heroglyphRelay = _heroglyphRelay;
        wrappedNative = _wrappedNative;
        lzEndpointID = _lzEndpointID;
    }

    /**
     * @notice Creates a new HeroKey NFT with basic parameters
     * @param tokenName Name of the NFT token
     * @param tokenSymbol Symbol of the NFT token
     * @param maxSupply Maximum supply of NFTs
     * @param owner Owner of the HeroKey contract
     * @param imageURI URI for the NFT image
     * @return Address of the deployed HeroKey contract
     */
    function createHeroKey(
        string memory tokenName,
        string memory tokenSymbol,
        uint256 maxSupply,
        address owner,
        string memory imageURI
    ) external returns (address) {
        HeroKeyParams memory params = HeroKeyParams({
            tokenName: tokenName,
            tokenSymbol: tokenSymbol,
            maxSupply: maxSupply,
            treasury: owner,
            feePayer: owner,
            owner: owner,
            displayName: "",
            imageURI: imageURI,
            key: address(0),
            paymentToken: address(0),
            baseCost: 0.1 ether, // TODO: set actual value
            costIncrement: 0, // TODO: set actual value
            lzGasLimit: 1 // TODO: set actual value
        });
        return _createCustomHeroKey(params);
    }

    /**
     * @notice Creates a new HeroKey NFT with custom parameters
     * @param params Struct containing all customization parameters
     * @return Address of the deployed HeroKey contract
     */
    function createCustomHeroKey(
        HeroKeyParams memory params
    ) external returns (address) {
        return _createCustomHeroKey(params);
    }

    /**
     * @notice Internal function to handle HeroKey creation
     * @param params Struct containing all parameters
     * @return Address of the deployed HeroKey contract
     * @dev Deploys HeroKey and HeroKeyTrigger contracts and initializes them
     */
    function _createCustomHeroKey(
        HeroKeyParams memory params
    ) internal returns (address) {
        address token = templateFactory.deployTemplate(heroKeyTemplateId, "");

        address trigger = templateFactory.deployTemplate(
            heroKeyTriggerTemplateId,
            ""
        );
        _initializeHeroKey(token, trigger, params);
        _initializeHeroTrigger(trigger, token, params);
        emit HeroKeyCreated(token, params.owner, params.maxSupply);
        return token;
    }

    /**
     * @notice Initializes a newly deployed HeroKey contract
     * @dev Encodes initialization parameters according to HeroKey.initTemplate format
     */
    function _initializeHeroKey(
        address token,
        address trigger,
        HeroKeyParams memory params
    ) internal {
        IHeroOFTXOperator.HeroOFTXOperatorArgs
            memory operatorArgs = IHeroOFTXOperator.HeroOFTXOperatorArgs({
                wrappedNative: wrappedNative,
                key: params.key,
                owner: params.owner,
                treasury: params.treasury,
                feePayer: params.feePayer,
                heroglyphRelay: heroglyphRelay,
                localLzEndpoint: lzEndpoint,
                localLzEndpointID: lzEndpointID,
                lzGasLimit: params.lzGasLimit,
                maxSupply: params.maxSupply
            });

        IFactoryTemplate(token).initTemplate(
            abi.encode(
                params.tokenName,
                params.tokenSymbol,
                params.displayName,
                params.imageURI,
                params.maxSupply,
                trigger,
                operatorArgs
            )
        );
    }

    /**
     * @notice Initializes a newly deployed HeroKeyTrigger contract
     * @dev Encodes initialization parameters according to HeroKeyTrigger.initTemplate format
     */
    function _initializeHeroTrigger(
        address trigger,
        address heroKey,
        HeroKeyParams memory params
    ) internal {
        IFactoryTemplate(trigger).initTemplate(
            abi.encode(
                heroKey,
                params.treasury,
                params.paymentToken,
                params.baseCost,
                params.costIncrement
            )
        );
    }
}
