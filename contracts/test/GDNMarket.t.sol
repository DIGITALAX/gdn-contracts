// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNTestBase.sol";

contract GDNMarketTest is GDNTestBase {
    function test_InitialSetup() public view {
        assertEq(address(market.accessControl()), address(accessControl));
        assertEq(address(market.designers()), address(designers));
        assertEq(address(market.gdnNFT()), address(nft));
        assertEq(market.getPurchaseCounter(), 0);
    }

    function test_Buy_HappyPath() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        uint256 monaBefore = mona.balanceOf(designer1);
        uint256 nftCountBefore = nft.getTokenCounter();

        _buyNFT(buyer1, collectionIds[0], 2);

        uint256 monaAfter = mona.balanceOf(designer1);
        uint256 nftCountAfter = nft.getTokenCounter();

        assertEq(monaAfter - monaBefore, 200e18);
        assertEq(nftCountAfter - nftCountBefore, 2);
        assertEq(nft.ownerOf(1), buyer1);
        assertEq(nft.ownerOf(2), buyer1);

        assertEq(market.getPurchaseCounter(), 1);
    }

    function test_Buy_RevertInsufficientBalance() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            2000000e18
        );

        vm.prank(buyer1);
        vm.expectRevert(GDNErrors.InsufficientBalance.selector);
        market.buy(collectionIds[0], 1, "");
    }

    function test_Buy_RevertSoldOut() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            5,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 5);

        vm.prank(buyer2);
        vm.expectRevert(GDNErrors.SoldOut.selector);
        market.buy(collectionIds[0], 1, "");
    }

    function test_Buy_ExactLastUnit() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            5,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 4);

        _buyNFT(buyer2, collectionIds[0], 1);

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );
        assertEq(collection.tokenIds.length, 5);
    }

    function test_Buy_RevertTransferFailed() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        mona.setFailTransfer(true);

        vm.prank(buyer1);
        vm.expectRevert(GDNErrors.TransferFailed.selector);
        market.buy(collectionIds[0], 1, "");
    }

    function test_Buy_UpdatesCollection() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 3);

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );
        assertEq(collection.tokenIds.length, 3);
        assertEq(collection.tokenIds[0], 1);
        assertEq(collection.tokenIds[1], 2);
        assertEq(collection.tokenIds[2], 3);
    }

    function test_Buy_UpdatesPurchaseRecords() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 2);

        uint256[] memory purchases = market.getBuyerPurchases(buyer1);
        assertEq(purchases.length, 1);
        assertEq(purchases[0], 1);

        GDNLibrary.Purchase memory purchase = market.getPurchase(1);
        assertEq(purchase.buyer, buyer1);
        assertEq(purchase.collectionId, collectionIds[0]);
        assertEq(purchase.amount, 2);
        assertEq(purchase.tokenIds.length, 2);
        assertEq(purchase.tokenIds[0], 1);
        assertEq(purchase.tokenIds[1], 2);
    }

    function test_Buy_W3FReward_FirstBuyer() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 1 * 1e18;
        uint256 expectedWithBonus = baseReward * 2;
        uint256 priceMultiplier = 100e18 / 2e18;
        if (priceMultiplier > 100) priceMultiplier = 100;
        uint256 expected = (expectedWithBonus * priceMultiplier) / 100;

        assertEq(w3fMinted, expected);
    }

    function test_Buy_W3FReward_RepeatBuyer() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 1 * 1e18;
        uint256 priceMultiplier = 100e18 / 2e18;
        if (priceMultiplier > 100) priceMultiplier = 100;
        uint256 expected = (baseReward * priceMultiplier) / 100;

        assertEq(w3fMinted, expected);
    }

    function test_Buy_W3FReward_ActivityMultiplier_LessThan1Day() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.warp(block.timestamp + 12 hours);

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 1 * 1e18;
        uint256 withBonus = baseReward * 2;
        uint256 priceMultiplier = 100e18 / 2e18;
        if (priceMultiplier > 100) priceMultiplier = 100;
        uint256 expected = (withBonus * priceMultiplier) / 100;

        assertEq(w3fMinted, expected);
    }

    function test_Buy_W3FReward_ActivityMultiplier_1To7Days() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.warp(block.timestamp + 3 days);

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 1 * 1e18;
        uint256 withBonus = baseReward * 2;
        uint256 withActivity = (withBonus * 75) / 100;
        uint256 priceMultiplier = 100e18 / 2e18;
        if (priceMultiplier > 100) priceMultiplier = 100;
        uint256 expected = (withActivity * priceMultiplier) / 100;

        assertEq(w3fMinted, expected);
    }

    function test_Buy_W3FReward_ActivityMultiplier_MoreThan7Days() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.warp(block.timestamp + 10 days);

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 1 * 1e18;
        uint256 withBonus = baseReward * 2;
        uint256 withActivity = (withBonus * 50) / 100;
        uint256 priceMultiplier = 100e18 / 2e18;
        if (priceMultiplier > 100) priceMultiplier = 100;
        uint256 expected = (withActivity * priceMultiplier) / 100;

        assertEq(w3fMinted, expected);
    }

    function test_Buy_W3FReward_PriceMultiplier() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            50e18
        );

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 1 * 1e18;
        uint256 withBonus = baseReward * 2;
        uint256 priceMultiplier = 50e18 / 2e18;
        uint256 expected = (withBonus * priceMultiplier) / 100;

        assertEq(w3fMinted, expected);
    }

    function test_Buy_W3FReward_PriceMultiplierCapped() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            2000e18
        );

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 1 * 1e18;
        uint256 withBonus = baseReward * 2;
        uint256 expected = (withBonus * 100) / 100;

        assertEq(w3fMinted, expected);
    }

    function test_Buy_UpdatesDesignerStats() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 3);

        uint256 designerId = designers.getDesignerId(designer1);
        GDNLibrary.Designer memory designer = designers.getDesigner(designerId);
        assertEq(designer.totalSales, 3);
        assertEq(designer.uniqueBuyers, 1);
        assertEq(designer.lastActivity, block.timestamp);
        assertGt(designer.w3fReceived, 0);
    }

    function test_Buy_MultipleBuyers_UniqueBuyers() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 1);
        _buyNFT(buyer2, collectionIds[0], 1);
        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 designerId = designers.getDesignerId(designer1);
        GDNLibrary.Designer memory designer = designers.getDesigner(designerId);
        assertEq(designer.uniqueBuyers, 2);
        assertEq(designer.totalSales, 3);
    }

    function test_BuyBatch_HappyPath() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            3,
            10,
            100e18
        );

        uint256[] memory ids = new uint256[](3);
        uint256[] memory amounts = new uint256[](3);
        string[] memory fulfill = new string[](3);

        ids[0] = collectionIds[0];
        ids[1] = collectionIds[1];
        ids[2] = collectionIds[2];

        amounts[0] = 2;
        amounts[1] = 1;
        amounts[2] = 3;

        uint256 nftCountBefore = nft.getTokenCounter();
        uint256 monaBalanceBefore = mona.balanceOf(designer1);

        vm.prank(buyer1);
        market.buyBatch(ids, amounts, fulfill);

        uint256 nftCountAfter = nft.getTokenCounter();
        uint256 monaBalanceAfter = mona.balanceOf(designer1);

        assertEq(nftCountAfter - nftCountBefore, 6);
        assertEq(monaBalanceAfter - monaBalanceBefore, 600e18);

        uint256[] memory purchases = market.getBuyerPurchases(buyer1);
        assertEq(purchases.length, 3);
    }

    function test_BuyBatch_RevertInvalidLength() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            2,
            10,
            100e18
        );

        uint256[] memory ids = new uint256[](2);
        uint256[] memory amounts = new uint256[](1);
        string[] memory fulfill = new string[](4);

        ids[0] = collectionIds[0];
        ids[1] = collectionIds[1];
        amounts[0] = 1;

        vm.prank(buyer1);
        vm.expectRevert(GDNErrors.InvalidLength.selector);
        market.buyBatch(ids, amounts, fulfill);
    }

    function test_BuyBatch_MultipleDesigners() public {
        _registerDesigner(designer1, "ipfs://designer1");
        _registerDesigner(designer2, "ipfs://designer2");

        (, uint256[] memory collectionIds1) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        (, uint256[] memory collectionIds2) = _createDrop(
            designer2,
            "ipfs://drop2",
            1,
            10,
            200e18
        );

        uint256[] memory ids = new uint256[](2);
        uint256[] memory amounts = new uint256[](2);
        string[] memory fulfill = new string[](2);

        ids[0] = collectionIds1[0];
        ids[1] = collectionIds2[0];

        amounts[0] = 1;
        amounts[1] = 1;

        uint256 mona1Before = mona.balanceOf(designer1);
        uint256 mona2Before = mona.balanceOf(designer2);

        vm.prank(buyer1);
        market.buyBatch(ids, amounts, fulfill);

        uint256 mona1After = mona.balanceOf(designer1);
        uint256 mona2After = mona.balanceOf(designer2);

        assertEq(mona1After - mona1Before, 100e18);
        assertEq(mona2After - mona2Before, 200e18);
    }

    function test_SetAccessControl() public {
        address newAccessControl = address(100);

        vm.prank(admin);
        market.setAccessControl(newAccessControl);

        assertEq(address(market.accessControl()), newAccessControl);
    }

    function test_SetAccessControl_RevertNonAdmin() public {
        address newAccessControl = address(100);

        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        market.setAccessControl(newAccessControl);
    }
}
