// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GMSErrors.sol";
import "./GMSLibrary.sol";
import "./GMSAccessControl.sol";
import "./W3F.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract GMSModels is ReentrancyGuard {
    GMSAccessControl public accessControl;
    uint256 private _modelCount;
    uint256 private _collectionCounter;
    address public market;

    mapping(uint256 => GMSLibrary.Model) private _models;
    mapping(address => uint256) private _modelLookup;
    mapping(uint256 => address) private _modelWallet;
    mapping(uint256 => GMSLibrary.Collection) private _collections;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert GMSErrors.Unauthorized();
        }
        _;
    }

    modifier onlyModel(bool skip) {
        if (!accessControl.isModel(msg.sender)) {
            revert GMSErrors.Unauthorized();
        }

        if (!skip) {
            uint256 modelId = _modelLookup[msg.sender];

            if (modelId == 0) {
                revert GMSErrors.Unauthorized();
            }
        }

        _;
    }

    event ModelRegistered(address indexed model, uint256 indexed modelId);
    event ModelTransfered(uint256 indexed modelId, address indexed newWallet);
    event ModelUpdated(uint256 indexed modelId, string uri);
    event ModelDeleted(uint256 indexed modelId);
    event CollectionCreated(uint256 indexed modelId, uint256 collectionId);
    event CollectionDeleted(uint256 indexed collectionId);

    constructor(address _accessControl) {
        accessControl = GMSAccessControl(_accessControl);
        _modelCount = 0;
        _collectionCounter = 0;
    }

    function registerModel(string memory uri) external onlyModel(true) {
        uint256 modelId = _modelLookup[msg.sender];

        if (modelId != 0) {
            revert GMSErrors.AlreadyExists();
        }

        _modelCount++;

        _models[_modelCount] = GMSLibrary.Model({
            modelId: _modelCount,
            uri: uri,
            wallet: msg.sender,
            w3fClaimed: 0,
            collectionsMinted: 0,
            totalSales: 0,
            active: true
        });

        _modelLookup[msg.sender] = _modelCount;
        _modelWallet[_modelCount] = msg.sender;

        emit ModelRegistered(msg.sender, _modelCount);
    }

    function updateModel(string memory uri) public onlyModel(false) {
        uint256 modelId = _modelLookup[msg.sender];
        _models[modelId].uri = uri;

        emit ModelUpdated(modelId, uri);
    }

    function transferModel(address newWallet) public onlyModel(false) {
        if (newWallet == address(0)) {
            revert GMSErrors.Unauthorized();
        }

        if (_modelLookup[newWallet] != 0) {
            revert GMSErrors.AlreadyExists();
        }

        uint256 modelId = _modelLookup[msg.sender];
        address oldWallet = msg.sender;

        delete _modelLookup[oldWallet];
        _modelLookup[newWallet] = modelId;
        _modelWallet[modelId] = newWallet;
        _models[modelId].wallet = newWallet;

        accessControl.removeModel(oldWallet);
        accessControl.addModel(newWallet);

        emit ModelTransfered(modelId, newWallet);
    }

    function deleteModel() external onlyModel(false) {
        uint256 modelId = _modelLookup[msg.sender];

        if (_models[modelId].totalSales > 0) {
            revert GMSErrors.Unauthorized();
        }

        _models[modelId].active = false;

        accessControl.removeModel(msg.sender);

        emit ModelDeleted(modelId);
    }

    function createCollection(
        string memory uri,
        uint256 amount,
        uint256 price,
        uint256[] memory designerIds
    ) external onlyModel(false) nonReentrant {
        if (designerIds.length == 0) {
            revert GMSErrors.NoDesignersSpecified();
        }

        uint256 modelId = _modelLookup[msg.sender];

        _collectionCounter++;

        _collections[_collectionCounter] = GMSLibrary.Collection({
            collectionId: _collectionCounter,
            modelWallet: msg.sender,
            modelId: modelId,
            amount: amount,
            price: price,
            soldTokens: 0,
            uri: uri,
            designerIds: designerIds
        });

        _models[modelId].collectionsMinted++;

        emit CollectionCreated(modelId, _collectionCounter);

        _mintW3FForCreation(modelId);
    }

    function getModel(
        uint256 modelId
    ) external view returns (GMSLibrary.Model memory) {
        return _models[modelId];
    }

    function getModelId(address wallet) external view returns (uint256) {
        return _modelLookup[wallet];
    }

    function getModelWallet(uint256 modelId) external view returns (address) {
        return _modelWallet[modelId];
    }

    function getCollection(
        uint256 collectionId
    ) external view returns (GMSLibrary.Collection memory) {
        return _collections[collectionId];
    }

    function getModelCount() external view returns (uint256) {
        return _modelCount;
    }

    function getCollectionCounter() external view returns (uint256) {
        return _collectionCounter;
    }

    function setAccessControl(address _accessControl) external onlyAdmin {
        accessControl = GMSAccessControl(_accessControl);
    }

    function setMarket(address _market) external onlyAdmin {
        market = _market;
    }

    function updateModelStats(
        uint256 modelId,
        uint256 newTotalSales,
        uint256 w3fAmount
    ) external {
        if (msg.sender != market) {
            revert GMSErrors.Unauthorized();
        }
        _models[modelId].totalSales = newTotalSales;
        _models[modelId].w3fClaimed += w3fAmount;
    }

    function updateCollectionSold(
        uint256 collectionId,
        uint256 newSoldTokens
    ) external {
        if (msg.sender != market) {
            revert GMSErrors.Unauthorized();
        }
        _collections[collectionId].soldTokens = newSoldTokens;
    }

    function deleteCollection(uint256 collectionId) external onlyModel(false) {
        uint256 modelId = _modelLookup[msg.sender];
        GMSLibrary.Collection memory collection = _collections[collectionId];

        if (collection.modelId != modelId) {
            revert GMSErrors.Unauthorized();
        }

        if (collection.soldTokens > 0) {
            revert GMSErrors.Unauthorized();
        }

        delete _collections[collectionId];

        emit CollectionDeleted(collectionId);
    }

    function _mintW3FForCreation(uint256 modelId) internal {
        W3F w3fToken = W3F(accessControl.w3fToken());
        if (address(w3fToken) == address(0)) {
            return;
        }

        if (modelId == 0) {
            return;
        }

        uint256 baseReward = 5e17;
        uint256 collectionBonus = _models[modelId].collectionsMinted * 2e17;

        uint256 totalReward = baseReward + collectionBonus;

        w3fToken.mint(msg.sender, totalReward);

        _models[modelId].w3fClaimed += totalReward;
    }
}