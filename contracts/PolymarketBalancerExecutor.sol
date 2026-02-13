// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
}

interface IFlashLoanRecipient {
    function receiveFlashLoan(
        IERC20[] memory tokens,
        uint256[] memory amounts,
        uint256[] memory feeAmounts,
        bytes memory userData
    ) external;
}

interface IBalancerVault {
    function flashLoan(
        IFlashLoanRecipient recipient,
        IERC20[] memory tokens,
        uint256[] memory amounts,
        bytes memory userData
    ) external;
}

contract PolymarketBalancerExecutor is IFlashLoanRecipient {
    struct TradeCall {
        address target;
        uint256 value;
        bytes data;
    }

    error NotOwner();
    error InvalidVaultCaller();
    error InvalidArrayLengths();
    error TradeCallFailed(uint256 index);
    error LoanNotRepaid(address token, uint256 required, uint256 available);

    address public owner;
    IBalancerVault public immutable vault;

    event FlashTradeExecuted(address indexed initiator, address[] tokens, uint256[] amounts);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    constructor(address _vault, address _owner) {
        vault = IBalancerVault(_vault);
        owner = _owner;
    }

    function setOwner(address newOwner) external onlyOwner {
        owner = newOwner;
    }

    function startFlashTrade(
        address[] calldata tokenAddresses,
        uint256[] calldata amounts,
        bytes calldata encodedTradeCalls
    ) external onlyOwner {
        if (tokenAddresses.length != amounts.length) revert InvalidArrayLengths();

        IERC20[] memory tokens = new IERC20[](tokenAddresses.length);
        for (uint256 i = 0; i < tokenAddresses.length; i++) {
            tokens[i] = IERC20(tokenAddresses[i]);
        }

        vault.flashLoan(this, tokens, amounts, encodedTradeCalls);

        emit FlashTradeExecuted(msg.sender, tokenAddresses, amounts);
    }

    function receiveFlashLoan(
        IERC20[] memory tokens,
        uint256[] memory amounts,
        uint256[] memory feeAmounts,
        bytes memory userData
    ) external override {
        if (msg.sender != address(vault)) revert InvalidVaultCaller();

        TradeCall[] memory calls = abi.decode(userData, (TradeCall[]));

        for (uint256 i = 0; i < calls.length; i++) {
            (bool ok, ) = calls[i].target.call{value: calls[i].value}(calls[i].data);
            if (!ok) revert TradeCallFailed(i);
        }

        for (uint256 i = 0; i < tokens.length; i++) {
            uint256 repay = amounts[i] + feeAmounts[i];
            uint256 bal = tokens[i].balanceOf(address(this));
            if (bal < repay) {
                revert LoanNotRepaid(address(tokens[i]), repay, bal);
            }
            tokens[i].transfer(address(vault), repay);
        }
    }

    receive() external payable {}
}
