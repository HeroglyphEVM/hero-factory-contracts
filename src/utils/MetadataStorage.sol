// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MetadataStorage
 * @notice Storage for metadata
 * @dev This contract is used to store the metadata for hero contracts.
 */
contract MetadataStorage {
    struct Metadata {
        string imageURI;
        string descriptorURI;
    }

    Metadata private _metadata;
    mapping(string => string) public metadataMap;

    event MetadataUpdated(Metadata metadata);
    event ImageURIUpdated(string imageURI);
    event DescriptorURIUpdated(string descriptorURI);

    function _setMetadata(
        Metadata memory metadata
    ) internal virtual {
        _metadata = metadata;
        emit MetadataUpdated(metadata);
    }

    function _setImageURI(string memory _image) internal virtual {
        _metadata.imageURI = _image;
        emit ImageURIUpdated(_image);
    }

    function _setDescriptorURI(string memory _descriptorURI) internal virtual {
        _metadata.descriptorURI = _descriptorURI;
        emit DescriptorURIUpdated(_descriptorURI);
    }

    function getMetadata()
        public
        view
        virtual
        returns (Metadata memory)
    {
        return _metadata;
    }

    function imageURI() public view virtual returns (string memory) {
        return _metadata.imageURI;
    }
}
