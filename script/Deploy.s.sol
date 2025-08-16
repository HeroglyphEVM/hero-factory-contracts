//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import {WETH9} from "../src/Tokens/WETH9.sol";
import {BaseScript} from "./Base.s.sol";
import {TemplateFactory} from "../src/factory/TemplateFactory.sol";
import {HeroTokenRecipe} from "../src/recipes/HeroTokenRecipe.sol";
import {HeroERC20Fixed} from "../src/hero/HeroERC20Fixed.sol";
import {HeroHelper} from "../src/helpers/HeroHelper.sol";
import {GenesisToken} from "../src/oft/GenesisToken.sol";
import {HeroKeyRecipe} from "../src/recipes/HeroKeyRecipe.sol";
import {HeroKey} from "../src/templates/HeroKey.sol";
import {HeroKeyTrigger} from "../src/templates/HeroKeyTrigger.sol";
import {HeroOFT20} from "../src/templates/HeroOFT20.sol";
import {HeroTrigger} from "../src/templates/HeroTrigger.sol";
import {MockRelay} from "../src/mocks/MockRelay.sol";

contract DeployScript is BaseScript {
    WETH9 public weth;
    TemplateFactory public templateFactory;
    HeroTokenRecipe public heroTokenRecipe;
    // HeroERC20Fixed public heroTokenTemplate;
    // GenesisToken public genesisTokenTemplate;
    HeroHelper public factoryHelper;
    HeroKeyRecipe public heroKeyRecipe;
    HeroOFT20 public heroOFT20Template;
    HeroTrigger public heroTriggerTemplate;

    HeroKey public heroKeyTemplate;
    HeroKeyTrigger public heroKeyTrigger;

    MockRelay public mockRelay;

    function run() external {
        initializeDeployer();
        vm.startBroadcast(deployerPrivateKey);

        deployWeth();
        deployTemplateFactory();
        deployMockRelay();
        deployHeroTokenRecipe();
        deployFactoryHelper();
        deployHeroOFT20Template();
        deployHeroTriggerTemplate();
        deployHeroKeyTemplate();
        deployHeroKeyTrigger();
        deployHeroKeyRecipe();

        // Deploy the first key
        // deployFirstKey();

        vm.stopBroadcast();
        exportDeployments();
    }

    function deployWeth() public {
        if (address(weth) == address(0)) {
            address wethAddress = getDeployedContract(".WETH9");
            if (wethAddress == address(0)) {
                weth = new WETH9();
                console.logString(
                    string.concat(
                        "WETH9 deployed at: ",
                        vm.toString(address(weth))
                    )
                );
            } else {
                weth = WETH9(payable(wethAddress));
            }
        }
    }

    function deployTemplateFactory() public {
        address templateFactoryAddress = getDeployedContract(
            ".TemplateFactory"
        );
        if (
            templateFactoryAddress == address(0) ||
            templateFactoryAddress == address(0x0)
        ) {
            templateFactory = new TemplateFactory();
            console.logString(
                string.concat(
                    "TemplateFactory deployed at: ",
                    vm.toString(address(templateFactory))
                )
            );
        } else {
            console.logString(
                string.concat(
                    "TemplateFactory already deployed at: ",
                    vm.toString(templateFactoryAddress)
                )
            );
            templateFactory = TemplateFactory(templateFactoryAddress);
        }
    }

    function deployHeroOFT20Template() public {
        address heroOFT20TemplateAddress = getDeployedContract(".HeroOFT20");
        if (heroOFT20TemplateAddress == address(0)) {
            heroOFT20Template = new HeroOFT20();
            console.logString(
                string.concat(
                    "HeroOFT20 deployed at: ",
                    vm.toString(address(heroOFT20Template))
                )
            );
            templateFactory.addContractTemplate(address(heroOFT20Template));
        } else {
            heroOFT20Template = HeroOFT20(payable(heroOFT20TemplateAddress));
            console.logString(
                string.concat(
                    "HeroOFT20 already deployed at: ",
                    vm.toString(heroOFT20TemplateAddress)
                )
            );
        }
    }

    function deployHeroTriggerTemplate() public {
        address heroTriggerTemplateAddress = getDeployedContract(
            ".HeroTrigger"
        );
        if (heroTriggerTemplateAddress == address(0)) {
            heroTriggerTemplate = new HeroTrigger();
            console.logString(
                string.concat(
                    "HeroTrigger deployed at: ",
                    vm.toString(address(heroTriggerTemplate))
                )
            );
            templateFactory.addContractTemplate(address(heroTriggerTemplate));
        } else {
            heroTriggerTemplate = HeroTrigger(heroTriggerTemplateAddress);
            console.logString(
                string.concat(
                    "HeroTrigger already deployed at: ",
                    vm.toString(heroTriggerTemplateAddress)
                )
            );
        }
    }

    function deployMockRelay() public {
        address mockRelayAddress = getDeployedContract(".MockRelay");
        if (mockRelayAddress == address(0)) {
            // Dummy data for MockRelay constructor
            uint32 lzEndpointID = uint32(getUintFromJson(".lzEndpointID"));
            uint128 dummyFeeToRepay = 0; // Example fee in wei (0.001 ether)

            mockRelay = new MockRelay(
                lzEndpointID,
                dummyFeeToRepay
            );
            console.logString(
                string.concat(
                    "MockRelay deployed at: ",
                    vm.toString(address(mockRelay))
                )
            );
        } else {
            mockRelay = MockRelay(mockRelayAddress);
            console.logString(
                string.concat(
                    "MockRelay already deployed at: ",
                    vm.toString(mockRelayAddress)
                )
            );
        }
    }

    function deployHeroTokenRecipe() public {
        address tokenRecipeAddress = getDeployedContract(".HeroTokenRecipe");
        if (tokenRecipeAddress == address(0)) {
            uint32 lzEndpointID = uint32(getUintFromJson(".lzEndpointID"));
            console.log("lzEndpointID", lzEndpointID);
            address lzEndpoint = getDeployedContract(".LZEndpoint");
            console.log("lzEndpoint", lzEndpoint);
            address heroglyphRelay = getDeployedContract(".HeroglyphRelay");
            console.log("heroglyphRelay", heroglyphRelay);

            // If heroglyphRelay is not set, use MockRelay
            if (heroglyphRelay == address(0) || heroglyphRelay == address(0x0)  ) {
                heroglyphRelay = address(mockRelay);
                console.logString(
                    string.concat(
                        "Using MockRelay as HeroglyphRelay: ",
                        vm.toString(heroglyphRelay)
                    )
                );
            }

            heroTokenRecipe = new HeroTokenRecipe(
                address(templateFactory),
                lzEndpoint,
                heroglyphRelay,
                address(weth),
                lzEndpointID
            );
        } else {
            heroTokenRecipe = HeroTokenRecipe(tokenRecipeAddress);
        }
        console.logString(
            string.concat(
                "HeroTokenRecipe deployed at: ",
                vm.toString(address(heroTokenRecipe))
            )
        );
    }

    // function deployHeroTokenTemplate() public {
    //     address heroTokenTemplateAddress = getDeployedContract(
    //         ".HeroERC20Fixed"
    //     );
    //     if (heroTokenTemplateAddress == address(0)) {
    //         console.log("Createing new HeroERC20Fixed");
    //         heroTokenTemplate = new HeroERC20Fixed();
    //         templateFactory.addContractTemplate(address(heroTokenTemplate));
    //     } else {
    //         heroTokenTemplate = HeroERC20Fixed(
    //             payable(heroTokenTemplateAddress)
    //         );
    //     }
    //     console.logString(
    //         string.concat(
    //             "HeroTokenTemplate deployed at: ",
    //             vm.toString(address(heroTokenTemplate))
    //         )
    //     );
    // }

    // function deployGenesisTokenTemplate() public {
    //     address genesisTokenTemplateAddress = getDeployedContract(
    //         ".GenesisToken"
    //     );
    //     if (genesisTokenTemplateAddress == address(0)) {
    //         genesisTokenTemplate = new GenesisToken();
    //         templateFactory.addContractTemplate(address(genesisTokenTemplate));
    //     } else {
    //         genesisTokenTemplate = GenesisToken(
    //             payable(genesisTokenTemplateAddress)
    //         );
    //     }
    // }

    function deployFactoryHelper() public {
        address factoryHelperAddress = getDeployedContract(
            ".HeroHelper"
        );
        if (factoryHelperAddress == address(0)) {
            factoryHelper = new HeroHelper(address(templateFactory));
        } else {
            factoryHelper = HeroHelper(factoryHelperAddress);
        }
    }

    function deployHeroKeyTemplate() public {
        address heroKeyTemplateAddress = getDeployedContract(
            ".HeroKeyTemplate"
        );
        if (heroKeyTemplateAddress == address(0)) {
            heroKeyTemplate = new HeroKey();
            templateFactory.addContractTemplate(address(heroKeyTemplate));
        } else {
            heroKeyTemplate = HeroKey(payable(heroKeyTemplateAddress));
        }
        console.logString(
            string.concat(
                "HeroKeyTemplate deployed at: ",
                vm.toString(address(heroKeyTemplate))
            )
        );
    }

    function deployHeroKeyRecipe() public {
        address heroKeyRecipeAddress = getDeployedContract(".HeroKeyRecipe");
        if (heroKeyRecipeAddress == address(0)) {
            uint32 lzEndpointID = uint32(getUintFromJson(".lzEndpointID"));
            address lzEndpoint = getDeployedContract(".LZEndpoint");
            address heroglyphRelay = getDeployedContract(".HeroglyphRelay");

            // If heroglyphRelay is not set, use MockRelay
            if (heroglyphRelay == address(0)) {
                heroglyphRelay = address(mockRelay);
                console.logString(
                    string.concat(
                        "Using MockRelay as HeroglyphRelay: ",
                        vm.toString(heroglyphRelay)
                    )
                );
            }

            heroKeyRecipe = new HeroKeyRecipe(
                address(templateFactory),
                lzEndpoint,
                heroglyphRelay,
                address(weth),
                lzEndpointID
            );
        } else {
            heroKeyRecipe = HeroKeyRecipe(heroKeyRecipeAddress);
        }
        console.logString(
            string.concat(
                "HeroKeyRecipe deployed at: ",
                vm.toString(address(heroKeyRecipe))
            )
        );
    }

    function deployHeroKeyTrigger() public {
        address heroKeyTriggerAddress = getDeployedContract(".HeroKeyTrigger");
        if (heroKeyTriggerAddress == address(0)) {
            heroKeyTrigger = new HeroKeyTrigger();
            console.logString(
                string.concat(
                    "HeroKeyTrigger deployed at: ",
                    vm.toString(address(heroKeyTrigger))
                )
            );
        } else {
            heroKeyTrigger = HeroKeyTrigger(heroKeyTriggerAddress);
            console.logString(
                string.concat(
                    "HeroKeyTrigger already deployed at: ",
                    vm.toString(heroKeyTriggerAddress)
                )
            );
        }
        templateFactory.addContractTemplate(address(heroKeyTrigger));
    }

    function deployFirstKey() public {
        HeroKeyRecipe.HeroKeyParams memory params = HeroKeyRecipe
            .HeroKeyParams({
                tokenName: "Test Key",
                tokenSymbol: "TEST",
                maxSupply: 1000,
                treasury: deployer,
                feePayer: deployer,
                owner: deployer,
                displayName: "Demo Hero Key",
                imageURI: "https://example.com/demo-key-image.png",
                key: address(0), // Add this if it's missing
                paymentToken: address(0),
                baseCost: 0.1 ether,
                costIncrement: 0.01 ether,
                lzGasLimit: 200000
            });

        address firstKey = heroKeyRecipe.createCustomHeroKey(params);
        console.logString(
            string.concat("First HeroKey deployed at: ", vm.toString(firstKey))
        );
    }
}
