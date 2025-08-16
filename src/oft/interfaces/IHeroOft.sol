pragma solidity 0.8.20;

import "./ILayerZeroEndpointV2.sol";
import "./IOrigin.sol";

interface ILayerZeroReceiver {
    function allowInitializePath(
        Origin calldata _origin
    ) external view returns (bool);
    function nextNonce(
        uint32 _eid,
        bytes32 _sender
    ) external view returns (uint64);
    function lzReceive(
        Origin calldata _origin,
        bytes32 _guid,
        bytes calldata _message,
        address _executor,
        bytes calldata _extraData
    ) external payable;
}

interface IOAppReceiver is ILayerZeroReceiver {
    /**
     * @notice Indicates whether an address is an approved composeMsg sender to the Endpoint.
     * @param _origin The origin information containing the source endpoint and sender address.
     *  - srcEid: The source chain endpoint ID.
     *  - sender: The sender address on the src chain.
     *  - nonce: The nonce of the message.
     * @param _message The lzReceive payload.
     * @param _sender The sender address.
     * @return isSender Is a valid sender.
     *
     * @dev Applications can optionally choose to implement a separate composeMsg sender that is NOT the bridging layer.
     * @dev The default sender IS the OAppReceiver implementer.
     */
    function isComposeMsgSender(
        Origin calldata _origin,
        bytes calldata _message,
        address _sender
    ) external view returns (bool isSender);
}

/**
 * @title IKey
 * @author A key is most-likely an NFT, but it can be whatever that support balanceOf
 */
interface IKey {
    function balanceOf(address account) external view returns (uint256);
}

interface IHeroOFTXOperator {
    error NoAction();
    error NoPermission();
    error FailedToSendWETH();
    error NotEnoughToLayerZeroFee();
    event TreasuryUpdated(address indexed treasury);
    struct RequireAction {
        uint256 amountOrId;
        uint128 fee;
    }
    struct HeroOFTXOperatorArgs {
        address wrappedNative;
        address key;
        address owner;
        address treasury;
        address feePayer;
        address heroglyphRelay;
        address localLzEndpoint;
        uint32 localLzEndpointID;
        uint32 lzGasLimit;
        uint256 maxSupply;
    }
    event OnCrossChainCallFails(
        address indexed validator,
        uint256 amountOrNftId,
        bytes errorMessage
    );
    /**
     * @notice claimAction() When a validator sets a cross-chain in graffiti, they have to pay the LZ fee. The asset is
     * frozen and is waiting for the user's action
     * @param _srcLzEndpoint Origin Lz endpoint ID of the asset
     * @param _indexes Array of action indexes to execute in batch decending orders
     */
    function claimAction(
        uint32 _srcLzEndpoint,
        uint256[] calldata _indexes
    ) external;
    /**
     * @notice forgiveDebt() The owner of the contract can forgive the debt of a user and execute the pending actions on
     * their behalf.
     * @param _srcLzEndpoint Origin Lz endpoint ID of the asset
     * @param _of Address of the user
     * @param _indexes Array of action indexes to execute in batch decending orders
     */
    function forgiveDebt(
        uint32 _srcLzEndpoint,
        address _of,
        uint256[] calldata _indexes
    ) external;
    /**
     * @notice getPendingActions() Retrieves all pending actions of an address.
     * @param _lzEndpointID Origin LZ Endpoint ID.
     * @param _user Address of the user.
     * @return actions Array of Action tuples (uint256 amountOrId, uint128 fee).
     */
    function getPendingActions(
        uint32 _lzEndpointID,
        address _user
    ) external view returns (RequireAction[] memory);
    /**
     * @notice getLatestBlockMinted() Retrieves the latest executed block.
     */
    function getLatestBlockMinted() external view returns (uint256);
}

interface IHeroOFTX {
    event OFTSent(
        bytes32 indexed guid,
        uint32 indexed destinationEndpointId,
        address indexed to,
        uint256 amountOrId
    );
    event OFTReceived(
        bytes32 indexed guid,
        uint32 indexed sourceEndpointId,
        address indexed to,
        uint256 amountOrId
    );
    /**
     * @notice Estimate Cross-chain fee
     * @param _dstEid Destination LZ Endpoint ID
     * @param _to Receiver of the asset
     * @param _tokenIdOrAmount NFT ID or Amount of the Token sending
     */
    function estimateFee(
        uint32 _dstEid,
        address _to,
        uint256 _tokenIdOrAmount
    ) external view returns (uint256);
}
