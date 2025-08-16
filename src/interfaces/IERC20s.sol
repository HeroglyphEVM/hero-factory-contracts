pragma solidity 0.8.20;

interface IERC20s {
  event Transfer(address indexed from, address indexed to, uint256 tokens);
  event Approval(
    address indexed tokenOwner, address indexed spender, uint256 tokens
  );

  function totalSupply() external view returns (uint256);
  function balanceOf(address tokenOwner)
    external
    view
    returns (uint256 balance);
  function allowance(
    address tokenOwner,
    address spender
  ) external view returns (uint256 remaining);
  function transfer(address to, uint256 tokens) external returns (bool success);
  function approve(
    address spender,
    uint256 tokens
  ) external returns (bool success);
  function transferFrom(
    address from,
    address to,
    uint256 tokens
  ) external returns (bool success);
  function symbol() external view returns (string memory);
}
