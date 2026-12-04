// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {BaseTest} from "./BaseTest.sol";
import {TandaPay} from "../../contracts/TandaPay.sol";

contract LedgerInvariantHandler {
    TandaPay private immutable tp;
    constructor(TandaPay tp_) { tp = tp_; }
    function step() external { tp.syncTime(64); }
    function audit() external view returns (bool) { (bool ok,,,,,,,,) = tp.auditLedger(); return ok; }
}

contract InvariantsTest is BaseTest {
    uint256 internal constant FIRST_START = APR_START - 31 days;

    function _calendarN(uint256 count) internal pure returns (TandaPay.MonthConfig[] memory c) {
        c = new TandaPay.MonthConfig[](count);
        uint256 start = FIRST_START; uint256 year = 2027; uint256 month = 3;
        for (uint256 i; i < count; ++i) {
            c[i] = _month(uint16(year), uint8(month), start, start - 3 days, start + 30 days, start + 33 days);
            start += 30 days; ++month; if (month == 13) { month = 1; ++year; }
        }
    }

    function _initCustom(uint256 cr, uint256 months) internal {
        _deploy();
        for (uint256 i; i < 12; ++i) token.mint(people[i], 1_000_000_000_000);
        vm.warp(FIRST_START + 10 days);
        (TandaPay.MemberConfig[] memory r, TandaPay.SubgroupConfig[] memory s) = _roster();
        uint256[] memory successors = new uint256[](2); successors[0] = 2; successors[1] = 3;
        _initialize(cr, "UTC", successors, r, s, _calendarN(months), MARCH);
        for (uint256 i; i < 12; ++i) _payInit(i);
    }

    function _payAtNonce(uint256 i, uint256 periodId_, uint256 nonce) internal returns (uint256 amount) {
        amount = _quote(i, periodId_); _approve(people[i], amount);
        vm.prank(people[i]); tp.payPremium(periodId_, amount, nonce, new uint256[](0), false);
    }

    function testFuzz_PremiumQuoteRoundsUp(uint96 rawCR) public {
        uint256 cr = uint256(rawCR) % 1_000_000_000 + 1;
        _initCustom(cr, 4);
        vm.warp(FIRST_START + 30 days - 2 days);
        uint256 expected = cr / 12 + (cr % 12 == 0 ? 0 : 1);
        _eq(tp.basePremiumFor(PID_APRIL), expected, "base premium must ceiling-divide CR");
        uint256 original = expected;
        uint256 savingsTarget = (original * 6) / 5 + (original * 6 % 5 == 0 ? 0 : 1);
        uint256 firstInit = (original * 11) / 10 + (original * 11 % 10 == 0 ? 0 : 1);
        uint256 required = expected + (savingsTarget - firstInit);
        for (uint256 i; i < 12; ++i) {
            (,, uint256 quoted,) = tp.premiumQuote(i + 1, PID_APRIL);
            _eq(quoted, required, "quote must use the same ceiling premium and savings top-up");
        }
        _assertAccounting();
    }

    function testFuzz_ClaimAwardDivisionConservesCR(uint96 rawCR) public {
        uint256 cr = uint256(rawCR) % 1_000_000_000 + 1;
        _initCustom(cr, 5);
        vm.warp(FIRST_START + 30 days - 2 days);
        for (uint256 i; i < 12; ++i) _pay(i, PID_APRIL, 2);
        vm.warp(FIRST_START + 30 days); tp.syncTime();

        vm.warp(APR_START + 1 days);
        address[] memory none = new address[](0);
        vm.prank(people[0]); tp.fileClaimCommitment(_claimInput(PID_APRIL, uint64(APR_START + 1 days), none, keccak256("e0"), 1, keccak256("f0"), 3));
        vm.prank(people[1]); tp.fileClaimCommitment(_claimInput(PID_APRIL, uint64(APR_START + 1 days), none, keccak256("e1"), 1, keccak256("f1"), 3));
        vm.prank(people[0]); tp.whitelistClaim(1, keccak256("r0"), keccak256("w0"), keccak256("l0"), 4);
        vm.prank(people[0]); tp.whitelistClaim(2, keccak256("r1"), keccak256("w1"), keccak256("l1"), 5);

        vm.warp(FIRST_START + 60 days - 1 days);
        for (uint256 i; i < 12; ++i) _payAtNonce(i, PID_MAY, i == 0 ? 6 : i == 1 ? 4 : 3);
        vm.warp(MAY_START + 2 days); tp.syncTime();
        TandaPay.Claim memory c0 = tp.claimInfo(1); TandaPay.Claim memory c1 = tp.claimInfo(2);
        _eq(c0.awards.length, 1, "first claimant award"); _eq(c1.awards.length, 1, "second claimant award");
        _eq(c0.awards[0] + c1.awards[0], cr, "awards conserve CR");
        uint256 floorAward = cr / 2;
        _check(c0.awards[0] == floorAward || c0.awards[0] == floorAward + 1, "first award floor/ceil");
        _check(c1.awards[0] == floorAward || c1.awards[0] == floorAward + 1, "second award floor/ceil");
        _assertAccounting();
    }

    function testFuzz_ShortfallAllocationKeepsLedgerWhole(uint8 skippedRaw, uint8 extraRaw) public {
        uint256 skipped = uint256(skippedRaw) % 16; uint256 extra = uint256(extraRaw) % 101;
        _init16(); _ordinary16();
        vm.warp(MAY_START - 1 days);
        for (uint256 i; i < 16; ++i) {
            if (i == skipped) continue;
            uint256 amount = _quote(i, PID_MAY) + extra;
            _approve(people[i], amount); vm.prank(people[i]); tp.payPremium(PID_MAY, amount, 3, new uint256[](0), false);
        }
        vm.warp(MAY_START); tp.syncTime();
        _check(tp.shortfallCount() >= 1, "shortfall was created for the missed member and invalid subgroup refunds");
        _check(tp.refundCount() >= 3, "paid-invalid premiums were refunded");
        _assertAccounting();
        _eq(uint256(tp.baseState()), uint256(TandaPay.BaseState.DEFAULT), "three valid subgroups remain");
    }

    function testHandlerInvariantAfterAuthorizedActions() public {
        _initAndPay(); LedgerInvariantHandler handler = new LedgerInvariantHandler(tp);
        _check(handler.audit(), "audit after initialization");
        vm.warp(APR_START - 2 days); _pay(0, PID_APRIL, 2);
        _check(handler.audit(), "audit after premium");
        handler.step(); _check(handler.audit(), "audit after bounded time step");
        for (uint256 i = 1; i < 12; ++i) _pay(i, PID_APRIL, 2);
        vm.warp(APR_START); handler.step(); _claim(0); handler.step();
        _check(handler.audit(), "audit after claim and catch-up");
        vm.warp(MAY_START - 1 days); for (uint256 i; i < 12; ++i) _payAtNonce(i, PID_MAY, i == 0 ? 5 : 3);
        handler.step(); _check(handler.audit(), "audit after next-period payments");
        vm.warp(MAY_START + 9 days); handler.step();
        _check(handler.audit(), "audit after late catch-up");
    }

    function testBoundedCatchUpLeavesRemainingTransitionsPending() public {
        _initCustom(1200, 14);
        for (uint256 month = 1; month < 10; ++month) {
            vm.warp(FIRST_START + month * 30 days - 2 days);
            for (uint256 i; i < 12; ++i) _payAtNonce(i, PID_MARCH + month, month + 1);
            vm.warp(FIRST_START + month * 30 days); tp.syncTime(64);
        }
        vm.warp(FIRST_START + 10 * 30 days + 9 days);
        bool complete = tp.syncTime(1);
        _check(!complete && tp.pendingTime(), "one step must leave due work pending");
        uint256 steps;
        while (!complete && steps < 64) { complete = tp.syncTime(1); ++steps; }
        _check(complete && !tp.pendingTime(), "repeated bounded calls drain catch-up");
        _assertAccounting();
    }
}
