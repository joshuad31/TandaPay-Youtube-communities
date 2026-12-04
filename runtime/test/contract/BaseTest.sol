// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {TandaPay} from "../../contracts/TandaPay.sol";
import {TestToken} from "../../contracts/test/TestToken.sol";

interface Vm {
    function warp(uint256) external;
    function deal(address, uint256) external;
    function prank(address) external;
    function startPrank(address) external;
    function stopPrank() external;
    function expectRevert(bytes calldata) external;
    function expectRevertBytes4(bytes4) external;
    function expectRevert() external;
    function recordLogs() external;
    function getRecordedLogs() external returns (Log[] memory);
    function sign(uint256, bytes32) external view returns (uint8, bytes32, bytes32);
    function snapshot() external returns (uint256);
    function revertTo(uint256) external returns (bool);
}
struct Log { bytes32[] topics; bytes data; address emitter; }

abstract contract BaseTest {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    TestToken internal token;
    TandaPay internal tp;
    address internal deployer = address(0xD01);
    address[16] internal people;
    uint256 internal constant MARCH = 2027 * 12 + 2;
    uint256 internal constant APRIL = MARCH + 1;
    uint256 internal constant MAY = MARCH + 2;
    uint256 internal constant JUNE = MARCH + 3;
    uint256 internal constant JULY = MARCH + 4;
    uint256 internal constant AUGUST = MARCH + 5;
    uint256 internal constant PID_MARCH = MARCH + 1;
    uint256 internal constant PID_APRIL = MARCH + 2;
    uint256 internal constant PID_MAY = MARCH + 3;
    uint256 internal constant PID_JUNE = MARCH + 4;
    uint256 internal constant APR_START = 1_806_537_600; // 2027-04-01T00:00:00Z
    uint256 internal constant MAY_START = 1_809_129_600; // 2027-05-01T00:00:00Z
    uint256 internal constant JUNE_START = 1_811_808_000; // 2027-06-01T00:00:00Z
    uint256 internal constant JULY_START = 1_814_400_000; // 2027-07-01T00:00:00Z
    uint256 internal constant AUG_START = 1_817_078_400; // 2027-08-01T00:00:00Z

    function _check(bool ok, string memory why) internal pure { if (!ok) revert(why); }
    function _eq(uint256 a, uint256 b, string memory why) internal pure { if (a != b) revert(why); }
    function _eq(address a, address b, string memory why) internal pure { if (a != b) revert(why); }
    function _eq(bytes32 a, bytes32 b, string memory why) internal pure { if (a != b) revert(why); }
    function _le(uint256 a, uint256 b, string memory why) internal pure { if (a > b) revert(why); }
    function _month(uint256 y, uint8 m, uint256 start, uint256 s1, uint256 end, uint256 s3) internal pure returns (TandaPay.MonthConfig memory) {
        return TandaPay.MonthConfig(uint16(y), m, uint64(s1), uint64(start), uint64(end), uint64(s3));
    }
    function _calendar() internal pure returns (TandaPay.MonthConfig[] memory c) {
        c = new TandaPay.MonthConfig[](6);
        c[0] = _month(2027, 3, 1_806_537_600 - 31 days, 1_806_537_600 - 31 days - 3 days, 1_806_537_600, 1_806_537_600 + 3 days);
        c[1] = _month(2027, 4, APR_START, APR_START - 3 days, MAY_START, MAY_START + 3 days);
        c[2] = _month(2027, 5, MAY_START, MAY_START - 3 days, JUNE_START, JUNE_START + 3 days);
        c[3] = _month(2027, 6, JUNE_START, JUNE_START - 3 days, JULY_START, JULY_START + 3 days);
        c[4] = _month(2027, 7, JULY_START, JULY_START - 3 days, AUG_START, AUG_START + 3 days);
        c[5] = _month(2027, 8, AUG_START, AUG_START - 3 days, AUG_START + 31 days, AUG_START + 34 days);
    }
    function _roster() internal view returns (TandaPay.MemberConfig[] memory r, TandaPay.SubgroupConfig[] memory s) {
        r = new TandaPay.MemberConfig[](12); s = new TandaPay.SubgroupConfig[](3);
        for (uint256 i; i < 12; ++i) r[i] = TandaPay.MemberConfig(people[i], i / 4 + 1, keccak256(abi.encode("pledge", i)));
        for (uint256 i; i < 3; ++i) s[i] = TandaPay.SubgroupConfig(i * 4 + 1, keccak256(abi.encode("sg", i)));
    }
    function _deploy() internal { _deployWithZone("UTC"); }
    function _deployWithZone(string memory zone) internal {
        token = new TestToken();
        tp = new TandaPay(address(token), deployer, zone, keccak256("community"), keccak256("charter"));
        for (uint256 i; i < 12; ++i) { people[i] = address(uint160(0x1000 + i)); token.mint(people[i], 1_000_000); }
        token.mint(deployer, 1_000_000);
    }
    function _initialize(uint256 cr, string memory zone, uint256[] memory successors, TandaPay.MemberConfig[] memory members, TandaPay.SubgroupConfig[] memory groups, TandaPay.MonthConfig[] memory calendar, uint256 monthIndex) internal {
        TandaPay.InitializeConfig memory cfg;
        cfg.charterHash = keccak256("charter"); cfg.timeZone = zone; cfg.initialCR = cr;
        cfg.secretary = people[0]; cfg.advocate = people[0]; cfg.successors = successors;
        cfg.members = members; cfg.subgroups = groups; cfg.calendar = calendar; cfg.initialMonthIndex = monthIndex;
        vm.prank(deployer); tp.initialize(cfg);
    }
    function _init() internal {
        (TandaPay.MemberConfig[] memory r, TandaPay.SubgroupConfig[] memory s) = _roster();
        uint256[] memory successors = new uint256[](2); successors[0] = 2; successors[1] = 3;
        _initialize(1200, "UTC", successors, r, s, _calendar(), MARCH);
    }
    function _initAndPay() internal {
        _deploy(); vm.warp(1_806_537_600 - 31 days + 10 days); _init();
        for (uint256 i; i < 12; ++i) _payInit(i);
    }
    function _init16() internal {
        _deploy(); vm.warp(1_806_537_600 - 31 days + 10 days);
        for (uint256 i = 12; i < 16; ++i) { people[i] = address(uint160(0x1000 + i)); token.mint(people[i], 1_000_000); }
        TandaPay.MemberConfig[] memory r = new TandaPay.MemberConfig[](16); TandaPay.SubgroupConfig[] memory s = new TandaPay.SubgroupConfig[](4);
        for (uint256 i; i < 16; ++i) { r[i] = TandaPay.MemberConfig(people[i], i / 4 + 1, keccak256(abi.encode("pledge", i))); if (i % 4 == 0) s[i / 4] = TandaPay.SubgroupConfig(i + 1, keccak256(abi.encode("sg", i))); }
        uint256[] memory successors = new uint256[](2); successors[0] = 2; successors[1] = 3;
        _initialize(1600, "UTC", successors, r, s, _calendar(), MARCH);
        for (uint256 i; i < 16; ++i) _payInitAt(i, PID_MARCH);
    }
    function _ordinary16() internal {
        vm.warp(APR_START - 2 days); for (uint256 i; i < 16; ++i) _pay(i, PID_APRIL, 2);
        vm.warp(APR_START); tp.syncTime();
    }
    function _approve(address who, uint256 amount) internal { vm.prank(who); token.approve(address(tp), amount); }
    function _payInit(uint256 i) internal { _payInitAt(i, PID_MARCH); }
    function _payInitAt(uint256 i, uint256 periodId) internal {
        uint256 amount = tp.firstInitPayment();
        _approve(people[i], amount);
        vm.prank(people[i]); tp.payPremium(periodId, amount, 1, new uint256[](0), false);
    }
    function _quote(uint256 i, uint256 periodId) internal view returns (uint256) {
        (,, uint256 required,) = tp.premiumQuote(i + 1, periodId); return required;
    }
    function _pay(uint256 i, uint256 periodId, uint256 nonce) internal returns (uint256 amount) {
        amount = _quote(i, periodId); _approve(people[i], amount);
        vm.prank(people[i]); tp.payPremium(periodId, amount, nonce, new uint256[](0), true);
    }
    function _ordinaryPremiums() internal {
        vm.warp(APR_START - 2 days);
        for (uint256 i; i < 12; ++i) _pay(i, PID_APRIL, 2);
        vm.warp(APR_START); tp.syncTime();
    }
    function _claimInput(uint256 periodId, uint64 incidentAt, address[] memory co, bytes32 evidence, uint32 version, bytes32 filing, uint256 nonce) internal pure returns (TandaPay.FileClaimInput memory q) {
        q.incidentPeriodId = periodId; q.incidentAt = incidentAt; q.coClaimants = co; q.evidenceHash = evidence;
        q.evidenceVersion = version; q.filingHash = filing; q.nonce = nonce;
    }
    function _claim(uint256 claimant) internal {
        vm.warp(APR_START + 2 days);
        vm.prank(people[claimant]); tp.fileClaimCommitment(_claimInput(PID_APRIL, uint64(APR_START + 1 days), new address[](0), keccak256("evidence"), 1, keccak256("filing"), 3));
        vm.prank(people[0]); tp.whitelistClaim(1, keccak256("review"), keccak256("writeup"), keccak256("leader"), 4);
    }
    function _assertAccounting() internal view {
        (uint256 b, uint256 u, uint256 s, uint256 q, uint256 l, uint256 x, uint256 f, uint256 o) = tp.accounting();
        _eq(b, u + s + q + l + x, "B conservation"); _eq(f, o + b, "flow conservation");
        (bool ok,,,,,,,,) = tp.auditLedger();
        _check(ok, "running totals equal full ledger recomputation");
    }
}
