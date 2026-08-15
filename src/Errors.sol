// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

error Crowdfunding__GoalMustBeGreaterThanZero();
error Crowdfunding__DurationMustBeGreaterThanZero();
error Crowdfunding__CampaignDoesNotExist();
error Crowdfunding__CampaignEnded();
error Crowdfunding__CampaignStillActive();
error Crowdfunding__GoalNotReached();
error Crowdfunding__GoalReached();
error Crowdfunding__NotCampaignCreator();
error Crowdfunding__NoContributionFound();
error Crowdfunding__TransferFailed();
error Crowdfunding__InvalidFundingAmount();
error Crowdfunding__FundsAlreadyWithdrawn();
error Crowdfunding__InvalidPriceFeedAnswer();
error Crowdfunding__StalePriceFeed();