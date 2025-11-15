// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;
import "./GDNErrors.sol";
import "./GDNAccessControl.sol";
import "./GDNDesigners.sol";
import "./GDNMarket.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";

contract GDNNFT is ERC721 {
    GDNAccessControl public accessControl;
    GDNDesigners public designers;
    address public market;
    uint256 private _tokenCounter;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    modifier onlyMarket() {
        if (market != msg.sender) {
            revert GDNErrors.Unauthorized();
        }
        _;
    }

    constructor(
        address _accessControl,
        address _market,
        address _designers
    ) ERC721("GDN NFT", "GDN") {
        accessControl = GDNAccessControl(_accessControl);
        designers = GDNDesigners(_designers);
        market = _market;
    }

    function mint(
        address buyer,
        uint256 amount
    ) external onlyMarket returns (uint256[] memory) {
        uint256[] memory _tokenIds = new uint256[](amount);
        for (uint256 i; i < amount; i++) {
            _tokenCounter++;
            _mint(buyer, _tokenCounter);
            _tokenIds[i] = _tokenCounter;
        }

        return _tokenIds;
    }

    function tokenURI(
        uint256 tokenId
    ) public view override returns (string memory) {
        return designers.getTokenURI(tokenId);
    }

    function getTokenCounter() public view returns (uint256) {
        return _tokenCounter;
    }

    function setAccessControl(address _accessControl) external onlyAdmin {
        accessControl = GDNAccessControl(_accessControl);
    }

    function setMarket(address _market) external onlyAdmin {
        market = _market;
    }

    function setDesigners(address _designers) external onlyAdmin {
        designers = GDNDesigners(_designers);
    }
}
