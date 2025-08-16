// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {MetadataStorage} from "../utils/MetadataStorage.sol";

interface IHeroFactory {
    function getCloneByIndex(
        bytes32 _templateId,
        uint256 _index
    ) external view returns (address);
    function getCloneCount(bytes32 _templateId) external view returns (uint256);
}

interface IHeroTrigger {
    function lastUnixTimeRewarded() external view returns (uint256);
    function rewardPerBlock() external view returns (uint256);
    function maxBonusRewardAfterOneDay() external view returns (uint256);
}

interface IHeroToken {
    function templateId() external view returns (bytes32);
    function maxSupply() external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function owner() external view returns (address);
    function getTriggerContract() external view returns (address);
    function imageURI() external view returns (string memory);
    function getMetadata()
        external
        view
        returns (MetadataStorage.Metadata memory);
}

interface IHeroKey {
    function owner() external view returns (address);
    function displayName() external view returns (string memory);
    function imageURI() external view returns (string memory);
    function totalSupply() external view returns (uint256);
    function maxSupply() external view returns (uint256);
    function trigger() external view returns (address);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function baseURI() external view returns (string memory);
    function getMetadata()
        external
        view
        returns (MetadataStorage.Metadata memory);
}

interface IHeroKeyTrigger {
    function baseCost() external view returns (uint256);
    function costIncrement() external view returns (uint256);
    function paymentToken() external view returns (address);
    function treasury() external view returns (address);
}

struct HeroTokenMetadata {
    address token;
    address owner;
    bytes32 templateId;
    uint256 maxSupply;
    uint256 totalSupply;
    uint256 rewardPerBlock;
    uint256 maxBonusFullDay;
    string name;
    string symbol;
    MetadataStorage.Metadata externalMetadata;
}

struct BaseTokenMetadata {
    address token;
    address owner;
    bytes32 templateId;
    uint256 maxSupply;
    uint256 totalSupply;
    uint256 rewardPerBlock;
    string name;
    string symbol;
    string imageURI;
}

struct KeyMetadata {
    address token;
    address owner;
    uint256 maxSupply;
    uint256 totalSupply;
    uint256 baseCost;
    uint256 costIncrement;
    address paymentToken;
    address treasury;
    string name;
    string symbol;
    string baseURI;
    MetadataStorage.Metadata externalMetadata;
}

struct BaseKeyMetadata {
    address token;
    address owner;
    uint256 maxSupply;
    uint256 totalSupply;
    string name;
    string symbol;
    string imageURI;
}

contract HeroHelper {
    bytes32 public constant HERO_TOKEN_TEMPLATE_ID = keccak256("HeroOFT20");
    bytes32 public constant HERO_KEY_TEMPLATE_ID = keccak256("HeroKey");

    IHeroFactory heroFactory;

    constructor(address _heroFactory) {
        heroFactory = IHeroFactory(_heroFactory);
    }

    function getTokens(
        uint256 _page,
        uint256 _perPage
    ) public view returns (BaseTokenMetadata[] memory) {
        uint256 totalTokens = heroFactory.getCloneCount(HERO_TOKEN_TEMPLATE_ID);
        uint256 startIndex = (_page - 1) * _perPage;
        uint256 endIndex = startIndex + _perPage;
        if (endIndex > totalTokens) {
            endIndex = totalTokens;
        }
        BaseTokenMetadata[] memory result = new BaseTokenMetadata[](
            endIndex - startIndex
        );
        // uint256 index = 0;

        for (uint256 i = startIndex; i < endIndex; i++) {
            address token = heroFactory.getCloneByIndex(
                HERO_TOKEN_TEMPLATE_ID,
                i
            );
            result[i - startIndex] = getBaseTokenMetadata(token);
            // index++;
        }
        // // Resize the result array to remove unused slots
        // assembly {
        //     mstore(result, index)
        // }

        return result;
    }

    function getBaseTokens(
        uint256 _page,
        uint256 _perPage
    ) public view returns (BaseTokenMetadata[] memory) {
        uint256 totalTokens = heroFactory.getCloneCount(HERO_TOKEN_TEMPLATE_ID);
        uint256 startIndex = (_page - 1) * _perPage;
        uint256 endIndex = startIndex + _perPage;
        if (endIndex > totalTokens) {
            endIndex = totalTokens;
        }
        BaseTokenMetadata[] memory result = new BaseTokenMetadata[](
            endIndex - startIndex
        );

        for (uint256 i = startIndex; i < endIndex; i++) {
            address token = heroFactory.getCloneByIndex(
                HERO_TOKEN_TEMPLATE_ID,
                i
            );
            result[i - startIndex] = getBaseTokenMetadata(token);
        }

        return result;
    }

    function getTokenMetadata(
        address token
    ) public view returns (HeroTokenMetadata memory) {
        IHeroToken heroToken = IHeroToken(token);
        // (
        //     bytes32 templateId,
        //     uint256 fixedRate,
        //     uint256 maxBonusFullDay
        // ) = getRewardsConfig(heroToken);

        address trigerContract = heroToken.getTriggerContract();
        IHeroTrigger trigger = IHeroTrigger(trigerContract);
        uint256 rewardPerBlock = trigger.rewardPerBlock();
        uint256 maxBonusFullDay = trigger.maxBonusRewardAfterOneDay();

        return
            HeroTokenMetadata(
                token,
                heroToken.owner(),
                HERO_TOKEN_TEMPLATE_ID,
                heroToken.maxSupply(),
                heroToken.totalSupply(),
                rewardPerBlock,
                maxBonusFullDay,
                heroToken.name(),
                heroToken.symbol(),
                heroToken.getMetadata()
            );
    }

    function getBaseTokenMetadata(
        address token
    ) public view returns (BaseTokenMetadata memory) {
        IHeroToken heroToken = IHeroToken(token);

        address trigerContract = heroToken.getTriggerContract();
        IHeroTrigger trigger = IHeroTrigger(trigerContract);
        uint256 rewardPerBlock = trigger.rewardPerBlock();

        return
            BaseTokenMetadata(
                token,
                heroToken.owner(),
                HERO_TOKEN_TEMPLATE_ID,
                heroToken.maxSupply(),
                heroToken.totalSupply(),
                rewardPerBlock,
                heroToken.name(),
                heroToken.symbol(),
                heroToken.imageURI()
            );
    }

    function getAllTokens() public view returns (BaseTokenMetadata[] memory) {
        uint256 totalTokens = heroFactory.getCloneCount(HERO_TOKEN_TEMPLATE_ID);

        BaseTokenMetadata[] memory result = new BaseTokenMetadata[](
            totalTokens
        );

        for (uint256 i = 0; i < totalTokens; i++) {
            address token = heroFactory.getCloneByIndex(
                HERO_TOKEN_TEMPLATE_ID,
                i
            );
            result[i] = getBaseTokenMetadata(token);
        }

        return result;
    }

    function getAllKeys() public view returns (BaseKeyMetadata[] memory) {
        uint256 totalKeys = heroFactory.getCloneCount(HERO_KEY_TEMPLATE_ID);
        BaseKeyMetadata[] memory result = new BaseKeyMetadata[](totalKeys);

        for (uint256 i = 0; i < totalKeys; i++) {
            address token = heroFactory.getCloneByIndex(
                HERO_KEY_TEMPLATE_ID,
                i
            );
            result[i] = getBaseKeyMetadata(token);
        }

        return result;
    }

    function getBaseKeyMetadata(
        address token
    ) public view returns (BaseKeyMetadata memory) {
        IHeroKey heroKey = IHeroKey(token);

        return
            BaseKeyMetadata({
                token: token,
                owner: heroKey.owner(),
                maxSupply: heroKey.maxSupply(),
                totalSupply: heroKey.totalSupply(),
                name: heroKey.name(),
                symbol: heroKey.symbol(),
                imageURI: heroKey.imageURI()
            });
    }

    function getKeyMetadata(
        address token
    ) public view returns (KeyMetadata memory) {
        IHeroKey heroKey = IHeroKey(token);

        address trigger = heroKey.trigger();
        IHeroKeyTrigger triggerContract = IHeroKeyTrigger(trigger);
        uint256 baseCost = triggerContract.baseCost();
        uint256 costIncrement = triggerContract.costIncrement();
        address paymentToken = triggerContract.paymentToken();
        address treasury = triggerContract.treasury();

        return
            KeyMetadata(
                token,
                heroKey.owner(),
                heroKey.maxSupply(),
                heroKey.totalSupply(),
                baseCost,
                costIncrement,
                paymentToken,
                treasury,
                heroKey.name(),
                heroKey.symbol(),
                heroKey.baseURI(),
                heroKey.getMetadata()
            );
    }
}
