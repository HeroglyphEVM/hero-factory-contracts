// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import {Settings} from "../Settings.sol";
import {HeroKeyRecipe} from "../../src/recipes/HeroKeyRecipe.sol";
import {TemplateFactory} from "../../src/factory/TemplateFactory.sol";
import {IERC20s} from "../../src/interfaces/IERC20s.sol";
import {HeroHelper, HeroTokenMetadata, BaseTokenMetadata, BaseKeyMetadata, KeyMetadata} from "../../src/helpers/HeroHelper.sol";
import {HeroKey} from "../../src/templates/HeroKey.sol";
import {HeroKeyTrigger} from "../../src/templates/HeroKeyTrigger.sol";
import {MockRelay} from "../../src/mocks/MockRelay.sol";
import "forge-std/console.sol";

contract HeroKeyRecipeTest is Settings {
    bytes32 public constant HERO_KEY_TEMPLATE_ID = keccak256("HeroKey");
    bytes32 public constant HERO_KEY_TRIGGER_TEMPLATE_ID =
        keccak256("HeroKeyTrigger");

    TemplateFactory public factory;
    HeroKeyRecipe public recipe;
    HeroKey public heroKeyTemplate;
    HeroKeyTrigger public heroKeyTriggerTemplate;
    HeroHelper public factoryHelper;
    MockRelay public mockRelay;

    function setUp() public override {
        super.setUp();

        factory = new TemplateFactory();
        heroKeyTemplate = new HeroKey();
        factory.addContractTemplate(address(heroKeyTemplate));

        heroKeyTriggerTemplate = new HeroKeyTrigger();
        factory.addContractTemplate(address(heroKeyTriggerTemplate));

        uint32 lzEndpointID = 1;
        uint128 feeToRepay = 0;
        address lzEndpoint = makeAddr("lzEndpoint");

        mockRelay = new MockRelay(lzEndpointID, feeToRepay);

        recipe = new HeroKeyRecipe(
            address(factory),
            lzEndpoint,
            address(mockRelay),
            address(0),
            lzEndpointID
        );
        factoryHelper = new HeroHelper(address(factory));
    }

    function test_HeroKey() public {
        vm.startPrank(deployer);

        uint256 keyMaxSupply = 1000;

        address key = recipe.createHeroKey(
            "Hero Key",
            "HK",
            keyMaxSupply,
            deployer,
            "https://ipfs/0x1"
        );

        BaseKeyMetadata[] memory keys = factoryHelper.getAllKeys();
        assertEq(keys.length, 1, "not enough keys");
        assertEq(keys[0].name, "Hero Key");
        assertEq(keys[0].imageURI, "https://ipfs/0x1");
        assertEq(keys[0].token, key);
        assertEq(keys[0].symbol, "HK");
        assertEq(keys[0].maxSupply, keyMaxSupply);
        assertEq(keys[0].totalSupply, 0);
        assertEq(keys[0].owner, deployer);

        KeyMetadata memory keyMetadata = factoryHelper.getKeyMetadata(key);
        assertEq(keyMetadata.name, "Hero Key");
        assertEq(keyMetadata.externalMetadata.imageURI, "https://ipfs/0x1");
        assertEq(keyMetadata.token, key);
        assertEq(keyMetadata.symbol, "HK");
        assertEq(keyMetadata.maxSupply, keyMaxSupply);
        assertEq(keyMetadata.totalSupply, 0);
        assertEq(keyMetadata.owner, deployer);

        vm.stopPrank();
    }

    function test_createCustomHeroKey() public {
        vm.startPrank(deployer);

        HeroKeyRecipe.HeroKeyParams memory params = HeroKeyRecipe
            .HeroKeyParams({
                tokenName: "Custom Hero Key",
                tokenSymbol: "CHK",
                maxSupply: 500,
                treasury: deployer,
                feePayer: deployer,
                owner: deployer,
                displayName: "Custom Key",
                imageURI: "https://example.com/image.png",
                key: address(0),
                paymentToken: address(0),
                baseCost: 0.2 ether,
                costIncrement: 0.1 ether,
                lzGasLimit: 200000
            });

        address key = recipe.createCustomHeroKey(params);

        BaseKeyMetadata[] memory keys = factoryHelper.getAllKeys();
        assertEq(keys.length, 1, "not enough keys");
        assertEq(keys[0].name, "Custom Hero Key");
        assertEq(keys[0].imageURI, "https://example.com/image.png");
        assertEq(keys[0].token, key);
        assertEq(keys[0].symbol, "CHK");
        assertEq(keys[0].maxSupply, 500);
        assertEq(keys[0].totalSupply, 0);
        assertEq(keys[0].owner, deployer);

        KeyMetadata memory keyMetadata = factoryHelper.getKeyMetadata(key);
        assertEq(keyMetadata.name, "Custom Hero Key");
        assertEq(
            keyMetadata.externalMetadata.imageURI,
            "https://example.com/image.png"
        );
        assertEq(keyMetadata.token, key);
        assertEq(keyMetadata.symbol, "CHK");
        assertEq(keyMetadata.maxSupply, 500);
        assertEq(keyMetadata.totalSupply, 0);
        assertEq(keyMetadata.owner, deployer);

        vm.stopPrank();
    }

    function test_triggerGraffiti() public {
        vm.startPrank(deployer);

        uint256 keyMaxSupply = 1000;

        address key = recipe.createHeroKey(
            "Hero Key",
            "HK",
            keyMaxSupply,
            deployer,
            "https://ipfs/0x1"
        );

        address validatorWithdrawer = makeAddr("validatorWithdrawer");

        uint256 initialBlock = block.number;

        mockRelay.triggerGraffiti(validatorWithdrawer, address(key));
        vm.roll(initialBlock + 10);

        mockRelay.triggerGraffiti(validatorWithdrawer, address(key));
        vm.roll(initialBlock + 20);
        mockRelay.triggerGraffiti(validatorWithdrawer, address(key));
        vm.roll(initialBlock + 30);

        uint256 balance = HeroKey(payable(key)).balanceOf(validatorWithdrawer);
        assertEq(balance, 3, "balance should be 3");

        vm.stopPrank();
    }
}
