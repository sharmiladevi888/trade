# Polymarket x Balancer Vault Trade Executor (Starter)

This repository contains a working starter implementation for a dApp that:

- Connects a crypto wallet in the browser.
- Creates (or predicts) a per-user proxy address.
- Uses a Solidity executor that can request a Balancer Vault flash loan.
- Executes arbitrary polymarket trade calls in the flash-loan callback.
- Repays the Balancer Vault in the same transaction.

> ⚠️ Important: Polymarket integrations require exact exchange contract addresses, market token addresses, and calldata formats for each network. This project provides the full plumbing and a secure architecture pattern, with configurable trade calldata for real deployment.

## Project structure

- `contracts/` Solidity contracts (`ProxyFactory`, `PolymarketBalancerExecutor`)
- `scripts/` Deployment script
- `server/` Express backend for proxy lifecycle + trade orchestration
- `web/` Front-end wallet UI

## Quick start

1. Install dependencies:

```bash
npm install
```

2. Configure environment:

```bash
cp .env.example .env
```

Fill `.env` with your RPC URL, deployer private key, deployed contract addresses, and Balancer Vault address.

3. Compile contracts:

```bash
npm run compile
```

4. Run backend:

```bash
npm run server
```

5. Run frontend:

```bash
npm run web
```

Open `http://localhost:5173`.

## Production notes

- Add strict server-side authorization and signed-intent flow.
- Validate polymarket calldata against allowlists.
- Add slippage checks and min-profit guarantees before repayment.
- Add indexer/state monitoring for settlement and risk control.
