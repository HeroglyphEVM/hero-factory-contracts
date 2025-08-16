// //SPDX-License-Identifier: MIT
// pragma solidity ^0.8.19;

// import "./Base.s.sol";
// import { IOAppCore } from "../contracts/layerzero/oapp/interfaces/IOAppCore.sol";
// import {SendParam, OFTReceipt} from "../contracts/layerzero/oft/interfaces/IOFT.sol";
// import {OptionsBuilder} from "@layerzerolabs/oapp-evm/contracts/oapp/libs/OptionsBuilder.sol";
// import { MessagingFee } from "@layerzerolabs/oapp-evm/contracts/oapp/OApp.sol";
// import {HeroOFT} from "../contracts/oft/HeroOFT.sol";
// // import {OptionsBuilder} from "@layerzerolabs/lz-evm-protocol-v2/oapp/contracts/oapp/libs/OptionsBuilder.sol";
// // import {OptionsBuilder} from "../lib/layerzero-v2/packages/layerzero-v2/evm/oapp/contracts/oapp/libs/OptionsBuilder.sol";

// // forge script --chain optimism-sepolia script/SendTokens.s.sol -vvv --rpc-url ${OPTIMISM_SEPOLIA_RPC}
// // forge script --chain base-sepolia script/SendTokens.s.sol -vvv --rpc-url ${BASE_SEPOLIA_RPC}
// contract SendTokens is BaseScript {
//     using OptionsBuilder for bytes;

//     HeroOFT public oftContract;

//     uint32 optimismEid = 40232;
//     uint32 baseEid = 40245;

//     address optimismSepoliaOFTAddress =
//         0x2f5E78B5F0a10404E87CDEE26F3aBF5ec3C1764A;
//     address baseSepoliaOFTAddress = 0x8AEB57f5ce7Bc6e25796E84981e947A682aE87Bf;

//     uint256 baseSepoliaChainId = 84532;
//     uint256 optimismSepoliaChainId = 11155420;

//     function addressToBytes32(address _addr) internal pure returns (bytes32) {
//         return bytes32(uint256(uint160(_addr)));
//     }

//     function run() external {
//         initializeDeployer();
//         vm.startBroadcast(deployerPrivateKey);
//         address contractAddress = getDeployedContract(".HeroOFT");

//         oftContract = HeroOFT(contractAddress);

//         sendToBaseSepolia();

//         vm.stopBroadcast();
//     }

//     function sendToBaseSepolia() public {
//         uint256 decimals = oftContract.decimals();
//         uint256 _tokensToSend = 10 * 10 ** decimals;
//         console.log("decimals:", decimals);

//         bytes memory _extraOptions = OptionsBuilder
//             .newOptions()
//             .addExecutorLzReceiveOption(65000, 0);
//         SendParam memory sendParam = SendParam(
//             baseEid,
//             addressToBytes32(deployer),
//             _tokensToSend,
//             (_tokensToSend * 9) / 10,
//             _extraOptions,
//             "",
//             ""
//         );

//         MessagingFee memory fee = oftContract.quoteSend(sendParam, false);
//         console.log("Fee amount: ", fee.nativeFee);
//         oftContract.send{value: fee.nativeFee}(sendParam, fee, deployer);
//     }
// }
