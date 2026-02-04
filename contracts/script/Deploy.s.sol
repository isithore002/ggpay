// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {GiggyPayEscrow} from "../src/GiggyPayEscrow.sol";

/**
 * @title Deploy
 * @notice Deployment script for GiggyPayEscrow contract
 * @dev Run with: forge script script/Deploy.s.sol --rpc-url <RPC_URL> --private-key <PRIVATE_KEY> --broadcast
 */
contract Deploy is Script {
    // Base Sepolia USDC address
    address constant BASE_SEPOLIA_USDC = 0x036CbD53842c5426634e7929541eC2318f3dCF7e;
    
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        GiggyPayEscrow escrow = new GiggyPayEscrow(BASE_SEPOLIA_USDC);
        
        console.log("GiggyPayEscrow deployed to:", address(escrow));
        console.log("Payment token (USDC):", BASE_SEPOLIA_USDC);
        
        vm.stopBroadcast();
    }
}
