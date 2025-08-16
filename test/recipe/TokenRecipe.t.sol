// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Settings} from "../Settings.sol";
import {HeroTokenRecipe} from "../../src/recipes/HeroTokenRecipe.sol";
import {TemplateFactory} from "../../src/factory/TemplateFactory.sol";
import {IERC20s} from "../../src/interfaces/IERC20s.sol";
import {HeroHelper, HeroTokenMetadata, BaseTokenMetadata} from "../../src/helpers/HeroHelper.sol";
import {MetadataStorage} from "../../src/utils/MetadataStorage.sol";
import {HeroOFT20} from "../../src/templates/HeroOFT20.sol";
import {HeroTrigger} from "../../src/templates/HeroTrigger.sol";
import "forge-std/console.sol";

contract HeroTokenRecipeTest is Settings {
    bytes32 public constant HERO_TOKEN_TEMPLATE_ID = keccak256("HeroOFT20");
    bytes32 public constant HERO_TRIGGER_TEMPLATE_ID = keccak256("HeroTrigger");

    TemplateFactory public factory;
    HeroTokenRecipe public recipe;
    HeroOFT20 public heroTokenTemplate;
    HeroTrigger public heroTriggerTemplate;
    HeroHelper public factoryHelper;

    function setUp() public override {
        super.setUp();

        factory = new TemplateFactory();
        heroTokenTemplate = new HeroOFT20();
        factory.addContractTemplate(address(heroTokenTemplate));

        heroTriggerTemplate = new HeroTrigger();
        factory.addContractTemplate(address(heroTriggerTemplate));

        recipe = new HeroTokenRecipe(
            address(factory),
            address(0),
            address(0),
            address(0),
            0
        );
        factoryHelper = new HeroHelper(address(factory));
    }

    function test_HeroToken() public {
        vm.startPrank(deployer);

        uint256 token1MaxSupply = 1000000000e18;
        uint256 token1PreMintAmount = 10000000e18;
        uint256 token1FixedRate = 10e18;
        uint256 token1MaxBonusRewardAfterOneDay = 100e18;
        string memory token1ImageURI = "https://ipfs/0x1";

        address token1 = recipe.createHeroToken(
            "Hero Token",
            "HT",
            token1MaxSupply,
            token1PreMintAmount,
            token1FixedRate,
            token1MaxBonusRewardAfterOneDay,
            deployer,
            token1ImageURI
        );

        uint256 token2MaxSupply = 1000000000e18;
        uint256 token2PreMintAmount = 10000000e18;
        uint256 token2FixedRate = 10e18;
        uint256 token2MaxBonusRewardAfterOneDay = 100e18;

        string memory token2ImageURI = "https://ipfs/0x2";

        address token2 = recipe.createHeroToken(
            "Hero Token 2",
            "HT2",
            token2MaxSupply,
            token2PreMintAmount,
            token2FixedRate,
            token2MaxBonusRewardAfterOneDay,
            deployer,
            token2ImageURI
        );

        BaseTokenMetadata[] memory tokens = factoryHelper.getAllTokens();

        assertEq(tokens.length, 2, "not enough tokens");
        assertEq(tokens[0].token, token1);
        assertEq(tokens[1].token, token2);
        assertEq(tokens[0].name, "Hero Token");
        assertEq(tokens[1].name, "Hero Token 2");
        assertEq(tokens[0].imageURI, token1ImageURI, "image1 uri not correct");
        assertEq(tokens[1].imageURI, token2ImageURI, "image2 uri not correct");
        assertEq(
            tokens[0].templateId,
            HERO_TOKEN_TEMPLATE_ID,
            "template id not correct"
        );
        assertEq(
            tokens[1].templateId,
            HERO_TOKEN_TEMPLATE_ID,
            "template id not correct"
        );

        HeroTokenMetadata memory tokenMetadata1 = factoryHelper
            .getTokenMetadata(tokens[0].token);

        assertEq(tokenMetadata1.name, "Hero Token");
        assertEq(tokenMetadata1.symbol, "HT");
        assertEq(tokenMetadata1.maxSupply, token1MaxSupply);
        assertEq(tokenMetadata1.totalSupply, token1PreMintAmount);
        assertEq(tokenMetadata1.rewardPerBlock, token1FixedRate);
        assertEq(
            tokenMetadata1.maxBonusFullDay,
            token1MaxBonusRewardAfterOneDay
        );
        assertEq(tokenMetadata1.externalMetadata.imageURI, "https://ipfs/0x1");
        assertEq(tokenMetadata1.externalMetadata.descriptorURI, "");
        vm.stopPrank();
    }

    function test_createCustomHeroToken() public {
        vm.startPrank(deployer);
        string memory tokenName = "Custom Hero Token";
        string memory tokenSymbol = "CHT";

        uint32 crossChainFee = 0;
        uint32 lzGasLimit = 1;

        uint256 maxSupply = 1000000000e18;
        uint256 preMintAmount = 10000000e18;
        uint256 rewardPerBlock = 10e18;
        uint256 maxBonusRewardAfterOneDay = 100e18;

        address owner = deployer;
        address feePayer = deployer;
        address treasury = deployer;

        address token = recipe.createCustomHeroToken(
            tokenName,
            tokenSymbol,
            crossChainFee,
            lzGasLimit,
            maxSupply,
            preMintAmount,
            treasury,
            feePayer,
            rewardPerBlock,
            maxBonusRewardAfterOneDay,
            owner,
            "https://ipfs/0x1"
        );

        BaseTokenMetadata[] memory tokens = factoryHelper.getAllTokens();

        assertEq(tokens.length, 1, "not enough tokens");
        assertEq(tokens[0].name, "Custom Hero Token");

        HeroTokenMetadata memory tokenMetadata = factoryHelper.getTokenMetadata(token);

        assertEq(tokenMetadata.name, "Custom Hero Token");
        assertEq(tokenMetadata.symbol, "CHT");
        assertEq(tokenMetadata.maxSupply, maxSupply);
        assertEq(tokenMetadata.totalSupply, preMintAmount);
        assertEq(tokenMetadata.rewardPerBlock, rewardPerBlock);
        assertEq(tokenMetadata.externalMetadata.imageURI, "https://ipfs/0x1");

        vm.stopPrank();
    }
}
