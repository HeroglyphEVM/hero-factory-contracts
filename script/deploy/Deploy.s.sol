//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "../BaseScript.sol";
import { WETH9 } from "src/tokens/WETH9.sol";
import { TemplateFactory } from "src/factory/TemplateFactory.sol";
import { HeroTokenRecipe } from "src/recipes/HeroTokenRecipe.sol";
import { HeroERC20Fixed } from "src/hero/HeroERC20Fixed.sol";
import { HeroHelper } from "src/helpers/HeroHelper.sol";
import { GenesisToken } from "src/oft/GenesisToken.sol";
import { HeroKeyRecipe } from "src/recipes/HeroKeyRecipe.sol";
import { HeroKey } from "src/templates/HeroKey.sol";
import { HeroKeyTrigger } from "src/templates/HeroKeyTrigger.sol";
import { HeroOFT20 } from "src/templates/HeroOFT20.sol";
import { HeroTrigger } from "src/templates/HeroTrigger.sol";
import { MockRelay } from "src/mocks/MockRelay.sol";

/**
 * @title DeployScript
 * @author 0xAtum
 */
contract DeployScript is BaseScript {
  struct FactoryConfig {
    address weth;
    address heroglyphRelay;
    uint32 lzEndpointID;
    address lzEndpoint;
  }

  address public weth;
  address public templateFactory;
  address public heroTokenRecipe;
  address public factoryHelper;
  address public heroKeyRecipe;
  address public heroOFT20Template;
  address public heroTriggerTemplate;
  address public heroKeyTemplate;
  address public heroKeyTrigger;
  address public heroglyphRelay;

  FactoryConfig private config;

  function run() external override {
    string memory file = _getConfig("FactoryConfig");
    config =
      abi.decode(vm.parseJson(file, string.concat(".", _getNetwork())), (FactoryConfig));

    weth = config.weth;
    heroglyphRelay = config.heroglyphRelay;

    if (weth == address(0)) {
      deployWeth();
    }

    if (heroglyphRelay == address(0)) {
      deployMockRelay();
    }

    deployTemplateFactory();
    deployHeroTokenRecipe();
    deployFactoryHelper();
    deployHeroOFT20Template();
    deployHeroTriggerTemplate();
    deployHeroKeyTemplate();
    deployHeroKeyTrigger();
    deployHeroKeyRecipe();

    // Deploy the first key
    // deployFirstKey();
  }

  function deployWeth() public {
    require(_isTestnet(), "WETH9 is only available on testnets");
    (weth,) = _tryDeployContract("WETH", 0, type(WETH9).creationCode, "");
  }

  function deployTemplateFactory() public {
    (templateFactory,) =
      _tryDeployContract("TemplateFactory", 0, type(TemplateFactory).creationCode, "");
  }

  function deployHeroOFT20Template() public {
    (heroOFT20Template,) =
      _tryDeployContract("HeroOFT20", 0, type(HeroOFT20).creationCode, "");

    vm.broadcast(_getDeployerPrivateKey());
    TemplateFactory(templateFactory).addContractTemplate(heroOFT20Template);
  }

  function deployHeroTriggerTemplate() public {
    (heroTriggerTemplate,) =
      _tryDeployContract("HeroTrigger", 0, type(HeroTrigger).creationCode, "");

    vm.broadcast(_getDeployerPrivateKey());
    TemplateFactory(templateFactory).addContractTemplate(heroTriggerTemplate);
  }

  function deployMockRelay() public {
    require(_isTestnet(), "MockRelay is only available on testnets");

    (address mockRelay,) = _tryDeployContract(
      "MockRelay", 0, type(MockRelay).creationCode, abi.encode(config.lzEndpointID, 0)
    );

    heroglyphRelay = mockRelay;
    config.heroglyphRelay = mockRelay;
  }

  function deployHeroTokenRecipe() public {
    (heroTokenRecipe,) = _tryDeployContract(
      "HeroTokenRecipe",
      0,
      type(HeroTokenRecipe).creationCode,
      abi.encode(
        templateFactory, config.lzEndpoint, heroglyphRelay, weth, config.lzEndpointID
      )
    );
  }

  function deployFactoryHelper() public {
    (factoryHelper,) = _tryDeployContract(
      "HeroHelper", 0, type(HeroHelper).creationCode, abi.encode(templateFactory)
    );
  }

  function deployHeroKeyTemplate() public {
    (heroKeyTemplate,) = _tryDeployContract("HeroKey", 0, type(HeroKey).creationCode, "");

    vm.broadcast(_getDeployerPrivateKey());
    TemplateFactory(templateFactory).addContractTemplate(heroKeyTemplate);
  }

  function deployHeroKeyRecipe() public {
    (heroKeyRecipe,) = _tryDeployContract(
      "HeroKeyRecipe",
      0,
      type(HeroKeyRecipe).creationCode,
      abi.encode(
        templateFactory, config.lzEndpoint, heroglyphRelay, weth, config.lzEndpointID
      )
    );
  }

  function deployHeroKeyTrigger() public {
    (heroKeyTrigger,) =
      _tryDeployContract("HeroKeyTrigger", 0, type(HeroKeyTrigger).creationCode, "");

    vm.broadcast(_getDeployerPrivateKey());
    TemplateFactory(templateFactory).addContractTemplate(heroKeyTrigger);
  }

  function deployFirstKey() public {
    require(_isTestnet(), "First key is only available on testnets");

    address deployer = _getDeployerAddress();

    HeroKeyRecipe.HeroKeyParams memory params = HeroKeyRecipe.HeroKeyParams({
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
      lzGasLimit: 200_000
    });

    vm.broadcast(_getDeployerPrivateKey());
    address firstKey = HeroKeyRecipe(heroKeyRecipe).createCustomHeroKey(params);
    console.log("First HeroKey deployed at: ", firstKey);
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
}
