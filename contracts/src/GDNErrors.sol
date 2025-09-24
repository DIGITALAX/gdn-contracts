// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

contract GDNErrors {
    error Unauthorized();
    error AlreadyExists();
    error CantRemoveSelf();
    error DesignerNotFound();
    error InvalidLength();
    error SoldOut();
    error InsufficientBalance();
    error TransferFailed();
    error CollectionAlreadySold();
    error DesignerHasSales();
}
