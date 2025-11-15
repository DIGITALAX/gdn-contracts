// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "forge-std/Test.sol";
import "../src/GDNAccessControl.sol";
import "../src/W3F.sol";
import "../src/GDNDesigners.sol";
import "../src/GDNNFT.sol";
import "../src/GDNMarket.sol";
import "./mocks/MockERC20.sol";

contract GDNTestBase is Test {
    GDNAccessControl public accessControl;
    W3F public w3f;
    GDNDesigners public designers;
    GDNNFT public nft;
    GDNMarket public market;
    MockERC20 public mona;

    address public admin = address(1);
    address public designer1 = address(2);
    address public designer2 = address(3);
    address public buyer1 = address(4);
    address public buyer2 = address(5);
    address public unauthorized = address(6);

    function setUp() public virtual {
        vm.startPrank(admin);

        mona = new MockERC20("MONA Token", "MONA");

        accessControl = new GDNAccessControl(address(mona));

        w3f = new W3F(address(accessControl));

        designers = new GDNDesigners(address(accessControl));

        market = new GDNMarket(address(accessControl), address(designers));

        nft = new GDNNFT(
            address(accessControl),
            address(market),
            address(designers)
        );

        nft.setAccessControl(address(accessControl));

        accessControl.setW3FToken(address(w3f));
        accessControl.setDesigners(address(designers));

        w3f.approveMinter(address(market));
        w3f.approveMinter(address(designers));

        designers.setMarket(address(market));

        accessControl.addDesigner(designer1);
        accessControl.addDesigner(designer2);

        market.setNFT(address(nft));

        vm.stopPrank();

        mona.mint(buyer1, 1000000e18);
        mona.mint(buyer2, 1000000e18);

        vm.prank(buyer1);
        mona.approve(address(market), type(uint256).max);

        vm.prank(buyer2);
        mona.approve(address(market), type(uint256).max);
    }

    function _registerDesigner(
        address designer,
        string memory uri
    ) internal returns (uint256) {
        vm.prank(designer);
        designers.registerDesigner(uri);
        return designers.getDesignerCount();
    }

    function _createDrop(
        address designer,
        string memory dropUri,
        uint256 collectionCount,
        uint256 edition,
        uint256 price
    ) internal returns (uint256 dropId, uint256[] memory collectionIds) {
        GDNLibrary.CreateCollectionParams[]
            memory params = new GDNLibrary.CreateCollectionParams[](
                collectionCount
            );

        for (uint256 i = 0; i < collectionCount; i++) {
            params[i] = GDNLibrary.CreateCollectionParams({
                edition: edition,
                price: price,
                uri: string(
                    abi.encodePacked("ipfs://collection", vm.toString(i))
                )
            });
        }

        uint256 dropCountBefore = designers.getDropCounter();

        vm.prank(designer);
        designers.createDrop(dropUri, params);

        dropId = dropCountBefore + 1;
        collectionIds = new uint256[](collectionCount);

        GDNLibrary.Drop memory drop = designers.getDrop(dropId);
        for (uint256 i = 0; i < collectionCount; i++) {
            collectionIds[i] = drop.collections[i];
        }
    }

    function _buyNFT(
        address buyer,
        uint256 collectionId,
        uint256 amount
    ) internal {
        vm.prank(buyer);
        market.buy(collectionId, amount, "");
    }
}
