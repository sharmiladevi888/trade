import "dotenv/config";
import { ethers } from "hardhat";

async function main() {
  const vault = process.env.BALANCER_VAULT;
  if (!vault) throw new Error("BALANCER_VAULT is required");

  const [deployer] = await ethers.getSigners();
  console.log("Deploying from:", deployer.address);

  const Factory = await ethers.getContractFactory("ProxyFactory");
  const factory = await Factory.deploy();
  await factory.waitForDeployment();

  const Executor = await ethers.getContractFactory("PolymarketBalancerExecutor");
  const executor = await Executor.deploy(vault, deployer.address);
  await executor.waitForDeployment();

  console.log("ProxyFactory:", await factory.getAddress());
  console.log("Executor:", await executor.getAddress());
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
