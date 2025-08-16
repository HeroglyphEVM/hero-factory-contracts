pragma solidity ^0.8.0;

interface IHeroKey {
    function redeem(address _to) external returns (bool);
    function totalSupply() external view returns (uint256);
    function key() external view returns (address);
    function ownerOf(uint256 _tokenId) external view returns (address);

}