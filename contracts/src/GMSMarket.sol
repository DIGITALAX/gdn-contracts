// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GMSErrors.sol";
import "./GMSAccessControl.sol";
import "./GMSLibrary.sol";
import "./GMSModels.sol";
import "./GDNDesigners.sol";
import "./GMSNFT.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./W3F.sol";

contract GMSMarket is ReentrancyGuard {
    GMSAccessControl public accessControl;
    GMSModels public models;
    GDNDesigners public gdnDesigners;
    GMSNFT public gmsNFT;
    uint256 private _purchaseCounter;

    mapping(uint256 => mapping(address => bool)) private _hasModelBuyer;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert GMSErrors.Unauthorized();
        }
        _;
    }

    modifier onlyModel() {
        if (!accessControl.isModel(msg.sender)) {
            revert GMSErrors.Unauthorized();
        }
        _;
    }

    mapping(uint256 => GMSLibrary.Purchase) private _purchases;
    mapping(address => uint256[]) private _buyers;

    event CollectionPurchased(
        uint256 indexed purchaseId,
        uint256 indexed collectionId,
        address indexed buyer,
        uint256 tokenId
    );

    constructor(
        address _accessControl,
        address _models,
        address _gdnDesigners
    ) {
        accessControl = GMSAccessControl(_accessControl);
        models = GMSModels(_models);
        gdnDesigners = GDNDesigners(_gdnDesigners);
        _purchaseCounter = 0;
    }

    function buy(uint256 collectionId) external nonReentrant {
        _buy(collectionId);
    }

    function buyBatch(
        uint256[] memory collectionIds
    ) external nonReentrant {
        for (uint256 i = 0; i < collectionIds.length; i++) {
            _buy(collectionIds[i]);
        }
    }

    function _buy(uint256 collectionId) internal {
        GMSLibrary.Collection memory collection = models.getCollection(
            collectionId
        );

        if (collection.soldTokens >= collection.amount) {
            revert GMSErrors.CollectionSoldOut();
        }

        uint256 totalPrice = collection.price;

        IERC20 monaToken = IERC20(accessControl.monaToken());
        if (monaToken.balanceOf(msg.sender) < totalPrice) {
            revert GMSErrors.InsufficientBalance();
        }

        uint256 modelShare = (totalPrice * 80) / 100;
        uint256 designerShare = (totalPrice * 20) / 100;

        if (!monaToken.transferFrom(msg.sender, collection.modelWallet, modelShare)) {
            revert GMSErrors.TransferFailed();
        }

        _distributeToDesigners(collection.designerIds, designerShare);

        uint256 newTokenId = gmsNFT.mint(msg.sender, collectionId);

        models.updateCollectionSold(collectionId, collection.soldTokens + 1);

        _purchaseCounter++;
        _buyers[msg.sender].push(_purchaseCounter);
        _purchases[_purchaseCounter] = GMSLibrary.Purchase({
            buyer: msg.sender,
            collectionId: collectionId,
            tokenId: newTokenId,
            price: collection.price,
            timestamp: block.timestamp
        });

        _calculateAndMintW3F(collection);

        emit CollectionPurchased(
            _purchaseCounter,
            collectionId,
            msg.sender,
            newTokenId
        );
    }

    function _distributeToDesigners(
        uint256[] memory designerIds,
        uint256 totalAmount
    ) internal {
        if (designerIds.length == 0) {
            revert GMSErrors.NoDesignersSpecified();
        }

        uint256 amountPerDesigner = totalAmount / designerIds.length;

        IERC20 monaToken = IERC20(accessControl.monaToken());

        for (uint256 i = 0; i < designerIds.length; i++) {
            address designerWallet = gdnDesigners.getDesignerAddress(
                designerIds[i]
            );
            if (designerWallet == address(0)) {
                revert GMSErrors.DesignerNotFound();
            }

            if (!monaToken.transferFrom(msg.sender, designerWallet, amountPerDesigner)) {
                revert GMSErrors.TransferFailed();
            }

            _mintW3FForDesigner(designerIds[i], amountPerDesigner);
        }
    }

    function _calculateAndMintW3F(
        GMSLibrary.Collection memory collection
    ) internal {
        GMSLibrary.Model memory modelInfo = models.getModel(collection.modelId);

        uint256 w3fAmount = 0;

        uint256 baseReward = 1e18;

        bool isNewBuyer = !_hasModelBuyer[collection.modelId][msg.sender];
        if (isNewBuyer) {
            w3fAmount += baseReward * 2;
            _hasModelBuyer[collection.modelId][msg.sender] = true;
        } else {
            w3fAmount += baseReward;
        }

        uint256 priceMultiplier = collection.price / 2e18;
        if (priceMultiplier > 100) priceMultiplier = 100;
        if (priceMultiplier == 0) priceMultiplier = 1;
        w3fAmount = (w3fAmount * priceMultiplier) / 100;

        models.updateModelStats(
            collection.modelId,
            modelInfo.totalSales + 1,
            w3fAmount
        );

        W3F w3fToken = W3F(accessControl.w3fToken());
        if (address(w3fToken) != address(0)) {
            w3fToken.mint(collection.modelWallet, w3fAmount);
        }
    }

    function _mintW3FForDesigner(
        uint256 designerId,
        uint256 saleAmount
    ) internal {
        uint256 w3fAmount = saleAmount / 10;

        W3F w3fToken = W3F(accessControl.w3fToken());
        if (address(w3fToken) != address(0)) {
            address designerWallet = gdnDesigners.getDesignerAddress(
                designerId
            );
            w3fToken.mint(designerWallet, w3fAmount);

            GDNLibrary.Designer memory designerInfo = gdnDesigners.getDesigner(
                designerId
            );
            gdnDesigners.updateDesignerW3F(
                designerId,
                designerInfo.w3fReceived + w3fAmount
            );
        }
    }

    function setAccessControl(address _accessControl) external onlyAdmin {
        accessControl = GMSAccessControl(_accessControl);
    }

    function setNFT(address _nft) external onlyAdmin {
        gmsNFT = GMSNFT(_nft);
    }

    function setModels(address _models) external onlyAdmin {
        models = GMSModels(_models);
    }

    function setGDNDesigners(address _gdnDesigners) external onlyAdmin {
        gdnDesigners = GDNDesigners(_gdnDesigners);
    }

    function getPurchase(
        uint256 purchaseId
    ) public view returns (GMSLibrary.Purchase memory) {
        return _purchases[purchaseId];
    }

    function getBuyerPurchases(
        address buyer
    ) public view returns (uint256[] memory) {
        return _buyers[buyer];
    }

    function getPurchaseCounter() public view returns (uint256) {
        return _purchaseCounter;
    }
}