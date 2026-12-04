// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {SafeERC20} from "./lib/SafeERC20.sol";

/// @title TandaPay — one immutable community per instance
/// @notice TP-P0.3 GP profile, conventional six-decimal ERC-20 only.
/// @dev Calendar oracle: deployer supplies immutable contiguous local-month
/// records with exact Unix midnights (Stage 1 start, month start/end, Stage 3
/// end), encoding the configured IANA zone including DST. Only future months
/// may be appended. A30/any call materializes due transitions permissionlessly
/// at their original times; no privileged keeper is required.
contract TandaPay {
    using SafeERC20 for address;
    uint256 public constant BPS = 10_000;
    uint256 public constant FRACTURE_BPS = 1_200;
    uint256 public constant PREMIUM_CURE = 1 days;
    uint256 public constant CLAIM_CURE = 3 days;
    uint256 public constant HANDOVER_DELAY = 1 days;
    uint256 public constant LEADER_INACTIVE_DELAY = 7 days;
    uint256 public constant MAX_MEMBERS = 256;
    bytes32 private constant INIT_EVENT_TOPIC = keccak256("CommunityInitialized(bytes32,bytes32,string,address,uint256,uint256,uint256,uint256,uint256,address,address,address,uint256[],uint256[])");

    enum BaseState { UNINITIALIZED, INITIALIZED, DEFAULT, FRACTURED, TERMINATED }
    enum Overlay { NONE, PREMIUM_FREEZE, CLAIM_HALT }
    enum MemberStatus { NONE, INVITED, ACTIVE, UNPAID_INVALID, PAID_INVALID, DEFECTOR, QUIT, REMOVED, GRACEFUL_EXITED, EXITING }
    enum ClaimStatus { NONE, FILED, WHITELISTED }
    enum RefundStatus { NONE, HELD, QUEUED, AVAILABLE, PAID }
    enum Cause { DEFECTOR, UNPAID_INVALID, PAID_INVALID }
    enum AssignmentStatus { NONE, PENDING, LEADER_APPROVED, LEADER_REJECTED, ACCEPTED, MEMBER_REJECTED, EXPIRED }

    struct MonthConfig { uint16 year; uint8 month; uint64 stage1Start; uint64 start; uint64 end; uint64 stage3End; }
    struct Month { uint64 stage1Start; uint64 start; uint64 end; uint64 stage3End; }
    struct Member {
        address key; uint32 subgroupId; MemberStatus status; uint32 pendingSubgroupId;
        uint256 pendingPeriodId; uint256 lastCoveredPeriodId; uint256 savings;
        uint256 firstPaid; uint32 missedPeriods; uint32 admissionId; bytes32 pledgeHash;
        bool pledgeRecorded; uint256 nonce; uint256 keyEpoch;
    }
    struct Subgroup { uint32 leaderId; uint64 inactiveSince; bytes32 metadataHash; bool exists; }
    struct Period {
        uint256 id; uint256 monthIndex; uint256 cr; uint256 balance; uint256 validN;
        uint32 validSubgroups; bool savingsOnly; bool s1Closed; bool s3Closed;
        bool settled; bool whitelistFrozen; bool claimSettled; uint32 coveredN;
        uint32 defectorCount; bool recoveryReset; uint256 claimReserved;
    }
    struct Contribution { uint256 base; bool paid; bool defected; bool finalized; uint256 finalizedReserve; }
    struct Claim {
        uint256 incidentPeriodId; uint64 incidentAt; uint32 evidenceVersion;
        bytes32 evidenceHash; bytes32 filingHash; bytes32 reviewHash; bytes32 writeupHash;
        bytes32 leaderReviewHash; ClaimStatus status; uint32[] claimants;
        uint256[] awards; uint256 paid;
    }
    struct Refund {
        uint256 memberId; uint256 sourcePeriodId; uint256 amount; uint64 eligibleAt;
        RefundStatus status; Cause refundClass;
    }
    struct Shortfall {
        uint256 escrowId; uint256 amount; uint256 residual; uint64 deadline;
        Cause cause; bool open;
    }
    struct Assignment {
        uint256 memberId; uint256 fromSubgroupId; uint256 toSubgroupId;
        uint256 effectivePeriodId; uint64 expiry; AssignmentStatus status; bytes32 approvalHash;
    }
    struct CRChange { uint256 id; uint256 newCR; uint64 signedAt; uint64 effectiveAt; bool exists; }
    struct Handover { uint256 id; uint256 nomineeId; uint64 deadline; bool exists; bool ordinary; }
    struct EmergencyNomination { uint256 id; uint256 nomineeId; uint256 firstSignerId; uint64 deadline; bool exists; }
    struct DefectVars { uint256 subgroupId; uint256 escrowRefund; uint256 savingsRefund; uint256 other; uint256 nextRefund; uint256 total; bool fractured; }
    struct FileClaimInput { uint256 incidentPeriodId; uint64 incidentAt; address[] coClaimants; bytes32 evidenceHash; uint32 evidenceVersion; bytes32 filingHash; uint256 nonce; }
    struct TerminalVars { uint256 count; uint256 totalAwards; uint256[] ids; uint256[] weights; uint256[] caps; uint256 remaining; uint256 weightSum; uint256 reserved; }
    struct WaterfillVars { uint256 n; uint256 remaining; uint256 share; uint256 extra; uint256 used; uint256 kept; uint256 id; uint256 allowance; uint256 take; }



    event CommunityInitialized(bytes32 indexed communityId, bytes32 charterHash, string timeZone, address token, uint256 initialCR, uint256 membershipAtCRSet, uint256 originalPremium, uint256 savingsTarget, uint256 firstInitPayment, address secretary, address advocate, address deployerAgent, uint256[] successorMemberIds, uint256[] initialPeriodIds);
    event SubgroupCreated(uint256 indexed subgroupId, uint256 leaderMemberId, bytes32 metadataHash, uint256 effectivePeriodId);
    event MemberInvited(uint256 indexed memberId, address invitee, uint256 proposedSubgroupId, uint256 inviteNonce, uint64 expiry, bytes32 charterConsentHash);
    event AssignmentApprovedByLeader(uint256 indexed assignmentId, uint256 memberId, uint256 fromSubgroupId, uint256 toSubgroupId, uint256 leaderMemberId, bytes32 approvalHash, uint64 deadline, uint256 effectivePeriodId);
    event AssignmentAccepted(uint256 indexed assignmentId, uint256 memberId, uint256 fromSubgroupId, uint256 toSubgroupId, uint256 effectivePeriodId);
    event AssignmentRejected(uint256 indexed assignmentId, uint256 memberId, bytes32 reason);
    event JoiningPledgeRecorded(uint256 indexed memberId, bytes32 pledgeHash, uint256 admissionId);
    event PremiumPaid(uint256 indexed memberId, uint256 indexed periodId, uint256 base, uint256 replenishment, uint256 externalAmount, uint256 walletCredit, uint256 excessRefundId, bool firstInit, bool appSentAutopay);
    event PaymentRejected(uint256 indexed memberId, uint256 indexed periodId, uint256 amount, uint256 refundId, uint8 reason);
    event ClaimFiled(uint256 indexed claimId, uint256 incidentPeriodId, uint64 incidentAt, uint256[] claimantIds, bytes32 evidenceHash, uint32 evidenceVersion, bytes32 filingHash);
    event ClaimWhitelisted(uint256 indexed claimId, uint256 incidentPeriodId, uint256 whitelistPeriodId, uint256[] claimantIds, bytes32 evidenceHash, uint32 evidenceVersion, bytes32 reviewHash, bytes32 writeupHash, bytes32 leaderReviewHash, bytes32 whitelistSetCommitment);
    event ClaimFinalized(uint256 indexed incidentPeriodId, uint256[] claimIds, uint256 memberId, bool explicit, uint256 reservedAmount);
    event MemberDefected(uint256 indexed memberId, uint256 indexed incidentPeriodId, uint256[] claimIds, uint256 escrowRefund, uint256 savingsRefund, uint256 otherRefunds, uint256 totalPushed, uint256 oldSubgroupId, bool fractureEvaluation);
    event PremiumWindowClosed(uint256 indexed periodId, uint32 validSubgroupCount, uint256 validN, uint256 paidCount, uint256 freezeDeadline, bool terminationTriggered);
    event Stage3Closed(uint256 indexed incidentPeriodId, uint256 awards, uint256 claimHaltDeadline, uint256 premiumFreezeDeadline, uint32 recoveryStableCount, uint32 validSubgroupCount, bool terminationTriggered);
    event SecretaryInjected(uint256 indexed shortfallId, uint256 escrowId, address secretary, uint256 amount, uint256 residualAfter, bool allCured);
    event GracefulExitDeclared(uint256 indexed memberId, uint256 finalPeriodId, uint64 noticeTimestamp, uint64 effectiveAt);
    event GracefulExitEffective(uint256 indexed memberId, uint256 finalPeriodId, bytes32 outcome);
    event MemberQuit(uint256 indexed memberId, uint256 periodId, bytes32 reason, uint256 effectivePeriodId);
    event MemberRemoved(uint256 indexed memberId, address advocate, bytes32 evidenceHash, uint256 effectivePeriodId);
    event RefundWithdrawn(uint256 indexed memberId, uint256[] refundIds, uint256 amount, address recipient);
    event ClaimPaid(uint256 indexed incidentPeriodId, uint256 claimantId, uint256 award, uint256 escrowId, bool terminationEntitlement);
    event ClaimSettlementCompleted(uint256 indexed incidentPeriodId, uint256 totalAwards);
    event CRChangeScheduled(uint256 indexed changeId, uint256 oldCR, uint256 newCR, uint64 signedAt, uint64 effectiveAt, bool hasWhitelistedClaim);
    event CRChangeEffective(uint256 indexed changeId, uint256 oldCR, uint256 newCR, uint256 membershipAtCRSet, uint256 originalPremium, uint256 savingsTarget, uint64 effectiveAt);
    event CRChangeCancelled(uint256 indexed changeId, uint64 effectiveAt);

    event SecretarySuccessorsSet(uint256[] successorMemberIds, uint256 listVersion);
    event SecretaryHandoverRequested(uint256 indexed requestId, uint256 nomineeMemberId, uint64 deadline);
    event SecretaryRoleAccepted(uint256 indexed requestId, address oldSecretary, address newSecretary);
    event HandoverExpired(uint256 indexed requestId, uint256 nomineeMemberId, address newSecretary);
    event EmergencySecretaryHandoffNominated(uint256 indexed requestId, uint256 nomineeMemberId, uint256 nominatorMemberId, uint64 deadline);
    event EmergencySecretaryHandoffCompleted(uint256 indexed requestId, uint256 nomineeMemberId, uint256[] nominatorMemberIds, address newSecretary);
    event MemberKeyReplaced(uint256 indexed memberId, address oldKey, address newKey, uint256 nonce);
    event AdvocateChanged(address oldAdvocate, address newAdvocate);
    event SubgroupLeaderChanged(uint256 indexed subgroupId, uint256 oldLeaderMemberId, uint256 newLeaderMemberId, bytes32 authority);
    event TimeSynchronized(uint64 throughTimestamp, bytes32 baseState, bytes32 overlay, uint256[] dueIds);
    event CommunityTerminated(uint256 indexed reason, uint256 shortfallId, uint256 unmetEscrowId, uint256 unmetAmount, uint64 terminatedAt);
    event FractureRecovered(uint256[] stablePeriodIds, uint256 stableCount);
    event FractureEntered(uint256 indexed periodId, uint32 defectorCount, uint32 denominator);
    event SecretarySucceeded(address oldSecretary, address newSecretary, bytes32 triggerActionId, uint64 effectiveAt);
    event MemberStatusChanged(uint256 indexed memberId, uint256 periodId, MemberStatus fromStatus, MemberStatus toStatus, bytes32 reason);
    event CoverageActivated(uint256 indexed periodId, uint256[] memberIds, uint256 escrowId);
    event SubgroupInvalidated(uint256 indexed subgroupId, uint256 periodId, uint256 paidCount, uint256[] paidInvalidMemberIds);
    event SavingsDebited(uint256 indexed shortfallId, uint256 memberId, uint256 amount, uint256 balanceAfter, uint8 tier);
    event SavingsCredited(uint256 indexed memberId, uint256 indexed periodId, uint256 amount);
    event RefundCredited(uint256 indexed refundId, uint256 memberId, uint256 sourcePeriodId, uint8 refundClass, uint256 amount, RefundStatus status, bytes32 holdReason, uint64 eligibleAt);
    event RefundStatusChanged(uint256 indexed refundId, RefundStatus fromStatus, RefundStatus toStatus, bytes32 reason);
    event ShortfallCreated(uint256 indexed shortfallId, Cause cause, uint256 escrowId, uint256 amount, uint64 deadline);
    event ShortfallCured(uint256 indexed shortfallId, uint256 amount);
    event PeriodAdvanced(uint256 completedPeriodId, uint256 newPeriodId, uint256 oldCurrentAsLastMonthId, uint256 nextAsCurrentId, uint256 newNextId);
    event CalendarMonthAppended(uint256 monthIndex, uint64 stage1Start, uint64 start, uint64 end, uint64 stage3End);

    error Unauthorized(); error BadAddress(); error BadAmount(); error BadToken();
    error AlreadyInitialized(); error NotInitialized(); error StateForbidden();
    error WindowClosed(); error WindowNotOpen(); error NotMember();
    error InvalidSubgroupSize(); error LeaderApprovalRequired(); error AlreadyPaid();
    error AlreadyFinalized(); error AlreadyDefected(); error AlreadyWithdrawn();
    error ZeroRefund(); error AlreadyPaidClaim(); error ClaimNotEligible();
    error ClaimNotWhitelisted(); error ShortfallOpen(); error NothingDue();
    error TransferFailed(); error ReentrantCall(); error StaleNonce();
    error ExpiredAuthorization(); error InvalidSignature(); error BadCalendar();
    error LedgerInvariant(); error TimeBehind();
    // Retained in the public ABI for compatibility with the monolithic deployment.
    error TokenReturnedFalse();
    struct MemberConfig { address key; uint256 subgroupId; bytes32 joiningPledgeHash; }
    struct SubgroupConfig { uint256 leaderMemberId; bytes32 metadataHash; }
    struct InitializeConfig {
        bytes32 charterHash; string timeZone; uint256 initialCR; address secretary; address advocate;
        uint256[] successors; MemberConfig[] members; SubgroupConfig[] subgroups;
        MonthConfig[] calendar; uint256 initialMonthIndex;
    }
    struct InitEventData {
        bytes32 charterHash; string timeZone; address token; uint256 initialCR; uint256 membershipAtCRSet;
        uint256 originalPremium; uint256 savingsTarget; uint256 firstInitPayment; address secretary;
        address advocate; address deployerAgent; uint256[] successors; uint256[] initialPeriodIds;
    }

    /// @notice Storage shared with linked delegatecall libraries.
    struct Data {
        bytes32 communityId; bytes32 charterHash; string timeZone;
        address token; address deployerAgent;
        BaseState baseState; Overlay overlay;
        uint256 coverageRequirement; uint256 originalPremium; uint256 savingsTarget;
        uint256 firstInitPayment; uint256 membershipAtCRSet; uint256 currentPeriodId;
        uint256 nextPeriodId; uint256 lastMonthPeriodId; uint256 stablePeriodCount;
        uint256 terminationReason; uint64 claimHaltDeadline; uint64 premiumFreezeDeadline;
        uint256 totalInflows; uint256 totalOutflows; uint256 strandedX; uint256 lastSyncedAt;
        address secretary; address advocate; uint32 memberCount; uint32 subgroupCount;
        uint256 successorsVersion; uint256[] successors;
        uint256 pendingCRChangeId; uint256 pendingHandoverId; uint256 pendingEmergencyId;
        uint256 emergencyUsedPeriodId;
        Month[] _months; mapping(uint256 => Month) _monthById;
        mapping(uint256 => Period) _periods;
        mapping(uint256 => mapping(uint256 => Contribution)) _contributions;
        mapping(uint256 => Member) _members; mapping(address => uint256) memberIdByKey;
        mapping(uint256 => Subgroup) _subgroups; mapping(uint256 => Claim) _claims;
        mapping(uint256 => uint256) _claimPeriod;
        mapping(uint256 => mapping(address => uint256)) _activeClaim;
        mapping(uint256 => mapping(uint256 => bool)) _covered;
        mapping(uint256 => mapping(uint256 => bool)) _paidInvalid;
        mapping(uint256 => mapping(uint256 => uint256)) _claimAward;
        mapping(uint256 => mapping(uint256 => uint256)) _terminalReserves;
        mapping(RefundStatus => uint256) _refundTotals;
        Refund[] _refunds; Shortfall[] _shortfalls; Assignment[] _assignments;
        mapping(uint256 => uint256) assignmentIdByMember;
        uint256 nextAssignmentId; uint256 nextClaimId; uint256 nextRefundId;
        uint256 nextShortfallId; uint256 nextCRChangeId; uint256 nextHandoverId;
        uint256 nextEmergencyId; uint256 _locked; bool _syncing;
        uint256[] _periodIds; mapping(uint256 => Handover) _handovers;
        mapping(uint256 => CRChange) _crChanges;
        mapping(uint256 => EmergencyNomination) _emergencyNominations;
        mapping(uint256 => uint256) _shortfallSubgroups;

        // C1 running ledger totals and bounded indexes. Fresh deployments only;
        // these fields are appended so the pre-existing layout is preserved.
        uint256 totalUnallocated;
        uint256 totalSavings;
        uint256 totalClaimLiabilities;
        mapping(uint256 => uint256) _periodClaimLiabilities;
        mapping(uint256 => uint256) _periodTerminalClaimLiabilities;
        mapping(uint256 => uint256[]) _refundIdsBySourcePeriod;
        mapping(uint64 => uint256[]) _refundIdsByMaturity;
        uint64[] _refundMaturities;
        mapping(uint64 => bool) _refundMaturityKnown;
        uint256 _refundMaturityCursor;
        mapping(uint256 => mapping(RefundStatus => uint256)) _memberRefundHead;
        mapping(uint256 => mapping(RefundStatus => uint256)) _memberRefundTail;
        mapping(uint256 => uint256) _refundNext;
        mapping(uint256 => uint256) _refundPrev;
        mapping(uint256 => uint256[]) _whitelistedClaimIdsByPeriod;
        mapping(uint256 => bool) _periodHasWhitelistedClaim;
        mapping(uint256 => uint256[]) _coveredMemberIdsByPeriod;
        mapping(uint256 => uint256) _escrowOpenShortfallResidual;
        mapping(uint256 => uint256) _escrowShortfallHead;
        mapping(uint256 => uint256) _escrowShortfallTail;
        mapping(uint256 => uint256) _shortfallNext;
        mapping(uint256 => uint256) _shortfallPrev;
        mapping(uint256 => uint256[]) _subgroupMemberIds;
        mapping(uint256 => mapping(uint256 => bool)) _memberSubgroupIndexed;
        uint256[] _activePeriodIds;
        mapping(uint256 => uint256) _activePeriodIndex;
        bool hasPendingAssignments;
        bool hasExitingMembers;
        bool hasReleasableLeavers;
        bool leadersDirty;
    }

    Data private _data;

    function _storage() private pure returns (Data storage s) {
        assembly { s.slot := 0 }
    }

    modifier nonReentrant() {
        Data storage s = _storage();
        if (s._locked != 1) revert ReentrantCall();
        s._locked = 2; _; s._locked = 1;
    }
    modifier onlyDeployer() { if (msg.sender != _storage().deployerAgent) revert Unauthorized(); _; }
    modifier activeNoOverlay() {
        Data storage s = _storage();
        if (s.baseState == BaseState.TERMINATED || s.overlay != Overlay.NONE) revert StateForbidden();
        _;
    }

    constructor(address token_, address deployerAgent_, string memory timeZone_, bytes32 communityId_, bytes32 charterHash_) {
        Data storage s = _storage();
        if (token_ == address(0) || deployerAgent_ == address(0)) revert BadAddress();
        if (!SafeERC20.code(token_) || SafeERC20.decimals(token_) != 6) revert BadToken();
        if (bytes(timeZone_).length == 0 || communityId_ == bytes32(0) || charterHash_ == bytes32(0)) revert BadAmount();
        s.token = token_; s.deployerAgent = deployerAgent_; s.timeZone = timeZone_;
        s.communityId = communityId_; s.charterHash = charterHash_;
        s._locked = 1;
        s.nextAssignmentId = 1; s.nextClaimId = 1; s.nextRefundId = 1;
        s.nextShortfallId = 1; s.nextCRChangeId = 1; s.nextHandoverId = 1;
        s.nextEmergencyId = 1;
    }

// ---------- ABI-preserving public state getters ----------
    function communityId() external view returns (bytes32) { return _storage().communityId; }
    function charterHash() external view returns (bytes32) { return _storage().charterHash; }
    function timeZone() external view returns (string memory) { return _storage().timeZone; }
    function token() external view returns (address) { return _storage().token; }
    function deployerAgent() external view returns (address) { return _storage().deployerAgent; }
    function baseState() external view returns (BaseState) { return _storage().baseState; }
    function overlay() external view returns (Overlay) { return _storage().overlay; }
    function coverageRequirement() external view returns (uint256) { return _storage().coverageRequirement; }
    function originalPremium() external view returns (uint256) { return _storage().originalPremium; }
    function savingsTarget() external view returns (uint256) { return _storage().savingsTarget; }
    function firstInitPayment() external view returns (uint256) { return _storage().firstInitPayment; }
    function membershipAtCRSet() external view returns (uint256) { return _storage().membershipAtCRSet; }
    function currentPeriodId() external view returns (uint256) { return _storage().currentPeriodId; }
    function nextPeriodId() external view returns (uint256) { return _storage().nextPeriodId; }
    function lastMonthPeriodId() external view returns (uint256) { return _storage().lastMonthPeriodId; }
    function stablePeriodCount() external view returns (uint256) { return _storage().stablePeriodCount; }
    function terminationReason() external view returns (uint256) { return _storage().terminationReason; }
    function claimHaltDeadline() external view returns (uint64) { return _storage().claimHaltDeadline; }
    function premiumFreezeDeadline() external view returns (uint64) { return _storage().premiumFreezeDeadline; }
    function totalInflows() external view returns (uint256) { return _storage().totalInflows; }
    function totalOutflows() external view returns (uint256) { return _storage().totalOutflows; }
    function strandedX() external view returns (uint256) { return _storage().strandedX; }
    function lastSyncedAt() external view returns (uint256) { return _storage().lastSyncedAt; }
    function secretary() external view returns (address) { return _storage().secretary; }
    function advocate() external view returns (address) { return _storage().advocate; }
    function memberCount() external view returns (uint32) { return _storage().memberCount; }
    function subgroupCount() external view returns (uint32) { return _storage().subgroupCount; }
    function successorsVersion() external view returns (uint256) { return _storage().successorsVersion; }
    function pendingCRChangeId() external view returns (uint256) { return _storage().pendingCRChangeId; }
    function pendingHandoverId() external view returns (uint256) { return _storage().pendingHandoverId; }
    function pendingEmergencyId() external view returns (uint256) { return _storage().pendingEmergencyId; }
    function emergencyUsedPeriodId() external view returns (uint256) { return _storage().emergencyUsedPeriodId; }
    function memberIdByKey(address) external view returns (uint256) {
        address key; assembly { key := calldataload(4) }
        return _storage().memberIdByKey[key];
    }
    function assignmentIdByMember(uint256) external view returns (uint256) {
        uint256 memberId_; assembly { memberId_ := calldataload(4) }
        return _storage().assignmentIdByMember[memberId_];
    }
    function nextAssignmentId() external view returns (uint256) { return _storage().nextAssignmentId; }
    function nextClaimId() external view returns (uint256) { return _storage().nextClaimId; }
    function nextRefundId() external view returns (uint256) { return _storage().nextRefundId; }
    function nextShortfallId() external view returns (uint256) { return _storage().nextShortfallId; }
    function nextCRChangeId() external view returns (uint256) { return _storage().nextCRChangeId; }
    function nextHandoverId() external view returns (uint256) { return _storage().nextHandoverId; }
    function nextEmergencyId() external view returns (uint256) { return _storage().nextEmergencyId; }
    function successors(uint256) external view returns (uint256) {
        uint256 index; assembly { index := calldataload(4) }
        return _storage().successors[index];
    }

// ---------- ABI-preserving external API ----------
    function appendCalendarMonths(MonthConfig[] calldata additions) external onlyDeployer nonReentrant {
        TandaPayLifecycleLib.appendCalendarMonths(_storage(), additions);
    }
    function initialize(InitializeConfig calldata cfg) external onlyDeployer nonReentrant {
        TandaPayLifecycleLib.initialize(_storage(), cfg);
    }
    function accounting() external view returns (uint256 b, uint256 u, uint256 s, uint256 q, uint256 l, uint256 x, uint256 f, uint256 o) {
        return TandaPayLifecycleLib.accounting(_storage());
    }
    function auditLedger() external view returns (bool ok, uint256 b, uint256 u, uint256 s, uint256 q, uint256 l, uint256 x, uint256 f, uint256 o) {
        return TandaPayLifecycleLib.auditLedger(_storage());
    }
    function syncTime() external nonReentrant {
        TandaPayLifecycleLib.syncTimeBounded(_storage(), 32);
    }
    function syncTime(uint256 maxSteps) external nonReentrant returns (bool complete) {
        return TandaPayLifecycleLib.syncTimeBounded(_storage(), maxSteps);
    }
    function syncThrough(uint256 throughTimestamp) external nonReentrant {
        TandaPayLifecycleLib.syncThrough(_storage(), throughTimestamp);
    }
    function premiumQuote(uint256 memberId_, uint256 periodId_) external view returns (uint256 base, uint256 replenishment, uint256 required, bool savingsOnly) {
        return TandaPayMemberLib.premiumQuote(_storage(), memberId_, periodId_);
    }
    function basePremiumFor(uint256 periodId_) external view returns (uint256) {
        return TandaPayMemberLib.basePremiumFor(_storage(), periodId_);
    }
    function payPremium(uint256 periodId_, uint256 amount, uint256 nonce, uint256[] calldata applyRefundIds, bool appSentAutopay) external nonReentrant {
        TandaPayMemberLib.payPremium(_storage(), periodId_, amount, nonce, applyRefundIds, appSentAutopay);
    }
    function createSubgroup(uint256 leaderMemberId, bytes32 metadataHash, uint256 effectivePeriodId, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayMemberLib.createSubgroup(_storage(), leaderMemberId, metadataHash, effectivePeriodId, nonce);
    }
    function inviteMember(address candidate, uint256 proposedSubgroupId, bytes32 charterConsentHash, uint256 nonce, uint256 expiry) external activeNoOverlay nonReentrant {
        TandaPayMemberLib.inviteMember(_storage(), candidate, proposedSubgroupId, charterConsentHash, nonce, expiry);
    }
    function approveAssignment(uint256 assignmentId, uint256 memberId_, uint256 toSubgroupId, bool accepted, uint256 effectivePeriodId, uint256 nonce, uint256 deadline, bytes calldata leaderSignature) external activeNoOverlay nonReentrant {
        TandaPayMemberLib.approveAssignment(_storage(), assignmentId, memberId_, toSubgroupId, accepted, effectivePeriodId, nonce, deadline, leaderSignature);
    }
    function respondToAssignment(uint256 assignmentId, bool accepted, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayMemberLib.respondToAssignment(_storage(), assignmentId, accepted, nonce);
    }
    function recordJoiningPledge(uint256 admissionId, bytes32 pledgeHash, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayMemberLib.recordJoiningPledge(_storage(), admissionId, pledgeHash, nonce);
    }
    function withdrawRefund(uint256[] calldata refundIds, uint256 expectedTotal) external nonReentrant {
        TandaPayMemberLib.withdrawRefund(_storage(), refundIds, expectedTotal);
    }
    function fileClaimCommitment(FileClaimInput calldata q) external activeNoOverlay nonReentrant {
        TandaPayClaimLib.fileClaimCommitment(_storage(), q);
    }
    function whitelistClaim(uint256 claimId, bytes32 reviewHash, bytes32 writeupHash, bytes32 leaderReviewHash, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayClaimLib.whitelistClaim(_storage(), claimId, reviewHash, writeupHash, leaderReviewHash, nonce);
    }
    function finalizeClaim(uint256 incidentPeriodId, uint256[] calldata claimIds, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayClaimLib.finalizeClaim(_storage(), incidentPeriodId, claimIds, nonce);
    }
    function defect(uint256 incidentPeriodId, uint256[] calldata claimIds, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayClaimLib.defect(_storage(), incidentPeriodId, claimIds, nonce);
    }
    function injectShortfall(uint256 shortfallId, uint256 amount, uint256 nonce) external nonReentrant {
        TandaPayClaimLib.injectShortfall(_storage(), shortfallId, amount, nonce);
    }
    function closeStage3(uint256 incidentPeriodId) external nonReentrant {
        TandaPaySettlementLib.closeStage3(_storage(), incidentPeriodId);
    }
    function claimPayout(uint256 incidentPeriodId) external nonReentrant {
        TandaPaySettlementLib.claimPayout(_storage(), incidentPeriodId);
    }
    function declareGracefulExit(uint256 finalPeriodId, uint256 nonce) external nonReentrant {
        TandaPayMemberLib.declareGracefulExit(_storage(), finalPeriodId, nonce);
    }
    function quit(uint256 periodId, uint256 nonce) external nonReentrant {
        TandaPayMemberLib.quit(_storage(), periodId, nonce);
    }
    function removeMember(uint256 memberId_, bytes32 evidenceHash, uint256 nonce) external nonReentrant {
        TandaPayMemberLib.removeMember(_storage(), memberId_, evidenceHash, nonce);
    }
    function recoverFracture(uint256 stablePeriodId) external nonReentrant {
        TandaPayRoleLib.recoverFracture(_storage(), stablePeriodId);
    }
    function setSecretarySuccessors(uint256[] calldata ids, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.setSecretarySuccessors(_storage(), ids, nonce);
    }
    function requestSecretaryHandover(uint256 nomineeMemberId, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.requestSecretaryHandover(_storage(), nomineeMemberId, nonce);
    }
    function acceptSecretaryRole(uint256 requestId, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.acceptSecretaryRole(_storage(), requestId, nonce);
    }
    function nominateEmergencySecretary(uint256 periodId, uint256 nomineeMemberId, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.nominateEmergencySecretary(_storage(), periodId, nomineeMemberId, nonce);
    }
    function confirmEmergencySecretary(uint256 requestId, uint256 nomineeMemberId, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.confirmEmergencySecretary(_storage(), requestId, nomineeMemberId, nonce);
    }
    function setAdvocate(address newAdvocate, uint256 nonce, uint256 deadline) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.setAdvocate(_storage(), newAdvocate, nonce, deadline);
    }
    function setSubgroupLeader(uint256 subgroupId, uint256 newLeaderMemberId, uint256 nonce, uint256 deadline) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.setSubgroupLeader(_storage(), subgroupId, newLeaderMemberId, nonce, deadline);
    }
    function scheduleCRChange(uint256 newCR, uint256 nonce) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.scheduleCRChange(_storage(), newCR, nonce);
    }
    function replaceMemberKey(uint256 memberId_, address newKey, uint256 nonce, uint256 deadline, bytes calldata oldKeySignature, bytes calldata newKeySignature) external activeNoOverlay nonReentrant {
        TandaPayRoleLib.replaceMemberKey(_storage(), memberId_, newKey, nonce, deadline, oldKeySignature, newKeySignature);
    }
    function terminate(uint256 triggerId) external nonReentrant {
        TandaPaySettlementLib.terminate(_storage(), triggerId);
    }
    function monthConfig(uint256 monthIndex) external view returns (uint64 stage1Start, uint64 start, uint64 end, uint64 stage3End) {
        return TandaPayViewLib.monthConfig(_storage(), monthIndex);
    }
    function monthCount() external view returns (uint256) {
        return TandaPayViewLib.monthCount(_storage());
    }
    function calendarMonthsRemaining() external view returns (uint256) {
        return TandaPayViewLib.calendarMonthsRemaining(_storage());
    }
    function periodInfo(uint256 periodId) external view returns (Period memory) {
        return TandaPayViewLib.periodInfo(_storage(), periodId);
    }
    function memberInfo(uint256 memberId_) external view returns (Member memory) {
        return TandaPayViewLib.memberInfo(_storage(), memberId_);
    }
    function subgroupInfo(uint256 subgroupId) external view returns (Subgroup memory) {
        return TandaPayViewLib.subgroupInfo(_storage(), subgroupId);
    }
    function contribution(uint256 periodId, uint256 memberId_) external view returns (Contribution memory) {
        return TandaPayViewLib.contribution(_storage(), periodId, memberId_);
    }
    function isCovered(uint256 periodId, uint256 memberId_) external view returns (bool) {
        return TandaPayViewLib.isCovered(_storage(), periodId, memberId_);
    }
    function claimInfo(uint256 claimId) external view returns (Claim memory) {
        return TandaPayViewLib.claimInfo(_storage(), claimId);
    }
    function refundInfo(uint256 refundId) external view returns (Refund memory) {
        return TandaPayViewLib.refundInfo(_storage(), refundId);
    }
    function refundCount() external view returns (uint256) {
        return TandaPayViewLib.refundCount(_storage());
    }
    function shortfallInfo(uint256 shortfallId) external view returns (Shortfall memory) {
        return TandaPayViewLib.shortfallInfo(_storage(), shortfallId);
    }
    function shortfallCount() external view returns (uint256) {
        return TandaPayViewLib.shortfallCount(_storage());
    }
    function successorCount() external view returns (uint256) {
        return TandaPayViewLib.successorCount(_storage());
    }
    function successorAt(uint256 index) external view returns (uint256) {
        return TandaPayViewLib.successorAt(_storage(), index);
    }
    function assignmentInfo(uint256 assignmentId) external view returns (Assignment memory) {
        return TandaPayViewLib.assignmentInfo(_storage(), assignmentId);
    }
    function pendingTime() external view returns (bool) {
        return TandaPayViewLib.pendingTime(_storage());
    }

    receive() external payable { revert BadToken(); }
    fallback() external payable { revert BadToken(); }
}

/// @notice Linked delegatecall logic; storage layout is TandaPay.Data.
library TandaPayLifecycleLib {
    using SafeERC20 for address;
    uint256 private constant BPS = 10_000;
    uint256 private constant FRACTURE_BPS = 1_200;
    uint256 private constant PREMIUM_CURE = 1 days;
    uint256 private constant CLAIM_CURE = 3 days;
    uint256 private constant HANDOVER_DELAY = 1 days;
    uint256 private constant LEADER_INACTIVE_DELAY = 7 days;
    uint256 private constant MAX_MEMBERS = 256;
    bytes32 private constant INIT_EVENT_TOPIC = keccak256("CommunityInitialized(bytes32,bytes32,string,address,uint256,uint256,uint256,uint256,uint256,address,address,address,uint256[],uint256[])");
    function appendCalendarMonths(TandaPay.Data storage ds, TandaPay.MonthConfig[] calldata additions) external {
        if (additions.length == 0) revert TandaPay.BadCalendar();
        if (ds.baseState == TandaPay.BaseState.UNINITIALIZED) revert TandaPay.NotInitialized();
        for (uint256 i; i < additions.length; ++i) {
            TandaPay.MonthConfig calldata c = additions[i];
            if (c.month == 0 || c.month > 12 || c.year == 0) revert TandaPay.BadCalendar();
            uint256 id = _monthIndexImpl(c.year, c.month);
            uint256 n = ds._months.length;
            if (n != 0) {
                if (id != _monthIndexOfImpl(ds._months[n - 1].end)) revert TandaPay.BadCalendar();
                TandaPay.Month memory prev = ds._months[n - 1];
                if (c.stage1Start > prev.end || c.start != prev.end || c.end <= c.start || c.stage3End <= c.end) revert TandaPay.BadCalendar();
            }
            _validateMonthImpl(c);
            ds._months.push(TandaPay.Month(c.stage1Start, c.start, c.end, c.stage3End));
            ds._monthById[id] = ds._months[n];
            emit TandaPay.CalendarMonthAppended(id, c.stage1Start, c.start, c.end, c.stage3End);
        }
        _syncThroughImpl(ds, block.timestamp);
    }
    function _validateMonthImpl(TandaPay.MonthConfig calldata c) internal pure {
        if (c.stage1Start >= c.start || c.start >= c.end || c.end >= c.stage3End) revert TandaPay.BadCalendar();
        if (c.start - c.stage1Start < 71 hours || c.start - c.stage1Start > 73 hours) revert TandaPay.BadCalendar();
        if (c.stage3End - c.end < 71 hours || c.stage3End - c.end > 73 hours) revert TandaPay.BadCalendar();
        if (c.end - c.start < 27 days || c.end - c.start > 32 days) revert TandaPay.BadCalendar();
    }
    function _monthIndexImpl(uint16 year, uint8 month) internal pure returns (uint256) { return uint256(year) * 12 + month - 1; }
    function _monthIndexOfImpl(uint64 ts) public pure returns (uint256) {
        uint256 z = ts / 1 days + 719468;
        uint256 era = z / 146097;
        uint256 doe = z - era * 146097;
        uint256 yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
        uint256 y = yoe + era * 400;
        uint256 doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
        uint256 mp = (5 * doy + 2) / 153;
        uint256 m = mp < 10 ? mp + 3 : mp - 9;
        return (y + (m <= 2 ? 1 : 0)) * 12 + m - 1;
    }
    function initialize(TandaPay.Data storage ds, TandaPay.InitializeConfig calldata cfg) external {
        if (ds.baseState != TandaPay.BaseState.UNINITIALIZED) revert TandaPay.AlreadyInitialized();
        if (cfg.charterHash != ds.charterHash || keccak256(bytes(cfg.timeZone)) != keccak256(bytes(ds.timeZone))) revert TandaPay.BadAmount();
        if (cfg.initialCR == 0 || cfg.secretary == address(0) || cfg.advocate == address(0)) revert TandaPay.BadAmount();
        if (cfg.members.length < 12 || cfg.members.length > MAX_MEMBERS) revert TandaPay.InvalidSubgroupSize();
        if (cfg.subgroups.length < 3 || cfg.subgroups.length > 64) revert TandaPay.InvalidSubgroupSize();
        if (cfg.successors.length < 2 || cfg.calendar.length < 2) revert TandaPay.BadAmount();
        for (uint256 i; i < cfg.calendar.length; ++i) {
            TandaPay.MonthConfig calldata c = cfg.calendar[i];
            if (c.month == 0 || c.month > 12 || _monthIndexImpl(c.year, c.month) != cfg.initialMonthIndex + i) revert TandaPay.BadCalendar();
            if (i != 0) {
                TandaPay.MonthConfig calldata p = cfg.calendar[i - 1];
                if (c.start != p.end || c.stage1Start != p.end - 3 days) revert TandaPay.BadCalendar();
            }
            _validateMonthImpl(c);
            ds._months.push(TandaPay.Month(c.stage1Start, c.start, c.end, c.stage3End));
            ds._monthById[_monthIndexImpl(c.year, c.month)] = ds._months[i];
        }
        if (block.timestamp < ds._months[0].stage1Start || block.timestamp >= ds._months[0].end) revert TandaPay.BadCalendar();
        for (uint256 i; i < cfg.subgroups.length; ++i) {
            TandaPay.SubgroupConfig calldata s = cfg.subgroups[i];
            if (s.leaderMemberId == 0 || s.leaderMemberId > cfg.members.length || s.metadataHash == 0) revert TandaPay.BadAmount();
            ds._subgroups[i + 1] = TandaPay.Subgroup(uint32(s.leaderMemberId), 0, s.metadataHash, true);
        }
        ds.subgroupCount = uint32(cfg.subgroups.length);
        uint256[] memory counts = new uint256[](cfg.subgroups.length + 1);
        for (uint256 i; i < cfg.members.length; ++i) {
            TandaPay.MemberConfig calldata m = cfg.members[i];
            if (m.key == address(0) || ds.memberIdByKey[m.key] != 0 || m.joiningPledgeHash == 0) revert TandaPay.BadAddress();
            if (m.subgroupId == 0 || m.subgroupId > cfg.subgroups.length) revert TandaPay.NotMember();
            ds.memberIdByKey[m.key] = i + 1;
            ds._members[i + 1] = TandaPay.Member(m.key, uint32(m.subgroupId), TandaPay.MemberStatus.ACTIVE, 0, 0, 0, 0, 0, 0, uint32(i + 1), m.joiningPledgeHash, true, 0, 1);
            _indexMemberSubgroupImpl(ds, i + 1, m.subgroupId);
            ++counts[m.subgroupId];
            emit TandaPay.JoiningPledgeRecorded(i + 1, m.joiningPledgeHash, i + 1);
        }
        ds.memberCount = uint32(cfg.members.length);
        for (uint256 i = 1; i <= cfg.subgroups.length; ++i) {
            if (counts[i] < 4 || counts[i] > 7) revert TandaPay.InvalidSubgroupSize();
            if (!_isActiveImpl(ds, ds._subgroups[i].leaderId)) revert TandaPay.NotMember();
        }
        if (ds.memberIdByKey[cfg.secretary] == 0 || ds.memberIdByKey[cfg.advocate] == 0) revert TandaPay.NotMember();
        ds.secretary = cfg.secretary; ds.advocate = cfg.advocate;
        for (uint256 i; i < cfg.successors.length; ++i) {
            uint256 id = cfg.successors[i];
            if (id == 0 || id > ds.memberCount || !_isActiveImpl(ds, id)) revert TandaPay.NotMember();
            for (uint256 j; j < i; ++j) if (ds.successors[j] == id) revert TandaPay.BadAmount();
            ds.successors.push(id);
        }
        ds.coverageRequirement = cfg.initialCR;
        ds.membershipAtCRSet = ds.memberCount;
        _recomputePremiumImpl(ds);
        uint256 initialId = cfg.initialMonthIndex + 1;
        _createPeriodImpl(ds, initialId, cfg.initialMonthIndex, true);
        _createPeriodImpl(ds, initialId + 1, cfg.initialMonthIndex + 1, false);
        ds._periodIds.push(initialId); ds._periodIds.push(initialId + 1);
        ds.currentPeriodId = initialId; ds.nextPeriodId = initialId + 1;
        ds._periods[initialId].s1Closed = true;
        ds.baseState = TandaPay.BaseState.INITIALIZED;
        _syncThroughImpl(ds, block.timestamp);
        _emitInitializedImpl(ds, cfg.successors, initialId, cfg.initialCR);
    }
    function _emitInitializedImpl(TandaPay.Data storage ds, uint256[] calldata successorMemberIds, uint256 initialId, uint256 initialCR) internal {
        TandaPay.InitEventData memory d;
        d.charterHash = ds.charterHash; d.timeZone = ds.timeZone; d.token = ds.token; d.initialCR = initialCR;
        d.membershipAtCRSet = ds.memberCount; d.originalPremium = ds.originalPremium; d.savingsTarget = ds.savingsTarget;
        d.firstInitPayment = ds.firstInitPayment; d.secretary = ds.secretary; d.advocate = ds.advocate;
        d.deployerAgent = ds.deployerAgent; d.successors = successorMemberIds; d.initialPeriodIds = _twoImpl(initialId);
        bytes memory data = abi.encode(d); bytes32 topic = INIT_EVENT_TOPIC; bytes32 cid = ds.communityId;
        assembly { let size := mload(data) let ptr := add(data, 32) log2(ptr, size, topic, cid) }
    }
    function _ceilDivImpl(uint256 a, uint256 b) internal pure returns (uint256) { return a / b + (a % b == 0 ? 0 : 1); }
    function _ceilDiv(uint256 a, uint256 b) public pure returns (uint256)  { return _ceilDivImpl(a, b); }
    function _recomputePremiumImpl(TandaPay.Data storage ds) internal {
        ds.originalPremium = _ceilDivImpl(ds.coverageRequirement, ds.membershipAtCRSet);
        ds.savingsTarget = _ceilDivImpl(ds.originalPremium * 6, 5);
        ds.firstInitPayment = _ceilDivImpl(ds.originalPremium * 11, 10);
    }
    function _createPeriodImpl(TandaPay.Data storage ds, uint256 id, uint256 monthIndex, bool savingsOnly) internal {
        TandaPay.Period storage p = ds._periods[id];
        p.id = id; p.monthIndex = monthIndex; p.cr = ds.coverageRequirement; p.savingsOnly = savingsOnly;
    }
    function _twoImpl(uint256 a) internal pure returns (uint256[] memory r) { r = new uint256[](2); r[0] = a; r[1] = a + 1; }
    function _one(uint256 a) external pure returns (uint256[] memory r) { r = new uint256[](1); r[0] = a; }
    function _isActiveImpl(TandaPay.Data storage ds, uint256 id) internal view returns (bool) {
        if (id == 0 || id > ds.memberCount) return false;
        TandaPay.MemberStatus s = ds._members[id].status;
        return s == TandaPay.MemberStatus.ACTIVE || s == TandaPay.MemberStatus.UNPAID_INVALID || s == TandaPay.MemberStatus.PAID_INVALID || s == TandaPay.MemberStatus.EXITING;
    }
    function _isActive(TandaPay.Data storage ds, uint256 id) public view returns (bool)  { return _isActiveImpl(ds, id); }
    function _requireMember(TandaPay.Data storage ds, address who) public view returns (uint256 id) {
        id = ds.memberIdByKey[who];
        if (id == 0) revert TandaPay.NotMember();
    }
    function _useNonce(TandaPay.Data storage ds, uint256 id, uint256 nonce) public {
        TandaPay.Member storage m = ds._members[id];
        if (nonce != m.nonce + 1) revert TandaPay.StaleNonce();
        m.nonce = nonce;
    }
    function _setStatus(TandaPay.Data storage ds, uint256 id, TandaPay.MemberStatus next, bytes32 reason) public {
        TandaPay.Member storage m = ds._members[id];
        TandaPay.MemberStatus prev = m.status;
        if (prev == next) return;
        m.status = next;
        ds.leadersDirty = true;
        if (next == TandaPay.MemberStatus.QUIT || next == TandaPay.MemberStatus.REMOVED || next == TandaPay.MemberStatus.GRACEFUL_EXITED) ds.hasReleasableLeavers = true;
        emit TandaPay.MemberStatusChanged(id, ds.currentPeriodId, prev, next, reason);
    }
    function _indexMemberSubgroupImpl(TandaPay.Data storage ds, uint256 memberId_, uint256 subgroupId_) public {
        if (subgroupId_ == 0 || ds._memberSubgroupIndexed[subgroupId_][memberId_]) return;
        ds._memberSubgroupIndexed[subgroupId_][memberId_] = true;
        ds._subgroupMemberIds[subgroupId_].push(memberId_);
    }
    function _balanceImpl(TandaPay.Data storage ds) internal view returns (uint256) { return ds.token.balanceOf(address(this)); }
    function _addPeriodBalanceImpl(TandaPay.Data storage ds, uint256 periodId_, uint256 amount) public {
        if (amount == 0) return;
        ds._periods[periodId_].balance += amount; ds.totalUnallocated += amount; _touchActivePeriodImpl(ds, periodId_);
    }
    function _subPeriodBalanceImpl(TandaPay.Data storage ds, uint256 periodId_, uint256 amount) public {
        if (amount == 0) return;
        ds._periods[periodId_].balance -= amount; ds.totalUnallocated -= amount; _deactivatePeriodIfEmptyImpl(ds, periodId_);
    }
    function _addSavingsImpl(TandaPay.Data storage ds, uint256 memberId_, uint256 amount) public {
        if (amount == 0) return;
        ds._members[memberId_].savings += amount; ds.totalSavings += amount;
    }
    function _subSavingsImpl(TandaPay.Data storage ds, uint256 memberId_, uint256 amount) public {
        if (amount == 0) return;
        ds._members[memberId_].savings -= amount; ds.totalSavings -= amount;
    }
    function _addClaimAwardImpl(TandaPay.Data storage ds, uint256 periodId_, uint256 memberId_, uint256 amount) public {
        if (amount == 0) return;
        ds._claimAward[periodId_][memberId_] += amount;
        ds._periodClaimLiabilities[periodId_] += amount; ds.totalClaimLiabilities += amount;
        _touchActivePeriodImpl(ds, periodId_);
    }
    function _clearPeriodClaimAwardsImpl(TandaPay.Data storage ds, uint256 periodId_) public {
        uint256 amount = ds._periodClaimLiabilities[periodId_];
        if (amount == 0) return;
        ds.totalClaimLiabilities -= amount; ds._periodClaimLiabilities[periodId_] = 0;
        uint256[] storage coveredIds = ds._coveredMemberIdsByPeriod[periodId_];
        for (uint256 i; i < coveredIds.length; ++i) ds._claimAward[periodId_][coveredIds[i]] = 0;
        delete ds._coveredMemberIdsByPeriod[periodId_];
        _deactivatePeriodIfEmptyImpl(ds, periodId_);
    }
    function _addTerminalReserveImpl(TandaPay.Data storage ds, uint256 periodId_, uint256 claimId_, uint256 amount) public {
        if (amount == 0) return;
        ds._terminalReserves[periodId_][claimId_] += amount;
        ds._periodTerminalClaimLiabilities[periodId_] += amount; ds.totalClaimLiabilities += amount;
        _touchActivePeriodImpl(ds, periodId_);
    }
    function _subTerminalReserveImpl(TandaPay.Data storage ds, uint256 periodId_, uint256 claimId_, uint256 amount) public {
        if (amount == 0) return;
        ds._terminalReserves[periodId_][claimId_] -= amount;
        ds._periodTerminalClaimLiabilities[periodId_] -= amount; ds.totalClaimLiabilities -= amount;
        _deactivatePeriodIfEmptyImpl(ds, periodId_);
    }
    function _touchActivePeriodImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        if (ds._activePeriodIndex[periodId_] != 0) return;
        if (ds._periods[periodId_].balance == 0 && ds._periodClaimLiabilities[periodId_] == 0 && ds._periodTerminalClaimLiabilities[periodId_] == 0) return;
        ds._activePeriodIds.push(periodId_); ds._activePeriodIndex[periodId_] = ds._activePeriodIds.length;
    }
    function _deactivatePeriodIfEmptyImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        uint256 pos = ds._activePeriodIndex[periodId_];
        if (pos == 0 || ds._periods[periodId_].balance != 0 || ds._periodClaimLiabilities[periodId_] != 0 || ds._periodTerminalClaimLiabilities[periodId_] != 0) return;
        uint256 lastId = ds._activePeriodIds[ds._activePeriodIds.length - 1];
        ds._activePeriodIds[pos - 1] = lastId; ds._activePeriodIndex[lastId] = pos;
        ds._activePeriodIds.pop(); delete ds._activePeriodIndex[periodId_];
    }
    function _captureStrandedImpl(TandaPay.Data storage ds) internal {
        uint256 b = _balanceImpl(ds);
        uint256 liabilities = ds.totalUnallocated + ds.totalSavings + ds._refundTotals[TandaPay.RefundStatus.HELD] + ds._refundTotals[TandaPay.RefundStatus.QUEUED] + ds._refundTotals[TandaPay.RefundStatus.AVAILABLE] + ds.totalClaimLiabilities;
        if (b < liabilities) revert TandaPay.LedgerInvariant();
        uint256 observedX = b - liabilities;
        if (observedX > ds.strandedX) ds.totalInflows += observedX - ds.strandedX;
        ds.strandedX = observedX;
    }
    function _unallocatedImpl(TandaPay.Data storage ds) internal view returns (uint256 sum) {
        for (uint256 i; i < ds._periodIds.length; ++i) sum += ds._periods[ds._periodIds[i]].balance;
    }
    function _savingsTotalImpl(TandaPay.Data storage ds) internal view returns (uint256 sum) { for (uint256 i = 1; i <= ds.memberCount; ++i) sum += ds._members[i].savings; }
    function _claimLiabilitiesImpl(TandaPay.Data storage ds) internal view returns (uint256 sum) {
        for (uint256 p; p < ds._periodIds.length; ++p) {
            uint256 periodId_ = ds._periodIds[p];
            for (uint256 id = 1; id <= ds.memberCount; ++id) sum += ds._claimAward[periodId_][id];
        }
        for (uint256 i = 1; i < ds.nextClaimId; ++i) {
            TandaPay.Claim storage c = ds._claims[i];
            if (c.status == TandaPay.ClaimStatus.WHITELISTED) sum += ds._terminalReserves[c.incidentPeriodId][i];
        }
    }
    function _assertLedgerImpl(TandaPay.Data storage ds) internal {
        _captureStrandedImpl(ds);
        uint256 b = _balanceImpl(ds);
        if (b != ds.totalUnallocated + ds.totalSavings + ds._refundTotals[TandaPay.RefundStatus.HELD] + ds._refundTotals[TandaPay.RefundStatus.QUEUED] + ds._refundTotals[TandaPay.RefundStatus.AVAILABLE] + ds.totalClaimLiabilities + ds.strandedX) revert TandaPay.LedgerInvariant();
        if (ds.totalInflows != ds.totalOutflows + b) revert TandaPay.LedgerInvariant();
    }
    function _assertLedger(TandaPay.Data storage ds) public  { _assertLedgerImpl(ds); }
    function auditLedger(TandaPay.Data storage ds) external view returns (bool ok, uint256 b, uint256 u, uint256 s, uint256 q, uint256 l, uint256 x, uint256 f, uint256 o) {
        b = _balanceImpl(ds); u = _unallocatedImpl(ds); s = _savingsTotalImpl(ds);
        q = ds._refundTotals[TandaPay.RefundStatus.HELD] + ds._refundTotals[TandaPay.RefundStatus.QUEUED] + ds._refundTotals[TandaPay.RefundStatus.AVAILABLE];
        l = _claimLiabilitiesImpl(ds); x = b >= u + s + q + l ? b - u - s - q - l : 0;
        f = ds.totalInflows + (x > ds.strandedX ? x - ds.strandedX : 0); o = ds.totalOutflows;
        ok = u == ds.totalUnallocated && s == ds.totalSavings && l == ds.totalClaimLiabilities && b == u + s + q + l + x && f == o + b;
    }
    function accounting(TandaPay.Data storage ds) external view returns (uint256 b, uint256 u, uint256 s, uint256 q, uint256 l, uint256 x, uint256 f, uint256 o) {
        b = _balanceImpl(ds); u = ds.totalUnallocated; s = ds.totalSavings;
        q = ds._refundTotals[TandaPay.RefundStatus.HELD] + ds._refundTotals[TandaPay.RefundStatus.QUEUED] + ds._refundTotals[TandaPay.RefundStatus.AVAILABLE];
        l = ds.totalClaimLiabilities;
        x = b >= u + s + q + l ? b - u - s - q - l : 0;
        f = ds.totalInflows + (x > ds.strandedX ? x - ds.strandedX : 0); o = ds.totalOutflows;
    }
    function _pull(TandaPay.Data storage ds, address from, uint256 amount) external {
        uint256 beforeBal = _balanceImpl(ds);
        uint256 beforeFrom = ds.token.balanceOf(from);
        ds.token.transferFrom(from, address(this), amount);
        if (_balanceImpl(ds) - beforeBal != amount || beforeFrom - ds.token.balanceOf(from) != amount) revert TandaPay.TransferFailed();
        ds.totalInflows += amount;
    }
    function _push(TandaPay.Data storage ds, address to, uint256 amount) external {
        uint256 beforeBal = _balanceImpl(ds);
        uint256 beforeTo = ds.token.balanceOf(to);
        ds.token.transfer(to, amount);
        if (beforeBal - _balanceImpl(ds) != amount || ds.token.balanceOf(to) - beforeTo != amount) revert TandaPay.TransferFailed();
        ds.totalOutflows += amount;
    }
    function syncTimeBounded(TandaPay.Data storage ds, uint256 maxSteps) external returns (bool complete) {
        return _syncThroughImpl(ds, block.timestamp, maxSteps);
    }
    function syncTime(TandaPay.Data storage ds) external {
        _syncThroughImpl(ds, block.timestamp, 32);
    }
    function syncThrough(TandaPay.Data storage ds, uint256 throughTimestamp) external {
        if (throughTimestamp > block.timestamp) revert TandaPay.BadCalendar();
        _syncThroughImpl(ds, throughTimestamp, 32);
    }
    function _syncThrough(TandaPay.Data storage ds, uint256 ts) public {
        if (!_syncThroughImpl(ds, ts, 32)) revert TandaPay.TimeBehind();
    }
    function _syncThroughImpl(TandaPay.Data storage ds, uint256 ts) internal returns (bool complete) {
        return _syncThroughImpl(ds, ts, 32);
    }
    function _syncThroughImpl(TandaPay.Data storage ds, uint256 ts, uint256 maxSteps) internal returns (bool complete) {
        if (ds._syncing || ds.baseState == TandaPay.BaseState.UNINITIALIZED) return true;
        if (maxSteps == 0) { (bool pending,,) = _nextTransitionImpl(ds, ts); return !pending; }
        if (maxSteps > 64) maxSteps = 64;
        ds._syncing = true;
        uint256[] memory due = new uint256[](64); uint256 n; uint256 steps;
        uint256 through = ds.lastSyncedAt;
        while (steps < maxSteps) {
            (bool has, uint64 at, uint8 kind) = _nextTransitionImpl(ds, ts);
            if (!has) break;
            _processTransitionImpl(ds, kind, at);
            through = at; due[n++] = kind; ++steps;
            if (ds.baseState == TandaPay.BaseState.TERMINATED) break;
        }
        if (ds.baseState != TandaPay.BaseState.TERMINATED) {
            TandaPayMemberLib._releaseMatureRefunds(ds, ts);
            TandaPayMemberLib._maybeReleaseLeavers(ds);
            TandaPayRoleLib._recoverIfDue(ds);
            TandaPaySettlementLib._refreshOverlay(ds);
            TandaPayViewLib._observeLeaders(ds);
        }
        (bool more,,) = _nextTransitionImpl(ds, ts);
        complete = !more || ds.baseState == TandaPay.BaseState.TERMINATED;
        ds.lastSyncedAt = uint64(complete ? ts : through);
        _assertLedgerImpl(ds);
        ds._syncing = false;
        emit TandaPay.TimeSynchronized(uint64(ds.lastSyncedAt), _stateNameImpl(ds), _overlayNameImpl(ds), _trimImpl(due, n));
    }
    function _nextTransitionImpl(TandaPay.Data storage ds, uint256 ts) internal view returns (bool has, uint64 at, uint8 kind) {
        if (ds.baseState == TandaPay.BaseState.UNINITIALIZED || ds.baseState == TandaPay.BaseState.TERMINATED) return (false, 0, 0);
        if (ds.claimHaltDeadline != 0 && ds.claimHaltDeadline <= ts) return (true, ds.claimHaltDeadline, 1);
        if (ds.premiumFreezeDeadline != 0 && ds.premiumFreezeDeadline <= ts &&
            (ds.claimHaltDeadline == 0 || ds.claimHaltDeadline <= ds.premiumFreezeDeadline)) return (true, ds.premiumFreezeDeadline, 2);
        if (ds.pendingHandoverId != 0) {
            TandaPay.Handover storage h = ds._handovers[ds.pendingHandoverId];
            if (h.exists && h.deadline <= ts) return (true, h.deadline, 3);
        }
        if (ds.pendingCRChangeId != 0) {
            TandaPay.CRChange storage c = ds._crChanges[ds.pendingCRChangeId];
            if (c.exists && c.effectiveAt <= ts) return (true, c.effectiveAt, 4);
        }
        TandaPay.Period storage cur = ds._periods[ds.currentPeriodId];
        TandaPay.Month storage curMonth = ds._monthById[cur.monthIndex];
        TandaPay.Month storage nextMonth = ds._monthById[cur.monthIndex + 1];
        if (nextMonth.start != 0 && nextMonth.start <= ts) return (true, nextMonth.start, 5);
        if (curMonth.start != 0 && !cur.s1Closed && !cur.savingsOnly && curMonth.start <= ts) return (true, curMonth.start, 6);
        if (curMonth.start != 0 && !cur.savingsOnly && !cur.whitelistFrozen && uint256(curMonth.start) + 15 days <= ts) return (true, uint64(uint256(curMonth.start) + 15 days), 7);
        if (ds.lastMonthPeriodId != 0) {
            TandaPay.Period storage last = ds._periods[ds.lastMonthPeriodId];
            TandaPay.Month storage lastMonth = ds._monthById[last.monthIndex];
            if (!last.s3Closed && lastMonth.stage3End != 0 && lastMonth.stage3End <= ts) return (true, lastMonth.stage3End, 8);
        }
        return (false, 0, 0);
    }
    function _processTransitionImpl(TandaPay.Data storage ds, uint8 kind, uint64 at) internal {
        if (kind == 1 || kind == 2) { _processEmergencyExpiryImpl(ds, at); return; }
        if (kind == 3) {
            TandaPay.Handover storage h = ds._handovers[ds.pendingHandoverId];
            address next = ds._members[ds.successors[0]].key;
            uint256 nominee = h.nomineeId; h.exists = false; ds.pendingHandoverId = 0;
            TandaPayRoleLib._succeedAt(ds, next, "A30", at);
            emit TandaPay.HandoverExpired(h.id, nominee, next);
            return;
        }
        if (kind == 4) {
            uint256 id = ds.pendingCRChangeId; TandaPay.CRChange storage c = ds._crChanges[id];
            if (ds.baseState == TandaPay.BaseState.FRACTURED || ds.baseState == TandaPay.BaseState.TERMINATED) emit TandaPay.CRChangeCancelled(id, c.effectiveAt);
            else {
                uint256 old = ds.coverageRequirement; ds.coverageRequirement = c.newCR; ds.membershipAtCRSet = TandaPayViewLib._eligibleCount(ds);
                if (ds.membershipAtCRSet == 0) revert TandaPay.BadAmount();
                if (!ds._periods[ds.nextPeriodId].s1Closed) ds._periods[ds.nextPeriodId].cr = c.newCR;
                _recomputePremiumImpl(ds);
                emit TandaPay.CRChangeEffective(id, old, c.newCR, ds.membershipAtCRSet, ds.originalPremium, ds.savingsTarget, c.effectiveAt);
            }
            c.exists = false; ds.pendingCRChangeId = 0;
            return;
        }
        if (kind == 5) { _advancePeriodImpl(ds); return; }
        if (kind == 6) {
            TandaPay.Period storage cur = ds._periods[ds.currentPeriodId];
            TandaPay.Month storage month = ds._monthById[cur.monthIndex];
            TandaPayClaimLib._closePremiumWindow(ds, ds.currentPeriodId, month.start);
            return;
        }
        if (kind == 7) {
            TandaPay.Period storage cur = ds._periods[ds.currentPeriodId];
            TandaPayViewLib._freezeAwards(ds, ds.currentPeriodId);
            return;
        }
        if (kind == 8) {
            TandaPay.Period storage last = ds._periods[ds.lastMonthPeriodId];
            TandaPay.Month storage month = ds._monthById[last.monthIndex];
            TandaPaySettlementLib._closeStage3(ds, ds.lastMonthPeriodId, month.stage3End);
        }
    }
    function _stateNameImpl(TandaPay.Data storage ds) internal view returns (bytes32) {
        if (ds.baseState == TandaPay.BaseState.FRACTURED) return "FRACTURED";
        if (ds.baseState == TandaPay.BaseState.TERMINATED) return "TERMINATED";
        if (ds.baseState == TandaPay.BaseState.INITIALIZED) return "INITIALIZED";
        return "DEFAULT";
    }
    function _overlayNameImpl(TandaPay.Data storage ds) internal view returns (bytes32) {
        if (ds.overlay == TandaPay.Overlay.CLAIM_HALT) return "CLAIM_HALT";
        if (ds.overlay == TandaPay.Overlay.PREMIUM_FREEZE) return "PREMIUM_FREEZE";
        return "NONE";
    }
    function _applyAssignmentsImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        for (uint256 i = 1; i <= ds.memberCount; ++i) {
            TandaPay.Member storage m = ds._members[i];
            if (m.pendingPeriodId == periodId_ && m.pendingSubgroupId != 0) {
                m.subgroupId = m.pendingSubgroupId; m.pendingSubgroupId = 0; m.pendingPeriodId = 0;
                _indexMemberSubgroupImpl(ds, i, m.subgroupId);
            }
        }
    }
    function _trimImpl(uint256[] memory a, uint256 n) internal pure returns (uint256[] memory r) {
        r = new uint256[](n); for (uint256 i; i < n; ++i) r[i] = a[i];
    }
    function _trim(uint256[] memory a, uint256 n) public pure returns (uint256[] memory r)  { return _trimImpl(a, n); }
    function _advancePeriodImpl(TandaPay.Data storage ds) internal {
        uint256 completed = ds.currentPeriodId;
        uint256 oldNext = ds.nextPeriodId;
        uint256 newId = oldNext + 1;
        if (ds._monthById[ds._periods[oldNext].monthIndex + 1].start == 0) revert TandaPay.BadCalendar();
        ds.lastMonthPeriodId = completed; ds.currentPeriodId = oldNext; ds.nextPeriodId = newId;
        _createPeriodImpl(ds, newId, ds._periods[oldNext].monthIndex + 1, false);
        ds._periodIds.push(newId);
        if (ds.hasPendingAssignments) { _applyAssignmentsImpl(ds, oldNext); ds.hasPendingAssignments = false; }
        if (ds.hasExitingMembers) { TandaPayMemberLib._processExitEffectiveness(ds, oldNext); ds.hasExitingMembers = false; }
        emit TandaPay.PeriodAdvanced(completed, newId, completed, oldNext, newId);
    }
    function _processEmergencyExpiryImpl(TandaPay.Data storage ds, uint256 ts) internal {
        if (ds.overlay == TandaPay.Overlay.NONE) return;
        bool claimOpen = ds.claimHaltDeadline != 0 && ts < ds.claimHaltDeadline;
        if (ds.claimHaltDeadline != 0 && ts >= ds.claimHaltDeadline) {
            TandaPaySettlementLib._terminate(ds, 1, _firstOpenShortfallImpl(ds, ds.lastMonthPeriodId), ds.lastMonthPeriodId, _shortImpl(ds._periods[ds.lastMonthPeriodId].cr, ds._periods[ds.lastMonthPeriodId].balance), uint64(ts));
            return;
        }
        // E-1: premium expiry cannot cut short an open claim halt.
        if (ds.premiumFreezeDeadline != 0 && ts >= ds.premiumFreezeDeadline && !claimOpen) {
            TandaPaySettlementLib._terminate(ds, 2, _firstOpenShortfallImpl(ds, ds.currentPeriodId), ds.currentPeriodId, _shortImpl(ds._periods[ds.currentPeriodId].cr, ds._periods[ds.currentPeriodId].balance), uint64(ts));
        }
    }
    function _shortImpl(uint256 a, uint256 b) internal pure returns (uint256) { return a > b ? a - b : 0; }
    function _short(uint256 a, uint256 b) public pure returns (uint256)  { return _shortImpl(a, b); }
    function _firstOpenShortfallImpl(TandaPay.Data storage ds, uint256 escrowId) internal view returns (uint256) {
        return ds._escrowShortfallHead[escrowId];
    }
    function _firstOpenShortfall(TandaPay.Data storage ds, uint256 escrowId) public view returns (uint256)  { return _firstOpenShortfallImpl(ds, escrowId); }
}

/// @notice Linked delegatecall logic; storage layout is TandaPay.Data.
library TandaPayMemberLib {
    using SafeERC20 for address;
    uint256 private constant BPS = 10_000;
    uint256 private constant FRACTURE_BPS = 1_200;
    uint256 private constant PREMIUM_CURE = 1 days;
    uint256 private constant CLAIM_CURE = 3 days;
    uint256 private constant HANDOVER_DELAY = 1 days;
    uint256 private constant LEADER_INACTIVE_DELAY = 7 days;
    uint256 private constant MAX_MEMBERS = 256;
    function premiumQuote(TandaPay.Data storage ds, uint256 memberId_, uint256 periodId_) external view returns (uint256 base, uint256 replenishment, uint256 required, bool savingsOnly) {
        TandaPay.Member storage m = ds._members[memberId_];
        TandaPay.Period storage p = ds._periods[periodId_]; savingsOnly = p.savingsOnly;
        if (savingsOnly) required = m.firstPaid == 0 ? ds.firstInitPayment : basePremiumForImpl(ds, periodId_) + TandaPayLifecycleLib._short(ds.savingsTarget, m.savings);
        else { base = basePremiumForImpl(ds, periodId_); replenishment = TandaPayLifecycleLib._short(ds.savingsTarget, m.savings); required = base + replenishment; }
    }
    function basePremiumForImpl(TandaPay.Data storage ds, uint256 periodId_) public view returns (uint256) {
        TandaPay.Period storage p = ds._periods[periodId_];
        uint256 n = p.validN == 0 ? _projectedValidNImpl(ds, periodId_) : p.validN;
        return n == 0 ? 0 : TandaPayLifecycleLib._ceilDiv(p.cr, n);
    }
    function basePremiumFor(TandaPay.Data storage ds, uint256 periodId_) public view returns (uint256)  { return basePremiumForImpl(ds, periodId_); }
    function _projectedValidNImpl(TandaPay.Data storage ds, uint256 periodId_) internal view returns (uint256 n) {
        for (uint256 id = 1; id <= ds.memberCount; ++id) if (_eligibleForPeriodImpl(ds, id, periodId_)) ++n;
    }
    function payPremium(TandaPay.Data storage ds, uint256 periodId_, uint256 amount, uint256 nonce, uint256[] calldata applyRefundIds, bool appSentAutopay) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (ds.baseState == TandaPay.BaseState.TERMINATED || ds.overlay != TandaPay.Overlay.NONE) revert TandaPay.StateForbidden();
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender);
        TandaPay.Member storage m = ds._members[id];
        if (!TandaPayLifecycleLib._isActive(ds, id) || m.status == TandaPay.MemberStatus.EXITING) revert TandaPay.StateForbidden();
        TandaPay.Period storage p = ds._periods[periodId_];
        if (ds._contributions[periodId_][id].paid) revert TandaPay.AlreadyPaid();
        if (periodId_ != ds.currentPeriodId && periodId_ != ds.nextPeriodId) revert TandaPay.WindowClosed();
        bool firstInit = ds.baseState == TandaPay.BaseState.INITIALIZED && m.firstPaid == 0;
        if (firstInit) {
            if (block.timestamp >= ds._monthById[ds._periods[ds.nextPeriodId].monthIndex].stage1Start) revert TandaPay.WindowClosed();
        } else {
            TandaPay.Month storage month = ds._monthById[p.monthIndex];
            if (month.stage1Start == 0 || block.timestamp < month.stage1Start || block.timestamp >= month.start) revert TandaPay.WindowClosed();
        }
        uint256 required = firstInit ? ds.firstInitPayment : basePremiumForImpl(ds, periodId_) + TandaPayLifecycleLib._short(ds.savingsTarget, m.savings);
        TandaPayLifecycleLib._useNonce(ds, id, nonce);
        uint256 credit = _consumeRefundCreditsImpl(ds, id, amount, applyRefundIds);
        uint256 externalAmount = amount - credit;
        if (externalAmount != 0) TandaPayLifecycleLib._pull(ds, msg.sender, externalAmount);
        _postPremiumImpl(ds, id, periodId_, amount, required, firstInit, externalAmount, credit, appSentAutopay);
        TandaPayLifecycleLib._assertLedger(ds);
    }
    function _consumeRefundCreditsImpl(TandaPay.Data storage ds, uint256 id, uint256 amount, uint256[] calldata ids) internal returns (uint256 credit) {
        for (uint256 i; i < ids.length; ++i) {
            uint256 rid = ids[i];
            if (rid == 0 || rid > ds._refunds.length) revert TandaPay.BadAmount();
            TandaPay.Refund storage r = ds._refunds[rid - 1];
            if (r.memberId != id || r.status != TandaPay.RefundStatus.AVAILABLE || credit + r.amount > amount) revert TandaPay.BadAmount();
            credit += r.amount; r.status = TandaPay.RefundStatus.PAID; ds._refundTotals[TandaPay.RefundStatus.AVAILABLE] -= r.amount;
            emit TandaPay.RefundStatusChanged(rid, TandaPay.RefundStatus.AVAILABLE, TandaPay.RefundStatus.PAID, "APPLIED_TO_PREMIUM");
        }
    }
    function _postPremiumImpl(TandaPay.Data storage ds, uint256 id, uint256 periodId_, uint256 amount, uint256 required, bool firstInit, uint256 externalAmount, uint256 credit, bool appSentAutopay) internal {
        TandaPay.Member storage m = ds._members[id]; TandaPay.Period storage p = ds._periods[periodId_];
        if (amount < required) {
            uint256 rid = _creditRefundImpl(ds, id, periodId_, amount, TandaPay.Cause.UNPAID_INVALID, TandaPay.RefundStatus.AVAILABLE, "UNDERPAYMENT", 0);
            emit TandaPay.PaymentRejected(id, periodId_, amount, rid, 1);
        } else if (firstInit) {
            TandaPayLifecycleLib._addSavingsImpl(ds, id, ds.firstInitPayment); m.firstPaid = block.timestamp;
            emit TandaPay.SavingsCredited(id, periodId_, ds.firstInitPayment);
            uint256 rid;
            if (amount > ds.firstInitPayment) rid = _creditRefundImpl(ds, id, periodId_, amount - ds.firstInitPayment, TandaPay.Cause.UNPAID_INVALID, TandaPay.RefundStatus.AVAILABLE, "EXCESS", 0);
            emit TandaPay.PremiumPaid(id, periodId_, 0, ds.firstInitPayment, externalAmount, credit, rid, true, appSentAutopay);
        } else {
            uint256 base = basePremiumForImpl(ds, periodId_);
            uint256 replenishment = TandaPayLifecycleLib._short(ds.savingsTarget, m.savings);
            TandaPay.Contribution storage c = ds._contributions[periodId_][id];
            c.base += base; c.paid = true; TandaPayLifecycleLib._addPeriodBalanceImpl(ds, periodId_, base); TandaPayLifecycleLib._addSavingsImpl(ds, id, replenishment); m.missedPeriods = 0;
            if (m.status == TandaPay.MemberStatus.UNPAID_INVALID) TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.ACTIVE, "RETURNED");
            if (replenishment != 0) emit TandaPay.SavingsCredited(id, periodId_, replenishment);
            uint256 rid;
            if (amount > required) rid = _creditRefundImpl(ds, id, periodId_, amount - required, TandaPay.Cause.UNPAID_INVALID, TandaPay.RefundStatus.AVAILABLE, "EXCESS", 0);
            emit TandaPay.PremiumPaid(id, periodId_, base, replenishment, externalAmount, credit, rid, false, appSentAutopay);
        }
    }
    function createSubgroup(TandaPay.Data storage ds, uint256 leaderMemberId, bytes32 metadataHash, uint256 effectivePeriodId, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp); TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        if (msg.sender != ds.secretary && msg.sender != ds.advocate) revert TandaPay.Unauthorized();
        if (!TandaPayLifecycleLib._isActive(ds, leaderMemberId) || metadataHash == 0 || effectivePeriodId <= ds.currentPeriodId) revert TandaPay.BadAmount();
        if (++ds.subgroupCount > 64) revert TandaPay.InvalidSubgroupSize();
        ds._subgroups[ds.subgroupCount] = TandaPay.Subgroup(uint32(leaderMemberId), 0, metadataHash, true);
        emit TandaPay.SubgroupCreated(ds.subgroupCount, leaderMemberId, metadataHash, effectivePeriodId);
    }
    function inviteMember(TandaPay.Data storage ds, address candidate, uint256 proposedSubgroupId, bytes32 charterConsentHash, uint256 nonce, uint256 expiry) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.advocate) revert TandaPay.Unauthorized();
        if (ds.baseState == TandaPay.BaseState.FRACTURED || candidate == address(0) || ds.memberIdByKey[candidate] != 0 || charterConsentHash == 0) revert TandaPay.StateForbidden();
        if (!ds._subgroups[proposedSubgroupId].exists || _rosterSizeImpl(ds, proposedSubgroupId) >= 7 || ds.memberCount >= MAX_MEMBERS) revert TandaPay.InvalidSubgroupSize();
        if (expiry < block.timestamp) revert TandaPay.ExpiredAuthorization();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        uint256 id = ++ds.memberCount;
        ds.memberIdByKey[candidate] = id;
        ds._members[id] = TandaPay.Member(candidate, 0, TandaPay.MemberStatus.INVITED, uint32(proposedSubgroupId), ds.nextPeriodId, 0, 0, 0, 0, uint32(id), bytes32(0), false, 0, 1);
        uint256 assignmentId = ds.nextAssignmentId++;
        ds._assignments.push(TandaPay.Assignment(id, 0, proposedSubgroupId, ds.nextPeriodId, uint64(expiry), TandaPay.AssignmentStatus.PENDING, bytes32(0)));
        ds.assignmentIdByMember[id] = assignmentId;
        emit TandaPay.MemberInvited(id, candidate, proposedSubgroupId, nonce, uint64(expiry), charterConsentHash);
    }
    function approveAssignment(TandaPay.Data storage ds, uint256 assignmentId, uint256 memberId_, uint256 toSubgroupId, bool accepted, uint256 effectivePeriodId, uint256 nonce, uint256 deadline, bytes calldata leaderSignature) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 signerId = leaderSignature.length == 0 ? TandaPayLifecycleLib._requireMember(ds, msg.sender) : ds._subgroups[toSubgroupId].leaderId;
        if (deadline < block.timestamp) revert TandaPay.ExpiredAuthorization();
        if (leaderSignature.length != 0) {
            bytes32 digest = TandaPayRoleLib._assignmentDigest(ds, assignmentId, memberId_, toSubgroupId, accepted, effectivePeriodId, nonce, deadline);
            TandaPayRoleLib._recoverCheck(ds, digest, leaderSignature, ds._subgroups[toSubgroupId].leaderId);
        } else if (msg.sender != ds._members[ds._subgroups[toSubgroupId].leaderId].key) revert TandaPay.Unauthorized();
        TandaPayLifecycleLib._useNonce(ds, leaderSignature.length == 0 ? signerId : ds._subgroups[toSubgroupId].leaderId, nonce);
        TandaPay.Assignment storage a = ds._assignments[assignmentId - 1];
        if (a.memberId != memberId_ || a.toSubgroupId != toSubgroupId || a.effectivePeriodId != effectivePeriodId || a.status != TandaPay.AssignmentStatus.PENDING) revert TandaPay.BadAmount();
        if (block.timestamp > a.expiry) revert TandaPay.ExpiredAuthorization();
        TandaPay.Member storage m = ds._members[memberId_];
        if (ds.baseState == TandaPay.BaseState.FRACTURED && m.status == TandaPay.MemberStatus.INVITED) revert TandaPay.StateForbidden();
        if (!ds._subgroups[toSubgroupId].exists || _rosterSizeImpl(ds, toSubgroupId) + (a.fromSubgroupId == toSubgroupId ? 0 : 1) > 7) revert TandaPay.InvalidSubgroupSize();
        a.status = accepted ? TandaPay.AssignmentStatus.LEADER_APPROVED : TandaPay.AssignmentStatus.LEADER_REJECTED;
        if (accepted) {
            a.approvalHash = keccak256(abi.encode(assignmentId, memberId_, toSubgroupId, effectivePeriodId, nonce, deadline));
            _emitAssignmentApprovedImpl(ds, assignmentId, a, ds._subgroups[toSubgroupId].leaderId, uint64(deadline));
        } else {
            if (m.status == TandaPay.MemberStatus.INVITED) TandaPayLifecycleLib._setStatus(ds, memberId_, TandaPay.MemberStatus.QUIT, "ASSIGNMENT_REJECTED");
            emit TandaPay.AssignmentRejected(assignmentId, memberId_, "LEADER_REJECTED");
        }
    }
    function _emitAssignmentApprovedImpl(TandaPay.Data storage ds, uint256 assignmentId, TandaPay.Assignment storage a, uint256 leaderId, uint64 deadline) internal {
        emit TandaPay.AssignmentApprovedByLeader(assignmentId, a.memberId, a.fromSubgroupId, a.toSubgroupId, leaderId, a.approvalHash, deadline, a.effectivePeriodId);
    }
    function respondToAssignment(TandaPay.Data storage ds, uint256 assignmentId, bool accepted, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender); TandaPayLifecycleLib._useNonce(ds, id, nonce);
        TandaPay.Assignment storage a = ds._assignments[assignmentId - 1];
        if (a.memberId != id || a.status != TandaPay.AssignmentStatus.LEADER_APPROVED) revert TandaPay.LeaderApprovalRequired();
        if (block.timestamp > a.expiry) revert TandaPay.ExpiredAuthorization();
        if (ds.baseState == TandaPay.BaseState.FRACTURED && ds._members[id].status == TandaPay.MemberStatus.INVITED) revert TandaPay.StateForbidden();
        if (accepted) {
            a.status = TandaPay.AssignmentStatus.ACCEPTED;
            TandaPay.Member storage m = ds._members[id]; m.pendingSubgroupId = uint32(a.toSubgroupId); m.pendingPeriodId = a.effectivePeriodId; ds.hasPendingAssignments = true;
            if (m.status == TandaPay.MemberStatus.INVITED) { m.subgroupId = uint32(a.toSubgroupId); m.status = TandaPay.MemberStatus.ACTIVE; TandaPayLifecycleLib._indexMemberSubgroupImpl(ds, id, m.subgroupId); } else if (m.status == TandaPay.MemberStatus.UNPAID_INVALID || m.status == TandaPay.MemberStatus.PAID_INVALID) TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.ACTIVE, "REGROUPED");
            emit TandaPay.AssignmentAccepted(assignmentId, id, a.fromSubgroupId, a.toSubgroupId, a.effectivePeriodId);
        } else {
            a.status = TandaPay.AssignmentStatus.MEMBER_REJECTED;
            emit TandaPay.AssignmentRejected(assignmentId, id, "MEMBER_REJECTED");
        }
    }
    function recordJoiningPledge(TandaPay.Data storage ds, uint256 admissionId, bytes32 pledgeHash, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender);
        if (id != admissionId || pledgeHash == 0 || !TandaPayLifecycleLib._isActive(ds, id)) revert TandaPay.BadAmount();
        TandaPay.Member storage m = ds._members[id];
        if (m.pledgeRecorded && m.pledgeHash != pledgeHash) revert TandaPay.BadAmount();
        TandaPayLifecycleLib._useNonce(ds, id, nonce); m.pledgeHash = pledgeHash; m.pledgeRecorded = true;
        emit TandaPay.JoiningPledgeRecorded(id, pledgeHash, admissionId);
    }
    function _rosterSizeImpl(TandaPay.Data storage ds, uint256 subgroupId) internal view returns (uint256 n) {
        uint256[] storage ids = ds._subgroupMemberIds[subgroupId];
        for (uint256 i; i < ids.length; ++i) {
            uint256 id = ids[i]; TandaPay.MemberStatus s = ds._members[id].status;
            if (ds._members[id].subgroupId == subgroupId && (s == TandaPay.MemberStatus.ACTIVE || s == TandaPay.MemberStatus.UNPAID_INVALID || s == TandaPay.MemberStatus.PAID_INVALID || s == TandaPay.MemberStatus.EXITING)) ++n;
        }
    }
    function _eligibleForPeriodImpl(TandaPay.Data storage ds, uint256 memberId_, uint256) internal view returns (bool) {
        TandaPay.Member storage m = ds._members[memberId_];
        return TandaPayLifecycleLib._isActive(ds, memberId_) && m.status != TandaPay.MemberStatus.EXITING && m.status != TandaPay.MemberStatus.PAID_INVALID && m.subgroupId != 0;
    }
    function _eligibleForPeriod(TandaPay.Data storage ds, uint256 memberId_, uint256) external view returns (bool)  { return _eligibleForPeriodImpl(ds, memberId_, 0); }
    function _linkRefundImpl(TandaPay.Data storage ds, uint256 id, uint256 memberId_, TandaPay.RefundStatus status) internal {
        uint256 tail = ds._memberRefundTail[memberId_][status];
        ds._refundPrev[id] = tail; ds._refundNext[id] = 0;
        if (tail == 0) ds._memberRefundHead[memberId_][status] = id;
        else ds._refundNext[tail] = id;
        ds._memberRefundTail[memberId_][status] = id;
    }
    function _unlinkRefundImpl(TandaPay.Data storage ds, uint256 id, uint256 memberId_, TandaPay.RefundStatus status) internal {
        uint256 prev = ds._refundPrev[id]; uint256 next = ds._refundNext[id];
        if (prev == 0) ds._memberRefundHead[memberId_][status] = next;
        else ds._refundNext[prev] = next;
        if (next == 0) ds._memberRefundTail[memberId_][status] = prev;
        else ds._refundPrev[next] = prev;
        delete ds._refundPrev[id]; delete ds._refundNext[id];
    }
    function _indexRefundMaturityImpl(TandaPay.Data storage ds, uint64 eligibleAt) internal {
        if (ds._refundMaturityKnown[eligibleAt]) return;
        ds._refundMaturityKnown[eligibleAt] = true;
        ds._refundMaturities.push(eligibleAt);
        uint256 i = ds._refundMaturities.length - 1;
        while (i != 0 && ds._refundMaturities[i - 1] > eligibleAt) {
            ds._refundMaturities[i] = ds._refundMaturities[i - 1]; --i;
        }
        ds._refundMaturities[i] = eligibleAt;
    }
    function _creditRefundImpl(TandaPay.Data storage ds, uint256 memberId_, uint256 periodId_, uint256 amount, TandaPay.Cause class_, TandaPay.RefundStatus status, bytes32 reason, uint64 eligibleAt) internal returns (uint256 id) {
        if (amount == 0) return 0;
        id = ds.nextRefundId++;
        ds._refunds.push(TandaPay.Refund(memberId_, periodId_, amount, eligibleAt, status, class_));
        ds._refundTotals[status] += amount;
        ds._refundIdsBySourcePeriod[periodId_].push(id);
        _linkRefundImpl(ds, id, memberId_, status);
        if (status == TandaPay.RefundStatus.QUEUED) _indexRefundMaturityImpl(ds, eligibleAt);
        emit TandaPay.RefundCredited(id, memberId_, periodId_, uint8(class_), amount, status, reason, eligibleAt);
    }
    function _creditRefund(TandaPay.Data storage ds, uint256 memberId_, uint256 periodId_, uint256 amount, TandaPay.Cause class_, TandaPay.RefundStatus status, bytes32 reason, uint64 eligibleAt) public returns (uint256 id)  { return _creditRefundImpl(ds, memberId_, periodId_, amount, class_, status, reason, eligibleAt); }
    function _refundStatusImpl(TandaPay.Data storage ds, uint256 id, TandaPay.RefundStatus next, bytes32 reason) internal {
        TandaPay.Refund storage r = ds._refunds[id - 1];
        TandaPay.RefundStatus prev = r.status; if (prev == next) return;
        _unlinkRefundImpl(ds, id, r.memberId, prev);
        ds._refundTotals[prev] -= r.amount; ds._refundTotals[next] += r.amount; r.status = next;
        _linkRefundImpl(ds, id, r.memberId, next);
        if (next == TandaPay.RefundStatus.QUEUED) _indexRefundMaturityImpl(ds, r.eligibleAt);
        emit TandaPay.RefundStatusChanged(id, prev, next, reason);
    }
    function _drainMemberRefundsImpl(TandaPay.Data storage ds, uint256 id) internal returns (uint256 total) {
        for (uint8 status = uint8(TandaPay.RefundStatus.HELD); status <= uint8(TandaPay.RefundStatus.AVAILABLE); ++status) {
            uint256 rid = ds._memberRefundHead[id][TandaPay.RefundStatus(status)];
            while (rid != 0) {
                uint256 next = ds._refundNext[rid];
                total += ds._refunds[rid - 1].amount;
                _refundStatusImpl(ds, rid, TandaPay.RefundStatus.PAID, "DEFECTOR_PUSH");
                rid = next;
            }
        }
    }
    function _refundStatus(TandaPay.Data storage ds, uint256 id, TandaPay.RefundStatus next, bytes32 reason) public  { _refundStatusImpl(ds, id, next, reason); }
    function _releaseHeld(TandaPay.Data storage ds, uint256 periodId_) public {
        uint256[] storage ids = ds._refundIdsBySourcePeriod[periodId_];
        for (uint256 i; i < ids.length; ++i) {
            TandaPay.Refund storage r = ds._refunds[ids[i] - 1];
            if (r.status == TandaPay.RefundStatus.HELD) _refundStatusImpl(ds, ids[i], TandaPay.RefundStatus.AVAILABLE, "CONTENTIOUS_PERIOD_ENDED");
        }
    }
    function _releaseMatureRefunds(TandaPay.Data storage ds, uint256 ts) public {
        while (ds._refundMaturityCursor < ds._refundMaturities.length && ds._refundMaturities[ds._refundMaturityCursor] <= ts) {
            uint64 maturity = ds._refundMaturities[ds._refundMaturityCursor++];
            uint256[] storage ids = ds._refundIdsByMaturity[maturity];
            for (uint256 i; i < ids.length; ++i) {
                TandaPay.Refund storage r = ds._refunds[ids[i] - 1];
                if (r.status == TandaPay.RefundStatus.QUEUED) _refundStatusImpl(ds, ids[i], TandaPay.RefundStatus.AVAILABLE, "N_MINUS_3");
            }
        }
    }
    function withdrawRefund(TandaPay.Data storage ds, uint256[] calldata refundIds, uint256 expectedTotal) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (ds.overlay == TandaPay.Overlay.CLAIM_HALT) revert TandaPay.StateForbidden();
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender);
        if (refundIds.length == 0) revert TandaPay.ZeroRefund();
        uint256 total;
        for (uint256 i; i < refundIds.length; ++i) {
            if (refundIds[i] == 0 || refundIds[i] > ds._refunds.length) revert TandaPay.BadAmount();
            TandaPay.Refund storage r = ds._refunds[refundIds[i] - 1];
            if (r.memberId != id) revert TandaPay.Unauthorized();
            if (r.status == TandaPay.RefundStatus.PAID) revert TandaPay.AlreadyWithdrawn();
            if (r.status != TandaPay.RefundStatus.AVAILABLE) revert TandaPay.StateForbidden();
            total += r.amount;
        }
        if (total == 0 || total != expectedTotal) revert TandaPay.BadAmount();
        for (uint256 i; i < refundIds.length; ++i) _refundStatusImpl(ds, refundIds[i], TandaPay.RefundStatus.PAID, "WITHDRAWN");
        TandaPayLifecycleLib._push(ds, msg.sender, total);
        emit TandaPay.RefundWithdrawn(id, refundIds, total, msg.sender);
        TandaPayLifecycleLib._assertLedger(ds);
    }
    function declareGracefulExit(TandaPay.Data storage ds, uint256 finalPeriodId, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender);
        TandaPay.Member storage m = ds._members[id];
        if (!TandaPayLifecycleLib._isActive(ds, id) || m.status == TandaPay.MemberStatus.EXITING || finalPeriodId != ds.currentPeriodId) revert TandaPay.StateForbidden();
        TandaPay.Month storage month = ds._monthById[ds._periods[ds.currentPeriodId].monthIndex];
        if (!TandaPayClaimLib._hasClaims(ds, ds.currentPeriodId) && block.timestamp >= month.stage1Start) revert TandaPay.WindowClosed();
        TandaPayLifecycleLib._useNonce(ds, id, nonce); m.pendingPeriodId = ds.nextPeriodId; ds.hasExitingMembers = true; TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.EXITING, "GRACEFUL_NOTICE");
        emit TandaPay.GracefulExitDeclared(id, finalPeriodId, uint64(block.timestamp), uint64(ds._monthById[ds._periods[ds.nextPeriodId].monthIndex].start));
    }
    function quit(TandaPay.Data storage ds, uint256 periodId, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (periodId != ds.currentPeriodId) revert TandaPay.BadAmount();
        _declareExitImpl(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), false, bytes32(0), nonce, "MEMBER_QUIT");
    }
    function removeMember(TandaPay.Data storage ds, uint256 memberId_, bytes32 evidenceHash, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.advocate || evidenceHash == 0 || !TandaPayLifecycleLib._isActive(ds, memberId_)) revert TandaPay.Unauthorized();
        _declareExitImpl(ds, memberId_, true, evidenceHash, nonce, "ADVOCATE_REMOVED");
    }
    function _declareExitImpl(TandaPay.Data storage ds, uint256 id, bool removed, bytes32 evidence, uint256 nonce, bytes32 reason) internal {
        TandaPay.Member storage m = ds._members[id];
        if (!TandaPayLifecycleLib._isActive(ds, id) || m.status == TandaPay.MemberStatus.EXITING) revert TandaPay.StateForbidden();
        if (_inStage3ChoiceImpl(ds)) revert TandaPay.StateForbidden();
        TandaPayLifecycleLib._useNonce(ds, removed ? TandaPayLifecycleLib._requireMember(ds, msg.sender) : id, nonce);
        if (!removed) _resetRecoveryImpl(ds, ds.currentPeriodId);
        m.pendingPeriodId = ds.nextPeriodId; ds.hasExitingMembers = true; TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.EXITING, reason);
        if (removed) emit TandaPay.MemberRemoved(id, ds.advocate, evidence, ds.nextPeriodId);
        else emit TandaPay.MemberQuit(id, ds.currentPeriodId, reason, ds.nextPeriodId);
    }
    function _inStage3ChoiceImpl(TandaPay.Data storage ds) internal view returns (bool) {
        if (ds.lastMonthPeriodId == 0 || !TandaPayClaimLib._hasClaims(ds, ds.lastMonthPeriodId)) return false;
        TandaPay.Period storage p = ds._periods[ds.lastMonthPeriodId]; TandaPay.Month storage m = ds._monthById[p.monthIndex];
        return block.timestamp >= m.end && block.timestamp < m.stage3End && !p.s3Closed;
    }
    function _processExitEffectiveness(TandaPay.Data storage ds, uint256 periodId_) public {
        for (uint256 id = 1; id <= ds.memberCount; ++id) {
            TandaPay.Member storage m = ds._members[id];
            if (m.status != TandaPay.MemberStatus.EXITING || m.pendingPeriodId != periodId_) continue;
            uint256 remaining = _rosterSizeImpl(ds, m.subgroupId) - 1;
            if (remaining >= 4) { TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.GRACEFUL_EXITED, "GRACEFUL_EXIT"); emit TandaPay.GracefulExitEffective(id, periodId_ - 1, "GRACEFUL"); }
            else { TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.QUIT, "SUBGROUP_TOO_SMALL"); _resetRecoveryImpl(ds, periodId_); }
            if (ds.secretary == m.key) TandaPayRoleLib._succeed(ds, ds._members[ds.successors[0]].key, "A17/A18");
        }
    }
    function _flushMemberStatusRefundsImpl(TandaPay.Data storage ds, uint256 id, TandaPay.RefundStatus status, bytes32 reason) internal {
        uint256 rid = ds._memberRefundHead[id][status];
        while (rid != 0) {
            uint256 next = ds._refundNext[rid];
            _refundStatusImpl(ds, rid, TandaPay.RefundStatus.AVAILABLE, reason);
            rid = next;
        }
    }
    function _flushMemberQueuedRefundsImpl(TandaPay.Data storage ds, uint256 id, bytes32 reason) internal {
        _flushMemberStatusRefundsImpl(ds, id, TandaPay.RefundStatus.QUEUED, reason);
    }
    function _flushMemberStatusRefunds(TandaPay.Data storage ds, uint256 id, TandaPay.RefundStatus status, bytes32 reason) public {
        _flushMemberStatusRefundsImpl(ds, id, status, reason);
    }
    function _maybeReleaseLeavers(TandaPay.Data storage ds) public {
        if (!ds.hasReleasableLeavers) return;
        ds.hasReleasableLeavers = false;
        for (uint256 id = 1; id <= ds.memberCount; ++id) {
            TandaPay.Member storage m = ds._members[id]; TandaPay.MemberStatus s = m.status;
            if (s != TandaPay.MemberStatus.QUIT && s != TandaPay.MemberStatus.REMOVED && s != TandaPay.MemberStatus.GRACEFUL_EXITED) continue;
            if (m.savings != 0) {
                if (m.lastCoveredPeriodId != 0 && !ds._periods[m.lastCoveredPeriodId].s3Closed) { ds.hasReleasableLeavers = true; continue; }
                uint256 amount = m.savings; TandaPayLifecycleLib._subSavingsImpl(ds, id, amount);
                _creditRefundImpl(ds, id, m.lastCoveredPeriodId, amount, TandaPay.Cause.UNPAID_INVALID, TandaPay.RefundStatus.AVAILABLE, "EXIT_SAVINGS", 0);
            }
            _flushMemberQueuedRefundsImpl(ds, id, "EXIT_QUEUE_FLUSH");
        }
    }
    function _resetRecoveryImpl(TandaPay.Data storage ds, uint256 periodId_) internal { ds.stablePeriodCount = 0; if (periodId_ != 0) ds._periods[periodId_].recoveryReset = true; }
    function _resetRecovery(TandaPay.Data storage ds, uint256 periodId_) public  { _resetRecoveryImpl(ds, periodId_); }
}

/// @notice Linked delegatecall logic; storage layout is TandaPay.Data.
library TandaPayClaimLib {
    using SafeERC20 for address;
    uint256 private constant BPS = 10_000;
    uint256 private constant FRACTURE_BPS = 1_200;
    uint256 private constant PREMIUM_CURE = 1 days;
    uint256 private constant CLAIM_CURE = 3 days;
    uint256 private constant HANDOVER_DELAY = 1 days;
    uint256 private constant LEADER_INACTIVE_DELAY = 7 days;
    uint256 private constant MAX_MEMBERS = 256;
    function fileClaimCommitment(TandaPay.Data storage ds, TandaPay.FileClaimInput calldata q) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender);
        if (q.incidentPeriodId != ds.currentPeriodId || q.evidenceHash == 0 || q.filingHash == 0 || q.evidenceVersion == 0) revert TandaPay.ClaimNotEligible();
        TandaPay.Period storage p = ds._periods[q.incidentPeriodId]; TandaPay.Month storage month = ds._monthById[p.monthIndex];
        if (block.timestamp < month.start || block.timestamp >= month.end || q.incidentAt < month.start || q.incidentAt >= month.end) revert TandaPay.WindowClosed();
        if (!ds._covered[q.incidentPeriodId][id] || ds._activeClaim[q.incidentPeriodId][msg.sender] != 0) revert TandaPay.ClaimNotEligible();
        uint256[] memory ids = new uint256[](q.coClaimants.length + 1); ids[0] = id;
        for (uint256 i; i < q.coClaimants.length; ++i) {
            uint256 cid = ds.memberIdByKey[q.coClaimants[i]];
            if (cid == 0 || !ds._covered[q.incidentPeriodId][cid] || ds._activeClaim[q.incidentPeriodId][q.coClaimants[i]] != 0) revert TandaPay.ClaimNotEligible();
            for (uint256 j; j < i; ++j) if (ids[j + 1] == cid) revert TandaPay.BadAmount();
            ids[i + 1] = cid;
        }
        TandaPayViewLib._sort(ids); TandaPayLifecycleLib._useNonce(ds, id, q.nonce);
        uint256 claimId = ds.nextClaimId++;
        TandaPay.Claim storage c = ds._claims[claimId];
        c.incidentPeriodId = q.incidentPeriodId; c.incidentAt = q.incidentAt; c.evidenceHash = q.evidenceHash;
        c.evidenceVersion = q.evidenceVersion; c.filingHash = q.filingHash; c.status = TandaPay.ClaimStatus.FILED; c.claimants = TandaPayViewLib._to32(ids);
        for (uint256 i; i < ids.length; ++i) ds._activeClaim[q.incidentPeriodId][ds._members[ids[i]].key] = claimId;
        emit TandaPay.ClaimFiled(claimId, q.incidentPeriodId, q.incidentAt, ids, q.evidenceHash, q.evidenceVersion, q.filingHash);
    }
    function whitelistClaim(TandaPay.Data storage ds, uint256 claimId, bytes32 reviewHash, bytes32 writeupHash, bytes32 leaderReviewHash, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.secretary) revert TandaPay.Unauthorized();
        TandaPay.Claim storage c = ds._claims[claimId];
        if (c.status != TandaPay.ClaimStatus.FILED || reviewHash == 0 || writeupHash == 0 || leaderReviewHash == 0) revert TandaPay.ClaimNotEligible();
        TandaPay.Period storage p = ds._periods[c.incidentPeriodId]; TandaPay.Month storage month = ds._monthById[p.monthIndex];
        if (block.timestamp < month.start || block.timestamp >= uint256(month.start) + 15 days) revert TandaPay.WindowClosed();
        for (uint256 i; i < c.claimants.length; ++i) if (!ds._covered[c.incidentPeriodId][c.claimants[i]]) revert TandaPay.ClaimNotEligible();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        c.status = TandaPay.ClaimStatus.WHITELISTED; c.reviewHash = reviewHash; c.writeupHash = writeupHash; c.leaderReviewHash = leaderReviewHash;
        if (!ds._periodHasWhitelistedClaim[c.incidentPeriodId]) ds._periodHasWhitelistedClaim[c.incidentPeriodId] = true;
        ds._whitelistedClaimIdsByPeriod[c.incidentPeriodId].push(claimId);
        _emitWhitelistImpl(ds, claimId, c, reviewHash, writeupHash, leaderReviewHash);
    }
    function _emitWhitelistImpl(TandaPay.Data storage ds, uint256 claimId, TandaPay.Claim storage c, bytes32 reviewHash, bytes32 writeupHash, bytes32 leaderReviewHash) internal {
        emit TandaPay.ClaimWhitelisted(claimId, c.incidentPeriodId, ds.currentPeriodId, TandaPayViewLib._to256(ds, c.claimants), c.evidenceHash, c.evidenceVersion, reviewHash, writeupHash, leaderReviewHash, keccak256(abi.encode(claimId, ds.currentPeriodId, c.claimants)));
    }
    function finalizeClaim(TandaPay.Data storage ds, uint256 incidentPeriodId, uint256[] calldata claimIds, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender);
        TandaPay.Period storage p = ds._periods[incidentPeriodId]; TandaPay.Month storage month = ds._monthById[p.monthIndex];
        if (incidentPeriodId != ds.lastMonthPeriodId || block.timestamp < month.end || block.timestamp >= month.stage3End) revert TandaPay.WindowClosed();
        TandaPay.Contribution storage c = ds._contributions[incidentPeriodId][id];
        if (c.defected) revert TandaPay.AlreadyDefected();
        if (c.finalized) revert TandaPay.AlreadyFinalized();
        if (!ds._covered[incidentPeriodId][id] || c.base == 0 || !p.whitelistFrozen || claimIds.length == 0) revert TandaPay.ClaimNotWhitelisted();
        for (uint256 i; i < claimIds.length; ++i) {
            TandaPay.Claim storage claim = ds._claims[claimIds[i]];
            if (claim.status != TandaPay.ClaimStatus.WHITELISTED || claim.incidentPeriodId != incidentPeriodId) revert TandaPay.ClaimNotWhitelisted();
        }
        TandaPayLifecycleLib._useNonce(ds, id, nonce); _finalizeMember(ds, incidentPeriodId, id, true, claimIds);
    }
    function _finalizeMember(TandaPay.Data storage ds, uint256 periodId_, uint256 memberId_, bool explicit, uint256[] memory claimIds) public {
        TandaPay.Contribution storage c = ds._contributions[periodId_][memberId_];
        if (c.finalized || c.defected) return;
        c.finalized = true; TandaPay.Period storage p = ds._periods[periodId_];
        TandaPayLifecycleLib._subPeriodBalanceImpl(ds, periodId_, c.base);
        c.finalizedReserve = c.base;
        TandaPayLifecycleLib._addClaimAwardImpl(ds, periodId_, memberId_, c.base);
        emit TandaPay.ClaimFinalized(periodId_, claimIds, memberId_, explicit, c.base);
    }
    function defect(TandaPay.Data storage ds, uint256 incidentPeriodId, uint256[] calldata claimIds, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 id = TandaPayLifecycleLib._requireMember(ds, msg.sender);
        TandaPay.Period storage p = ds._periods[incidentPeriodId]; TandaPay.Month storage month = ds._monthById[p.monthIndex];
        if (incidentPeriodId != ds.lastMonthPeriodId || block.timestamp < month.end || block.timestamp >= month.stage3End) revert TandaPay.WindowClosed();
        TandaPay.Contribution storage c = ds._contributions[incidentPeriodId][id];
        if (c.defected) revert TandaPay.AlreadyDefected();
        if (c.finalized) revert TandaPay.AlreadyFinalized();
        if (!p.whitelistFrozen || claimIds.length == 0) revert TandaPay.ClaimNotWhitelisted();
        for (uint256 i; i < claimIds.length; ++i) {
            TandaPay.Claim storage claim = ds._claims[claimIds[i]];
            if (claim.status != TandaPay.ClaimStatus.WHITELISTED || claim.incidentPeriodId != incidentPeriodId) revert TandaPay.ClaimNotWhitelisted();
        }
        if (!ds._covered[incidentPeriodId][id] && !ds._paidInvalid[incidentPeriodId][id] && c.base == 0) revert TandaPay.ClaimNotEligible();
        TandaPayLifecycleLib._useNonce(ds, id, nonce);
        TandaPay.Member storage m = ds._members[id]; TandaPay.DefectVars memory v;
        v.subgroupId = m.subgroupId; v.escrowRefund = c.base; v.savingsRefund = m.savings;
        if (c.base != 0) { TandaPayLifecycleLib._subPeriodBalanceImpl(ds, incidentPeriodId, c.base); c.base = 0; }
        TandaPayLifecycleLib._subSavingsImpl(ds, id, m.savings);
        v.other = TandaPayMemberLib._drainMemberRefundsImpl(ds, id);
        c.defected = true; m.lastCoveredPeriodId = incidentPeriodId;
        TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.DEFECTOR, "DEFECTED");
        if (ds.secretary == m.key) TandaPayRoleLib._succeed(ds, ds._members[ds.successors[0]].key, "A13");
        TandaPayMemberLib._resetRecovery(ds, incidentPeriodId); ++p.defectorCount;
        if (v.escrowRefund != 0) _createShortfallImpl(ds, incidentPeriodId, TandaPay.Cause.DEFECTOR, v.escrowRefund, 0, v.subgroupId);
        TandaPay.Contribution storage nc = ds._contributions[ds.currentPeriodId][id];
        if (nc.base != 0) { v.nextRefund = nc.base; TandaPayLifecycleLib._subPeriodBalanceImpl(ds, ds.currentPeriodId, nc.base); _createShortfallImpl(ds, ds.currentPeriodId, TandaPay.Cause.DEFECTOR, nc.base, 0, v.subgroupId); nc.base = 0; }
        v.total = v.escrowRefund + v.nextRefund + v.savingsRefund + v.other;
        if (v.total != 0) TandaPayLifecycleLib._push(ds, m.key, v.total);
        v.fractured = ds.baseState == TandaPay.BaseState.FRACTURED;
        if (!v.fractured && p.coveredN != 0 && p.defectorCount * BPS >= uint256(p.coveredN) * FRACTURE_BPS) {
            ds.baseState = TandaPay.BaseState.FRACTURED; v.fractured = true; emit TandaPay.FractureEntered(incidentPeriodId, p.defectorCount, p.coveredN);
        }
        emit TandaPay.MemberDefected(id, incidentPeriodId, claimIds, v.escrowRefund + v.nextRefund, v.savingsRefund, v.other, v.total, v.subgroupId, v.fractured);
        TandaPayLifecycleLib._assertLedger(ds);
    }
    function _closePremiumWindow(TandaPay.Data storage ds, uint256 periodId_, uint64 effectiveAt) external {
        TandaPay.Period storage p = ds._periods[periodId_];
        if (p.s1Closed || p.savingsOnly) return;
        p.s1Closed = true;
        uint256 paidCount; uint32 validSubgroups;
        for (uint256 sg = 1; sg <= ds.subgroupCount; ++sg) {
            uint256[] storage members = ds._subgroupMemberIds[sg];
            uint256 count; uint256[] memory invalid = new uint256[](members.length); uint256 invalidN;
            for (uint256 i; i < members.length; ++i) {
                uint256 id = members[i]; TandaPay.Member storage m = ds._members[id];
                if (m.subgroupId != sg || m.status == TandaPay.MemberStatus.EXITING || !TandaPayLifecycleLib._isActive(ds, id)) continue;
                if (ds._contributions[periodId_][id].paid) { ++count; ++paidCount; }
                else if (m.status != TandaPay.MemberStatus.UNPAID_INVALID || m.missedPeriods > 0) {
                    if (ds.baseState == TandaPay.BaseState.FRACTURED || m.missedPeriods > 0) {
                        m.missedPeriods = 0; TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.QUIT, "UNPAID_Q"); TandaPayMemberLib._resetRecovery(ds, periodId_);
                        if (ds.secretary == m.key) TandaPayRoleLib._succeed(ds, ds._members[ds.successors[0]].key, "A14");
                    } else { m.missedPeriods = 1; TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.UNPAID_INVALID, "UNPAID_INVALID"); TandaPayMemberLib._resetRecovery(ds, periodId_); }
                }
            }
            if (count >= 4 && count <= 7) ++validSubgroups;
            else if (count != 0) {
                for (uint256 i; i < members.length; ++i) {
                    uint256 id = members[i];
                    if (ds._members[id].subgroupId == sg && ds._contributions[periodId_][id].paid) { invalid[invalidN++] = id; _markPaidInvalidImpl(ds, periodId_, id); }
                }
                emit TandaPay.SubgroupInvalidated(sg, periodId_, count, TandaPayLifecycleLib._trim(invalid, invalidN));
            }
        }
        p.validSubgroups = validSubgroups;
        if (validSubgroups < 3) { TandaPaySettlementLib._terminate(ds, 3, 0, periodId_, TandaPayLifecycleLib._short(p.cr, p.balance), effectiveAt); return; }
        uint256 n = _countCoveredImpl(ds, periodId_); p.validN = n; p.coveredN = uint32(n);
        if (n == 0) { TandaPaySettlementLib._terminate(ds, 3, 0, periodId_, p.cr, effectiveAt); return; }
        if (ds.baseState == TandaPay.BaseState.INITIALIZED) ds.baseState = TandaPay.BaseState.DEFAULT;
        _createMissingShortfall(ds, periodId_, TandaPay.Cause.UNPAID_INVALID, effectiveAt);
        _cureEscrow(ds, periodId_, effectiveAt);
        if (ds._periods[periodId_].balance >= p.cr) _activateCoverageImpl(ds, periodId_);
        else _setPremiumDeadline(ds, periodId_, effectiveAt);
        emit TandaPay.PremiumWindowClosed(periodId_, validSubgroups, n, paidCount, ds.premiumFreezeDeadline, ds.baseState == TandaPay.BaseState.TERMINATED);
    }
    function _markPaidInvalidImpl(TandaPay.Data storage ds, uint256 periodId_, uint256 id) internal {
        TandaPay.Period storage p = ds._periods[periodId_]; TandaPay.Contribution storage c = ds._contributions[periodId_][id];
        ds._covered[periodId_][id] = false; ds._paidInvalid[periodId_][id] = true;
        TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.PAID_INVALID, "SUBGROUP_INVALID");
        if (c.base != 0) {
            uint256 amount = c.base; TandaPayLifecycleLib._subPeriodBalanceImpl(ds, periodId_, amount); c.base = 0;
            TandaPayMemberLib._creditRefund(ds, id, periodId_, amount, TandaPay.Cause.PAID_INVALID, TandaPay.RefundStatus.HELD, "SUBGROUP_INVALID", 0);
        }
    }
    function _countCoveredImpl(TandaPay.Data storage ds, uint256 periodId_) internal view returns (uint256 n) {
        for (uint256 id = 1; id <= ds.memberCount; ++id) {
            TandaPay.Member storage m = ds._members[id];
            if (m.subgroupId >= 1 && m.subgroupId <= ds.subgroupCount && TandaPayLifecycleLib._isActive(ds, id) && m.status != TandaPay.MemberStatus.PAID_INVALID && ds._contributions[periodId_][id].paid) ++n;
        }
    }
    function _activateCoverageImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        TandaPay.Period storage p = ds._periods[periodId_];
        if (p.balance < p.cr || p.validN == 0) return;
        uint256[] memory ids = new uint256[](p.validN); uint256 n;
        for (uint256 id = 1; id <= ds.memberCount; ++id) {
            TandaPay.Member storage m = ds._members[id];
            if (m.subgroupId >= 1 && m.subgroupId <= ds.subgroupCount && TandaPayLifecycleLib._isActive(ds, id) && m.status != TandaPay.MemberStatus.PAID_INVALID && ds._contributions[periodId_][id].paid && !ds._covered[periodId_][id]) {
                ds._covered[periodId_][id] = true; ds._coveredMemberIdsByPeriod[periodId_].push(id); m.lastCoveredPeriodId = periodId_; ids[n++] = id;
            }
        }
        p.coveredN = uint32(n);
        if (n != 0) emit TandaPay.CoverageActivated(periodId_, ids, periodId_);
    }
    function _closeShortfallImpl(TandaPay.Data storage ds, uint256 id) internal {
        TandaPay.Shortfall storage s = ds._shortfalls[id - 1];
        if (!s.open) return;
        ds._escrowOpenShortfallResidual[s.escrowId] -= s.residual;
        uint256 prev = ds._shortfallPrev[id]; uint256 next = ds._shortfallNext[id];
        if (prev == 0) ds._escrowShortfallHead[s.escrowId] = next;
        else ds._shortfallNext[prev] = next;
        if (next == 0) ds._escrowShortfallTail[s.escrowId] = prev;
        else ds._shortfallPrev[next] = prev;
        delete ds._shortfallPrev[id]; delete ds._shortfallNext[id];
        s.residual = 0; s.open = false;
    }
    function _createShortfallImpl(TandaPay.Data storage ds, uint256 escrowId, TandaPay.Cause cause, uint256 amount, uint64 deadline, uint256 subgroupId) internal {
        if (amount == 0) return;
        uint256 id = ds._shortfalls.length + 1;
        ds._shortfalls.push(TandaPay.Shortfall(escrowId, amount, amount, deadline, cause, true));
        ds._shortfallSubgroups[id] = subgroupId;
        ds._escrowOpenShortfallResidual[escrowId] += amount;
        uint256 tail = ds._escrowShortfallTail[escrowId];
        ds._shortfallPrev[id] = tail;
        if (tail == 0) ds._escrowShortfallHead[escrowId] = id;
        else ds._shortfallNext[tail] = id;
        ds._escrowShortfallTail[escrowId] = id;
        emit TandaPay.ShortfallCreated(id, cause, escrowId, amount, deadline);
    }
    function _escrowAssetsImpl(TandaPay.Data storage ds, uint256 escrowId) internal view returns (uint256) {
        return ds._periods[escrowId].balance + (_hasClaims(ds, escrowId) ? TandaPaySettlementLib._claimLiabilitiesForPeriod(ds, escrowId) : 0);
    }
    function _createMissingShortfall(TandaPay.Data storage ds, uint256 escrowId, TandaPay.Cause cause, uint64 at) public {
        uint256 tracked = ds._escrowOpenShortfallResidual[escrowId];
        uint256 missing = TandaPayLifecycleLib._short(ds._periods[escrowId].cr, _escrowAssetsImpl(ds, escrowId));
        if (missing > tracked) _createShortfallImpl(ds, escrowId, cause, missing - tracked, at, 0);
    }
    function _closeAllShortfallsImpl(TandaPay.Data storage ds, uint256 escrowId) internal {
        uint256 id = ds._escrowShortfallHead[escrowId];
        while (id != 0) {
            uint256 next = ds._shortfallNext[id]; uint256 amount = ds._shortfalls[id - 1].amount;
            _closeShortfallImpl(ds, id); emit TandaPay.ShortfallCured(id, amount);
            id = next;
        }
    }
    function _cureEscrow(TandaPay.Data storage ds, uint256 escrowId, uint64 at) public {
        if (_escrowAssetsImpl(ds, escrowId) >= ds._periods[escrowId].cr) {
            _closeAllShortfallsImpl(ds, escrowId);
            return;
        }
        uint256 id;
        for (uint8 cause; cause <= uint8(TandaPay.Cause.PAID_INVALID); ++cause) {
            id = ds._escrowShortfallHead[escrowId];
            while (id != 0) {
                uint256 next = ds._shortfallNext[id];
                TandaPay.Shortfall storage s = ds._shortfalls[id - 1];
                if (s.open && s.escrowId == escrowId && uint8(s.cause) == cause) {
                    uint256 need = TandaPayLifecycleLib._short(ds._periods[escrowId].cr, _escrowAssetsImpl(ds, escrowId));
                    if (need == 0) { _closeAllShortfallsImpl(ds, escrowId); return; }
                    uint256 allocation = s.residual < need ? s.residual : need;
                    if (cause == uint8(TandaPay.Cause.DEFECTOR)) {
                        uint256 preferred = ds._shortfallSubgroups[id];
                        _debitWaterfillImpl(ds, id, escrowId, allocation, preferred, 0);
                        _debitWaterfillImpl(ds, id, escrowId, s.residual < need ? s.residual : need, preferred, 2);
                    } else _debitWaterfillImpl(ds, id, escrowId, allocation, 0, 1);
                    if (s.residual == 0) { _closeShortfallImpl(ds, id); emit TandaPay.ShortfallCured(id, s.amount); }
                }
                id = next;
            }
        }
        _createMissingShortfall(ds, escrowId, TandaPay.Cause.UNPAID_INVALID, at);
        id = ds._escrowShortfallHead[escrowId];
        while (id != 0) {
            uint256 next = ds._shortfallNext[id];
            TandaPay.Shortfall storage s = ds._shortfalls[id - 1];
            if (s.open && s.escrowId == escrowId && s.residual != 0) {
                uint256 need = TandaPayLifecycleLib._short(ds._periods[escrowId].cr, _escrowAssetsImpl(ds, escrowId));
                _debitWaterfillImpl(ds, id, escrowId, s.residual < need ? s.residual : need, 0, 1);
                if (s.residual == 0 || _escrowAssetsImpl(ds, escrowId) >= ds._periods[escrowId].cr) { _closeShortfallImpl(ds, id); emit TandaPay.ShortfallCured(id, s.amount); }
            }
            id = next;
        }
    }
    function _debitWaterfillImpl(TandaPay.Data storage ds, uint256 shortfallId, uint256 periodId_, uint256 amount, uint256 preferredSubgroup, uint8 tier) internal {
        TandaPay.Shortfall storage s = ds._shortfalls[shortfallId - 1]; TandaPay.WaterfillVars memory v;
        uint256[] memory ids = new uint256[](ds.memberCount);
        for (v.id = 1; v.id <= ds.memberCount; ++v.id) {
            TandaPay.Member storage m = ds._members[v.id];
            if (!ds._covered[periodId_][v.id] || m.savings == 0) continue;
            if (tier == 0 && m.subgroupId != preferredSubgroup) continue;
            if (tier == 2 && preferredSubgroup != 0 && m.subgroupId == preferredSubgroup) continue;
            ids[v.n++] = v.id;
        }
        v.remaining = amount;
        while (v.remaining != 0 && v.n != 0) {
            v.share = v.remaining / v.n; v.extra = v.remaining % v.n; v.used = 0; v.kept = 0;
            for (uint256 i; i < v.n; ++i) {
                v.id = ids[i]; v.allowance = v.share + (i < v.extra ? 1 : 0);
                v.take = v.allowance < ds._members[v.id].savings ? v.allowance : ds._members[v.id].savings;
                if (v.take != 0) {
                    TandaPayLifecycleLib._subSavingsImpl(ds, v.id, v.take);
                    TandaPayLifecycleLib._addPeriodBalanceImpl(ds, periodId_, v.take);
                    s.residual -= v.take; ds._escrowOpenShortfallResidual[periodId_] -= v.take;
                    v.used += v.take; v.remaining -= v.take;
                    emit TandaPay.SavingsDebited(shortfallId, v.id, v.take, ds._members[v.id].savings, tier);
                }
                if (ds._members[v.id].savings != 0) ids[v.kept++] = v.id;
            }
            v.n = v.kept; if (v.used == 0) break;
        }
    }
    function _setPremiumDeadline(TandaPay.Data storage ds, uint256 escrowId, uint64 at) public {
        if (ds._escrowOpenShortfallResidual[escrowId] != 0) {
            ds.premiumFreezeDeadline = uint64(uint256(at) + PREMIUM_CURE);
            uint256 id = ds._escrowShortfallHead[escrowId];
            while (id != 0) {
                ds._shortfalls[id - 1].deadline = ds.premiumFreezeDeadline;
                id = ds._shortfallNext[id];
            }
            ds.overlay = ds.claimHaltDeadline == 0 ? TandaPay.Overlay.PREMIUM_FREEZE : TandaPay.Overlay.CLAIM_HALT;
        }
    }
    function injectShortfall(TandaPay.Data storage ds, uint256 shortfallId, uint256 amount, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.secretary || ds.overlay == TandaPay.Overlay.NONE) revert TandaPay.Unauthorized();
        if (shortfallId == 0 || shortfallId > ds._shortfalls.length) revert TandaPay.BadAmount();
        TandaPay.Shortfall storage s = ds._shortfalls[shortfallId - 1];
        if (!s.open || s.residual != amount || amount == 0) revert TandaPay.BadAmount();
        uint256 claimResidual = _escrowResidual(ds, ds.lastMonthPeriodId);
        if (claimResidual != 0 && s.escrowId != ds.lastMonthPeriodId) revert TandaPay.StateForbidden();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        TandaPayLifecycleLib._pull(ds, msg.sender, amount); TandaPayLifecycleLib._addPeriodBalanceImpl(ds, s.escrowId, amount); _closeShortfallImpl(ds, shortfallId);
        emit TandaPay.ShortfallCured(shortfallId, s.amount);
        emit TandaPay.SecretaryInjected(shortfallId, s.escrowId, msg.sender, amount, 0, true);
        _activateCoverageImpl(ds, s.escrowId); TandaPaySettlementLib._settleIfFunded(ds, ds.lastMonthPeriodId);
        TandaPaySettlementLib._refreshOverlay(ds); TandaPayLifecycleLib._assertLedger(ds);
    }
    function _escrowResidual(TandaPay.Data storage ds, uint256 escrowId) public view returns (uint256) {
        return ds._escrowOpenShortfallResidual[escrowId];
    }
    function _hasClaims(TandaPay.Data storage ds, uint256 periodId_) public view returns (bool) {
        return ds._periodHasWhitelistedClaim[periodId_];
    }
    function _periodAwards(TandaPay.Data storage ds, uint256 periodId_) public view returns (uint256 sum) {
        uint256[] storage ids = ds._whitelistedClaimIdsByPeriod[periodId_];
        for (uint256 i; i < ids.length; ++i) {
            TandaPay.Claim storage c = ds._claims[ids[i]];
            for (uint256 j; j < c.awards.length; ++j) sum += c.awards[j];
        }
        return sum;
    }
    function _cascadePaidInvalid(TandaPay.Data storage ds, uint256 periodId_) public {
        if (ds._periods[periodId_].savingsOnly || ds._periods[periodId_].defectorCount == 0) return;
        uint256 nextId = ds.currentPeriodId;
        for (uint256 sg = 1; sg <= ds.subgroupCount; ++sg) {
            uint256[] storage members = ds._subgroupMemberIds[sg]; uint256 count;
            for (uint256 i; i < members.length; ++i) {
                uint256 id = members[i];
                if (ds._members[id].subgroupId == sg && ds._contributions[nextId][id].paid && !ds._contributions[periodId_][id].defected) ++count;
            }
            if (count > 0 && count < 4) for (uint256 i; i < members.length; ++i) {
                uint256 id = members[i];
                if (ds._members[id].subgroupId == sg && ds._contributions[nextId][id].paid && !ds._contributions[periodId_][id].defected) _markPaidInvalidImpl(ds, nextId, id);
            }
        }
    }
    function _validSubgroupsAfter(TandaPay.Data storage ds, uint256 periodId_) public view returns (uint256 n) {
        if (ds._periods[periodId_].defectorCount == 0) return ds._periods[periodId_].validSubgroups;
        for (uint256 sg = 1; sg <= ds.subgroupCount; ++sg) {
            uint256[] storage members = ds._subgroupMemberIds[sg]; uint256 count;
            for (uint256 i; i < members.length; ++i) {
                uint256 id = members[i];
                if (ds._members[id].subgroupId == sg && ds._contributions[periodId_][id].paid && !ds._contributions[periodId_][id].defected) ++count;
            }
            if (count >= 4 && count <= 7) ++n;
        }
        return n;
    }
}

/// @notice Linked delegatecall logic; storage layout is TandaPay.Data.
library TandaPaySettlementLib {
    using SafeERC20 for address;
    uint256 private constant BPS = 10_000;
    uint256 private constant FRACTURE_BPS = 1_200;
    uint256 private constant PREMIUM_CURE = 1 days;
    uint256 private constant CLAIM_CURE = 3 days;
    uint256 private constant HANDOVER_DELAY = 1 days;
    uint256 private constant LEADER_INACTIVE_DELAY = 7 days;
    uint256 private constant MAX_MEMBERS = 256;
    function closeStage3(TandaPay.Data storage ds, uint256 incidentPeriodId) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        TandaPay.Period storage p = ds._periods[incidentPeriodId];
        if (p.s3Closed) return;
        TandaPay.Month storage m = ds._monthById[p.monthIndex];
        if (block.timestamp < m.stage3End) revert TandaPay.WindowNotOpen();
        _closeStage3Impl(ds, incidentPeriodId, m.stage3End); TandaPayLifecycleLib._assertLedger(ds);
    }
    function _closeStage3Impl(TandaPay.Data storage ds, uint256 periodId_, uint64 effectiveAt) internal {
        TandaPay.Period storage p = ds._periods[periodId_];
        if (p.s3Closed) return;
        p.s3Closed = true;
        if (p.savingsOnly) {
            _settleNoClaimImpl(ds, periodId_);
            emit TandaPay.Stage3Closed(periodId_, 0, 0, 0, uint32(ds.stablePeriodCount), 0, false);
            return;
        }
        TandaPayViewLib._freezeAwards(ds, periodId_);
        bool hasClaims = TandaPayClaimLib._hasClaims(ds, periodId_);
        if (hasClaims) {
            uint256[] storage coveredIds = ds._coveredMemberIdsByPeriod[periodId_];
            for (uint256 i; i < coveredIds.length; ++i) {
                uint256 id = coveredIds[i];
                if (ds._covered[periodId_][id] && !ds._contributions[periodId_][id].defected) TandaPayClaimLib._finalizeMember(ds, periodId_, id, false, TandaPayViewLib._noClaims());
            }
        }
        TandaPayClaimLib._cascadePaidInvalid(ds, periodId_);
        if (!p.savingsOnly && TandaPayClaimLib._validSubgroupsAfter(ds, ds.currentPeriodId) < 3) { _terminateImpl(ds, 3, 0, periodId_, TandaPayLifecycleLib._short(p.cr, p.balance), effectiveAt); return; }
        TandaPayClaimLib._cureEscrow(ds, periodId_, effectiveAt);
        if (hasClaims && p.balance + _claimLiabilitiesForPeriodImpl(ds, periodId_) < p.cr) {
            ds.claimHaltDeadline = uint64(uint256(effectiveAt) + CLAIM_CURE);
            uint256 id = ds._escrowShortfallHead[periodId_];
            while (id != 0) { ds._shortfalls[id - 1].deadline = ds.claimHaltDeadline; id = ds._shortfallNext[id]; }
        }
        if (!p.savingsOnly && ds._periods[ds.currentPeriodId].balance < ds._periods[ds.currentPeriodId].cr) {
            TandaPayClaimLib._createMissingShortfall(ds, ds.currentPeriodId, TandaPay.Cause.DEFECTOR, effectiveAt); TandaPayClaimLib._cureEscrow(ds, ds.currentPeriodId, effectiveAt); TandaPayClaimLib._setPremiumDeadline(ds, ds.currentPeriodId, effectiveAt);
        }
        TandaPayMemberLib._releaseHeld(ds, periodId_); if (!p.savingsOnly) TandaPayMemberLib._releaseHeld(ds, ds.currentPeriodId); _settleIfFundedImpl(ds, periodId_); _refreshOverlayImpl(ds);
        if (!hasClaims) _settleNoClaimImpl(ds, periodId_);
        if (ds.baseState == TandaPay.BaseState.FRACTURED) { if (!p.recoveryReset) ++ds.stablePeriodCount; else ds.stablePeriodCount = 0; }
        emit TandaPay.Stage3Closed(periodId_, TandaPayClaimLib._periodAwards(ds, periodId_), ds.claimHaltDeadline, ds.premiumFreezeDeadline, uint32(ds.stablePeriodCount), p.validSubgroups, ds.baseState == TandaPay.BaseState.TERMINATED);
    }
    function _closeStage3(TandaPay.Data storage ds, uint256 periodId_, uint64 effectiveAt) public  { _closeStage3Impl(ds, periodId_, effectiveAt); }
    function _settleIfFundedImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        TandaPay.Period storage p = ds._periods[periodId_];
        if (p.claimSettled || !TandaPayClaimLib._hasClaims(ds, periodId_)) return;
        uint256 reserved = ds._periodClaimLiabilities[periodId_];
        if (p.balance + reserved < p.cr) return;
        TandaPayLifecycleLib._addPeriodBalanceImpl(ds, periodId_, reserved);
        TandaPayLifecycleLib._clearPeriodClaimAwardsImpl(ds, periodId_);
        uint256[] storage claimIds = ds._whitelistedClaimIdsByPeriod[periodId_];
        for (uint256 i; i < claimIds.length; ++i) {
            TandaPay.Claim storage c = ds._claims[claimIds[i]];
            for (uint256 j; j < c.claimants.length; ++j) {
                uint256 id = c.claimants[j]; uint256 award = c.awards[j];
                if (award == 0) continue;
                c.paid += award; TandaPayLifecycleLib._subPeriodBalanceImpl(ds, periodId_, award); TandaPayLifecycleLib._push(ds, ds._members[id].key, award);
                emit TandaPay.ClaimPaid(periodId_, id, award, periodId_, false);
            }
        }
        p.claimSettled = true; emit TandaPay.ClaimSettlementCompleted(periodId_, TandaPayClaimLib._periodAwards(ds, periodId_));
        TandaPayClaimLib._closeAllShortfallsImpl(ds, periodId_);
        _settleNoClaimImpl(ds, periodId_);
    }
    function _settleIfFunded(TandaPay.Data storage ds, uint256 periodId_) public  { _settleIfFundedImpl(ds, periodId_); }
    function _claimLiabilitiesForPeriodImpl(TandaPay.Data storage ds, uint256 periodId_) internal view returns (uint256) {
        return ds._periodClaimLiabilities[periodId_];
    }
    function _claimLiabilitiesForPeriod(TandaPay.Data storage ds, uint256 periodId_) public view returns (uint256 sum)  { return _claimLiabilitiesForPeriodImpl(ds, periodId_); }
    function claimPayout(TandaPay.Data storage ds, uint256 incidentPeriodId) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        TandaPay.Period storage p = ds._periods[incidentPeriodId];
        if (p.claimSettled) revert TandaPay.AlreadyPaidClaim();
        if (ds.baseState == TandaPay.BaseState.TERMINATED) { _payTerminatedClaimImpl(ds, incidentPeriodId); return; }
        if (!p.s3Closed) revert TandaPay.ShortfallOpen();
        if (!TandaPayClaimLib._hasClaims(ds, incidentPeriodId)) revert TandaPay.ClaimNotWhitelisted();
        _settleIfFundedImpl(ds, incidentPeriodId);
        if (!p.claimSettled) revert TandaPay.ShortfallOpen();
        TandaPayLifecycleLib._assertLedger(ds);
    }
    function _settleNoClaimImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        TandaPay.Period storage p = ds._periods[periodId_];
        if (p.settled || p.balance == 0 || (TandaPayClaimLib._hasClaims(ds, periodId_) && !p.claimSettled)) return;
        uint256 total = p.balance; uint256 weight; uint256 firstNewRefund = ds._refunds.length + 1;
        for (uint256 id = 1; id <= ds.memberCount; ++id) weight += ds._contributions[periodId_][id].base;
        TandaPayLifecycleLib._subPeriodBalanceImpl(ds, periodId_, total);
        if (weight == 0) { p.settled = true; return; }
        uint256 assigned;
        for (uint256 id = 1; id <= ds.memberCount; ++id) {
            TandaPay.Contribution storage c = ds._contributions[periodId_][id];
            if (c.base == 0) continue;
            uint256 amount = total * c.base / weight;
            if (amount != 0) _creditNoClaimRefundImpl(ds, id, periodId_, amount);
            c.base = 0; assigned += amount;
        }
        uint256 residue = total - assigned;
        if (residue != 0 && firstNewRefund > ds._refunds.length) {
            for (uint256 id = 1; id <= ds.memberCount && residue != 0; ++id) if (ds._contributions[periodId_][id].paid) {
                _creditNoClaimRefundImpl(ds, id, periodId_, 1); --residue;
            }
        }
        for (uint256 k = firstNewRefund; k <= ds._refunds.length && residue != 0; ++k) {
            TandaPay.Refund storage r = ds._refunds[k - 1];
            if (r.sourcePeriodId == periodId_ && r.amount != 0) { r.amount += 1; ds._refundTotals[r.status] += 1; --residue; }
        }
        for (uint256 id = 1; id <= ds.memberCount && residue != 0; ++id) if (ds._contributions[periodId_][id].paid) {
            _creditNoClaimRefundImpl(ds, id, periodId_, 1); --residue;
        }
        p.settled = true;
    }
    function _creditNoClaimRefundImpl(TandaPay.Data storage ds, uint256 id, uint256 periodId_, uint256 amount) internal {
        TandaPayMemberLib._creditRefund(ds, id, periodId_, amount, TandaPay.Cause.UNPAID_INVALID, ds.baseState == TandaPay.BaseState.FRACTURED ? TandaPay.RefundStatus.QUEUED : TandaPay.RefundStatus.AVAILABLE, "ESCROW_RETURN", _maturesAtImpl(ds, periodId_));
    }
    function _maturesAtImpl(TandaPay.Data storage ds, uint256 periodId_) internal view returns (uint64) {
        uint256 start = ds._monthById[ds._periods[periodId_].monthIndex + 3].start;
        if (start == 0) revert TandaPay.BadCalendar();
        return uint64(start);
    }
    function terminate(TandaPay.Data storage ds, uint256 triggerId) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (ds.baseState == TandaPay.BaseState.TERMINATED) return;
        if (triggerId == 1 && ds.claimHaltDeadline != 0 && block.timestamp >= ds.claimHaltDeadline) _terminateImpl(ds, 1, TandaPayLifecycleLib._firstOpenShortfall(ds, ds.lastMonthPeriodId), ds.lastMonthPeriodId, TandaPayLifecycleLib._short(ds._periods[ds.lastMonthPeriodId].cr, ds._periods[ds.lastMonthPeriodId].balance), uint64(block.timestamp));
        else if (triggerId == 2 && ds.premiumFreezeDeadline != 0 && ds.claimHaltDeadline == 0 && block.timestamp >= ds.premiumFreezeDeadline) _terminateImpl(ds, 2, TandaPayLifecycleLib._firstOpenShortfall(ds, ds.currentPeriodId), ds.currentPeriodId, TandaPayLifecycleLib._short(ds._periods[ds.currentPeriodId].cr, ds._periods[ds.currentPeriodId].balance), uint64(block.timestamp));
        else revert TandaPay.NothingDue();
    }
    function _terminateImpl(TandaPay.Data storage ds, uint256 reason, uint256 shortfallId, uint256 unmetEscrowId, uint256 unmetAmount, uint64 at) internal {
        if (ds.baseState == TandaPay.BaseState.TERMINATED) return;
        ds.baseState = TandaPay.BaseState.TERMINATED; ds.overlay = TandaPay.Overlay.NONE; ds.terminationReason = reason;
        ds.claimHaltDeadline = 0; ds.premiumFreezeDeadline = 0; ds.pendingCRChangeId = 0; ds.pendingHandoverId = 0; ds.pendingEmergencyId = 0;
        uint256 i;
        while (i < ds._activePeriodIds.length) {
            uint256 pid = ds._activePeriodIds[i];
            if (TandaPayClaimLib._hasClaims(ds, pid)) _reserveTerminatedClaimsImpl(ds, pid);
            if (i < ds._activePeriodIds.length && ds._activePeriodIds[i] == pid) {
                _settleNoClaimImpl(ds, pid);
                if (i < ds._activePeriodIds.length && ds._activePeriodIds[i] == pid) ++i;
            }
        }
        for (uint256 id = 1; id <= ds.memberCount; ++id) {
            TandaPay.Member storage m = ds._members[id];
            if (m.savings != 0) {
                uint256 amount = m.savings; TandaPayLifecycleLib._subSavingsImpl(ds, id, amount);
                TandaPayMemberLib._creditRefund(ds, id, m.lastCoveredPeriodId, amount, TandaPay.Cause.UNPAID_INVALID, TandaPay.RefundStatus.AVAILABLE, "TERMINATION_SAVINGS", 0);
            }
            if (m.status != TandaPay.MemberStatus.DEFECTOR) TandaPayLifecycleLib._setStatus(ds, id, TandaPay.MemberStatus.QUIT, "TERMINATED");
            TandaPayMemberLib._flushMemberStatusRefunds(ds, id, TandaPay.RefundStatus.HELD, "TERMINATION");
            TandaPayMemberLib._flushMemberStatusRefunds(ds, id, TandaPay.RefundStatus.QUEUED, "TERMINATION");
        }
        emit TandaPay.CommunityTerminated(reason, shortfallId, unmetEscrowId, unmetAmount, at);
        TandaPayLifecycleLib._assertLedger(ds);
    }
    function _terminate(TandaPay.Data storage ds, uint256 reason, uint256 shortfallId, uint256 unmetEscrowId, uint256 unmetAmount, uint64 at) external  { _terminateImpl(ds, reason, shortfallId, unmetEscrowId, unmetAmount, at); }
    function _reserveTerminatedClaimsImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        TandaPay.Period storage p = ds._periods[periodId_];
        if (p.claimSettled) return;
        uint256 finalizedWeight;
        for (uint256 id = 1; id <= ds.memberCount; ++id) if (ds._contributions[periodId_][id].finalized) finalizedWeight += ds._contributions[periodId_][id].finalizedReserve;
        TandaPayLifecycleLib._addPeriodBalanceImpl(ds, periodId_, ds._periodClaimLiabilities[periodId_]);
        TandaPayLifecycleLib._clearPeriodClaimAwardsImpl(ds, periodId_);
        if (finalizedWeight == 0) return;
        TandaPay.TerminalVars memory v; v.totalAwards = TandaPayClaimLib._periodAwards(ds, periodId_);
        uint256[] storage claimIds = ds._whitelistedClaimIdsByPeriod[periodId_];
        v.ids = new uint256[](claimIds.length); v.weights = new uint256[](claimIds.length); v.caps = new uint256[](claimIds.length);
        for (uint256 i; i < claimIds.length; ++i) {
            TandaPay.Claim storage c = ds._claims[claimIds[i]];
            uint256 cap; for (uint256 j; j < c.awards.length; ++j) cap += c.awards[j];
            v.ids[v.count] = claimIds[i]; v.caps[v.count] = cap;
            v.weights[v.count] = v.totalAwards == 0 ? 0 : finalizedWeight * cap / v.totalAwards; ++v.count;
        }
        v.remaining = p.balance < v.totalAwards ? p.balance : v.totalAwards;
        for (uint256 i; i < v.count; ++i) v.weightSum += v.weights[i];
        for (uint256 round; round <= v.count; ++round) {
            bool capped;
            for (uint256 i; i < v.count; ++i) if (v.weights[i] != 0 && ds._terminalReserves[periodId_][v.ids[i]] < v.caps[i]) {
                uint256 proposal = v.weightSum == 0 ? 0 : v.remaining * v.weights[i] / v.weightSum;
                uint256 room = v.caps[i] - ds._terminalReserves[periodId_][v.ids[i]];
                if (proposal > room) proposal = room;
                if (proposal != 0) TandaPayLifecycleLib._addTerminalReserveImpl(ds, periodId_, v.ids[i], proposal);
                v.remaining -= proposal;
                if (ds._terminalReserves[periodId_][v.ids[i]] == v.caps[i]) { v.weightSum -= v.weights[i]; v.weights[i] = 0; capped = true; }
            }
            if (!capped) break;
        }
        for (uint256 i; i < v.count && v.remaining != 0; ++i) if (v.weights[i] != 0 && ds._terminalReserves[periodId_][v.ids[i]] < v.caps[i]) {
            TandaPayLifecycleLib._addTerminalReserveImpl(ds, periodId_, v.ids[i], 1); --v.remaining;
        }
        for (uint256 i; i < v.count; ++i) v.reserved += ds._terminalReserves[periodId_][v.ids[i]];
        TandaPayLifecycleLib._subPeriodBalanceImpl(ds, periodId_, v.reserved);
    }
    function _payTerminatedClaimImpl(TandaPay.Data storage ds, uint256 periodId_) internal {
        TandaPay.Period storage p = ds._periods[periodId_];
        if (p.claimSettled) revert TandaPay.AlreadyPaidClaim();
        if (!TandaPayClaimLib._hasClaims(ds, periodId_)) revert TandaPay.ClaimNotWhitelisted();
        uint256 total = ds._periodTerminalClaimLiabilities[periodId_];
        if (total == 0) revert TandaPay.NothingDue();
        uint256[] storage claimIds = ds._whitelistedClaimIdsByPeriod[periodId_];
        for (uint256 i; i < claimIds.length; ++i) {
            TandaPay.Claim storage c = ds._claims[claimIds[i]];
            uint256 entitlement = ds._terminalReserves[periodId_][claimIds[i]];
            if (entitlement == 0) continue;
            uint256 cap; for (uint256 j; j < c.awards.length; ++j) cap += c.awards[j];
            uint256 assigned;
            for (uint256 j; j < c.claimants.length; ++j) {
                uint256 award = cap == 0 ? 0 : entitlement * c.awards[j] / cap;
                if (award == 0) continue;
                assigned += award; TandaPayLifecycleLib._subPeriodBalanceImpl(ds, periodId_, award); c.paid += award;
                TandaPayLifecycleLib._push(ds, ds._members[c.claimants[j]].key, award);
                emit TandaPay.ClaimPaid(periodId_, c.claimants[j], award, periodId_, true);
            }
            uint256 residue = entitlement - assigned;
            for (uint256 j; j < c.claimants.length && residue != 0; ++j) {
                uint256 award = TandaPayLifecycleLib._short(c.awards[j], c.paid); if (award == 0) continue;
                if (award > residue) award = residue;
                TandaPayLifecycleLib._subPeriodBalanceImpl(ds, periodId_, award); c.paid += award; residue -= award;
                TandaPayLifecycleLib._push(ds, ds._members[c.claimants[j]].key, award);
                emit TandaPay.ClaimPaid(periodId_, c.claimants[j], award, periodId_, true);
            }
            TandaPayLifecycleLib._subTerminalReserveImpl(ds, periodId_, claimIds[i], entitlement);
        }
        p.claimSettled = true; emit TandaPay.ClaimSettlementCompleted(periodId_, total);
        TandaPayLifecycleLib._assertLedger(ds);
    }
    function _refreshOverlayImpl(TandaPay.Data storage ds) internal {
        if (ds.baseState == TandaPay.BaseState.TERMINATED) { ds.overlay = TandaPay.Overlay.NONE; ds.claimHaltDeadline = 0; ds.premiumFreezeDeadline = 0; return; }
        if (ds.claimHaltDeadline != 0 && TandaPayClaimLib._escrowResidual(ds, ds.lastMonthPeriodId) == 0) { ds.claimHaltDeadline = 0; _settleIfFundedImpl(ds, ds.lastMonthPeriodId); }
        if (ds.premiumFreezeDeadline != 0 && TandaPayClaimLib._escrowResidual(ds, ds.currentPeriodId) == 0) ds.premiumFreezeDeadline = 0;
        ds.overlay = ds.claimHaltDeadline != 0 ? TandaPay.Overlay.CLAIM_HALT : (ds.premiumFreezeDeadline != 0 ? TandaPay.Overlay.PREMIUM_FREEZE : TandaPay.Overlay.NONE);
    }
    function _refreshOverlay(TandaPay.Data storage ds) public  { _refreshOverlayImpl(ds); }
}

/// @notice Linked delegatecall logic; storage layout is TandaPay.Data.
library TandaPayRoleLib {
    using SafeERC20 for address;
    uint256 private constant BPS = 10_000;
    uint256 private constant FRACTURE_BPS = 1_200;
    uint256 private constant PREMIUM_CURE = 1 days;
    uint256 private constant CLAIM_CURE = 3 days;
    uint256 private constant HANDOVER_DELAY = 1 days;
    uint256 private constant LEADER_INACTIVE_DELAY = 7 days;
    uint256 private constant MAX_MEMBERS = 256;
    function recoverFracture(TandaPay.Data storage ds, uint256 stablePeriodId) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (ds.baseState != TandaPay.BaseState.FRACTURED || ds.stablePeriodCount < 3 || !ds._periods[stablePeriodId].s3Closed) revert TandaPay.StateForbidden();
        _recoverIfDueImpl(ds);
    }
    function _recoverIfDueImpl(TandaPay.Data storage ds) internal {
        if (ds.baseState != TandaPay.BaseState.FRACTURED || ds.stablePeriodCount < 3) return;
        ds.baseState = TandaPay.BaseState.DEFAULT;
        for (uint256 id = 1; id <= ds.memberCount; ++id) TandaPayMemberLib._flushMemberQueuedRefundsImpl(ds, id, "RECOVERY_FLUSH");
        emit TandaPay.FractureRecovered(_threeEndingImpl(ds.lastMonthPeriodId), 3); ds.stablePeriodCount = 0;
    }
    function _recoverIfDue(TandaPay.Data storage ds) public  { _recoverIfDueImpl(ds); }
    function _threeEndingImpl(uint256 id) internal pure returns (uint256[] memory r) { r = new uint256[](3); r[0] = id > 2 ? id - 2 : 0; r[1] = id > 1 ? id - 1 : 0; r[2] = id; }
    function setSecretarySuccessors(TandaPay.Data storage ds, uint256[] calldata ids, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.secretary || ids.length < 2) revert TandaPay.Unauthorized();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        for (uint256 i; i < ids.length; ++i) {
            if (!TandaPayLifecycleLib._isActive(ds, ids[i])) revert TandaPay.NotMember();
            for (uint256 j; j < i; ++j) if (ids[j] == ids[i]) revert TandaPay.BadAmount();
        }
        delete ds.successors; ds.successors = ids; ++ds.successorsVersion;
        emit TandaPay.SecretarySuccessorsSet(ids, ds.successorsVersion);
    }
    function _succeedImpl(TandaPay.Data storage ds, address next, bytes32 trigger) internal {
        _succeedAtImpl(ds, next, trigger, uint64(block.timestamp));
    }
    function _succeedAtImpl(TandaPay.Data storage ds, address next, bytes32 trigger, uint64 effectiveAt) internal {
        if (!TandaPayLifecycleLib._isActive(ds, ds.memberIdByKey[next])) {
            for (uint256 i; i < ds.successors.length; ++i) if (TandaPayLifecycleLib._isActive(ds, ds.successors[i])) { next = ds._members[ds.successors[i]].key; break; }
        }
        if (next == address(0) || next == ds.secretary || !TandaPayLifecycleLib._isActive(ds, ds.memberIdByKey[next])) return;
        address old = ds.secretary; ds.secretary = next;
        emit TandaPay.SecretarySucceeded(old, next, trigger, effectiveAt);
    }
    function _succeed(TandaPay.Data storage ds, address next, bytes32 trigger) public  { _succeedImpl(ds, next, trigger); }
    function _succeedAt(TandaPay.Data storage ds, address next, bytes32 trigger, uint64 effectiveAt) public { _succeedAtImpl(ds, next, trigger, effectiveAt); }
    function requestSecretaryHandover(TandaPay.Data storage ds, uint256 nomineeMemberId, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.secretary || ds.pendingHandoverId != 0 || !TandaPayLifecycleLib._isActive(ds, nomineeMemberId) || !_isSuccessorImpl(ds, nomineeMemberId)) revert TandaPay.Unauthorized();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        uint256 id = ds.nextHandoverId++;
        ds._handovers[id] = TandaPay.Handover(id, nomineeMemberId, uint64(block.timestamp + HANDOVER_DELAY), true, true);
        ds.pendingHandoverId = id; emit TandaPay.SecretaryHandoverRequested(id, nomineeMemberId, uint64(block.timestamp + HANDOVER_DELAY));
    }
    function acceptSecretaryRole(TandaPay.Data storage ds, uint256 requestId, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        TandaPay.Handover storage h = ds._handovers[requestId];
        if (!h.exists || ds.pendingHandoverId != requestId || TandaPayLifecycleLib._requireMember(ds, msg.sender) != h.nomineeId) revert TandaPay.Unauthorized();
        TandaPayLifecycleLib._useNonce(ds, h.nomineeId, nonce); address old = ds.secretary; _succeedImpl(ds, ds._members[h.nomineeId].key, "A25");
        h.exists = false; ds.pendingHandoverId = 0; emit TandaPay.SecretaryRoleAccepted(requestId, old, ds.secretary);
    }
    function _isSuccessorImpl(TandaPay.Data storage ds, uint256 id) internal view returns (bool) { for (uint256 i; i < ds.successors.length; ++i) if (ds.successors[i] == id) return true; return false; }
    function nominateEmergencySecretary(TandaPay.Data storage ds, uint256 periodId, uint256 nomineeMemberId, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 signer = TandaPayLifecycleLib._requireMember(ds, msg.sender); _requireEmergencyWindowImpl(ds, periodId);
        if (!_isSuccessorImpl(ds, signer) || !_isSuccessorImpl(ds, nomineeMemberId) || ds.pendingEmergencyId != 0 || ds.emergencyUsedPeriodId == periodId) revert TandaPay.Unauthorized();
        TandaPayLifecycleLib._useNonce(ds, signer, nonce);
        uint256 id = ds.nextEmergencyId++;
        ds._emergencyNominations[id] = TandaPay.EmergencyNomination(id, nomineeMemberId, signer, uint64(block.timestamp + HANDOVER_DELAY), true);
        ds.pendingEmergencyId = id;
        emit TandaPay.EmergencySecretaryHandoffNominated(id, nomineeMemberId, signer, uint64(block.timestamp + HANDOVER_DELAY));
    }
    function confirmEmergencySecretary(TandaPay.Data storage ds, uint256 requestId, uint256 nomineeMemberId, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        uint256 signer = TandaPayLifecycleLib._requireMember(ds, msg.sender); TandaPay.EmergencyNomination storage e = ds._emergencyNominations[requestId];
        _requireEmergencyWindowImpl(ds, ds.currentPeriodId);
        if (!e.exists || !_isSuccessorImpl(ds, signer) || signer == e.firstSignerId || ds.pendingEmergencyId != requestId || !_isSuccessorImpl(ds, nomineeMemberId) || ds.emergencyUsedPeriodId == ds.currentPeriodId) revert TandaPay.Unauthorized();
        if (block.timestamp > e.deadline) revert TandaPay.ExpiredAuthorization();
        TandaPayLifecycleLib._useNonce(ds, signer, nonce);
        address next = nomineeMemberId == e.nomineeId ? ds._members[nomineeMemberId].key : ds._members[ds.successors[0]].key;
        uint256[] memory signers = new uint256[](2); signers[0] = e.firstSignerId; signers[1] = signer;
        e.exists = false; ds.pendingEmergencyId = 0; ds.emergencyUsedPeriodId = ds.currentPeriodId;
        _succeedImpl(ds, next, "A26"); emit TandaPay.EmergencySecretaryHandoffCompleted(requestId, nomineeMemberId, signers, ds.secretary);
    }
    function _requireEmergencyWindowImpl(TandaPay.Data storage ds, uint256 periodId) internal view {
        if (periodId != ds.currentPeriodId) revert TandaPay.WindowClosed();
        TandaPay.Month storage m = ds._monthById[ds._periods[periodId].monthIndex];
        uint256 day = (block.timestamp - m.start) / 1 days;
        if (block.timestamp < m.start || block.timestamp >= m.end || day < 15 || day > 25) revert TandaPay.WindowClosed();
    }
    function setAdvocate(TandaPay.Data storage ds, address newAdvocate, uint256 nonce, uint256 deadline) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.secretary || deadline < block.timestamp) revert TandaPay.Unauthorized();
        uint256 id = ds.memberIdByKey[newAdvocate]; if (!TandaPayLifecycleLib._isActive(ds, id)) revert TandaPay.NotMember();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce); address old = ds.advocate; ds.advocate = newAdvocate;
        emit TandaPay.AdvocateChanged(old, newAdvocate);
    }
    function setSubgroupLeader(TandaPay.Data storage ds, uint256 subgroupId, uint256 newLeaderMemberId, uint256 nonce, uint256 deadline) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (deadline < block.timestamp || !ds._subgroups[subgroupId].exists || !TandaPayLifecycleLib._isActive(ds, newLeaderMemberId)) revert TandaPay.BadAmount();
        TandaPay.Subgroup storage sg = ds._subgroups[subgroupId];
        bool outgoing = ds.memberIdByKey[msg.sender] == sg.leaderId;
        bool secretaryFallback = msg.sender == ds.secretary && sg.inactiveSince != 0 && block.timestamp >= uint256(sg.inactiveSince) + LEADER_INACTIVE_DELAY;
        if (!outgoing && !secretaryFallback) revert TandaPay.Unauthorized();
        if (ds._members[newLeaderMemberId].subgroupId != subgroupId) revert TandaPay.NotMember();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        emit TandaPay.SubgroupLeaderChanged(subgroupId, sg.leaderId, newLeaderMemberId, outgoing ? bytes32("OUTGOING_LEADER") : bytes32("SECRETARY_INACTIVE_FALLBACK"));
        sg.leaderId = uint32(newLeaderMemberId); sg.inactiveSince = 0; ds.leadersDirty = true;
    }
    function scheduleCRChange(TandaPay.Data storage ds, uint256 newCR, uint256 nonce) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (msg.sender != ds.secretary || ds.baseState != TandaPay.BaseState.DEFAULT || newCR == 0 || ds.pendingCRChangeId != 0) revert TandaPay.StateForbidden();
        TandaPay.Period storage p = ds._periods[ds.currentPeriodId]; TandaPay.Month storage m = ds._monthById[p.monthIndex];
        if (block.timestamp < uint256(m.start) + 15 days || block.timestamp >= ds._monthById[p.monthIndex + 1].stage1Start) revert TandaPay.WindowClosed();
        TandaPayLifecycleLib._useNonce(ds, TandaPayLifecycleLib._requireMember(ds, msg.sender), nonce);
        bool hasClaim = TandaPayClaimLib._hasClaims(ds, ds.currentPeriodId);
        uint256 effectiveMonth = hasClaim ? p.monthIndex + 2 : p.monthIndex + 1;
        uint256 id = ds.nextCRChangeId++;
        ds._crChanges[id] = TandaPay.CRChange(id, newCR, uint64(block.timestamp), uint64(ds._monthById[effectiveMonth].stage1Start), true);
        ds.pendingCRChangeId = id;
        emit TandaPay.CRChangeScheduled(id, ds.coverageRequirement, newCR, uint64(block.timestamp), uint64(ds._monthById[effectiveMonth].stage1Start), hasClaim);
    }
    function _domainSeparatorImpl(TandaPay.Data storage ds) internal view returns (bytes32) {
        return keccak256(abi.encode(keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"), keccak256("TandaPay"), keccak256("1"), block.chainid, address(this)));
    }
    function _recoverCheck(TandaPay.Data storage ds, bytes32 digest, bytes calldata signature, uint256 memberId_) external view {
        if (memberId_ == 0 || !_validSignatureImpl(digest, signature, ds._members[memberId_].key)) revert TandaPay.InvalidSignature();
    }
    function _assignmentDigest(TandaPay.Data storage ds, uint256 assignmentId, uint256 memberId_, uint256 toSubgroupId, bool accepted, uint256 effectivePeriodId, uint256 nonce, uint256 deadline) external view returns (bytes32) {
        bytes32 structHash = keccak256(abi.encode(keccak256("TandaPay.Assignment(uint256 assignmentId,uint256 memberId,uint256 toSubgroupId,bool accepted,uint256 effectivePeriodId,uint256 nonce,uint256 deadline)"), assignmentId, memberId_, toSubgroupId, accepted, effectivePeriodId, nonce, deadline));
        return keccak256(abi.encodePacked(bytes2(0x1901), _domainSeparatorImpl(ds), structHash));
    }
    function replaceMemberKey(TandaPay.Data storage ds, uint256 memberId_, address newKey, uint256 nonce, uint256 deadline, bytes calldata oldKeySignature, bytes calldata newKeySignature) external {
        TandaPayLifecycleLib._syncThrough(ds, block.timestamp);
        if (deadline < block.timestamp || newKey == address(0) || ds.memberIdByKey[newKey] != 0 || ds._members[memberId_].key == newKey) revert TandaPay.BadAddress();
        bytes32 inner = keccak256(abi.encode(keccak256("KeyRotation(uint256 memberId,address oldKey,address newKey,uint256 nonce,uint256 deadline)"), memberId_, ds._members[memberId_].key, newKey, nonce, deadline));
        bytes32 digest = keccak256(abi.encodePacked(bytes2(0x1901), _domainSeparatorImpl(ds), inner));
        address oldKey = ds._members[memberId_].key;
        if (!_validSignatureImpl(digest, oldKeySignature, oldKey) || !_validSignatureImpl(digest, newKeySignature, newKey)) revert TandaPay.InvalidSignature();
        TandaPayLifecycleLib._useNonce(ds, memberId_, nonce);
        delete ds.memberIdByKey[oldKey]; ds.memberIdByKey[newKey] = memberId_; ds._members[memberId_].key = newKey; ++ds._members[memberId_].keyEpoch;
        emit TandaPay.MemberKeyReplaced(memberId_, oldKey, newKey, nonce);
    }
    function _validSignatureImpl(bytes32 digest, bytes calldata signature, address expected) internal pure returns (bool) {
        if (signature.length != 65 || uint8(signature[64]) > 1) return false;
        bytes32 r; bytes32 s; uint8 v;
        assembly { r := calldataload(signature.offset) s := calldataload(add(signature.offset, 32)) v := byte(0, calldataload(add(signature.offset, 64))) }
        return ecrecover(digest, v, r, s) == expected;
    }
}

/// @notice Linked delegatecall logic; storage layout is TandaPay.Data.
library TandaPayViewLib {
    using SafeERC20 for address;
    uint256 private constant BPS = 10_000;
    uint256 private constant FRACTURE_BPS = 1_200;
    uint256 private constant PREMIUM_CURE = 1 days;
    uint256 private constant CLAIM_CURE = 3 days;
    uint256 private constant HANDOVER_DELAY = 1 days;
    uint256 private constant LEADER_INACTIVE_DELAY = 7 days;
    uint256 private constant MAX_MEMBERS = 256;
    function _sort(uint256[] memory a) public pure {
        for (uint256 i = 1; i < a.length; ++i) {
            uint256 v = a[i]; uint256 j = i;
            while (j != 0 && a[j - 1] > v) { a[j] = a[j - 1]; --j; }
            a[j] = v;
        }
    }
    function _to32(uint256[] memory a) public pure returns (uint32[] memory r) { r = new uint32[](a.length); for (uint256 i; i < a.length; ++i) r[i] = uint32(a[i]); }
    function _to256(TandaPay.Data storage ds, uint32[] storage a) public view returns (uint256[] memory r) { r = new uint256[](a.length); for (uint256 i; i < a.length; ++i) r[i] = a[i]; }
    function _noClaims() public pure returns (uint256[] memory r) { r = new uint256[](0); }
    function _eligibleCount(TandaPay.Data storage ds) public view returns (uint256 n) { for (uint256 i = 1; i <= ds.memberCount; ++i) if (TandaPayMemberLib._eligibleForPeriod(ds, i, ds.nextPeriodId)) ++n; }
    function _observeLeaders(TandaPay.Data storage ds) public {
        if (!ds.leadersDirty) return;
        ds.leadersDirty = false;
        for (uint256 sg = 1; sg <= ds.subgroupCount; ++sg) {
            TandaPay.Subgroup storage s = ds._subgroups[sg];
            if (s.inactiveSince == 0 && !TandaPayLifecycleLib._isActive(ds, s.leaderId)) s.inactiveSince = uint64(block.timestamp);
            if (s.inactiveSince != 0 && TandaPayLifecycleLib._isActive(ds, s.leaderId)) s.inactiveSince = 0;
        }
    }
    function _freezeAwards(TandaPay.Data storage ds, uint256 periodId_) public {
        TandaPay.Period storage p = ds._periods[periodId_]; if (p.whitelistFrozen) return;
        p.whitelistFrozen = true;
        uint256 n; uint256[] memory unique = new uint256[](ds.memberCount);
        uint256[] storage claimIds = ds._whitelistedClaimIdsByPeriod[periodId_];
        for (uint256 i; i < claimIds.length; ++i) {
            TandaPay.Claim storage c = ds._claims[claimIds[i]];
            for (uint256 j; j < c.claimants.length; ++j) {
                uint256 id = c.claimants[j]; bool found;
                for (uint256 k; k < n; ++k) if (unique[k] == id) found = true;
                if (!found) unique[n++] = id;
            }
        }
        for (uint256 i = 1; i < n; ++i) { uint256 v = unique[i]; uint256 j = i; while (j != 0 && unique[j - 1] > v) { unique[j] = unique[j - 1]; --j; } unique[j] = v; }
        uint256[] memory claimants = new uint256[](n);
        for (uint256 i; i < n; ++i) claimants[i] = unique[i];
        if (n == 0) return;
        for (uint256 i; i < claimIds.length; ++i) {
            TandaPay.Claim storage c = ds._claims[claimIds[i]];
            for (uint256 j; j < c.claimants.length; ++j) {
                uint256 id = c.claimants[j]; uint256 rank;
                for (uint256 k; k < n; ++k) if (claimants[k] == id) rank = k;
                c.awards.push(p.cr / n + (rank < p.cr % n ? 1 : 0));
            }
        }
    }
    function monthConfig(TandaPay.Data storage ds, uint256 monthIndex) external view returns (uint64 stage1Start, uint64 start, uint64 end, uint64 stage3End) {
        TandaPay.Month storage m = ds._monthById[monthIndex]; return (m.stage1Start, m.start, m.end, m.stage3End);
    }
    function monthCount(TandaPay.Data storage ds) external view returns (uint256) { return ds._months.length; }
    function calendarMonthsRemaining(TandaPay.Data storage ds) external view returns (uint256) {
        if (ds.baseState == TandaPay.BaseState.UNINITIALIZED || ds._months.length == 0) return 0;
        uint256 first = TandaPayLifecycleLib._monthIndexOfImpl(ds._months[0].start);
        uint256 current = ds._periods[ds.currentPeriodId].monthIndex;
        return current <= first ? ds._months.length : ds._months.length - (current - first);
    }
    function periodInfo(TandaPay.Data storage ds, uint256 periodId) external view returns (TandaPay.Period memory) { return ds._periods[periodId]; }
    function memberInfo(TandaPay.Data storage ds, uint256 memberId_) external view returns (TandaPay.Member memory) { return ds._members[memberId_]; }
    function subgroupInfo(TandaPay.Data storage ds, uint256 subgroupId) external view returns (TandaPay.Subgroup memory) { return ds._subgroups[subgroupId]; }
    function contribution(TandaPay.Data storage ds, uint256 periodId, uint256 memberId_) external view returns (TandaPay.Contribution memory) { return ds._contributions[periodId][memberId_]; }
    function isCovered(TandaPay.Data storage ds, uint256 periodId, uint256 memberId_) external view returns (bool) { return ds._covered[periodId][memberId_]; }
    function claimInfo(TandaPay.Data storage ds, uint256 claimId) external view returns (TandaPay.Claim memory) { return ds._claims[claimId]; }
    function refundInfo(TandaPay.Data storage ds, uint256 refundId) external view returns (TandaPay.Refund memory) { return ds._refunds[refundId - 1]; }
    function refundCount(TandaPay.Data storage ds) external view returns (uint256) { return ds._refunds.length; }
    function shortfallInfo(TandaPay.Data storage ds, uint256 shortfallId) external view returns (TandaPay.Shortfall memory) { return ds._shortfalls[shortfallId - 1]; }
    function shortfallCount(TandaPay.Data storage ds) external view returns (uint256) { return ds._shortfalls.length; }
    function successorCount(TandaPay.Data storage ds) external view returns (uint256) { return ds.successors.length; }
    function successorAt(TandaPay.Data storage ds, uint256 index) external view returns (uint256) { return ds.successors[index]; }
    function assignmentInfo(TandaPay.Data storage ds, uint256 assignmentId) external view returns (TandaPay.Assignment memory) { return ds._assignments[assignmentId - 1]; }
    function pendingTime(TandaPay.Data storage ds) external view returns (bool) {
        if (ds.baseState == TandaPay.BaseState.UNINITIALIZED || ds.baseState == TandaPay.BaseState.TERMINATED) return false;
        if (ds.pendingHandoverId != 0 && uint256(ds._handovers[ds.pendingHandoverId].deadline) <= block.timestamp) return true;
        if (ds.pendingCRChangeId != 0 && uint256(ds._crChanges[ds.pendingCRChangeId].effectiveAt) <= block.timestamp) return true;
        TandaPay.Month storage next = ds._monthById[ds._periods[ds.currentPeriodId].monthIndex + 1];
        if (next.start != 0 && next.start <= block.timestamp) return true;
        TandaPay.Month storage cur = ds._monthById[ds._periods[ds.currentPeriodId].monthIndex];
        if (!ds._periods[ds.currentPeriodId].s1Closed && !ds._periods[ds.currentPeriodId].savingsOnly && cur.start <= block.timestamp) return true;
        if (ds.lastMonthPeriodId != 0) {
            TandaPay.Month storage last = ds._monthById[ds._periods[ds.lastMonthPeriodId].monthIndex];
            if (!ds._periods[ds.lastMonthPeriodId].s3Closed && last.stage3End <= block.timestamp) return true;
        }
        return (ds.claimHaltDeadline != 0 && ds.claimHaltDeadline <= block.timestamp) || (ds.premiumFreezeDeadline != 0 && ds.premiumFreezeDeadline <= block.timestamp);
    }
}
