// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

library GMSLibrary {
    struct Model {
        uint256 modelId;
        string uri;
        address wallet;
        uint256 w3fClaimed;
        uint256 collectionsMinted;
        uint256 totalSales;
        bool active;
    }

    struct Collection {
        uint256 collectionId;
        address modelWallet;
        uint256 modelId;
        uint256 amount;
        uint256 price;
        uint256 soldTokens;
        string uri;
        uint256[] designerIds;
    }

    struct Purchase {
        uint256 collectionId;
        uint256 tokenId;
        address buyer;
        uint256 price;
        uint256 timestamp;
    }
}