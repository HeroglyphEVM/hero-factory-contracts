pragma solidity 0.8.20;

import "../interfaces/IFactory.sol";
import "../interfaces/IFactoryTemplate.sol";
import {IGenesisToken} from "../oft/interfaces/IGenesisToken.sol";
import {IHeroOFTXOperator} from "../oft/interfaces/IHeroOFT.sol";

contract GenesisTokenRecipe {
    IFactory public templateFactory;
    bytes32 public immutable tokenTemplateId = keccak256("HeroTokenFixed");
    event Debug(string message);

    event HeroTokenCreated(
        address indexed _clone,
        address indexed _owner,
        uint256 _maxSupply
    );

    constructor(address _templateFactory) {
        templateFactory = IFactory(_templateFactory);
    }

    function createToken(
        string memory tokenName,
        string memory tokenSymbol,
        uint256 maxSupply,
        address owner
    ) external returns (address) {
        uint256 preMintAmount = 0; // Assuming no pre-mint amount
        uint256 rewardPerBlock = 10; // Assuming no reward per block
        uint256 maxBonusRewardAfterOneDay = 30; // Assuming no bonus reward
        address heroglyphRelay = owner; // Assuming no heroglyph relay
        address feePayer = owner; // Assuming no fee payer
        return
            customHeroToken(
                tokenName,
                tokenSymbol,
                maxSupply,
                owner,
                preMintAmount,
                rewardPerBlock,
                maxBonusRewardAfterOneDay,
                heroglyphRelay,
                feePayer
            );
    }

    function customHeroToken(
        string memory tokenName,
        string memory tokenSymbol,
        uint256 maxSupply,
        address owner,
        uint256 preMintAmount,
        uint256 rewardPerBlock,
        uint256 maxBonusRewardAfterOneDay,
        address heroglyphRelay,
        address feePayer
    ) public returns (address) {
        address token = templateFactory.deployTemplate(tokenTemplateId, "");
        IGenesisToken.GenesisConstructor memory args = IGenesisToken.GenesisConstructor({
            name: tokenName,
            symbol: tokenSymbol,
            crossChainFee: 0,
            preMintAmount: preMintAmount,
            genesisHub: address(0),
            configuration: IGenesisToken.GenesisConfiguration({
                fixedRate: rewardPerBlock,
                maxBonusFullDay: maxBonusRewardAfterOneDay
            })
        });
        IHeroOFTXOperator.HeroOFTXOperatorArgs memory heroArgs = IHeroOFTXOperator.HeroOFTXOperatorArgs({
            wrappedNative: address(0),
            key: address(0),
            owner: owner,
            treasury: owner,
            feePayer: feePayer,
            heroglyphRelay: heroglyphRelay,
            localLzEndpoint: address(0),
            localLzEndpointID: 0,
            lzGasLimit: 0,
            maxSupply: maxSupply
        });

        IFactoryTemplate(token).initTemplate(
            abi.encode(args, heroArgs)
        );
        emit HeroTokenCreated(token, owner, maxSupply);
        return token;
    }
}
