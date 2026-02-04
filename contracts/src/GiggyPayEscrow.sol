// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IGiggyPay} from "./interfaces/IGiggyPay.sol";

/**
 * @title GiggyPayEscrow
 * @notice Milestone-based escrow contract for freelancer payments
 * @dev Uses USDC as payment token. Supports milestone-based releases, tips, and cancellations.
 */
contract GiggyPayEscrow is IGiggyPay, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ============ State Variables ============

    IERC20 public immutable paymentToken;
    
    uint256 private _nextInvoiceId;
    
    // invoiceId => Invoice data
    mapping(uint256 => Invoice) private _invoices;
    
    // invoiceId => milestoneIndex => Milestone data
    mapping(uint256 => mapping(uint256 => Milestone)) private _milestones;
    
    // client address => array of invoice IDs
    mapping(address => uint256[]) private _clientInvoices;
    
    // freelancer address => array of invoice IDs
    mapping(address => uint256[]) private _freelancerInvoices;

    // ============ Constructor ============

    /**
     * @notice Creates a new GiggyPayEscrow contract
     * @param _paymentToken Address of the USDC token contract
     */
    constructor(address _paymentToken) {
        require(_paymentToken != address(0), "Invalid token address");
        paymentToken = IERC20(_paymentToken);
        _nextInvoiceId = 1;
    }

    // ============ Modifiers ============

    modifier onlyClient(uint256 invoiceId) {
        require(_invoices[invoiceId].client == msg.sender, "Not the client");
        _;
    }

    modifier onlyFreelancer(uint256 invoiceId) {
        require(_invoices[invoiceId].freelancer == msg.sender, "Not the freelancer");
        _;
    }

    modifier invoiceExists(uint256 invoiceId) {
        require(_invoices[invoiceId].id != 0, "Invoice does not exist");
        _;
    }

    modifier invoiceActive(uint256 invoiceId) {
        require(_invoices[invoiceId].status == InvoiceStatus.Active, "Invoice not active");
        _;
    }

    // ============ External Functions ============

    /**
     * @notice Creates a new invoice with specified milestones
     * @param freelancer Address of the freelancer
     * @param freelancerENS ENS name of the freelancer (for display purposes)
     * @param totalAmount Total amount in USDC (with decimals)
     * @param milestoneDescriptions Array of milestone descriptions
     * @return invoiceId The ID of the created invoice
     */
    function createInvoice(
        address freelancer,
        string calldata freelancerENS,
        uint256 totalAmount,
        string[] calldata milestoneDescriptions
    ) external override returns (uint256 invoiceId) {
        require(freelancer != address(0), "Invalid freelancer address");
        require(freelancer != msg.sender, "Cannot create invoice for self");
        require(totalAmount > 0, "Amount must be greater than 0");
        require(milestoneDescriptions.length > 0, "Must have at least one milestone");
        require(milestoneDescriptions.length <= 20, "Too many milestones");

        invoiceId = _nextInvoiceId++;
        
        uint256 milestoneAmount = totalAmount / milestoneDescriptions.length;
        uint256 lastMilestoneAmount = totalAmount - (milestoneAmount * (milestoneDescriptions.length - 1));

        _invoices[invoiceId] = Invoice({
            id: invoiceId,
            client: msg.sender,
            freelancer: freelancer,
            freelancerENS: freelancerENS,
            totalAmount: totalAmount,
            depositedAmount: 0,
            releasedAmount: 0,
            numberOfMilestones: milestoneDescriptions.length,
            status: InvoiceStatus.Active,
            createdAt: block.timestamp,
            updatedAt: block.timestamp
        });

        // Create milestones
        for (uint256 i = 0; i < milestoneDescriptions.length; i++) {
            uint256 amount = (i == milestoneDescriptions.length - 1) ? lastMilestoneAmount : milestoneAmount;
            _milestones[invoiceId][i] = Milestone({
                description: milestoneDescriptions[i],
                amount: amount,
                status: MilestoneStatus.Pending
            });
        }

        _clientInvoices[msg.sender].push(invoiceId);
        _freelancerInvoices[freelancer].push(invoiceId);

        emit InvoiceCreated(
            invoiceId,
            msg.sender,
            freelancer,
            freelancerENS,
            totalAmount,
            milestoneDescriptions.length
        );
    }

    /**
     * @notice Deposits the full invoice amount into escrow
     * @param invoiceId The ID of the invoice to fund
     */
    function deposit(uint256 invoiceId) 
        external 
        override 
        nonReentrant 
        invoiceExists(invoiceId) 
        onlyClient(invoiceId) 
        invoiceActive(invoiceId) 
    {
        Invoice storage invoice = _invoices[invoiceId];
        require(invoice.depositedAmount == 0, "Already funded");

        paymentToken.safeTransferFrom(msg.sender, address(this), invoice.totalAmount);
        invoice.depositedAmount = invoice.totalAmount;
        invoice.updatedAt = block.timestamp;

        emit InvoiceFunded(invoiceId, msg.sender, invoice.totalAmount);
    }

    /**
     * @notice Freelancer submits a completed milestone for approval
     * @param invoiceId The ID of the invoice
     * @param milestoneIndex The index of the milestone to submit
     */
    function submitMilestone(uint256 invoiceId, uint256 milestoneIndex) 
        external 
        override 
        invoiceExists(invoiceId) 
        onlyFreelancer(invoiceId) 
        invoiceActive(invoiceId) 
    {
        Invoice storage invoice = _invoices[invoiceId];
        require(invoice.depositedAmount > 0, "Invoice not funded");
        require(milestoneIndex < invoice.numberOfMilestones, "Invalid milestone index");
        
        Milestone storage milestone = _milestones[invoiceId][milestoneIndex];
        require(milestone.status == MilestoneStatus.Pending, "Milestone not pending");

        milestone.status = MilestoneStatus.Submitted;
        invoice.updatedAt = block.timestamp;

        emit MilestoneSubmitted(invoiceId, milestoneIndex, msg.sender);
    }

    /**
     * @notice Client approves a submitted milestone and releases payment
     * @param invoiceId The ID of the invoice
     * @param milestoneIndex The index of the milestone to approve
     */
    function approveMilestone(uint256 invoiceId, uint256 milestoneIndex) 
        external 
        override 
        nonReentrant 
        invoiceExists(invoiceId) 
        onlyClient(invoiceId) 
        invoiceActive(invoiceId) 
    {
        Invoice storage invoice = _invoices[invoiceId];
        require(milestoneIndex < invoice.numberOfMilestones, "Invalid milestone index");
        
        Milestone storage milestone = _milestones[invoiceId][milestoneIndex];
        require(milestone.status == MilestoneStatus.Submitted, "Milestone not submitted");

        milestone.status = MilestoneStatus.Approved;
        
        // Release payment
        uint256 paymentAmount = milestone.amount;
        invoice.releasedAmount += paymentAmount;
        invoice.updatedAt = block.timestamp;

        paymentToken.safeTransfer(invoice.freelancer, paymentAmount);

        emit MilestoneApproved(invoiceId, milestoneIndex, msg.sender, paymentAmount);
        emit PaymentReleased(invoiceId, invoice.freelancer, paymentAmount);

        // Check if all milestones are completed
        if (invoice.releasedAmount >= invoice.totalAmount) {
            invoice.status = InvoiceStatus.Completed;
        }
    }

    /**
     * @notice Client sends a tip to the freelancer
     * @param invoiceId The ID of the invoice
     * @param amount The tip amount in USDC
     */
    function sendTip(uint256 invoiceId, uint256 amount) 
        external 
        override 
        nonReentrant 
        invoiceExists(invoiceId) 
        onlyClient(invoiceId) 
    {
        require(amount > 0, "Tip must be greater than 0");
        Invoice storage invoice = _invoices[invoiceId];
        require(
            invoice.status == InvoiceStatus.Active || invoice.status == InvoiceStatus.Completed,
            "Cannot tip on cancelled invoice"
        );

        paymentToken.safeTransferFrom(msg.sender, invoice.freelancer, amount);
        invoice.updatedAt = block.timestamp;

        emit TipSent(invoiceId, msg.sender, invoice.freelancer, amount);
    }

    /**
     * @notice Client cancels the invoice and gets refund for unreleased funds
     * @param invoiceId The ID of the invoice to cancel
     */
    function cancelByClient(uint256 invoiceId) 
        external 
        override 
        nonReentrant 
        invoiceExists(invoiceId) 
        onlyClient(invoiceId) 
        invoiceActive(invoiceId) 
    {
        Invoice storage invoice = _invoices[invoiceId];
        
        uint256 refundAmount = invoice.depositedAmount - invoice.releasedAmount;
        invoice.status = InvoiceStatus.CancelledByClient;
        invoice.updatedAt = block.timestamp;

        // Mark all pending milestones as cancelled
        for (uint256 i = 0; i < invoice.numberOfMilestones; i++) {
            if (_milestones[invoiceId][i].status == MilestoneStatus.Pending ||
                _milestones[invoiceId][i].status == MilestoneStatus.Submitted) {
                _milestones[invoiceId][i].status = MilestoneStatus.Cancelled;
            }
        }

        if (refundAmount > 0) {
            paymentToken.safeTransfer(msg.sender, refundAmount);
        }

        emit InvoiceCancelledByClient(invoiceId, msg.sender, refundAmount);
    }

    /**
     * @notice Freelancer cancels the invoice (forfeits pending milestones)
     * @param invoiceId The ID of the invoice to cancel
     */
    function cancelByFreelancer(uint256 invoiceId) 
        external 
        override 
        invoiceExists(invoiceId) 
        onlyFreelancer(invoiceId) 
        invoiceActive(invoiceId) 
    {
        Invoice storage invoice = _invoices[invoiceId];
        invoice.status = InvoiceStatus.CancelledByFreelancer;
        invoice.updatedAt = block.timestamp;

        // Mark all pending milestones as cancelled
        for (uint256 i = 0; i < invoice.numberOfMilestones; i++) {
            if (_milestones[invoiceId][i].status == MilestoneStatus.Pending ||
                _milestones[invoiceId][i].status == MilestoneStatus.Submitted) {
                _milestones[invoiceId][i].status = MilestoneStatus.Cancelled;
            }
        }

        emit InvoiceCancelledByFreelancer(invoiceId, msg.sender);
    }

    // ============ View Functions ============

    /**
     * @notice Gets invoice details
     * @param invoiceId The ID of the invoice
     * @return The Invoice struct
     */
    function getInvoice(uint256 invoiceId) 
        external 
        view 
        override 
        invoiceExists(invoiceId) 
        returns (Invoice memory) 
    {
        return _invoices[invoiceId];
    }

    /**
     * @notice Gets a specific milestone
     * @param invoiceId The ID of the invoice
     * @param milestoneIndex The index of the milestone
     * @return The Milestone struct
     */
    function getMilestone(uint256 invoiceId, uint256 milestoneIndex) 
        external 
        view 
        override 
        invoiceExists(invoiceId) 
        returns (Milestone memory) 
    {
        require(milestoneIndex < _invoices[invoiceId].numberOfMilestones, "Invalid milestone index");
        return _milestones[invoiceId][milestoneIndex];
    }

    /**
     * @notice Gets all milestones for an invoice
     * @param invoiceId The ID of the invoice
     * @return Array of Milestone structs
     */
    function getMilestones(uint256 invoiceId) 
        external 
        view 
        override 
        invoiceExists(invoiceId) 
        returns (Milestone[] memory) 
    {
        uint256 numMilestones = _invoices[invoiceId].numberOfMilestones;
        Milestone[] memory milestones = new Milestone[](numMilestones);
        
        for (uint256 i = 0; i < numMilestones; i++) {
            milestones[i] = _milestones[invoiceId][i];
        }
        
        return milestones;
    }

    /**
     * @notice Gets all invoice IDs for a client
     * @param client The client address
     * @return Array of invoice IDs
     */
    function getClientInvoices(address client) 
        external 
        view 
        override 
        returns (uint256[] memory) 
    {
        return _clientInvoices[client];
    }

    /**
     * @notice Gets all invoice IDs for a freelancer
     * @param freelancer The freelancer address
     * @return Array of invoice IDs
     */
    function getFreelancerInvoices(address freelancer) 
        external 
        view 
        override 
        returns (uint256[] memory) 
    {
        return _freelancerInvoices[freelancer];
    }

    /**
     * @notice Gets the next invoice ID
     * @return The next invoice ID that will be assigned
     */
    function nextInvoiceId() external view returns (uint256) {
        return _nextInvoiceId;
    }
}
