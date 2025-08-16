pragma solidity ^0.8.20;

contract Decoder {
  function decodeAddress(bytes memory data) public pure returns (address) {
    return abi.decode(data, (address));
  }
   
  function decodeUint(bytes memory data) public pure returns (uint256) {
    return abi.decode(data, (uint256));
  }
}
