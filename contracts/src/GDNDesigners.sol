// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNErrors.sol";
import "./GDNLibrary.sol";
import "./GDNAccessControl.sol";

contract GDNDesigners {
    GDNAccessControl public accessControl;
    uint256 private _designerCount;
    uint256 private _dropCounter;
    uint256 private _collectionCounter;
    address public market;

    mapping(uint256 => GDNLibrary.Drop) private _drops;
    mapping(uint256 => GDNLibrary.Collection) private _collections;
    mapping(uint256 => string) private _tokenIdURI;
    mapping(uint256 => GDNLibrary.Designer) private _designers;
    mapping(address => uint256) private _designerLookup;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    modifier onlyDesigner() {
        if (!accessControl.isDesigner(msg.sender)) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    event DesignerRegistered(
        address indexed designer,
        uint256 indexed designerId
    );
    event DesignerURI(uint256 indexed designerId, string uri);
    event DesignerDeleted(uint256 indexed designerId);
    event DropCreated(uint256 indexed dropId);
    event CollectionCreated(uint256 indexed dropId, uint256 collectionId);
    event CollectionUpdated(uint256 indexed collectionId, uint256[] tokenIds);

    constructor(address _accessControl) {
        accessControl = GDNAccessControl(_accessControl);
        _designerCount = 0;
        _dropCounter = 0;
        _collectionCounter = 0;
    }

    function registerDesigner(string memory uri) external onlyDesigner {
        uint256 designerId = _designerLookup[msg.sender];

        if (designerId != 0) {
            revert GDNErrors.AlreadyExists();
        }

        _designerCount++;

        _designers[_designerCount] = GDNLibrary.Designer({
            wallet: msg.sender,
            w3fReceived: 0,
            lastActivity: block.timestamp,
            totalSales: 0,
            uniqueBuyers: 0,
            uri: uri
        });
        
        _designerLookup[msg.sender] = _designerCount;

        emit DesignerRegistered(msg.sender, _designerCount);
    }

    function updateDesignerURI(
        uint256 designerId,
        string memory uri
    ) public onlyDesigner {
        if (_designers[designerId].wallet != msg.sender) {
            revert GDNErrors.Unauthorized();
        }

        _designers[designerId].uri = uri;

        emit DesignerURI(designerId, uri);
    }

    function deleteDesigner(uint256 designerId) external onlyDesigner {
        if (_designers[designerId].wallet != msg.sender) {
            revert GDNErrors.Unauthorized();
        }

        delete _designers[designerId];

        emit DesignerDeleted(designerId);
    }

    function updateCollection(
        uint256 collectionId,
        uint256[] memory tokenIds
    ) external {
        if (msg.sender != market) {
            revert GDNErrors.Unauthorized();
        }

        for (uint256 i = 0; i < tokenIds.length; i++) {
            _tokenIdURI[tokenIds[i]] = _collections[collectionId].uri;
            _collections[collectionId].tokenIds.push(tokenIds[i]);
        }

        emit CollectionUpdated(collectionId, tokenIds);
    }

    function getDesigner(
        uint256 designerId
    ) external view returns (GDNLibrary.Designer memory) {
        return _designers[designerId];
    }

    function getDesignerByWallet(
        address wallet
    ) external view returns (GDNLibrary.Designer memory) {
        uint256 designerId = _designerLookup[wallet];
        if (designerId == 0) {
            revert GDNErrors.DesignerNotFound();
        }
        return _designers[designerId];
    }

    function createDrop(
        string memory dropUri,
        GDNLibrary.CreateCollectionParams[] memory params
    ) external onlyDesigner {
        _dropCounter++;

        _drops[_dropCounter].designer = msg.sender;
        _drops[_dropCounter].uri = dropUri;

        for (uint256 i = 0; i < params.length; i++) {
            _addCollection(_dropCounter, params[i]);
        }

        emit DropCreated(_dropCounter);
    }

    function addCollection(
        uint256 dropId,
        GDNLibrary.CreateCollectionParams memory params
    ) external onlyDesigner {
        if (_drops[dropId].designer != msg.sender) {
            revert GDNErrors.Unauthorized();
        }
        _addCollection(dropId, params);
    }

    function _addCollection(
        uint256 dropId,
        GDNLibrary.CreateCollectionParams memory params
    ) internal {
        _collectionCounter++;

        _collections[_collectionCounter] = GDNLibrary.Collection({
            uri: params.uri,
            edition: params.edition,
            price: params.price,
            dropId: dropId,
            tokenIds: new uint256[](0)
        });

        emit CollectionCreated(dropId, _collectionCounter);
    }

    function getDropCounter() public view returns (uint256) {
        return _dropCounter;
    }

    function getCollectionCounter() public view returns (uint256) {
        return _collectionCounter;
    }

    function getDrop(
        uint256 dropId
    ) public view returns (GDNLibrary.Drop memory) {
        return _drops[dropId];
    }

    function getCollection(
        uint256 collectionId
    ) public view returns (GDNLibrary.Collection memory) {
        return _collections[collectionId];
    }

    function getDesignerCount() external view returns (uint256) {
        return _designerCount;
    }

    function setAccessControl(address _accessControl) external onlyAdmin {
        accessControl = GDNAccessControl(_accessControl);
    }

    function setMarket(address _market) external onlyAdmin {
        market = _market;
    }

    function getTokenURI(
        uint256 tokenId
    ) external view returns (string memory) {
        return _tokenIdURI[tokenId];
    }
    
    function updateDesignerActivity(address designer, uint256 timestamp, uint256 newTotalSales) external {
        if (msg.sender != market) {
            revert GDNErrors.Unauthorized();
        }
        uint256 designerId = _designerLookup[designer];
        _designers[designerId].lastActivity = timestamp;
        _designers[designerId].totalSales = newTotalSales;
    }
    
    function updateDesignerUniqueBuyers(address designer, uint256 newUniqueBuyers) external {
        if (msg.sender != market) {
            revert GDNErrors.Unauthorized();
        }
        uint256 designerId = _designerLookup[designer];
        _designers[designerId].uniqueBuyers = newUniqueBuyers;
    }
    
    function updateDesignerW3F(address designer, uint256 newW3FReceived) external {
        if (msg.sender != market) {
            revert GDNErrors.Unauthorized();
        }
        uint256 designerId = _designerLookup[designer];
        _designers[designerId].w3fReceived = newW3FReceived;
    }
}
