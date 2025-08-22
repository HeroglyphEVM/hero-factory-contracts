pragma solidity ^0.8.30;

interface IHeroKey {
  function redeem(address _to) external returns (uint256);
  function totalSupply() external view returns (uint256);
}
