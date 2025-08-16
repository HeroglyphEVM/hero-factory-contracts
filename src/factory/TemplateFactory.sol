// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "../utils/CloneFactory.sol";
import "../interfaces/IFactoryTemplate.sol";
import {Ownable} from "../utils/Ownable.sol";

/**
 * @title TemplateFactory
 * @notice A factory contract for deploying and managing template-based contracts
 * @dev Uses minimal proxy pattern (EIP-1167) for gas-efficient contract deployment
 */
contract TemplateFactory is CloneFactory, Ownable {

    error Locked();
    error InvalidTemplate();
    error InvalidTemplateId();

    /// @notice Array of all deployed clone addresses
    address[] public clones;
    /// @notice Factory is locked to non-minters
    bool public locked;

    /// @notice Maps template IDs to their implementation addresses
    mapping(bytes32 => address) public templates;
    /// @notice Maps addresses to their minting permissions
    mapping(address => bool) public minters;
    /// @notice Maps template IDs to arrays of their deployed clone addresses
    mapping(bytes32 => address[]) public clonesByTemplate;

    /// @notice Maps clone addresses to their template information
    mapping(address => TemplateData) public templateInfo;

    struct TemplateData {
        bytes32 templateId;
    }

    /// @notice Emitted when a new clone is created
    event CloneCreated(
        address indexed _creator,
        address _clone,
        address indexed _template
    );
    /// @notice Emitted when a template is removed
    event TemplateRemoved(
        address indexed _template,
        bytes32 indexed _templateId
    );
    /// @notice Emitted when a template is added
    event TemplateAdded(address indexed _template, bytes32 indexed _templateId);

    constructor() {
      initOwner(msg.sender);
    }

    /**
     * @notice Deploys a new clone from a template
     * @param _templateId ID of the template to clone
     * @param _data Encoded initialization data for the clone
     * @return newClone Address of the deployed clone
     */
    function deployTemplate(
        bytes32 _templateId,
        bytes calldata _data
    ) external payable returns (address newClone) {
        newClone = _deployTemplate(_templateId, payable(msg.sender), _data);
        return newClone;
    }

    /**
     * @notice Internal function to handle template deployment
     * @param _templateId ID of the template to clone
     * @return newClone Address of the deployed clone
     * @dev If factory is locked, only authorized minters can deploy
     */
    function _deployTemplate(
        bytes32 _templateId,
        address payable,
        bytes calldata
    ) internal returns (address newClone) {
        if (locked && !minters[msg.sender]) revert Locked();

        address template = templates[_templateId];
        if (template == address(0)) revert InvalidTemplate();

        newClone = createClone(template);
        // IFactoryTemplate(newClone).init{value: msg.value}(_data);
        templateInfo[address(newClone)] = TemplateData(_templateId);
        clones.push(address(newClone));
        clonesByTemplate[_templateId].push(newClone);
        emit CloneCreated(msg.sender, address(newClone), template);
    }

    /**
     * @notice Adds a new contract template
     * @param _template Address of the template implementation
     * @dev Template must implement IFactoryTemplate interface
     */
    function addContractTemplate(address _template) external onlyOwner {
        require(_template != address(0), "TemplateFactory: invalid template");
        bytes32 _templateId = IFactoryTemplate(_template).templateId();
        templates[_templateId] = _template;
        // TODO: error Odd number of digits
        emit TemplateAdded(_template, _templateId);
    }

    /**
     * @notice Removes a template from the factory
     * @param _templateId ID of the template to remove
     */
    function removeTemplate(bytes32 _templateId) external onlyOwner {
        address template = templates[_templateId];
        templates[_templateId] = address(0);
        emit TemplateRemoved(template, _templateId);
    }

    /**
     * @notice Adds a new minter to the factory
     * @param _minter Address of the minter to add
     */
    function addMinter(address _minter) external onlyOwner {
        minters[_minter] = true;
    }

    /**
     * @notice Removes a minter from the factory
     * @param _minter Address of the minter to remove
     */
    function removeMinter(address _minter) external onlyOwner {
        minters[_minter] = false;
    }

    /**
     * @notice Gets a clone address by template ID and index
     * @param _templateId ID of the template
     * @param _index Index in the clones array
     * @return Address of the clone at the specified index
     */
    function getCloneByIndex(
        bytes32 _templateId,
        uint256 _index
    ) external view returns (address) {
        return clonesByTemplate[_templateId][_index];
    }

    /**
     * @notice Gets the total number of clones for a template
     * @param _templateId ID of the template
     * @return Number of clones deployed from the template
     */
    function getCloneCount(
        bytes32 _templateId
    ) external view returns (uint256) {
        return clonesByTemplate[_templateId].length;
    }
}
