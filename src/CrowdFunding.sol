// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

import "./Errors.sol";
import "./Events.sol";
import {PriceConverter} from "./PriceConverter.sol";

contract Crowdfunding is ReentrancyGuard {
    /// @notice Stores information about a crowdfunding campaign
    struct Campaign {
        address creator;
        uint256 goalUsd;
        uint256 amountRaisedEth;
        uint256 deadline;
        bool withdrawn;
        string title;
        string description;
    }

    /// @notice Tracks the total number of campaigns created
    uint256 private s_campaignCounter;

    /// @notice Maps a campaign ID to its campaign details
    mapping(uint256 => Campaign) private s_campaigns;

    /// @notice Tracks how much each user contributed to a campaign
    mapping(uint256 => mapping(address => uint256)) private s_contributions;

    /// @notice Chainlink ETH/USD price feed
    AggregatorV3Interface private immutable i_priceFeed;

    /// @notice Sets the Chainlink ETH/USD price feed address
    /// @param priceFeedAddress Address of the Chainlink price feed
    constructor(address priceFeedAddress) {
        i_priceFeed = AggregatorV3Interface(priceFeedAddress);
    }

    using PriceConverter for uint256;

    /// @notice Creates a new crowdfunding campaign
    /// @param title The title of the campaign
    /// @param description The campaign description
    /// @param goalUsd Funding goal in USD
    /// @param duration Duration of campaign in seconds
    /// @return campaignId The ID of the newly created campaign
    function createCampaign(string memory title, string memory description, uint256 goalUsd, uint256 duration)
        external
        returns (uint256 campaignId)
    {
        if (goalUsd == 0) {
            revert Crowdfunding__GoalMustBeGreaterThanZero();
        }

        if (duration == 0) {
            revert Crowdfunding__DurationMustBeGreaterThanZero();
        }

        s_campaignCounter++;
        campaignId = s_campaignCounter;

        s_campaigns[campaignId] = Campaign({
            creator: msg.sender,
            goalUsd: goalUsd * 1e18,
            amountRaisedEth: 0,
            deadline: block.timestamp + duration,
            withdrawn: false,
            title: title,
            description: description
        });

        emit CampaignCreated(campaignId, msg.sender, goalUsd * 1e18, block.timestamp + duration);

        return campaignId;
    }

    /// @notice Returns campaign information
    /// @param campaignId The campaign ID
    function getCampaign(uint256 campaignId) external view returns (Campaign memory) {
        return s_campaigns[campaignId];
    }

    /// @notice Returns a user's contribution to a campaign
    function getContribution(uint256 campaignId, address contributor) external view returns (uint256) {
        return s_contributions[campaignId][contributor];
    }

    /// @notice Allows users to fund an active campaign
    /// @param campaignId ID of the campaign to fund
    function fundCampaign(uint256 campaignId) external payable {
        Campaign storage campaign = s_campaigns[campaignId];

        if (campaign.creator == address(0)) {
            revert Crowdfunding__CampaignDoesNotExist();
        }

        if (block.timestamp > campaign.deadline) {
            revert Crowdfunding__CampaignEnded();
        }

        if (msg.value == 0) {
            revert Crowdfunding__InvalidFundingAmount();
        }

        campaign.amountRaisedEth += msg.value;

        s_contributions[campaignId][msg.sender] += msg.value;

        emit CampaignFunded(campaignId, msg.sender, msg.value);
    }

    /// @notice Allows a campaign creator to withdraw funds after a successful campaign
    /// @param campaignId ID of the campaign
    function withdrawFunds(uint256 campaignId) external nonReentrant {
        Campaign storage campaign = s_campaigns[campaignId];

        if (campaign.creator == address(0)) {
            revert Crowdfunding__CampaignDoesNotExist();
        }

        if (msg.sender != campaign.creator) {
            revert Crowdfunding__NotCampaignCreator();
        }

        if (block.timestamp < campaign.deadline) {
            revert Crowdfunding__CampaignStillActive();
        }

        uint256 amountRaisedUsd = campaign.amountRaisedEth.getConversionRate(i_priceFeed);

        if (amountRaisedUsd < campaign.goalUsd) {
            revert Crowdfunding__GoalNotReached();
        }

        if (campaign.withdrawn) {
            revert Crowdfunding__FundsAlreadyWithdrawn();
        }

        uint256 amount = campaign.amountRaisedEth;

        campaign.withdrawn = true;

        (bool success,) = payable(campaign.creator).call{value: amount}("");

        if (!success) {
            revert Crowdfunding__TransferFailed();
        }

        emit FundsWithdrawn(campaignId, campaign.creator, amount);
    }

    /// @notice Allows a contributor to reclaim their funds if a campaign failed
    /// @param campaignId ID of the campaign
    function claimRefund(uint256 campaignId) external nonReentrant {
        Campaign storage campaign = s_campaigns[campaignId];

        if (campaign.creator == address(0)) {
            revert Crowdfunding__CampaignDoesNotExist();
        }

        if (block.timestamp < campaign.deadline) {
            revert Crowdfunding__CampaignStillActive();
        }

        uint256 amountRaisedUsd = campaign.amountRaisedEth.getConversionRate(i_priceFeed);

        if (amountRaisedUsd >= campaign.goalUsd) {
            revert Crowdfunding__GoalReached();
        }

        uint256 contributed = s_contributions[campaignId][msg.sender];

        if (contributed == 0) {
            revert Crowdfunding__NoContributionFound();
        }

        s_contributions[campaignId][msg.sender] = 0;

        (bool success,) = payable(msg.sender).call{value: contributed}("");

        if (!success) {
            revert Crowdfunding__TransferFailed();
        }

        emit RefundClaimed(campaignId, msg.sender, contributed);
    }
}
