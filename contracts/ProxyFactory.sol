// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract UserProxy {
    address public immutable owner;

    error NotOwner();
    error CallFailed();

    constructor(address _owner) {
        owner = _owner;
    }

    function execute(address target, uint256 value, bytes calldata data) external returns (bytes memory) {
        if (msg.sender != owner) revert NotOwner();
        (bool ok, bytes memory result) = target.call{value: value}(data);
        if (!ok) revert CallFailed();
        return result;
    }

    receive() external payable {}
}

contract ProxyFactory {
    mapping(address => address) public proxyOf;

    event ProxyCreated(address indexed user, address proxy);

    function predict(address user) public view returns (address predicted) {
        if (proxyOf[user] != address(0)) {
            return proxyOf[user];
        }
        bytes32 salt = keccak256(abi.encodePacked(user));
        bytes memory bytecode = abi.encodePacked(type(UserProxy).creationCode, abi.encode(user));
        bytes32 hash = keccak256(
            abi.encodePacked(bytes1(0xff), address(this), salt, keccak256(bytecode))
        );
        predicted = address(uint160(uint256(hash)));
    }

    function createProxy() external returns (address proxy) {
        return createProxyFor(msg.sender);
    }

    function createProxyFor(address user) public returns (address proxy) {
        proxy = proxyOf[user];
        if (proxy != address(0)) {
            return proxy;
        }
        bytes32 salt = keccak256(abi.encodePacked(user));
        proxy = address(new UserProxy{salt: salt}(user));
        proxyOf[user] = proxy;
        emit ProxyCreated(user, proxy);
    }
}
