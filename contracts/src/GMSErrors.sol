// SPDX-License-Identifier: UNLICENSE

pragma solidity ^0.8.28;

library GMSErrors {
    error Unauthorized();
    error InvalidAmount();
    error InvalidPrice();
    error InvalidAddress();
    error AlreadyExists();
    error DoesNotExist();
    error InsufficientBalance();
    error TransferFailed();
    error InvalidCollection();
    error InvalidTokenId();
    error NotOwner();
    error CantRemoveSelf();
    error InvalidDesignerList();
    error NoDesignersSpecified();
    error DesignerNotFound();
    error InvalidModelId();
    error ModelNotActive();
    error CollectionSoldOut();
    error InvalidURI();
}