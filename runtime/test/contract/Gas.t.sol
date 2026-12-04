// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {BaseTest} from "./BaseTest.sol";
import {TandaPay} from "../../contracts/TandaPay.sol";

contract GasTest is BaseTest {
    event log_named_uint(string key, uint256 value);
    uint256 internal constant FIRST = APR_START - 31 days;
    uint256 internal constant MEMBERS = 256;
    uint256 internal constant PAYING = 20;

    function calendar52() internal pure returns (TandaPay.MonthConfig[] memory c) {
        c = new TandaPay.MonthConfig[](52); uint256 start = FIRST; uint256 year = 2027; uint256 month = 3;
        for (uint256 i; i < 52; ++i) {
            c[i] = _month(uint16(year), uint8(month), start, start - 3 days, start + 30 days, start + 33 days);
            start += 30 days; ++month; if (month == 13) { month = 1; ++year; }
        }
    }
    function under5m(uint256 gasUsed, string memory what) internal { emit log_named_uint(what, gasUsed); _le(gasUsed, 5_000_000, "write gas exceeds 5M"); }
    function payMeasured(address who, uint256 periodId, uint256 amount, uint256 nonce) internal returns (uint256 used) {
        _approve(who, amount); uint256 before = gasleft();
        vm.prank(who); tp.payPremium(periodId, amount, nonce, new uint256[](0), false);
        used = before - gasleft();
    }
    function injectOpenCurrent(uint256 nonce) internal {
        if (uint256(tp.overlay()) == 0) return;
        uint256 current = tp.currentPeriodId();
        for (uint256 id = 1; id <= tp.shortfallCount(); ++id) {
            TandaPay.Shortfall memory sf = tp.shortfallInfo(id);
            if (sf.open && sf.escrowId == current) { _approve(address(uint160(0x1000)), sf.residual); vm.prank(address(uint160(0x1000))); tp.injectShortfall(id, sf.residual, nonce); return; }
        }
    }
    function drainMeasured(string memory label) internal {
        bool complete;
        for (uint256 step; step < 64; ++step) {
            uint256 before = gasleft(); complete = tp.syncTime(1); under5m(before - gasleft(), label);
            if (complete) return;
        }
        revert("catch-up did not drain");
    }
    function testMatureCommunityWritesStayBounded() public {
        _deploy();
        TandaPay.MemberConfig[] memory r = new TandaPay.MemberConfig[](MEMBERS);
        TandaPay.SubgroupConfig[] memory g = new TandaPay.SubgroupConfig[](63);
        for (uint256 i; i < MEMBERS; ++i) {
            address a = address(uint160(0x1000 + i)); token.mint(a, 1_000_000_000_000);
            r[i] = TandaPay.MemberConfig(a, i < PAYING ? i / 5 + 1 : 5 + (i - PAYING) / 4, keccak256(abi.encode("pledge", i)));
        }
        for (uint256 i; i < 63; ++i) g[i] = TandaPay.SubgroupConfig(i < 4 ? i * 5 + 1 : PAYING + (i - 4) * 4 + 1, keccak256(abi.encode("sg", i)));
        uint256[] memory successors = new uint256[](2); successors[0] = 2; successors[1] = 3;
        vm.warp(FIRST + 10 days);
        uint256 beforeInit = gasleft(); _initialize(25600, "UTC", successors, r, g, calendar52(), MARCH);
        emit log_named_uint("initialize gas (reported, deployment-sized)", beforeInit - gasleft());
        uint256 initAmount = tp.firstInitPayment();
        for (uint256 i; i < PAYING; ++i) payMeasured(r[i].key, PID_MARCH, initAmount, 1);
        for (uint256 i = PAYING; i < MEMBERS; ++i) { vm.prank(r[i].key); tp.quit(PID_MARCH, 1); }

        uint256[PAYING] memory nonces;
        for (uint256 i; i < PAYING; ++i) nonces[i] = 1;
        for (uint256 month = 1; month < 48; ++month) {
            uint256 periodId = PID_MARCH + month;
            vm.warp(FIRST + month * 30 days - 2 days);
            for (uint256 i; i < PAYING; ++i) {
                if (i == month % PAYING) continue;
                ++nonces[i]; uint256 amount = _quote(i, periodId) + (i == 0 ? 7 : 0);
                uint256 used = payMeasured(r[i].key, periodId, amount, nonces[i]);
                if (month == 47 && i == 1) under5m(used, "mature payPremium gas");
            }
            vm.warp(FIRST + month * 30 days);
            uint256 beforeSync = gasleft(); bool complete = tp.syncTime(64); uint256 syncGas = beforeSync - gasleft();
            if (uint256(tp.overlay()) != 0) { ++nonces[0]; injectOpenCurrent(nonces[0]); }
            emit log_named_uint("month", month); emit log_named_uint("base state", uint256(tp.baseState())); emit log_named_uint("overlay", uint256(tp.overlay()));
            if (month == 47) { under5m(syncGas, "mature syncTime(64) gas"); _check(complete, "catch-up complete"); }
        }
        _check(tp.refundCount() > 100, "many historical refunds");
        _check(tp.shortfallCount() > 40, "many historical shortfalls");

        uint256 claimPeriod = PID_MARCH + 48;
        vm.warp(FIRST + 48 * 30 days - 2 days);
        for (uint256 i; i < PAYING; ++i) { ++nonces[i]; payMeasured(r[i].key, claimPeriod, _quote(i, claimPeriod), nonces[i]); }
        vm.warp(FIRST + 48 * 30 days); tp.syncTime(64);
        vm.warp(FIRST + 48 * 30 days + 1 days);
        for (uint256 i; i < PAYING; ++i) {
            ++nonces[i]; uint256 before = gasleft(); vm.prank(r[i].key);
            tp.fileClaimCommitment(_claimInput(claimPeriod, uint64(block.timestamp), new address[](0), keccak256(abi.encode("e", i)), 1, keccak256(abi.encode("f", i)), nonces[i]));
            if (i == 0) under5m(before - gasleft(), "fileClaimCommitment gas");
        }
        for (uint256 i; i < PAYING; ++i) {
            ++nonces[0]; uint256 before = gasleft(); vm.prank(r[0].key);
            tp.whitelistClaim(i + 1, keccak256(abi.encode("r", i)), keccak256(abi.encode("w", i)), keccak256(abi.encode("l", i)), nonces[0]);
            if (i == 0) under5m(before - gasleft(), "whitelistClaim gas");
        }
        vm.warp(FIRST + 49 * 30 days - 2 days);
        for (uint256 i; i < PAYING; ++i) { ++nonces[i]; payMeasured(r[i].key, claimPeriod + 1, _quote(i, claimPeriod + 1), nonces[i]); }
        vm.warp(FIRST + 49 * 30 days + 3 days);
        drainMeasured("bounded Stage3 catch-up gas");
        _assertAccounting();
    }
}
