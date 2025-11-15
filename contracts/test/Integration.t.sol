// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNTestBase.sol";

contract IntegrationTest is GDNTestBase {
    function test_FullFlow_DesignerToSale() public {
        _registerDesigner(designer1, "ipfs://designer1");

        uint256 w3fAfterRegister = w3f.balanceOf(designer1);

        (uint256 dropId, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            3,
            10,
            100e18
        );

        uint256 w3fAfterDrop = w3f.balanceOf(designer1);
        assertGt(w3fAfterDrop, w3fAfterRegister);

        uint256 monaBalanceBefore = mona.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 2);

        uint256 monaBalanceAfter = mona.balanceOf(designer1);
        assertEq(monaBalanceAfter - monaBalanceBefore, 200e18);

        assertEq(nft.ownerOf(1), buyer1);
        assertEq(nft.ownerOf(2), buyer1);

        uint256 w3fAfterSale = w3f.balanceOf(designer1);
        assertGt(w3fAfterSale, w3fAfterDrop);

        uint256 designerId = designers.getDesignerId(designer1);
        GDNLibrary.Designer memory designerInfo = designers.getDesigner(
            designerId
        );
        assertEq(designerInfo.totalSales, 2);
        assertEq(designerInfo.uniqueBuyers, 1);
    }

    function test_FullFlow_MultipleBuyersAndCollections() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            3,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 2);
        _buyNFT(buyer2, collectionIds[1], 1);
        _buyNFT(buyer1, collectionIds[2], 3);

        uint256 designerId = designers.getDesignerId(designer1);
        GDNLibrary.Designer memory designerInfo = designers.getDesigner(
            designerId
        );
        assertEq(designerInfo.totalSales, 6);
        assertEq(designerInfo.uniqueBuyers, 2);

        assertEq(nft.balanceOf(buyer1), 5);
        assertEq(nft.balanceOf(buyer2), 1);
    }

    function test_FullFlow_SoldOut() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            5,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 3);
        _buyNFT(buyer2, collectionIds[0], 2);

        vm.prank(buyer1);
        vm.expectRevert(GDNErrors.SoldOut.selector);
        market.buy(collectionIds[0], 1, "");

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );
        assertEq(collection.tokenIds.length, 5);
    }

    function test_FullFlow_CollectionReassignment() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId1, uint256[] memory collection1) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.prank(designer1);
        designers.deleteDrop(dropId1);

        GDNLibrary.Collection memory orphaned = designers.getCollection(
            collection1[0]
        );
        assertEq(orphaned.dropId, 0);

        (uint256 dropId2, ) = _createDrop(
            designer1,
            "ipfs://drop2",
            1,
            10,
            100e18
        );

        vm.prank(designer1);
        designers.reassignCollection(collection1[0], dropId2);

        GDNLibrary.Collection memory reassigned = designers.getCollection(
            collection1[0]
        );
        assertEq(reassigned.dropId, dropId2);

        _buyNFT(buyer1, collection1[0], 1);

        assertEq(nft.ownerOf(1), buyer1);
    }

    function test_FullFlow_DesignerWalletChange() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        address newWallet = address(999);
        uint256 designerId = designers.getDesignerCount();

        vm.prank(designer1);
        designers.transferDesigner(newWallet);

        address designerInfo = designers.getDesignerAddress(designerId);
        assertEq(designerInfo, newWallet);

        uint256 monaBefore = mona.balanceOf(newWallet);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 monaAfter = mona.balanceOf(newWallet);
        assertEq(monaAfter - monaBefore, 100e18);

        uint256 w3fBalance = w3f.balanceOf(newWallet);
        assertGt(w3fBalance, 0);
    }

    function test_FullFlow_ActivityDecay() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        uint256 w3fBefore1 = w3f.balanceOf(designer1);
        _buyNFT(buyer1, collectionIds[0], 1);
        uint256 w3fAfter1 = w3f.balanceOf(designer1);
        uint256 reward1 = w3fAfter1 - w3fBefore1;

        vm.warp(block.timestamp + 5 days);

        uint256 w3fBefore2 = w3f.balanceOf(designer1);
        _buyNFT(buyer2, collectionIds[0], 1);
        uint256 w3fAfter2 = w3f.balanceOf(designer1);
        uint256 reward2 = w3fAfter2 - w3fBefore2;

        assertLt(reward2, reward1);

        vm.warp(block.timestamp + 10 days);

        uint256 w3fBefore3 = w3f.balanceOf(designer1);

        mona.mint(address(100), 1000000e18);
        vm.prank(address(100));
        mona.approve(address(market), type(uint256).max);

        vm.prank(address(100));
        market.buy(collectionIds[0], 1, "");

        uint256 w3fAfter3 = w3f.balanceOf(designer1);
        uint256 reward3 = w3fAfter3 - w3fBefore3;

        assertLt(reward3, reward2);
    }

    function test_FullFlow_BatchPurchaseMultipleDesigners() public {
        _registerDesigner(designer1, "ipfs://designer1");
        _registerDesigner(designer2, "ipfs://designer2");

        (, uint256[] memory collections1) = _createDrop(
            designer1,
            "ipfs://drop1",
            2,
            10,
            100e18
        );

        (, uint256[] memory collections2) = _createDrop(
            designer2,
            "ipfs://drop2",
            2,
            10,
            200e18
        );

        uint256[] memory ids = new uint256[](4);
        uint256[] memory amounts = new uint256[](4);
        string[] memory fulfill = new string[](4);

        ids[0] = collections1[0];
        ids[1] = collections1[1];
        ids[2] = collections2[0];
        ids[3] = collections2[1];

        amounts[0] = 1;
        amounts[1] = 2;
        amounts[2] = 1;
        amounts[3] = 1;

        uint256 mona1Before = mona.balanceOf(designer1);
        uint256 mona2Before = mona.balanceOf(designer2);

        vm.prank(buyer1);
        market.buyBatch(ids, amounts, fulfill);

        uint256 mona1After = mona.balanceOf(designer1);
        uint256 mona2After = mona.balanceOf(designer2);

        assertEq(mona1After - mona1Before, 300e18);
        assertEq(mona2After - mona2Before, 400e18);

        assertEq(nft.balanceOf(buyer1), 5);

        uint256 designerId1 = designers.getDesignerId(designer1);
        GDNLibrary.Designer memory designer1Info = designers.getDesigner(
            designerId1
        );
        uint256 designerId2 = designers.getDesignerId(designer2);
        GDNLibrary.Designer memory designer2Info = designers.getDesigner(
            designerId2
        );

        assertEq(designer1Info.totalSales, 3);
        assertEq(designer2Info.totalSales, 2);
        assertEq(designer1Info.uniqueBuyers, 1);
        assertEq(designer2Info.uniqueBuyers, 1);
    }

    function test_FullFlow_AdminRevocation() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.prank(admin);
        accessControl.revokeAdminControl();

        vm.prank(admin);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.addDesigner(address(200));

        _buyNFT(buyer1, collectionIds[0], 1);

        assertEq(nft.ownerOf(1), buyer1);
    }

    function test_FullFlow_DesignerGateRevoked() public {
        vm.prank(admin);
        accessControl.changeDesignerGate();

        assertTrue(accessControl.designerGateRevoked());

        vm.prank(unauthorized);
        designers.registerDesigner("ipfs://anyonecandesign");

        uint256 anyoneDesignerId = designers.getDesignerId(unauthorized);
        address anyoneDesigner = designers.getDesignerAddress(anyoneDesignerId);
        assertEq(anyoneDesigner, unauthorized);

        (uint256 dropId, uint256[] memory collectionIds) = _createDrop(
            unauthorized,
            "ipfs://drop",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 1);

        assertEq(nft.ownerOf(1), buyer1);
    }

    function test_FullFlow_NFTTransferAfterPurchase() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 2);

        assertEq(nft.ownerOf(1), buyer1);
        assertEq(nft.ownerOf(2), buyer1);

        vm.prank(buyer1);
        nft.transferFrom(buyer1, buyer2, 1);

        assertEq(nft.ownerOf(1), buyer2);
        assertEq(nft.ownerOf(2), buyer1);

        assertEq(nft.balanceOf(buyer1), 1);
        assertEq(nft.balanceOf(buyer2), 1);
    }

    function test_FullFlow_W3FTransferability() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fBalance = w3f.balanceOf(designer1);
        assertGt(w3fBalance, 0);

        vm.prank(designer1);
        w3f.transfer(designer2, w3fBalance / 2);

        assertEq(w3f.balanceOf(designer2), w3fBalance / 2);
        assertEq(w3f.balanceOf(designer1), w3fBalance - w3fBalance / 2);
    }

    function test_EdgeCase_ZeroAmountPurchase() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.prank(buyer1);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        market.buy(collectionIds[0], 0, "");
    }

    function test_EdgeCase_LowPriceMultiplier() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            1e15
        );

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _buyNFT(buyer1, collectionIds[0], 1);

        uint256 w3fAfter = w3f.balanceOf(designer1);

        uint256 baseReward = 1 * 1e18;
        uint256 expectedWithBonus = baseReward * 2;
        uint256 priceMultiplier = 1;
        uint256 expected = (expectedWithBonus * priceMultiplier) / 100;

        assertEq(w3fAfter - w3fBefore, expected);
    }

    function test_EdgeCase_MultipleCollectionDeletions() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            5,
            10,
            100e18
        );

        vm.startPrank(designer1);

        designers.deleteCollection(collectionIds[0]);
        designers.deleteCollection(collectionIds[2]);
        designers.deleteCollection(collectionIds[4]);

        vm.stopPrank();

        GDNLibrary.Collection memory col0 = designers.getCollection(
            collectionIds[0]
        );
        GDNLibrary.Collection memory col1 = designers.getCollection(
            collectionIds[1]
        );
        GDNLibrary.Collection memory col2 = designers.getCollection(
            collectionIds[2]
        );

        assertEq(col0.designerId, 0);
        assertNotEq(col1.designerId, 0);
        assertEq(col2.designerId, 0);
    }
}
