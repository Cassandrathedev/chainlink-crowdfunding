// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Crowdfunding} from "../src/Crowdfunding.sol";
import "../src/Errors.sol";
import {MockV3Aggregator} from "./mocks/MockV3Aggregator.sol";

contract CrowdfundingTest is Test {
    Crowdfunding crowdfunding;
    MockV3Aggregator mockPriceFeed;

    address OWNER = makeAddr("owner");
    address USER = makeAddr("user");



    function setUp() public {
        vm.prank(OWNER);
        mockPriceFeed = new MockV3Aggregator(2000e8);
        crowdfunding = new Crowdfunding(address(mockPriceFeed));
    }

    function testCreateCampaignReturnsIdOne() public {
        vm.prank(USER);

        uint256 campaignId = crowdfunding.createCampaign(
            "Solar Farm",
            "Renewable energy project",
            5000,
            30 days
        );

        assertEq(campaignId, 1);
    }

    function testRevertIfGoalIsZero() public {
    vm.prank(USER);

    vm.expectRevert(
        Crowdfunding__GoalMustBeGreaterThanZero.selector
    );

    crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        0,
        30 days
    );
}

function testRevertIfDurationIsZero() public {
    vm.prank(USER);

    vm.expectRevert(
        Crowdfunding__DurationMustBeGreaterThanZero.selector
    );

    crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        0
    );
}

function testCampaignCreatorStoredCorrectly() public {
    vm.prank(USER);

    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    Crowdfunding.Campaign memory campaign =
        crowdfunding.getCampaign(campaignId);

    assertEq(campaign.creator, USER);
}

function testCampaignGoalStoredCorrectly() public {
    vm.prank(USER);

    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    Crowdfunding.Campaign memory campaign =
        crowdfunding.getCampaign(campaignId);

    assertEq(campaign.goalUsd, 5000 * 1e18);
}

function testCampaignStartsWithNoFundsRaised() public {
    vm.prank(USER);

    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    Crowdfunding.Campaign memory campaign =
        crowdfunding.getCampaign(campaignId);

    assertEq(campaign.amountRaisedEth, 0);
}

function testFundCampaign() public {
    vm.prank(USER);

    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.deal(USER, 10 ether);

    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);

    uint256 contribution =
        crowdfunding.getContribution(
            campaignId,
            USER
        );

    assertEq(contribution, 1 ether);
}

function testRevertIfFundingAmountIsZero() public {
    vm.prank(USER);

    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.expectRevert(
        Crowdfunding__InvalidFundingAmount.selector
    );

    vm.prank(USER);
    crowdfunding.fundCampaign{value: 0}(campaignId);
}

function testRevertIfCampaignDoesNotExist() public {
    vm.deal(USER, 1 ether);

    vm.expectRevert(
        Crowdfunding__CampaignDoesNotExist.selector
    );

    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(999);
}

function testRevertIfCampaignEnded() public {
    vm.prank(USER);

    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.warp(block.timestamp + 31 days);

    vm.deal(USER, 1 ether);

    vm.expectRevert(
        Crowdfunding__CampaignEnded.selector
    );

    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);
}

function testCampaignBalanceUpdatesAfterFunding() public {
    vm.prank(USER);

    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.deal(USER, 1 ether);

    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);

    Crowdfunding.Campaign memory campaign =
        crowdfunding.getCampaign(campaignId);

    assertEq(campaign.amountRaisedEth, 1 ether);
}

function testClaimRefundSucceedsWhenGoalNotReached() public {
    vm.prank(USER);
    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.deal(USER, 1 ether);
    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);

    vm.warp(block.timestamp + 31 days);
    mockPriceFeed.updateAnswer(2000e8);

    uint256 balanceBefore = USER.balance;

    vm.prank(USER);
    crowdfunding.claimRefund(campaignId);

    assertEq(USER.balance, balanceBefore + 1 ether);
    assertEq(crowdfunding.getContribution(campaignId, USER), 0);
}

function testRevertRefundIfCampaignStillActive() public {
    vm.prank(USER);
    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.deal(USER, 1 ether);
    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);

    vm.expectRevert(Crowdfunding__CampaignStillActive.selector);
    vm.prank(USER);
    crowdfunding.claimRefund(campaignId);
}

function testRevertRefundIfGoalReached() public {
    vm.prank(USER);
    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        1, // tiny goal, easy to hit
        30 days
    );

    vm.deal(USER, 1 ether);
    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);

    vm.warp(block.timestamp + 31 days);
    mockPriceFeed.updateAnswer(2000e8);
    vm.expectRevert(Crowdfunding__GoalReached.selector);
    vm.prank(USER);
    crowdfunding.claimRefund(campaignId);
}

function testRevertRefundIfNoContribution() public {
    vm.prank(USER);
    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.warp(block.timestamp + 31 days);
    mockPriceFeed.updateAnswer(2000e8);
    vm.expectRevert(Crowdfunding__NoContributionFound.selector);
    vm.prank(USER);
    crowdfunding.claimRefund(campaignId);
}

function testRevertRefundIfCampaignDoesNotExist() public {
    vm.expectRevert(Crowdfunding__CampaignDoesNotExist.selector);
    vm.prank(USER);
    crowdfunding.claimRefund(999);
}

function testRevertRefundOnDoubleClaim() public {
    vm.prank(USER);
    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.deal(USER, 1 ether);
    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);

    vm.warp(block.timestamp + 31 days);
    mockPriceFeed.updateAnswer(2000e8);
    vm.prank(USER);
    crowdfunding.claimRefund(campaignId);

    vm.expectRevert(Crowdfunding__NoContributionFound.selector);
    vm.prank(USER);
    crowdfunding.claimRefund(campaignId);
}

function testRevertIfPriceFeedIsStale() public {
    vm.prank(USER);
    uint256 campaignId = crowdfunding.createCampaign(
        "Solar Farm",
        "Renewable energy project",
        5000,
        30 days
    );

    vm.deal(USER, 1 ether);
    vm.prank(USER);
    crowdfunding.fundCampaign{value: 1 ether}(campaignId);

    // move past the campaign deadline
    vm.warp(block.timestamp + 31 days);

    // now make the price feed's last update look older than your 3-hour threshold
    mockPriceFeed.setUpdatedAt(block.timestamp - 4 hours);

    vm.expectRevert(Crowdfunding__StalePriceFeed.selector);
    vm.prank(USER);
    crowdfunding.withdrawFunds(campaignId);
}
}