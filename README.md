# Chainlink Crowdfunding Smart Contract

A pledge-based crowdfunding smart contract built in Solidity, using Chainlink price feeds to convert ETH contributions into USD-denominated funding goals. Deployed and verified on Sepolia testnet.

# How It Works
	•	Anyone can create a campaign with a USD goal and a deadline.
	•	Contributors fund campaigns in ETH.
	•	After the deadline, if the goal was met (checked via Chainlink’s live ETH/USD price), the creator withdraws the funds.
	•	If the goal was not met, contributors individually claim a full refund.

 # Live Deployment
	•	Network: Sepolia Testnet

 # Tech Stack
	•	Solidity 
	•	Foundry
	•	Chainlink
	•	OpenZeppelin
