// //SPDX-License-Identifier: MIT
// pragma solidity ^0.8.19;

// import "./Base.s.sol";
// import {HeroOFT} from "../contracts/oft/HeroOFT.sol";

// contract DeployOptimismOTF is BaseScript {
//     HeroOFT public oftContract;

//     uint32 optimismEid = 40232;
//     uint32 baseEid = 40245;

//     address optimismSepoliaOFTAddress =
//         0x2f5E78B5F0a10404E87CDEE26F3aBF5ec3C1764A;
//     address baseSepoliaOFTAddress = 0x8AEB57f5ce7Bc6e25796E84981e947A682aE87Bf;

//     uint256 baseSepoliaChainId = 84532;
//     uint256 optimismSepoliaChainId = 11155420;

//     function run() external {
//         initializeDeployer();
//         vm.startBroadcast(deployerPrivateKey);

//         setPeers();

//         vm.stopBroadcast();
//     }

//     function setPeers() public {
//         address contractAddress = getDeployedContract(".HeroOFT");
//         oftContract = HeroOFT(contractAddress);
//         console.log("contractAddress:", contractAddress);
//         // console.log("oftContract:", oftContract);

//         if (block.chainid == baseSepoliaChainId) {
//             bytes32 peer = bytes32(uint256(uint160(optimismSepoliaOFTAddress)));
//             console.logBytes32(peer);
//             oftContract.setPeer(optimismEid, peer);
//         } else {
//             bytes32 peer = bytes32(uint256(uint160(baseSepoliaOFTAddress)));
//             console.logBytes32(peer);
//             oftContract.setPeer(baseEid, peer);
//         }
//     }
// }
