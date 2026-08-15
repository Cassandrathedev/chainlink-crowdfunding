// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract MockV3Aggregator {
    int256 private s_answer;
    uint256 private s_updatedAt;

    constructor(int256 initialAnswer) {
        s_answer = initialAnswer;
        s_updatedAt = block.timestamp;
    }

    function updateAnswer(int256 newAnswer) external {
        s_answer = newAnswer;
        s_updatedAt = block.timestamp;
    }

    function setUpdatedAt(uint256 updatedAt) external {
        s_updatedAt = updatedAt;
    }

    function latestRoundData()
        external
        view
        returns (
            uint80,
            int256,
            uint256,
            uint256,
            uint80
        )
    {
        return (
            0,
            s_answer,
            0,
            s_updatedAt,
            0
        );
    }
}