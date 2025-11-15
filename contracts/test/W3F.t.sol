// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNTestBase.sol";

contract W3FTest is GDNTestBase {
    function test_InitialSetup() public view {
        assertEq(w3f.name(), "Web3 Fashion");
        assertEq(w3f.symbol(), "W3F");
        assertEq(address(w3f.accessControl()), address(accessControl));
    }

    function test_ApproveMinter() public {
        address newMinter = address(100);

        vm.prank(admin);
        w3f.approveMinter(newMinter);

        address[] memory approvedMinters = w3f.getApprovedMinters();
        bool found = false;
        for (uint256 i = 0; i < approvedMinters.length; i++) {
            if (approvedMinters[i] == newMinter) {
                found = true;
                break;
            }
        }
        assertTrue(found);
    }

    function test_ApproveMinter_RevertNonAdmin() public {
        address newMinter = address(100);

        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        w3f.approveMinter(newMinter);
    }

    function test_ApproveMinter_RevertAlreadyExists() public {
        vm.prank(admin);
        vm.expectRevert(GDNErrors.AlreadyExists.selector);
        w3f.approveMinter(address(market));
    }

    function test_RemoveMinter() public {
        address newMinter = address(100);

        vm.startPrank(admin);
        w3f.approveMinter(newMinter);
        w3f.removeMinter(newMinter);
        vm.stopPrank();

        address[] memory approvedMinters = w3f.getApprovedMinters();
        for (uint256 i = 0; i < approvedMinters.length; i++) {
            assertFalse(approvedMinters[i] == newMinter);
        }
    }

    function test_RemoveMinter_RevertNotApproved() public {
        vm.prank(admin);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        w3f.removeMinter(unauthorized);
    }

    function test_Mint() public {
        address recipient = address(200);
        uint256 amount = 1000e18;

        vm.prank(address(market));
        w3f.mint(recipient, amount);

        assertEq(w3f.balanceOf(recipient), amount);
    }

    function test_Mint_RevertNonApprovedMinter() public {
        address recipient = address(200);
        uint256 amount = 1000e18;

        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        w3f.mint(recipient, amount);
    }

    function test_Mint_MultipleMinters() public {
        address recipient1 = address(200);
        address recipient2 = address(201);
        uint256 amount = 500e18;

        vm.prank(address(market));
        w3f.mint(recipient1, amount);

        vm.prank(address(designers));
        w3f.mint(recipient2, amount);

        assertEq(w3f.balanceOf(recipient1), amount);
        assertEq(w3f.balanceOf(recipient2), amount);
    }

    function test_Transfer() public {
        address from = address(200);
        address to = address(201);
        uint256 amount = 100e18;

        vm.prank(address(market));
        w3f.mint(from, amount);

        vm.prank(from);
        w3f.transfer(to, amount);

        assertEq(w3f.balanceOf(from), 0);
        assertEq(w3f.balanceOf(to), amount);
    }

    function test_Approve_TransferFrom() public {
        address owner = address(200);
        address spender = address(201);
        address recipient = address(202);
        uint256 amount = 100e18;

        vm.prank(address(market));
        w3f.mint(owner, amount);

        vm.prank(owner);
        w3f.approve(spender, amount);

        assertEq(w3f.allowance(owner, spender), amount);

        vm.prank(spender);
        w3f.transferFrom(owner, recipient, amount);

        assertEq(w3f.balanceOf(owner), 0);
        assertEq(w3f.balanceOf(recipient), amount);
    }

    function test_SetAccessControl() public {
        address newAccessControl = address(300);

        vm.prank(admin);
        w3f.setAccessControl(newAccessControl);

        assertEq(address(w3f.accessControl()), newAccessControl);
    }

    function test_SetAccessControl_RevertNonAdmin() public {
        address newAccessControl = address(300);

        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        w3f.setAccessControl(newAccessControl);
    }
}