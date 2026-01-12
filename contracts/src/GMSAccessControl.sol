// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GMSErrors.sol";

contract GMSAccessControl {
    string public symbol;
    string public name;
    bool public adminControlRevoked;
    bool public modelGateRevoked;
    address public w3fToken;
    address public models;
    address public monaToken;
    address public gdnDesigners;

    mapping(address => bool) private _admins;
    mapping(address => bool) private _models;

    event AdminAdded(address indexed admin);
    event AdminRemoved(address indexed admin);
    event ModelAdded(address indexed model);
    event ModelRemoved(address indexed model);
    event AdminRevoked();
    event MonaTokenUpdated(address indexed newToken);
    event W3FTokenUpdated(address indexed newToken);
    event ModelGateChanged();
    event GDNDesignersUpdated(address indexed newDesigners);

    modifier onlyAdmin() {
        if (adminControlRevoked) {
            revert GMSErrors.Unauthorized();
        }
        if (!_admins[msg.sender]) {
            revert GMSErrors.Unauthorized();
        }
        _;
    }

    modifier onlyAdminOrModel() {
        if (msg.sender == models) {
            _;
            return;
        }

        if (adminControlRevoked) {
            revert GMSErrors.Unauthorized();
        }

        if (!_admins[msg.sender]) {
            revert GMSErrors.Unauthorized();
        }
        _;
    }

    constructor(address _monaToken, address _gdnDesigners) {
        _admins[msg.sender] = true;
        monaToken = _monaToken;
        gdnDesigners = _gdnDesigners;
        symbol = "GMSAC";
        name = "GMSAccessControl";
    }

    function addAdmin(address admin) external onlyAdmin {
        if (_admins[admin]) {
            revert GMSErrors.AlreadyExists();
        }
        _admins[admin] = true;
        emit AdminAdded(admin);
    }

    function removeAdmin(address admin) external onlyAdmin {
        if (admin == msg.sender) {
            revert GMSErrors.CantRemoveSelf();
        }
        if (!_admins[admin]) {
            revert GMSErrors.Unauthorized();
        }
        _admins[admin] = false;
        emit AdminRemoved(admin);
    }

    function addModel(address model) external onlyAdminOrModel {
        if (_models[model]) {
            revert GMSErrors.AlreadyExists();
        }
        _models[model] = true;
        emit ModelAdded(model);
    }

    function removeModel(address model) external onlyAdminOrModel {
        if (model == msg.sender) {
            revert GMSErrors.CantRemoveSelf();
        }
        if (!_models[model]) {
            revert GMSErrors.Unauthorized();
        }
        _models[model] = false;
        emit ModelRemoved(model);
    }

    function isAdmin(address _address) public view returns (bool) {
        return _admins[_address];
    }

    function isModel(address _address) public view returns (bool) {
        if (modelGateRevoked) {
            return true;
        }
        return _models[_address];
    }

    function changeModelGate() external onlyAdmin {
        modelGateRevoked = !modelGateRevoked;
        emit ModelGateChanged();
    }

    function revokeAdminControl() external onlyAdmin {
        adminControlRevoked = true;
        emit AdminRevoked();
    }

    function setMonaToken(address _monaToken) external onlyAdmin {
        monaToken = _monaToken;
        emit MonaTokenUpdated(_monaToken);
    }

    function setModels(address newModels) external onlyAdmin {
        models = newModels;
    }

    function setW3FToken(address _w3fToken) external onlyAdmin {
        w3fToken = _w3fToken;
        emit W3FTokenUpdated(_w3fToken);
    }

    function setGDNDesigners(address _gdnDesigners) external onlyAdmin {
        gdnDesigners = _gdnDesigners;
        emit GDNDesignersUpdated(_gdnDesigners);
    }
}