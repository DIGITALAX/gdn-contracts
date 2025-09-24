// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;
import "./GDNErrors.sol";
import "./GDNAccessControl.sol";
import "./GDNLibrary.sol";
import "./GDNDesigners.sol";
import "./GDNNFT.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./W3F.sol";

contract GDNMarket {
    GDNAccessControl public accessControl;
    GDNDesigners public designers;
    GDNNFT public gdnNFT;
    uint256 private _purchaseCounter;
    

    mapping(address => mapping(address => bool)) private _hasDesignerBuyer;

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

    mapping(uint256 => GDNLibrary.Purchase) private _purchases;
    mapping(address => uint256[]) private _buyers;

    event CollectionPurchased(
        uint256 indexed purchaseId,
        uint256 indexed collectionId,
        address indexed buyer,
        uint256[] tokenIds
    );

    constructor(address _accessControl, address _designers, address _gdnNFT) {
        accessControl = GDNAccessControl(_accessControl);
        designers = GDNDesigners(_designers);
        gdnNFT = GDNNFT(_gdnNFT);
        _purchaseCounter = 0;
    }

    function buy(uint256 collectionId, uint256 amount) external {
        _buy(collectionId, amount);
    }

    function buyBatch(
        uint256[] memory collectionIds,
        uint256[] memory collectionAmounts
    ) external {
        if (collectionAmounts.length != collectionIds.length) {
            revert GDNErrors.InvalidLength();
        }
        for (uint256 i = 0; i < collectionIds.length; i++) {
            _buy(collectionIds[i], collectionAmounts[i]);
        }
    }

    function _buy(uint256 collectionId, uint256 amount) internal {
        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionId
        );

        if (collection.tokenIds.length + amount > collection.edition) {
            revert GDNErrors.SoldOut();
        }

        IERC20 monaToken = IERC20(accessControl.monaToken());
        uint256 totalPrice = collection.price * amount;

        if (monaToken.balanceOf(msg.sender) < totalPrice) {
            revert GDNErrors.InsufficientBalance();
        }

        if (
            !monaToken.transferFrom(msg.sender, collection.designer, totalPrice)
        ) {
            revert GDNErrors.TransferFailed();
        }

        uint256[] memory newTokenIds = gdnNFT.mint(msg.sender, amount);

        designers.updateCollection(collectionId, newTokenIds);
        _purchaseCounter++;
        _buyers[msg.sender].push(_purchaseCounter);
        _purchases[_purchaseCounter] = GDNLibrary.Purchase({
            buyer: msg.sender,
            collectionId: collectionId,
            amount: amount,
            tokenIds: newTokenIds
        });
        
        _calculateAndMintW3F(collection, amount);

        emit CollectionPurchased(_purchaseCounter, collectionId, msg.sender, newTokenIds);
    }
    
    function _calculateAndMintW3F(GDNLibrary.Collection memory collection, uint256 amount) internal {
        GDNLibrary.Drop memory drop = designers.getDrop(collection.dropId);
        address designer = drop.designer;
        GDNLibrary.Designer memory designerInfo = designers.getDesignerByWallet(designer);
        
        uint256 w3fAmount = 0;
        
        uint256 baseReward = amount * 1e18;
        
        bool isNewBuyer = !_hasDesignerBuyer[designer][msg.sender];
        if (isNewBuyer) {
            w3fAmount += baseReward * 2;
            _hasDesignerBuyer[designer][msg.sender] = true;
            designers.updateDesignerUniqueBuyers(designer, designerInfo.uniqueBuyers + 1);
        } else {
            w3fAmount += baseReward;
        }
        
        uint256 timeSinceLastActivity = block.timestamp - designerInfo.lastActivity;
        if (timeSinceLastActivity > 7 days) {
            w3fAmount = w3fAmount * 50 / 100;
        } else if (timeSinceLastActivity > 1 days) {
            w3fAmount = w3fAmount * 75 / 100;
        }
        
        uint256 priceMultiplier = collection.price / 1e16;
        if (priceMultiplier > 100) priceMultiplier = 100;
        w3fAmount = w3fAmount * priceMultiplier / 100;
        
        designers.updateDesignerActivity(designer, block.timestamp, designerInfo.totalSales + amount);
        
        W3F w3fToken = W3F(accessControl.w3fToken());
        if (address(w3fToken) != address(0)) {
            w3fToken.mint(designer, w3fAmount);
            designers.updateDesignerW3F(designer, designerInfo.w3fReceived + w3fAmount);
        }
    }

    function setAccessControl(address _accessControl) external onlyAdmin {
        accessControl = GDNAccessControl(_accessControl);
    }

    function getPurchase(
        uint256 purchaseId
    ) public view returns (GDNLibrary.Purchase memory) {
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
