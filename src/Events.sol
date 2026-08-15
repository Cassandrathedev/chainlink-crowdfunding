// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

event CampaignCreated(
    uint256 indexed campaignId,
    address indexed creator,
    uint256 goalUsd,
    uint256 deadline
);

event CampaignFunded(
    uint256 indexed campaignId,
    address indexed contributor,
    uint256 amount
);

event FundsWithdrawn(
    uint256 indexed campaignId,
    address indexed creator,
    uint256 amount
);

event RefundClaimed(
    uint256 indexed campaignId,
    address indexed contributor,
    uint256 amount
);