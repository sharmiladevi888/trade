export const proxyFactoryAbi = [
  "function predict(address user) view returns (address)",
  "function createProxyFor(address user) returns (address)",
  "function proxyOf(address user) view returns (address)"
];

export const executorAbi = [
  "function startFlashTrade(address[] tokenAddresses, uint256[] amounts, bytes encodedTradeCalls)",
  "function owner() view returns (address)"
];
