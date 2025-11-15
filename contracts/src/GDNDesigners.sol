// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNErrors.sol";
import "./GDNLibrary.sol";
import "./GDNAccessControl.sol";
import "./W3F.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract GDNDesigners is ReentrancyGuard {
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
    mapping(uint256 => address) private _designerWallet;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    modifier onlyDesigner(bool skip) {
        if (!accessControl.isDesigner(msg.sender)) {
            revert GDNErrors.Unauthorized();
        }

        if (!skip) {
            uint256 designerId = _designerLookup[msg.sender];

            if (designerId == 0) {
                revert GDNErrors.Unauthorized();
            }
        }

        _;
    }

    event DesignerRegistered(
        address indexed designer,
        uint256 indexed designerId
    );
    event DesignerTransfered(
        uint256 indexed designerId,
        address indexed newWallet
    );
    event DesignerUpdated(uint256 indexed designerId, string uri);
    event DesignerDeleted(uint256 indexed designerId);
    event DropCreated(uint256 indexed dropId);
    event CollectionCreated(uint256 indexed dropId, uint256 collectionId);
    event CollectionUpdated(uint256 indexed collectionId, uint256[] tokenIds);
    event CollectionDeleted(uint256 indexed collectionId);
    event DropDeleted(uint256 indexed dropId);
    event CollectionReassigned(
        uint256 indexed collectionId,
        uint256 indexed newDropId
    );

    constructor(address _accessControl) {
        accessControl = GDNAccessControl(_accessControl);
        _designerCount = 0;
        _dropCounter = 0;
        _collectionCounter = 0;
    }

    function registerDesigner(string memory uri) external onlyDesigner(true) {
        uint256 designerId = _designerLookup[msg.sender];

        if (designerId != 0) {
            revert GDNErrors.AlreadyExists();
        }

        _designerCount++;

        _designers[_designerCount] = GDNLibrary.Designer({
            w3fReceived: 0,
            lastActivity: 0,
            totalSales: 0,
            uniqueBuyers: 0,
            uri: uri,
            dropIds: new uint256[](0)
        });

        _designerLookup[msg.sender] = _designerCount;
        _designerWallet[_designerCount] = msg.sender;

        emit DesignerRegistered(msg.sender, _designerCount);
    }

    function updateDesigner(string memory uri) public onlyDesigner(false) {
        uint256 designerId = _designerLookup[msg.sender];
        _designers[designerId].uri = uri;

        emit DesignerUpdated(designerId, uri);
    }

    function transferDesigner(address newWallet) public onlyDesigner(false) {
        if (newWallet == address(0)) {
            revert GDNErrors.Unauthorized();
        }

        if (_designerLookup[newWallet] != 0) {
            revert GDNErrors.AlreadyExists();
        }

        uint256 designerId = _designerLookup[msg.sender];
        address oldWallet = msg.sender;

        delete _designerLookup[oldWallet];
        _designerLookup[newWallet] = designerId;
        _designerWallet[designerId] = newWallet;

        accessControl.removeDesigner(oldWallet);
        accessControl.addDesigner(newWallet);

        emit DesignerTransfered(designerId, newWallet);
    }

    function deleteDesigner() external onlyDesigner(false) {
        uint256 designerId = _designerLookup[msg.sender];

        if (_designers[designerId].totalSales > 0) {
            revert GDNErrors.DesignerHasSales();
        }

        for (uint256 i = 0; i < _designers[designerId].dropIds.length; i++) {
            uint256 dropId = _designers[designerId].dropIds[i];
            for (uint256 j = 0; j < _drops[dropId].collections.length; j++) {
                uint256 collectionId = _drops[dropId].collections[j];
                delete _collections[collectionId];
            }
            delete _drops[dropId];
        }

        delete _designers[designerId];
        delete _designerLookup[msg.sender];
        delete _designerWallet[designerId];

        accessControl.removeDesigner(msg.sender);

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

    function getDesignerId(address wallet) external view returns (uint256) {
        return _designerLookup[wallet];
    }

    function createDrop(
        string memory dropUri,
        GDNLibrary.CreateCollectionParams[] memory params
    ) external onlyDesigner(false) nonReentrant {
        _dropCounter++;

        uint256 designerId = _designerLookup[msg.sender];
        _drops[_dropCounter].designerId = designerId;
        _drops[_dropCounter].uri = dropUri;

        _designers[designerId].dropIds.push(_dropCounter);

        for (uint256 i = 0; i < params.length; i++) {
            _addCollection(_dropCounter, params[i]);
        }

        emit DropCreated(_dropCounter);

        _mintW3FForCreation(designerId, params.length);
    }

    function addCollection(
        uint256 dropId,
        GDNLibrary.CreateCollectionParams memory params
    ) external onlyDesigner(false) nonReentrant {
        uint256 designerId = _designerLookup[msg.sender];
        if (_drops[dropId].designerId != designerId) {
            revert GDNErrors.Unauthorized();
        }
        _addCollection(dropId, params);

        _mintW3FForCreation(designerId, 1);
    }

    function _addCollection(
        uint256 dropId,
        GDNLibrary.CreateCollectionParams memory params
    ) internal {
        _collectionCounter++;

        _collections[_collectionCounter] = GDNLibrary.Collection({
            uri: params.uri,
            designerId: _drops[dropId].designerId,
            edition: params.edition,
            price: params.price,
            dropId: dropId,
            tokenIds: new uint256[](0)
        });

        _drops[dropId].collections.push(_collectionCounter);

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

    function getDesignerAddress(
        uint256 designerId
    ) public view returns (address) {
        return _designerWallet[designerId];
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

    function updateDesignerActivity(
        uint256 designerId,
        uint256 timestamp,
        uint256 newTotalSales
    ) external {
        if (msg.sender != market) {
            revert GDNErrors.Unauthorized();
        }
        _designers[designerId].lastActivity = timestamp;
        _designers[designerId].totalSales = newTotalSales;
    }

    function updateDesignerUniqueBuyers(
        uint256 designerId,
        uint256 newUniqueBuyers
    ) external {
        if (msg.sender != market) {
            revert GDNErrors.Unauthorized();
        }
        _designers[designerId].uniqueBuyers = newUniqueBuyers;
    }

    function updateDesignerW3F(
        uint256 designerId,
        uint256 newW3FReceived
    ) external {
        if (msg.sender != market) {
            revert GDNErrors.Unauthorized();
        }
        _designers[designerId].w3fReceived = newW3FReceived;
    }

    function deleteCollection(
        uint256 collectionId
    ) external onlyDesigner(false) {
        uint256 designerId = _designerLookup[msg.sender];
        GDNLibrary.Collection memory collection = _collections[collectionId];

        if (collection.designerId != designerId) {
            revert GDNErrors.Unauthorized();
        }

        if (collection.tokenIds.length > 0) {
            revert GDNErrors.CollectionAlreadySold();
        }

        delete _collections[collectionId];

        for (
            uint256 i = 0;
            i < _drops[collection.dropId].collections.length;
            i++
        ) {
            if (_drops[collection.dropId].collections[i] == collectionId) {
                _drops[collection.dropId].collections[i] = _drops[
                    collection.dropId
                ].collections[_drops[collection.dropId].collections.length - 1];
                _drops[collection.dropId].collections.pop();
                break;
            }
        }

        emit CollectionDeleted(collectionId);
    }

    function deleteDrop(uint256 dropId) external onlyDesigner(false) {
        uint256 designerId = _designerLookup[msg.sender];

        if (_drops[dropId].designerId != designerId) {
            revert GDNErrors.Unauthorized();
        }

        for (uint256 i = 0; i < _drops[dropId].collections.length; i++) {
            uint256 collectionId = _drops[dropId].collections[i];
            _collections[collectionId].dropId = 0;
        }

        for (uint256 i = 0; i < _designers[designerId].dropIds.length; i++) {
            if (_designers[designerId].dropIds[i] == dropId) {
                _designers[designerId].dropIds[i] = _designers[designerId]
                    .dropIds[_designers[designerId].dropIds.length - 1];
                _designers[designerId].dropIds.pop();
                break;
            }
        }

        delete _drops[dropId];
        emit DropDeleted(dropId);
    }

    function reassignCollection(
        uint256 collectionId,
        uint256 newDropId
    ) external onlyDesigner(false) {
        uint256 designerId = _designerLookup[msg.sender];
        GDNLibrary.Collection memory collection = _collections[collectionId];
        uint256 oldDropId = collection.dropId;

        if (oldDropId != 0) {
            if (_drops[oldDropId].designerId != designerId) {
                revert GDNErrors.Unauthorized();
            }

            for (uint256 i = 0; i < _drops[oldDropId].collections.length; i++) {
                if (_drops[oldDropId].collections[i] == collectionId) {
                    _drops[oldDropId].collections[i] = _drops[oldDropId]
                        .collections[_drops[oldDropId].collections.length - 1];
                    _drops[oldDropId].collections.pop();
                    break;
                }
            }
        }

        if (_drops[newDropId].designerId != designerId) {
            revert GDNErrors.Unauthorized();
        }

        _collections[collectionId].dropId = newDropId;
        _drops[newDropId].collections.push(collectionId);

        emit CollectionReassigned(collectionId, newDropId);
    }

    function _mintW3FForCreation(
        uint256 designerId,
        uint256 collectionsCount
    ) internal {
        W3F w3fToken = W3F(accessControl.w3fToken());
        if (address(w3fToken) == address(0)) {
            return;
        }

        if (designerId == 0) {
            return;
        }

        uint256 baseReward = 5e17;
        uint256 collectionBonus = collectionsCount * 2e17;

        uint256 activityMultiplier = 100;

        if (_designers[designerId].lastActivity != 0) {
            uint256 timeSinceLastActivity = block.timestamp -
                _designers[designerId].lastActivity;

            if (timeSinceLastActivity < 1 days) {
                activityMultiplier = 50;
            } else if (timeSinceLastActivity < 3 days) {
                activityMultiplier = 75;
            }
        }

        uint256 totalReward = ((baseReward + collectionBonus) *
            activityMultiplier) / 100;

        w3fToken.mint(msg.sender, totalReward);

        _designers[designerId].w3fReceived += totalReward;
        _designers[designerId].lastActivity = block.timestamp;
    }
}
