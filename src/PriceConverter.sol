// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AggregatorV3Interface} from
    "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

import "./Errors.sol";

library PriceConverter {
   function getPrice(
    AggregatorV3Interface priceFeed
) internal view returns (uint256) {
    (, int256 answer,, uint256 updatedAt,) = priceFeed.latestRoundData();

    if (answer <= 0) {
        revert Crowdfunding__InvalidPriceFeedAnswer();
    }

    if (block.timestamp - updatedAt > 3 hours) {
        revert Crowdfunding__StalePriceFeed();
    }

    return uint256(answer) * 1e10;
}

    /// @notice Converts an ETH amount into USD
    function getConversionRate(
        uint256 ethAmount,
        AggregatorV3Interface priceFeed
    ) internal view returns (uint256) {
        uint256 ethPrice = getPrice(priceFeed);

// ethPrice has 18 decimals
// ethAmount has 18 decimals
// divide by 1e18 to keep the result at 18 decimals
        uint256 ethAmountInUsd =
            (ethPrice * ethAmount) / 1e18;

        return ethAmountInUsd;
    }
}