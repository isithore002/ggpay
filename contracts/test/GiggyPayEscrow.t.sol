// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {GiggyPayEscrow} from "../src/GiggyPayEscrow.sol";
import {IGiggyPay} from "../src/interfaces/IGiggyPay.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title MockUSDC
 * @notice Simple mock ERC20 for testing
 */
contract MockUSDC is IERC20 {
    string public constant name = "USD Coin";
    string public constant symbol = "USDC";
    uint8 public constant decimals = 6;
    
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    uint256 private _totalSupply;

    function mint(address to, uint256 amount) external {
        _balances[to] += amount;
        _totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }

    function totalSupply() external view override returns (uint256) { return _totalSupply; }
    function balanceOf(address account) external view override returns (uint256) { return _balances[account]; }
    function allowance(address owner, address spender) external view override returns (uint256) { return _allowances[owner][spender]; }
    
    function transfer(address to, uint256 amount) external override returns (bool) {
        _balances[msg.sender] -= amount;
        _balances[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external override returns (bool) {
        _allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external override returns (bool) {
        _allowances[from][msg.sender] -= amount;
        _balances[from] -= amount;
        _balances[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}

/**
 * @title GiggyPayEscrowTest
 * @notice Test suite for GiggyPayEscrow contract
 */
contract GiggyPayEscrowTest is Test {
    GiggyPayEscrow public escrow;
    MockUSDC public usdc;
    
    address public client = makeAddr("client");
    address public freelancer = makeAddr("freelancer");
    
    uint256 constant INVOICE_AMOUNT = 1000 * 1e6; // 1000 USDC

    function setUp() public {
        usdc = new MockUSDC();
        escrow = new GiggyPayEscrow(address(usdc));
        
        // Fund client with USDC
        usdc.mint(client, 10000 * 1e6);
    }

    function test_CreateInvoice() public {
        string[] memory milestones = new string[](3);
        milestones[0] = "Design mockups";
        milestones[1] = "Frontend implementation";
        milestones[2] = "Backend integration";

        vm.prank(client);
        uint256 invoiceId = escrow.createInvoice(
            freelancer,
            "alice.eth",
            INVOICE_AMOUNT,
            milestones
        );

        assertEq(invoiceId, 1);
        
        IGiggyPay.Invoice memory invoice = escrow.getInvoice(invoiceId);
        assertEq(invoice.client, client);
        assertEq(invoice.freelancer, freelancer);
        assertEq(invoice.totalAmount, INVOICE_AMOUNT);
        assertEq(invoice.numberOfMilestones, 3);
    }

    function test_DepositAndApproveMilestone() public {
        // Create invoice
        string[] memory milestones = new string[](2);
        milestones[0] = "Milestone 1";
        milestones[1] = "Milestone 2";

        vm.prank(client);
        uint256 invoiceId = escrow.createInvoice(freelancer, "alice.eth", INVOICE_AMOUNT, milestones);

        // Approve USDC
        vm.prank(client);
        usdc.approve(address(escrow), INVOICE_AMOUNT);

        // Deposit
        vm.prank(client);
        escrow.deposit(invoiceId);

        // Freelancer submits milestone
        vm.prank(freelancer);
        escrow.submitMilestone(invoiceId, 0);

        // Client approves milestone
        uint256 freelancerBalBefore = usdc.balanceOf(freelancer);
        
        vm.prank(client);
        escrow.approveMilestone(invoiceId, 0);

        uint256 freelancerBalAfter = usdc.balanceOf(freelancer);
        assertEq(freelancerBalAfter - freelancerBalBefore, 500 * 1e6); // Half of 1000 USDC
    }

    function test_SendTip() public {
        string[] memory milestones = new string[](1);
        milestones[0] = "Work";

        vm.prank(client);
        uint256 invoiceId = escrow.createInvoice(freelancer, "alice.eth", INVOICE_AMOUNT, milestones);

        vm.prank(client);
        usdc.approve(address(escrow), INVOICE_AMOUNT);

        vm.prank(client);
        escrow.deposit(invoiceId);

        // Send tip
        uint256 tipAmount = 50 * 1e6;
        vm.prank(client);
        usdc.approve(address(escrow), tipAmount);

        uint256 freelancerBalBefore = usdc.balanceOf(freelancer);
        
        vm.prank(client);
        escrow.sendTip(invoiceId, tipAmount);

        uint256 freelancerBalAfter = usdc.balanceOf(freelancer);
        assertEq(freelancerBalAfter - freelancerBalBefore, tipAmount);
    }

    function test_CancelByClient() public {
        string[] memory milestones = new string[](2);
        milestones[0] = "Milestone 1";
        milestones[1] = "Milestone 2";

        vm.prank(client);
        uint256 invoiceId = escrow.createInvoice(freelancer, "alice.eth", INVOICE_AMOUNT, milestones);

        vm.prank(client);
        usdc.approve(address(escrow), INVOICE_AMOUNT);

        vm.prank(client);
        escrow.deposit(invoiceId);

        // Freelancer submits and client approves first milestone
        vm.prank(freelancer);
        escrow.submitMilestone(invoiceId, 0);

        vm.prank(client);
        escrow.approveMilestone(invoiceId, 0);

        // Client cancels - should get back remaining funds
        uint256 clientBalBefore = usdc.balanceOf(client);
        
        vm.prank(client);
        escrow.cancelByClient(invoiceId);

        uint256 clientBalAfter = usdc.balanceOf(client);
        assertEq(clientBalAfter - clientBalBefore, 500 * 1e6); // Half of 1000 USDC refunded
    }
}
