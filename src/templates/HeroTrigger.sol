// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IHeroToken} from "./interfaces/IHeroToken.sol";
import {BaseTemplate} from "./BaseTemplate.sol";
/**
 * @title HeroTrigger
 * @notice Manages time-based token emission for Hero tokens
 * @dev Implements a reward mechanism with base rewards per block and time-based bonuses
 * @dev Works in conjunction with HeroOFT20 (see HeroOFT20.sol) for token minting
 */
contract HeroTrigger is BaseTemplate {
    error OnlyHeroContract();

    /// @notice Unique identifier for this template
    bytes32 public constant templateId = keccak256("HeroTrigger");

    /// @notice Hero token contract that this trigger controls
    IHeroToken public heroToken;

    /// @notice Timestamp of the last reward distribution
    uint32 public lastUnixTimeRewarded;
    /// @notice Base reward per block
    uint256 public rewardPerBlock;
    /// @notice Maximum bonus reward after one day
    uint256 public maxBonusRewardAfterOneDay;

    /**
     * @notice Initializes the HeroTrigger contract
     * @param _heroToken Address of the Hero token contract
     * @param _rewardPerBlock Base reward amount per block
     * @param _maxBonusRewardAfterOneDay Maximum bonus reward for 24 hours
     */
    function initHeroTrigger(
        address _heroToken,
        uint256 _rewardPerBlock,
        uint256 _maxBonusRewardAfterOneDay
    ) internal {
        heroToken = IHeroToken(_heroToken);
        rewardPerBlock = _rewardPerBlock;
        maxBonusRewardAfterOneDay = _maxBonusRewardAfterOneDay;
        lastUnixTimeRewarded = uint32(block.timestamp);
    }

    /**
     * @notice Triggers token emission and minting
     * @param _to Address to receive the minted tokens
     * @return uint256 Amount of tokens to be minted
     * @dev Only callable by the associated Hero token contract
     */
    function onTrigger(address _to) external returns (uint256) {
        if (msg.sender != address(heroToken)) revert OnlyHeroContract();
        uint256 reward = _calculateTokensToEmit(uint32(block.timestamp));

        if (_to != address(0)) {
            heroToken.redeem(_to, reward);
        }

        return reward;
    }

    /**
     * @notice Calculates the amount of tokens to emit based on time passed
     * @return rewardToMint_ Total reward amount including time-based bonus
     * @dev Includes base reward and time-based bonus, respects max supply
     */
    function _calculateTokensToEmit(
        uint32 _timestamp
    ) internal view returns (uint256 rewardToMint_) {
        uint256 bonus = 0;

        if (_timestamp > lastUnixTimeRewarded) {
            uint256 timePassed = (_timestamp - lastUnixTimeRewarded);
            bonus = (timePassed * maxBonusRewardAfterOneDay) / 1 days;

            if (bonus > maxBonusRewardAfterOneDay) {
                bonus = maxBonusRewardAfterOneDay;
            }
        }

        rewardToMint_ = rewardPerBlock + bonus;

        uint256 totalSupply = heroToken.totalSupply();
        uint256 maxSupply = heroToken.maxSupply();

        if (totalSupply + rewardToMint_ > maxSupply) {
            rewardToMint_ = maxSupply - totalSupply;
        }

        return rewardToMint_;
    }

    /**
     * @notice Initializes the contract from template data
     * @param _data Encoded initialization parameters
     */
    function initTemplate(bytes calldata _data) public override {
        super.initTemplate(_data);
        (
            address _heroContract,
            uint256 _rewardPerBlock,
            uint256 _maxBonusRewardAfterOneDay
        ) = abi.decode(_data, (address, uint256, uint256));
        initHeroTrigger(
            _heroContract,
            _rewardPerBlock,
            _maxBonusRewardAfterOneDay
        );
    }
}
