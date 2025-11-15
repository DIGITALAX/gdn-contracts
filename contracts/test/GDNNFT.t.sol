// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNTestBase.sol";

contract GDNNFTTest is GDNTestBase {
    function setUp() public override {
        super.setUp();

        vm.prank(admin);
        nft = new GDNNFT(
            address(accessControl),
            address(market),
            address(designers)
        );
    }

    function test_InitialSetup() public view {
        assertEq(address(nft.accessControl()), address(accessControl));
        assertEq(nft.market(), address(market));
        assertEq(address(nft.designers()), address(designers));
        assertEq(nft.getTokenCounter(), 0);
        assertEq(nft.name(), "GDN NFT");
        assertEq(nft.symbol(), "GDN");
    }

    function test_Mint_OnlyMarket() public {
        uint256[] memory tokenIds = new uint256[](3);

        vm.prank(address(market));
        tokenIds = nft.mint(buyer1, 3);

        assertEq(tokenIds.length, 3);
        assertEq(tokenIds[0], 1);
        assertEq(tokenIds[1], 2);
        assertEq(tokenIds[2], 3);

        assertEq(nft.ownerOf(1), buyer1);
        assertEq(nft.ownerOf(2), buyer1);
        assertEq(nft.ownerOf(3), buyer1);

        assertEq(nft.getTokenCounter(), 3);
    }

    function test_Mint_RevertNonMarket() public {
        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        nft.mint(buyer1, 1);
    }

    function test_Mint_IncrementalTokenIds() public {
        vm.startPrank(address(market));

        uint256[] memory batch1 = nft.mint(buyer1, 2);
        uint256[] memory batch2 = nft.mint(buyer2, 3);

        vm.stopPrank();

        assertEq(batch1[0], 1);
        assertEq(batch1[1], 2);
        assertEq(batch2[0], 3);
        assertEq(batch2[1], 4);
        assertEq(batch2[2], 5);

        assertEq(nft.getTokenCounter(), 5);
    }

    function test_TokenURI() public {
        _registerDesigner(designer1, "ipfs://designer1");

        (, uint256[] memory collectionIds) = _createDrop(
            designer1,
            "ipfs://drop1",
            1,
            10,
            100e18
        );

        vm.prank(admin);
        nft.setAccessControl(address(accessControl));

        _buyNFT(buyer1, collectionIds[0], 1);

        GDNLibrary.Collection memory collection = designers.getCollection(
            collectionIds[0]
        );

        string memory uri = nft.tokenURI(1);
        assertEq(uri, collection.uri);
    }

    function test_Transfer() public {
        vm.prank(address(market));
        nft.mint(buyer1, 1);

        vm.prank(buyer1);
        nft.transferFrom(buyer1, buyer2, 1);

        assertEq(nft.ownerOf(1), buyer2);
    }

    function test_Approve() public {
        vm.prank(address(market));
        nft.mint(buyer1, 1);

        vm.prank(buyer1);
        nft.approve(buyer2, 1);

        assertEq(nft.getApproved(1), buyer2);
    }

    function test_ApproveAndTransfer() public {
        vm.prank(address(market));
        nft.mint(buyer1, 1);

        vm.prank(buyer1);
        nft.approve(buyer2, 1);

        vm.prank(buyer2);
        nft.transferFrom(buyer1, unauthorized, 1);

        assertEq(nft.ownerOf(1), unauthorized);
    }

    function test_SetApprovalForAll() public {
        vm.prank(address(market));
        nft.mint(buyer1, 3);

        vm.prank(buyer1);
        nft.setApprovalForAll(buyer2, true);

        assertTrue(nft.isApprovedForAll(buyer1, buyer2));

        vm.prank(buyer2);
        nft.transferFrom(buyer1, unauthorized, 1);

        assertEq(nft.ownerOf(1), unauthorized);
    }

    function test_SetAccessControl() public {
        address newAccessControl = address(100);

        vm.prank(admin);
        nft.setAccessControl(newAccessControl);

        assertEq(address(nft.accessControl()), newAccessControl);
    }

    function test_SetAccessControl_RevertNonAdmin() public {
        address newAccessControl = address(100);

        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        nft.setAccessControl(newAccessControl);
    }
}