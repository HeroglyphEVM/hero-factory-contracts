# Hero Factory Contracts

Hero Factory is a smart contract system for creating and managing tokenized assets on EVM-compatible blockchains. It uses a template factory pattern to deploy various types of tokens and their associated trigger contracts.

## Key Components

### 1. Token Types
- **HeroOFT20**: An ERC20 token with LayerZero cross-chain functionality
- **HeroKey**: An NFT token implementation

### 2. Trigger System
- **HeroTrigger**: Manages time-based token emission for Hero tokens
- **HeroKeyTrigger**: Handles minting logic for HeroKey NFTs

### 3. Recipes
- **TemplateFactory**: Core factory contract that manages template deployment
- **HeroTokenRecipe**: Factory for creating HeroOFT20 tokens and their triggers
- **HeroKeyRecipe**: Factory for creating HeroKey NFTs and their triggers

## Deployment
### Prerequisites

- Node.js and npm installed
- Foundry installed ([Installation Guide](https://book.getfoundry.sh/getting-started/installation))

### 1. Environment Setup

Create a `.env` (see `.env.example`) file with the following variables:

```
ALCHEMY_API_KEY=your_alchemy_api_key
DEPLOYER_PRIVATE_KEY=your_private_key
ETHERSCAN_API_KEY=your_etherscan_api_key
```

### 2. Deployment
The deployment script (`Deploy.s.sol`) is used to deploy the contracts to the target network.

###  LayerZero Configuration

#### Setting lzEndpointID

1. Create a deployment configuration file for your target network in `script/deployedContracts/{chainId}.json`

2. Set the `lzEndpointID` according to the LayerZero official endpoint IDs:
```json
{
  "lzEndpointID": "<chain-specific-id>",
  // ... other configurations
}
```


#### Deploying to Base Sepolia


```bash
npm run deploy-base-sepolia
```

#### Deploying to Optimism Sepolia

```bash
npm run deploy-op-sepolia
```
