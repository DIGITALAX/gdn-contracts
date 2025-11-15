// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNTestBase.sol";

contract GDNDesignersTest is GDNTestBase {
    function test_InitialSetup() public view {
        assertEq(address(designers.accessControl()), address(accessControl));
        assertEq(designers.market(), address(market));
        assertEq(designers.getDesignerCount(), 0);
        assertEq(designers.getDropCounter(), 0);
        assertEq(designers.getCollectionCounter(), 0);
    }

    function test_RegisterDesigner() public {
        string memory uri = "ipfs://designer1";

        uint256 designerId = _registerDesigner(designer1, uri);

        assertEq(designerId, 1);

        GDNLibrary.Designer memory designer = designers.getDesigner(
            designerId
        );
        assertEq(designers.getDesignerAddress(designerId), designer1);
        assertEq(designer.uri, uri);
        assertEq(designer.w3fReceived, 0);
        assertEq(designer.totalSales, 0);
        assertEq(designer.uniqueBuyers, 0);
        assertEq(designer.lastActivity, 0);
    }

    function test_RegisterDesigner_RevertNonDesigner() public {
        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        designers.registerDesigner("ipfs://test");
    }

    function test_RegisterDesigner_RevertAlreadyExists() public {
        _registerDesigner(designer1, "ipfs://designer1");

        vm.prank(designer1);
        vm.expectRevert(GDNErrors.AlreadyExists.selector);
        designers.registerDesigner("ipfs://designer1-updated");
    }

    function test_GetDesignerId() public {
        uint256 designerId = _registerDesigner(designer1, "ipfs://designer1");

        uint256 foundId = designers.getDesignerId(designer1);
        assertEq(foundId, designerId);
    }

    function test_GetDesignerId_NotFound() public {
        uint256 foundId = designers.getDesignerId(unauthorized);
        assertEq(foundId, 0);
    }

    function test_UpdateDesigner_URI() public {
        uint256 designerId = _registerDesigner(designer1, "ipfs://original");

        string memory newUri = "ipfs://updated";

        vm.prank(designer1);
        designers.updateDesigner(newUri);

        GDNLibrary.Designer memory designer = designers.getDesigner(
            designerId
        );
        assertEq(designer.uri, newUri);
        assertEq(designers.getDesignerAddress(designerId), designer1);
    }

    function test_TransferDesigner_Wallet() public {
        uint256 designerId = _registerDesigner(designer1, "ipfs://designer1");

        address newWallet = address(999);

        vm.prank(designer1);
        designers.transferDesigner(newWallet);

        assertEq(designers.getDesignerAddress(designerId), newWallet);
        assertEq(designers.getDesignerId(newWallet), designerId);
        assertEq(designers.getDesignerId(designer1), 0);
    }

    function test_UpdateDesigner_RevertUnauthorized() public {
        _registerDesigner(designer1, "ipfs://designer1");

        vm.prank(designer2);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        designers.updateDesigner("ipfs://hacked");
    }

    function test_DeleteDesigner_NoSales() public {
        _registerDesigner(designer1, "ipfs://designer1");

        vm.prank(designer1);
        designers.deleteDesigner();

        assertEq(designers.getDesignerId(designer1), 0);
    }

    function test_DeleteDesigner_RevertHasSales() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 1);

        vm.prank(designer1);
        vm.expectRevert(GDNErrors.DesignerHasSales.selector);
        designers.deleteDesigner();
    }

    function test_DeleteDesigner_DeletesDropsAndCollections() public {
        uint256 designerId = _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop",
            3,
            10,
            100e18
        );

        vm.prank(designer1);
        designers.deleteDesigner();

        GDNLibrary.Drop memory drop = designers.getDrop(dropId);
        assertEq(drop.designerId, 0);

        for (uint256 i = 0; i < collectionIds.length; i++) {
            GDNLibrary.Collection memory collection = designers.getCollection(
                collectionIds[i]
            );
            assertEq(collection.designerId, 0);
        }
    }

    function test_CreateDrop_SingleCollection() public {
        uint256 designerId = _registerDesigner(designer1, "ipfs://designer1");

        uint256 w3fBefore = w3f.balanceOf(designer1);

        (uint256 dropId, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        assertEq(dropId, 1);
        assertEq(collectionIds.length, 1);

        GDNLibrary.Drop memory drop = designers.getDrop(dropId);
        assertEq(drop.designerId, designerId);
        assertEq(drop.uri, "ipfs://drop1");
        assertEq(drop.collections.length, 1);

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );
        assertEq(collection.designerId, designerId);
        assertEq(collection.dropId, dropId);
        assertEq(collection.edition, 10);
        assertEq(collection.price, 100e18);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        assertGt(w3fAfter, w3fBefore);
    }

    function test_CreateDrop_MultipleCollections() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            5,
            20,
            50e18
        );

        assertEq(collectionIds.length, 5);

        GDNLibrary.Drop memory drop = designers.getDrop(dropId);
        assertEq(drop.collections.length, 5);

        for (uint256 i = 0; i < 5; i++) {
            GDNLibrary.Collection memory collection = designers.getCollection(
                collectionIds[i]
            );
            assertEq(collection.dropId, dropId);
            assertEq(collection.edition, 20);
        }
    }

    function test_CreateDrop_W3FReward() public {
        _registerDesigner(designer1, "ipfs://designer1");

        uint256 w3fBefore = w3f.balanceOf(designer1);

        _createDrop(designer1, "ipfs://drop1", 3, 10, 100e18);

        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 5e17;
        uint256 collectionBonus = 3 * 2e17;
        uint256 expectedReward = baseReward + collectionBonus;

        assertEq(w3fMinted, expectedReward);
    }

    function test_CreateDrop_W3FReward_ActivityMultiplier() public {
        _registerDesigner(designer1, "ipfs://designer1");

        _createDrop(designer1, "ipfs://drop1", 1, 10, 100e18);

        vm.warp(block.timestamp + 12 hours);

        uint256 w3fBefore = w3f.balanceOf(designer1);
        _createDrop(designer1, "ipfs://drop2", 1, 10, 100e18);
        uint256 w3fAfter = w3f.balanceOf(designer1);
        uint256 w3fMinted = w3fAfter - w3fBefore;

        uint256 baseReward = 5e17;
        uint256 collectionBonus = 1 * 2e17;
        uint256 expectedReward = ((baseReward + collectionBonus) * 50) / 100;

        assertEq(w3fMinted, expectedReward);
    }

    function test_AddCollection() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId, ) = _createDrop(designer1, "ipfs://drop1", 1, 10, 100e18);

        GDNLibrary.CreateCollectionParams memory params = GDNLibrary
            .CreateCollectionParams({
                edition: 20,
                price: 200e18,
                uri: "ipfs://newcollection"
            });

        uint256 collectionCountBefore = designers.getCollectionCounter();

        vm.prank(designer1);
        designers.addCollection(dropId, params);

        uint256 collectionCountAfter = designers.getCollectionCounter();
        assertEq(collectionCountAfter, collectionCountBefore + 1);

        GDNLibrary.Drop memory drop = designers.getDrop(dropId);
        assertEq(drop.collections.length, 2);
    }

    function test_AddCollection_RevertNonOwner() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId, ) = _createDrop(designer1, "ipfs://drop1", 1, 10, 100e18);

        GDNLibrary.CreateCollectionParams memory params = GDNLibrary
            .CreateCollectionParams({
                edition: 20,
                price: 200e18,
                uri: "ipfs://newcollection"
            });

        vm.prank(designer2);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        designers.addCollection(dropId, params);
    }

    function test_DeleteCollection() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            2,
            10,
            100e18
        );

        vm.prank(designer1);
        designers.deleteCollection(collectionIds[0]);

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );
        assertEq(collection.designerId, 0);
    }

    function test_DeleteCollection_RevertAlreadySold() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        _buyNFT(buyer1, collectionIds[0], 1);

        vm.prank(designer1);
        vm.expectRevert(GDNErrors.CollectionAlreadySold.selector);
        designers.deleteCollection(collectionIds[0]);
    }

    function test_DeleteDrop() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            3,
            10,
            100e18
        );

        vm.prank(designer1);
        designers.deleteDrop(dropId);

        GDNLibrary.Drop memory drop = designers.getDrop(dropId);
        assertEq(drop.designerId, 0);

        for (uint256 i = 0; i < collectionIds.length; i++) {
            GDNLibrary.Collection memory collection = designers.getCollection(
                collectionIds[i]
            );
            assertEq(collection.dropId, 0);
        }
    }

    function test_ReassignCollection() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId1, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            2,
            10,
            100e18
        );

        (uint256 dropId2, ) = _createDrop(designer1, "ipfs://drop2", 1, 10, 100e18);

        vm.prank(designer1);
        designers.reassignCollection(collectionIds[0], dropId2);

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );
        assertEq(collection.dropId, dropId2);

        GDNLibrary.Drop memory drop1 = designers.getDrop(dropId1);
        assertEq(drop1.collections.length, 1);

        GDNLibrary.Drop memory drop2 = designers.getDrop(dropId2);
        assertEq(drop2.collections.length, 2);
    }

    function test_ReassignCollection_OrphanedCollection() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (uint256 dropId1, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.prank(designer1);
        designers.deleteDrop(dropId1);

        GDNLibrary.Collection memory orphanedCollection = designers
            .getCollection(collectionIds[0]);
        assertEq(orphanedCollection.dropId, 0);

        (uint256 dropId2, ) = _createDrop(designer1, "ipfs://drop2", 1, 10, 100e18);

        vm.prank(designer1);
        designers.reassignCollection(collectionIds[0], dropId2);

        GDNLibrary.Collection memory reassignedCollection = designers
            .getCollection(collectionIds[0]);
        assertEq(reassignedCollection.dropId, dropId2);

        GDNLibrary.Drop memory drop2 = designers.getDrop(dropId2);
        assertEq(drop2.collections.length, 2);
    }

    function test_ReassignCollection_RevertNonOwner() public {
        _registerDesigner(designer1, "ipfs://designer1");
        _registerDesigner(designer2, "ipfs://designer2");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        (uint256 dropId2, ) = _createDrop(designer1, "ipfs://drop2", 1, 10, 100e18);

        vm.prank(designer2);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        designers.reassignCollection(collectionIds[0], dropId2);
    }

    function test_UpdateCollection_OnlyMarket() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        uint256[] memory tokenIds = new uint256[](2);
        tokenIds[0] = 1;
        tokenIds[1] = 2;

        vm.prank(address(market));
        designers.updateCollection(collectionIds[0], tokenIds);

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );
        assertEq(collection.tokenIds.length, 2);
        assertEq(collection.tokenIds[0], 1);
        assertEq(collection.tokenIds[1], 2);

        assertEq(designers.getTokenURI(1), collection.uri);
        assertEq(designers.getTokenURI(2), collection.uri);
    }

    function test_UpdateCollection_RevertNonMarket() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        uint256[] memory tokenIds = new uint256[](1);
        tokenIds[0] = 1;

        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        designers.updateCollection(collectionIds[0], tokenIds);
    }

    function test_SetAccessControl() public {
        address newAccessControl = address(100);

        vm.prank(admin);
        designers.setAccessControl(newAccessControl);

        assertEq(address(designers.accessControl()), newAccessControl);
    }

    function test_SetMarket() public {
        address newMarket = address(200);

        vm.prank(admin);
        designers.setMarket(newMarket);

        assertEq(designers.market(), newMarket);
    }
}