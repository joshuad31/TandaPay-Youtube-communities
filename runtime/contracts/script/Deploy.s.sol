// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;
import {TandaPay} from "../TandaPay.sol";
import {TestToken} from "../test/TestToken.sol";

interface Cheats {
        function parseUint(string calldata) external returns (uint256);
        function envAddress(string calldata) external returns (address);
        function envString(string calldata) external returns (string memory);
        function envOr(string calldata, string calldata) external returns (string memory);
        function readFile(string calldata) external returns (string memory);
        function parseJson(string calldata, string calldata) external returns (bytes memory);
        function parseJsonUint(string calldata, string calldata) external returns (uint256);
        function parseJsonAddress(string calldata, string calldata) external returns (address);
        function parseJsonAddressArray(string calldata, string calldata) external returns (address[] memory);
        function parseJsonUintArray(string calldata, string calldata) external returns (uint256[] memory);
        function parseJsonBytes32Array(string calldata, string calldata) external returns (bytes32[] memory);
        function broadcast() external;
    }

contract DeployerFactory {
    address public immutable owner;

    constructor() { owner = msg.sender; }

    function create(bytes memory initcode) external returns (address deployed) {
        if (msg.sender != owner) revert("Unauthorized");
        assembly { deployed := create(0, add(initcode, 32), mload(initcode)) }
        if (deployed == address(0)) revert("Contract deployment failed");
    }
}

abstract contract Script {
    address internal constant vm = address(uint160(uint256(keccak256("hevm cheat code"))));
    function startBroadcast(uint256 key) internal { (bool ok,) = vm.call(abi.encodeWithSignature("startBroadcast(uint256)", key)); if (!ok) revert("broadcast"); }
    function stopBroadcast() internal { (bool ok,) = vm.call(abi.encodeWithSignature("stopBroadcast()")); if (!ok) revert("broadcast"); }
    function _addr(uint256 key) internal returns (address a) { (bool ok, bytes memory r) = vm.call(abi.encodeWithSignature("addr(uint256)", key)); if (!ok) revert("addr"); a = abi.decode(r, (address)); }
}

/// @notice Agentic deployment. Anvil deploys a mock six-decimal token by
/// default. Testnet requires TOKEN_ADDRESS/RPC_URL/PRIVATE_KEY. INITIALIZE=true
/// uses accounts #1-#12 on anvil, otherwise supply INIT_FILE JSON.
contract Deploy is Script {
    function run() external returns (TandaPay community, address tokenAddress) {
        Cheats c = Cheats(address(vm));
        c.broadcast();
        address deployer = tx.origin;
        if (block.chainid == 31337 && keccak256(bytes(c.envOr("TOKEN_ADDRESS", ""))) == keccak256("")) {
            TestToken t = new TestToken(); tokenAddress = address(t);
            for (uint256 i = 1; i <= 12; ++i) t.mint(_addr(i), 1_000_000e6);
            t.mint(deployer, 1_000_000e6);
        } else {
            tokenAddress = c.envAddress("TOKEN_ADDRESS");
            if (tokenAddress == address(0)) revert("TOKEN_ADDRESS required");
        }
        string memory zone = c.envOr("TIME_ZONE", "UTC");
        bytes32 communityId = _bytes32Env(c, "COMMUNITY_ID", block.chainid == 31337 ? keccak256("tandapay-anvil-community") : bytes32(0));
        bytes32 charterHash = _bytes32Env(c, "CHARTER_HASH", block.chainid == 31337 ? keccak256("tandapay-charter-v1") : bytes32(0));
        if (communityId == bytes32(0) || charterHash == bytes32(0)) revert("Explicit bytes32 COMMUNITY_ID and CHARTER_HASH required");
        community = _deployCommunity(c, tokenAddress, zone, deployer, communityId, charterHash);
        if (keccak256(bytes(c.envOr("INITIALIZE", "false"))) == keccak256("true")) {
            TandaPay.MonthConfig[] memory calendar = _defaultCalendar();
            uint256 cr = 1200e6;
            address secretary = _addr(1); address advocate = secretary;
            uint256[] memory successors = new uint256[](2); successors[0] = 2; successors[1] = 3;
            TandaPay.MemberConfig[] memory members;
            TandaPay.SubgroupConfig[] memory groups;
            string memory file = c.envOr("INIT_FILE", "");
            if (bytes(file).length != 0) {
                string memory json = c.readFile(file);
                cr = c.parseJsonUint(json, ".initialCR"); secretary = c.parseJsonAddress(json, ".secretary");
                advocate = c.parseJsonAddress(json, ".advocate"); successors = c.parseJsonUintArray(json, ".successors");
                address[] memory keys = c.parseJsonAddressArray(json, ".memberKeys");
                uint256[] memory subgroupIds = c.parseJsonUintArray(json, ".memberSubgroups");
                bytes32[] memory pledges = c.parseJsonBytes32Array(json, ".memberPledges");
                members = new TandaPay.MemberConfig[](keys.length);
                for (uint256 i; i < keys.length; ++i) members[i] = TandaPay.MemberConfig(keys[i], subgroupIds[i], pledges[i]);
                uint256[] memory leaders = c.parseJsonUintArray(json, ".subgroupLeaders");
                bytes32[] memory metadata = c.parseJsonBytes32Array(json, ".subgroupMetadata");
                groups = new TandaPay.SubgroupConfig[](leaders.length);
                for (uint256 i; i < leaders.length; ++i) groups[i] = TandaPay.SubgroupConfig(leaders[i], metadata[i]);
                uint256[] memory yearValues = c.parseJsonUintArray(json, ".calendarYears");
                uint256[] memory monthValues = c.parseJsonUintArray(json, ".calendarMonths");
                uint256[] memory stage1Values = c.parseJsonUintArray(json, ".calendarStage1Starts");
                uint256[] memory startValues = c.parseJsonUintArray(json, ".calendarStarts");
                uint256[] memory endValues = c.parseJsonUintArray(json, ".calendarEnds");
                uint256[] memory stage3Values = c.parseJsonUintArray(json, ".calendarStage3Ends");
                calendar = new TandaPay.MonthConfig[](yearValues.length);
                for (uint256 i; i < yearValues.length; ++i) calendar[i] = TandaPay.MonthConfig(uint16(yearValues[i]), uint8(monthValues[i]), uint64(stage1Values[i]), uint64(startValues[i]), uint64(endValues[i]), uint64(stage3Values[i]));
            } else {
                if (block.chainid != 31337) revert("INIT_FILE required outside anvil");
                (members, groups) = _founders();
            }
            TandaPay.InitializeConfig memory cfg;
            cfg.charterHash = charterHash;
            cfg.timeZone = zone; cfg.initialCR = cr; cfg.secretary = secretary; cfg.advocate = advocate;
            cfg.successors = successors; cfg.members = members; cfg.subgroups = groups; cfg.calendar = calendar;
            cfg.initialMonthIndex = _monthIndex(calendar[0].year, calendar[0].month);
            c.broadcast();
            community.initialize(cfg);
        }
    }
    /// @notice Deploy all linked logic libraries first, verify EIP-170/EIP-3860,
    /// then link and deploy the single community contract used by the UI.
    /// @dev The libraries have cyclic compile-time references, so their CREATE
    /// addresses are predicted from the factory nonce, all artifacts are linked,
    /// and each deployment is checked against its predicted address.
    function _deployCommunity(Cheats c, address tokenAddress, string memory zone, address deployer, bytes32 communityId, bytes32 charterHash) private returns (TandaPay) {
        DeployerFactory factory = new DeployerFactory();
        string[6] memory names = [
            "TandaPayLifecycleLib", "TandaPayMemberLib", "TandaPayClaimLib",
            "TandaPaySettlementLib", "TandaPayRoleLib", "TandaPayViewLib"
        ];
        address[6] memory libraries;
        // A newly created contract starts at nonce 1 under EIP-161.
        for (uint256 i; i < names.length; ++i) libraries[i] = _createAddress(address(factory), i + 1);

        for (uint256 i; i < names.length; ++i) {
            bytes memory libraryInitcode = _artifactBytecode(c, string.concat("out/TandaPay.sol/", names[i], ".json"));
            for (uint256 j; j < names.length; ++j) {
                libraryInitcode = _link(libraryInitcode, string.concat("contracts/TandaPay.sol:", names[j]), libraries[j], false);
            }
            if (libraryInitcode.length == 0) revert("Empty library initcode");
            if (libraryInitcode.length > 49_152) revert("Library initcode exceeds EIP-3860");
            c.broadcast();
            address deployed = factory.create(libraryInitcode);
            if (deployed != libraries[i]) revert("Unexpected library CREATE address");
            if (deployed.code.length > 24_576) revert("Library runtime exceeds EIP-170");
        }

        bytes memory initcode = _artifactBytecode(c, "out/TandaPay.sol/TandaPay.json");
        for (uint256 i; i < names.length; ++i) {
            initcode = _link(initcode, string.concat("contracts/TandaPay.sol:", names[i]), libraries[i], true);
        }
        if (initcode.length == 0) revert("Empty community initcode");
        bytes memory args = abi.encode(tokenAddress, deployer, zone, communityId, charterHash);
        bytes memory linkedInitcode = new bytes(initcode.length + args.length);
        for (uint256 i; i < initcode.length; ++i) linkedInitcode[i] = initcode[i];
        for (uint256 i; i < args.length; ++i) linkedInitcode[initcode.length + i] = args[i];
        if (linkedInitcode.length > 49_152) revert("TandaPay initcode exceeds EIP-3860");
        c.broadcast();
        address community = factory.create(linkedInitcode);
        if (community.code.length > 24_576) revert("TandaPay runtime exceeds EIP-170");
        return TandaPay(payable(community));
    }

    function _artifactBytecode(Cheats c, string memory artifact) private returns (bytes memory) {
        bytes memory jsonBytes = bytes(c.readFile(artifact));
        bytes memory prefix = bytes('"object":"0x');
        uint256 start;
        bool found;
        for (uint256 i; i + prefix.length <= jsonBytes.length; ++i) {
            bool matched = true;
            for (uint256 j; j < prefix.length; ++j) if (jsonBytes[i + j] != prefix[j]) { matched = false; break; }
            if (matched) { start = i + prefix.length; found = true; break; }
        }
        if (!found) revert("Artifact bytecode not found");
        uint256 end = start;
        while (end < jsonBytes.length && jsonBytes[end] != 0x22) ++end;
        bytes memory encoded = new bytes(end - start + 2);
        encoded[0] = bytes1(0x30); encoded[1] = bytes1(0x78);
        for (uint256 i; i < end - start; ++i) encoded[i + 2] = jsonBytes[start + i];
        if (encoded.length < 2) revert("Invalid artifact bytecode hex");
        bytes memory decoded = new bytes(encoded.length);
        uint256 out;
        for (uint256 i = 2; i < encoded.length;) {
            // Solc leaves library markers as 40 ASCII characters inside the hex
            // string. They represent one 20-byte link slot; retain a 20-byte
            // marker so _link can replace the slot below.
            if (i + 3 <= encoded.length && uint8(encoded[i]) == 0x5f &&
                uint8(encoded[i + 1]) == 0x5f && uint8(encoded[i + 2]) == 0x24) {
                // Forty placeholder characters occupy twenty bytecode bytes.
                for (uint256 j; j < 20; ++j) decoded[out++] = encoded[i + j];
                i += 40;
            } else {
                if (i + 1 >= encoded.length) revert("Invalid artifact bytecode hex");
                decoded[out++] = bytes1(_hexValue(encoded[i]) * 16 + _hexValue(encoded[i + 1]));
                i += 2;
            }
        }
        bytes memory result = new bytes(out);
        for (uint256 i; i < out; ++i) result[i] = decoded[i];
        return result;
    }

    function _hexValue(bytes1 character) private pure returns (uint8) {
        uint8 c = uint8(character);
        if (c >= 0x30 && c <= 0x39) return c - 0x30;
        if (c >= 0x41 && c <= 0x46) return c - 0x41 + 10;
        if (c >= 0x61 && c <= 0x66) return c - 0x61 + 10;
        revert("Invalid hex character");
    }

    function _createAddress(address deployer, uint256 nonce) private pure returns (address) {
        bytes memory encodedNonce = _rlpNonce(nonce);
        bytes memory payload = new bytes(21 + encodedNonce.length);
        payload[0] = bytes1(0x94);
        bytes20 account = bytes20(deployer);
        for (uint256 i; i < 20; ++i) payload[1 + i] = account[i];
        for (uint256 i; i < encodedNonce.length; ++i) payload[21 + i] = encodedNonce[i];
        bytes memory rlp = new bytes(payload.length + 1);
        rlp[0] = bytes1(uint8(0xc0) + uint8(payload.length));
        for (uint256 i; i < payload.length; ++i) rlp[1 + i] = payload[i];
        return address(uint160(uint256(keccak256(rlp))));
    }

    function _rlpNonce(uint256 nonce) private pure returns (bytes memory encoded) {
        if (nonce < 0x80) {
            encoded = new bytes(1); encoded[0] = bytes1(uint8(nonce));
        } else {
            uint256 length; uint256 value = nonce;
            while (value != 0) { ++length; value >>= 8; }
            encoded = new bytes(length + 1);
            encoded[0] = bytes1(uint8(0x80) + uint8(length));
            for (uint256 i; i < length; ++i) encoded[length - i] = bytes1(uint8(nonce >> (8 * i)));
        }
    }

    function _link(bytes memory code, string memory fullyQualifiedName, address linkedLibrary, bool required) private pure returns (bytes memory) {
        bytes32 digest = keccak256(bytes(fullyQualifiedName));
        bytes memory marker = new bytes(20);
        marker[0] = bytes1(0x5f); marker[1] = bytes1(0x5f); marker[2] = bytes1(0x24);
        for (uint256 i; i < 17; ++i) {
            uint8 b = uint8(digest[i / 2]);
            marker[3 + i] = bytes1(_hexNibble(i % 2 == 0 ? b >> 4 : b & 0x0f));
        }
        bytes20 encodedLibrary = bytes20(linkedLibrary);
        uint256 found;
        for (uint256 i; i + 20 <= code.length; ++i) {
            bool matched = true;
            for (uint256 j; j < 20; ++j) if (code[i + j] != marker[j]) { matched = false; break; }
            if (matched) {
                for (uint256 j; j < 20; ++j) code[i + j] = encodedLibrary[j];
                ++found;
            }
        }
        if (required && found == 0) revert("Required library link marker not found");
        return code;
    }

    function _hexDigit(uint8 c) private pure returns (uint8) {
        if (c >= 0x30 && c <= 0x39) return c - 0x30;
        if (c >= 0x41 && c <= 0x46) return c - 0x41 + 10;
        if (c >= 0x61 && c <= 0x66) return c - 0x61 + 10;
        revert("Invalid hex");
    }
    function _bytes32Env(Cheats c, string memory name, bytes32 defaultValue) private returns (bytes32 value) {
        string memory raw = c.envOr(name, "");
        if (bytes(raw).length == 0) return defaultValue;
        if (bytes(raw).length != 66 || bytes(raw)[0] != 0x30 || bytes(raw)[1] != 0x78) revert("Hash must be exact bytes32 hex");
        for (uint256 i; i < 32; ++i) {
            uint8 hi = _hexDigit(uint8(bytes(raw)[2 + i * 2])); uint8 lo = _hexDigit(uint8(bytes(raw)[3 + i * 2]));
            value |= bytes32(uint256(hi * 16 + lo)) << (8 * (31 - i));
        }
    }
    function _hexNibble(uint8 n) private pure returns (uint8) {
        return n < 10 ? uint8(0x30 + n) : uint8(0x57 + n);
    }

    function _founders() private returns (TandaPay.MemberConfig[] memory members, TandaPay.SubgroupConfig[] memory groups) {
        members = new TandaPay.MemberConfig[](12); groups = new TandaPay.SubgroupConfig[](3);
        for (uint256 i; i < 12; ++i) {
            members[i] = TandaPay.MemberConfig(_addr(i + 1), i / 4 + 1, keccak256(abi.encode("pledge", i)));
            if (i % 4 == 0) groups[i / 4] = TandaPay.SubgroupConfig(i + 1, keccak256(abi.encode("subgroup", i)));
        }
    }
    function _monthIndex(uint16 y, uint8 m) private pure returns (uint256) { return uint256(y) * 12 + m - 1; }
    function _defaultCalendar() private view returns (TandaPay.MonthConfig[] memory c) {
        uint256 z = block.timestamp / 1 days + 719468;
        uint256 era = z / 146097;
        uint256 doe = z - era * 146097;
        uint256 yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
        uint256 y = yoe + era * 400;
        uint256 doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
        uint256 mp = (5 * doy + 2) / 153;
        uint256 m = mp < 10 ? mp + 3 : mp - 9;
        y += m <= 2 ? 1 : 0;
        c = new TandaPay.MonthConfig[](24);
        for (uint256 i; i < 24; ++i) {
            uint256 start = _fromCivil(y, m, 1);
            uint256 ny = y; uint256 nm = m + 1;
            if (nm == 13) { nm = 1; ++ny; }
            uint256 end = _fromCivil(ny, nm, 1);
            c[i] = TandaPay.MonthConfig(uint16(y), uint8(m), uint64(start - 3 days), uint64(start), uint64(end), uint64(end + 3 days));
            y = ny; m = nm;
        }
    }
    function _fromCivil(uint256 y, uint256 m, uint256 d) private pure returns (uint256) {
        y -= m <= 2 ? 1 : 0;
        uint256 era = y / 400;
        uint256 yoe = y - era * 400;
        uint256 mp = m > 2 ? m - 3 : m + 9;
        uint256 doy = (153 * mp + 2) / 5 + d - 1;
        uint256 doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
        return (era * 146097 + doe - 719468) * 1 days;
    }
}
