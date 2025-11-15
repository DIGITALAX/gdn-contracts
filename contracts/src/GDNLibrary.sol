// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

contract GDNLibrary {
    struct Designer {
        uint256 w3fReceived;
        uint256 lastActivity;
        uint256 totalSales;
        uint256 uniqueBuyers;
        string uri;
        uint256[] dropIds;
    }

    struct Drop {
        uint256 designerId;
        string uri;
        uint256[] collections;
    }

    struct Collection {
        uint256 designerId;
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
        string fulfillmentData;
        uint256[] tokenIds;
    }

    struct CreateCollectionParams {
        uint256 edition;
        uint256 price;
        string uri;
    }
}
