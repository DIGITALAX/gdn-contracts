// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

contract GDNLibrary {
    struct Designer {
        address wallet;
        uint256 w3fReceived;
        uint256 lastActivity;
        uint256 totalSales;
        uint256 uniqueBuyers;
        string uri;
    }

    struct Drop {
        address designer;
        string uri;
        uint256[] collections;
    }

    struct Collection {
        address designer;
        uint256 dropId;
        uint256 edition;
        uint256 price;
        string uri;
        uint256[] tokenIds;
    }

    struct Purchase {
        address buyer;
        uint256 collectionId;
        uint256 amount;
        uint256[] tokenIds;
    }

    struct CreateCollectionParams {
        uint256 edition;
        uint256 price;
        string uri;
    }
}
