pragma solidity ^0.8.0;

interface IHeroKeyTrigger {
    function onTrigger(address _to) external returns (uint256);
}