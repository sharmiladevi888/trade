import "dotenv/config";
import express from "express";
import { ethers } from "ethers";
import { executorAbi, proxyFactoryAbi } from "./abi.js";

const app = express();
app.use(express.json());

const rpcUrl = process.env.RPC_URL;
const privateKey = process.env.DEPLOYER_PRIVATE_KEY;
const proxyFactoryAddress = process.env.PROXY_FACTORY_ADDRESS;
const executorAddress = process.env.EXECUTOR_ADDRESS;

if (!rpcUrl || !privateKey || !proxyFactoryAddress || !executorAddress) {
  console.error("Missing required env values. Check .env.example");
  process.exit(1);
}

const provider = new ethers.JsonRpcProvider(rpcUrl);
const signer = new ethers.Wallet(privateKey, provider);

const proxyFactory = new ethers.Contract(proxyFactoryAddress, proxyFactoryAbi, signer);
const executor = new ethers.Contract(executorAddress, executorAbi, signer);

app.get("/api/health", async (_req, res) => {
  const block = await provider.getBlockNumber();
  res.json({ ok: true, block, signer: signer.address });
});

app.get("/api/proxy/:user", async (req, res) => {
  try {
    const user = ethers.getAddress(req.params.user);
    const predicted = await proxyFactory.predict(user);
    const existing = await proxyFactory.proxyOf(user);
    res.json({ user, predicted, existing });
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

app.post("/api/proxy/create", async (req, res) => {
  try {
    const user = ethers.getAddress(req.body.user);
    const tx = await proxyFactory.createProxyFor(user);
    const receipt = await tx.wait();
    const proxy = await proxyFactory.proxyOf(user);
    res.json({ user, proxy, txHash: receipt.hash });
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

app.post("/api/trade/flash", async (req, res) => {
  try {
    const { tokens, amounts, tradeCalls } = req.body;
    if (!Array.isArray(tokens) || !Array.isArray(amounts) || !Array.isArray(tradeCalls)) {
      throw new Error("tokens, amounts, and tradeCalls arrays are required");
    }

    const sanitizedTokens = tokens.map((t) => ethers.getAddress(t));
    const sanitizedAmounts = amounts.map((a) => BigInt(a).toString());

    const encoder = ethers.AbiCoder.defaultAbiCoder();
    const encodedTradeCalls = encoder.encode(
      ["tuple(address target,uint256 value,bytes data)[]"],
      [
        tradeCalls.map((c) => ({
          target: ethers.getAddress(c.target),
          value: BigInt(c.value || 0),
          data: c.data
        }))
      ]
    );

    const tx = await executor.startFlashTrade(sanitizedTokens, sanitizedAmounts, encodedTradeCalls);
    const receipt = await tx.wait();
    res.json({ txHash: receipt.hash });
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

const port = Number(process.env.SERVER_PORT || 3001);
app.listen(port, () => {
  console.log(`Backend running at http://localhost:${port}`);
});
