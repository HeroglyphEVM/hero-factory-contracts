// //SPDX-License-Identifier: MIT
// pragma solidity ^0.8.19;

// import "../contracts/Tokens/WETH9.sol";
// import "./DeployHelpers.s.sol";
// import "./Base.s.sol";
// import "../contracts/factory/TemplateFactory.sol";
// import "../contracts/tokens/Weenus.sol";
// import {HeroOFT} from "../contracts/oft/HeroOFT.sol";

// contract DeployOptimismOTF is BaseScript {
//   HeroOFT public oft;
//   address optimismSepoliaLzEndpoint = 0x6EDCE65403992e310A62460808c4b910D972f10f;
//   uint256 eid = 40232;

//   function run() external {
//     initializeDeployer();
//     vm.startBroadcast(deployerPrivateKey);

//     deployHeroOTF();

//     vm.stopBroadcast();
//     exportDeployments();
//   }

//   function deployHeroOTF() public {
//     if (address(oft) == address(0)) {
//       address cotnractAddress = getDeployedContract(".HeroOFT");
//       if (cotnractAddress == address(0)) {
//         oft = new HeroOFT("Optimism Hero", "OHERO", optimismSepoliaLzEndpoint, payable(deployer));
//         console.logString(
//           string.concat("OHERO deployed at: ", vm.toString(address(oft)))
//         );
//       } else {
//         oft = HeroOFT(payable(cotnractAddress));
//       }
//     }
//   }
// }
