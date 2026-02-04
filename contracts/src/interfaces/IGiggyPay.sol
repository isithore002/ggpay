// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title IGiggyPay
 * @notice Interface for the GiggyPay Escrow system
 * @dev Defines all structs, events, and function signatures for milestone-based escrow payments
 */
interface IGiggyPay {
    // ============ Enums ============
    
    enum MilestoneStatus {
        Pending,      // Milestone not yet submitted
        Submitted,    // Freelancer submitted, awaiting approval
        Approved,     // Client approved, payment released
        Cancelled     // Invoice was cancelled
    }

    enum InvoiceStatus {
        Active,       // Invoice is active, milestones in progress
        Completed,    // All milestones approved and paid
        CancelledByClient,      // Client cancelled
        CancelledByFreelancer   // Freelancer cancelled
    }

    // ============ Structs ============

    struct Milestone {
        string description;
        uint256 amount;
        MilestoneStatus status;
    }

    struct Invoice {
        uint256 id;
        address client;
        address freelancer;
        string freelancerENS;
        uint256 totalAmount;
        uint256 depositedAmount;
        uint256 releasedAmount;
        uint256 numberOfMilestones;
        InvoiceStatus status;
        uint256 createdAt;
        uint256 updatedAt;
    }

    // ============ Events ============

    event InvoiceCreated(
        uint256 indexed invoiceId,
        address indexed client,
        address indexed freelancer,
        string freelancerENS,
        uint256 totalAmount,
        uint256 numberOfMilestones
    );

    event InvoiceFunded(
        uint256 indexed invoiceId,
        address indexed client,
        uint256 amount
    );

    event MilestoneSubmitted(
        uint256 indexed invoiceId,
        uint256 indexed milestoneIndex,
        address indexed freelancer
    );

    event MilestoneApproved(
        uint256 indexed invoiceId,
        uint256 indexed milestoneIndex,
        address indexed client,
        uint256 paymentAmount
    );

    event PaymentReleased(
        uint256 indexed invoiceId,
        address indexed freelancer,
        uint256 amount
    );

    event TipSent(
        uint256 indexed invoiceId,
        address indexed client,
        address indexed freelancer,
        uint256 amount
    );

    event InvoiceCancelledByClient(
        uint256 indexed invoiceId,
        address indexed client,
        uint256 refundAmount
    );

    event InvoiceCancelledByFreelancer(
        uint256 indexed invoiceId,
        address indexed freelancer
    );

    // ============ Functions ============

    function createInvoice(
        address freelancer,
        string calldata freelancerENS,
        uint256 totalAmount,
        string[] calldata milestoneDescriptions
    ) external returns (uint256 invoiceId);

    function deposit(uint256 invoiceId) external;

    function submitMilestone(uint256 invoiceId, uint256 milestoneIndex) external;

    function approveMilestone(uint256 invoiceId, uint256 milestoneIndex) external;

    function sendTip(uint256 invoiceId, uint256 amount) external;

    function cancelByClient(uint256 invoiceId) external;

    function cancelByFreelancer(uint256 invoiceId) external;

    function getInvoice(uint256 invoiceId) external view returns (Invoice memory);

    function getMilestone(uint256 invoiceId, uint256 milestoneIndex) external view returns (Milestone memory);

    function getMilestones(uint256 invoiceId) external view returns (Milestone[] memory);

    function getClientInvoices(address client) external view returns (uint256[] memory);

    function getFreelancerInvoices(address freelancer) external view returns (uint256[] memory);
}
