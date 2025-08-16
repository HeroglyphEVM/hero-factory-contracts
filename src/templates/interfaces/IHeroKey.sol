pragma solidity ^0.8.20;

interface IHeroKey {
    function redeem(address _to) external returns (uint256);
    function totalSupply() external view returns (uint256);
}
