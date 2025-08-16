// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IHeroToken {

    struct HeroTokenConfiguration {
        string name;
        string symbol;
        uint32 crossChainFee;
        uint256 preMintAmount;
    }

    function redeem(address _to, uint256 _amount) external;
    function setTriggerContract(address _trigger) external;
    function totalSupply() external view returns (uint256);
    function maxSupply() external view returns (uint256);
}
