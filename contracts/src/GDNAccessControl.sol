// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GDNErrors.sol";

contract GDNAccessControl {
    string public symbol;
    string public name;
    bool public adminControlRevoked;
    bool public designerGateRevoked;
    address public w3fToken;
    address public monaToken;

    mapping(address => bool) private _admins;
    mapping(address => bool) private _designers;

    event AdminAdded(address indexed admin);
    event AdminRemoved(address indexed admin);
    event DesignerAdded(address indexed designer);
    event DesignerRemoved(address indexed designer);
    event AdminRevoked();
    event MonaTokenUpdated(address indexed newToken);
    event W3FTokenUpdated(address indexed newToken);

    modifier onlyAdmin() {
        if (adminControlRevoked) {
            revert GDNErrors.Unauthorized();
        }
        if (!_admins[msg.sender]) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    constructor(address _monaToken) {
        _admins[msg.sender] = true;
        monaToken = _monaToken;
        symbol = "AC";
        name = "AccessControl";
    }

    function addAdmin(address admin) external onlyAdmin {
        if (_admins[admin]) {
            revert GDNErrors.AlreadyExists();
        }
        _admins[admin] = true;
        emit AdminAdded(admin);
    }

    function removeAdmin(address admin) external onlyAdmin {
        if (admin == msg.sender) {
            revert GDNErrors.CantRemoveSelf();
        }
        if (!_admins[admin]) {
            revert GDNErrors.Unauthorized();
        }
        _admins[admin] = false;
        emit AdminRemoved(admin);
    }

    function addDesigner(address designer) external onlyAdmin {
        if (_designers[designer]) {
            revert GDNErrors.AlreadyExists();
        }
        _designers[designer] = true;
        emit DesignerAdded(designer);
    }

    function removeDesigner(address designer) external onlyAdmin {
        if (designer == msg.sender) {
            revert GDNErrors.CantRemoveSelf();
        }
        if (!_designers[designer]) {
            revert GDNErrors.Unauthorized();
        }
        _designers[designer] = false;
        emit DesignerRemoved(designer);
    }

    function isAdmin(address _address) public view returns (bool) {
        return _admins[_address];
    }

    function isDesigner(address _address) public view returns (bool) {
        return _designers[_address];
    }

    function revokeAdminControl() external onlyAdmin {
        adminControlRevoked = true;
        emit AdminRevoked();
    }

    function setMonaToken(address _monaToken) external onlyAdmin {
        monaToken = _monaToken;
        emit MonaTokenUpdated(_monaToken);
    }

    function setW3FToken(address _w3fToken) external onlyAdmin {
        w3fToken = _w3fToken;
        emit W3FTokenUpdated(_w3fToken);
    }
}
