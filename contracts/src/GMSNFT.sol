// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

import "./GMSErrors.sol";
import "./GMSAccessControl.sol";
import "./GMSModels.sol";
import "./GMSMarket.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";

contract GMSNFT is ERC721 {
    GMSAccessControl public accessControl;
    GMSModels public models;
    address public market;
    uint256 private _tokenCounter;

    mapping(uint256 => uint256) private _tokenToCollection;

    modifier onlyAdmin() {
        if (!accessControl.isAdmin(msg.sender)) {
            revert GMSErrors.Unauthorized();
        }
        _;
    }

    modifier onlyMarket() {
        if (market != msg.sender) {
            revert GMSErrors.Unauthorized();
        }
        _;
    }

    constructor(
        address _accessControl,
        address _market,
        address _models
    ) ERC721("GMS NFT", "GMS") {
        accessControl = GMSAccessControl(_accessControl);
        models = GMSModels(_models);
        market = _market;
    }

    function mint(
        address buyer,
        uint256 collectionId
    ) external onlyMarket returns (uint256) {
        _tokenCounter++;
        _mint(buyer, _tokenCounter);
        _tokenToCollection[_tokenCounter] = collectionId;

        return _tokenCounter;
    }

    function tokenURI(
        uint256 tokenId
    ) public view override returns (string memory) {
        uint256 collectionId = _tokenToCollection[tokenId];
        GMSLibrary.Collection memory collection = models.getCollection(
            collectionId
        );
        return collection.uri;
    }

    function getTokenCounter() public view returns (uint256) {
        return _tokenCounter;
    }

    function getTokenCollection(uint256 tokenId) public view returns (uint256) {
        return _tokenToCollection[tokenId];
    }

    function setAccessControl(address _accessControl) external onlyAdmin {
        accessControl = GMSAccessControl(_accessControl);
    }

    function setMarket(address _market) external onlyAdmin {
        market = _market;
    }

    function setModels(address _models) external onlyAdmin {
        models = GMSModels(_models);
    }
}