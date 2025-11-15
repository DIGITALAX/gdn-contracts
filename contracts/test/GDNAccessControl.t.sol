// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNTestBase.sol";

contract GDNAccessControlTest is GDNTestBase {
    function test_InitialSetup() public view {
        assertTrue(accessControl.isAdmin(admin));
        assertEq(accessControl.monaToken(), address(mona));
        assertEq(accessControl.w3fToken(), address(w3f));
        assertFalse(accessControl.adminControlRevoked());
        assertFalse(accessControl.designerGateRevoked());
    }

    function test_AddAdmin() public {
        address newAdmin = address(100);

        vm.prank(admin);
        accessControl.addAdmin(newAdmin);

        assertTrue(accessControl.isAdmin(newAdmin));
    }

    function test_AddAdmin_RevertNonAdmin() public {
        address newAdmin = address(100);

        vm.prank(unauthorized);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.addAdmin(newAdmin);
    }

    function test_AddAdmin_RevertAlreadyExists() public {
        vm.prank(admin);
        vm.expectRevert(GDNErrors.AlreadyExists.selector);
        accessControl.addAdmin(admin);
    }

    function test_RemoveAdmin() public {
        address newAdmin = address(100);

        vm.startPrank(admin);
        accessControl.addAdmin(newAdmin);
        accessControl.removeAdmin(newAdmin);
        vm.stopPrank();

        assertFalse(accessControl.isAdmin(newAdmin));
    }

    function test_RemoveAdmin_RevertCantRemoveSelf() public {
        vm.prank(admin);
        vm.expectRevert(GDNErrors.CantRemoveSelf.selector);
        accessControl.removeAdmin(admin);
    }

    function test_RemoveAdmin_RevertNotAdmin() public {
        vm.prank(admin);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.removeAdmin(unauthorized);
    }

    function test_AddDesigner() public {
        address newDesigner = address(200);

        vm.prank(admin);
        accessControl.addDesigner(newDesigner);

        assertTrue(accessControl.isDesigner(newDesigner));
    }

    function test_AddDesigner_RevertAlreadyExists() public {
        vm.prank(admin);
        vm.expectRevert(GDNErrors.AlreadyExists.selector);
        accessControl.addDesigner(designer1);
    }

    function test_RemoveDesigner() public {
        vm.prank(admin);
        accessControl.removeDesigner(designer1);

        assertFalse(accessControl.isDesigner(designer1));
    }

    function test_RemoveDesigner_RevertCantRemoveSelf() public {
        vm.startPrank(admin);
        accessControl.addDesigner(admin);

        vm.expectRevert(GDNErrors.CantRemoveSelf.selector);
        accessControl.removeDesigner(admin);
        vm.stopPrank();
    }

    function test_ChangeDesignerGate() public {
        assertFalse(accessControl.designerGateRevoked());
        assertFalse(accessControl.isDesigner(unauthorized));

        vm.prank(admin);
        accessControl.changeDesignerGate();

        assertTrue(accessControl.designerGateRevoked());
        assertTrue(accessControl.isDesigner(unauthorized));

        vm.prank(admin);
        accessControl.changeDesignerGate();

        assertFalse(accessControl.designerGateRevoked());
        assertFalse(accessControl.isDesigner(unauthorized));
    }

    function test_RevokeAdminControl() public {
        vm.prank(admin);
        accessControl.revokeAdminControl();

        assertTrue(accessControl.adminControlRevoked());

        address newAdmin = address(300);
        vm.prank(admin);
        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.addAdmin(newAdmin);
    }

    function test_RevokeAdminControl_AllFunctionsFail() public {
        vm.prank(admin);
        accessControl.revokeAdminControl();

        vm.startPrank(admin);

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.addAdmin(address(1));

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.removeAdmin(address(1));

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.addDesigner(address(1));

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.removeDesigner(designer1);

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.changeDesignerGate();

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.setMonaToken(address(1));

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.setW3FToken(address(1));

        vm.stopPrank();
    }

    function test_SetMonaToken() public {
        address newMona = address(400);

        vm.prank(admin);
        accessControl.setMonaToken(newMona);

        assertEq(accessControl.monaToken(), newMona);
    }

    function test_SetW3FToken() public {
        address newW3F = address(500);

        vm.prank(admin);
        accessControl.setW3FToken(newW3F);

        assertEq(accessControl.w3fToken(), newW3F);
    }

    function test_SetTokens_RevertNonAdmin() public {
        vm.startPrank(unauthorized);

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.setMonaToken(address(1));

        vm.expectRevert(GDNErrors.Unauthorized.selector);
        accessControl.setW3FToken(address(1));

        vm.stopPrank();
    }
}