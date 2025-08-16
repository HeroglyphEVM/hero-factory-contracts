// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/**
 * @title IBaseTemplate
 * @notice Interface for base template functionality
 * @dev Defines core template methods that must be implemented
 */
interface IBaseTemplate {
    /// @notice Error thrown when attempting to initialize an already initialized template
    error Initialized();

    /// @notice Returns the unique identifier for this template
    /// @return bytes32 The template's unique identifier
    function templateId() external view returns (bytes32);

    /// @notice Initializes the template with provided data
    /// @param _data The initialization data (format depends on specific template implementation)
    function initTemplate(bytes calldata _data) external;
}
