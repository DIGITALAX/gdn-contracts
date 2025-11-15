// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;
import "./GDNErrors.sol";
import "./GDNAccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract W3F is ERC20 {
    GDNAccessControl public accessControl;
    address[] private _approvedMinters;

    mapping(address => bool) private _isApproved;

    event W3FMinted(address to, uint256 amount);

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    modifier onlyApprovedMinter() {
        if (!_isApproved[msg.sender]) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    constructor(address _accessControl) ERC20("Web3 Fashion", "W3F") {
        accessControl = GDNAccessControl(_accessControl);
    }

    function mint(address to, uint256 amount) external onlyApprovedMinter {
        _mint(to, amount);

        emit W3FMinted(to, amount);
    }

    function approveMinter(address minter) external onlyAdmin {
        if (_isApproved[minter]) {
            revert GDNErrors.AlreadyExists();
        }
        _isApproved[minter] = true;
        _approvedMinters.push(minter);
    }

    function removeMinter(address minter) external onlyAdmin {
        if (!_isApproved[minter]) {
            revert GDNErrors.Unauthorized();
        }
        _isApproved[minter] = false;

        for (uint256 i = 0; i < _approvedMinters.length; i++) {
            if (_approvedMinters[i] == minter) {
                _approvedMinters[i] = _approvedMinters[
                    _approvedMinters.length - 1
                ];
                _approvedMinters.pop();
                break;
            }
        }
    }

    function setAccessControl(address _accessControl) external onlyAdmin {
        accessControl = GDNAccessControl(_accessControl);
    }

    function getApprovedMinters() public view returns (address[] memory) {
        return _approvedMinters;
    }
}
