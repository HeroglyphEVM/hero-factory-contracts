// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IBaseTemplate} from "./interfaces/IBaseTemplate.sol";
/**
 * @title BaseTemplate
 * @notice Abstract contract implementing basic template functionality
 * @dev Provides initialization control and must be inherited by specific template implementations
 */
abstract contract BaseTemplate is IBaseTemplate {
    /// @notice Flag indicating if the template has been initialized
    bool public initialized;

    /// @notice Initializes the template with provided data
    /// @dev Can only be called once. Specific implementations should override this function
    function initTemplate(bytes calldata /* _data */) public virtual {
        if (initialized) revert Initialized();
        initialized = true;
    }
}
