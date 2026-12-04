# Deployment

```sh
# Local anvil: deploys TestToken and TandaPay; initializes 12 anvil founders.
INITIALIZE=true forge script contracts/script/Deploy.s.sol:Deploy --rpc-url http://127.0.0.1:8545 --broadcast --non-interactive

# Testnet: conventional six-decimal token must already exist.
RPC_URL=https://... PRIVATE_KEY=0x... TOKEN_ADDRESS=0x... \
TIME_ZONE=America/Chicago COMMUNITY_ID=... CHARTER_HASH=0x... \
INITIALIZE=true INIT_FILE=script/community.json \
forge script contracts/script/Deploy.s.sol:Deploy --rpc-url "$RPC_URL" --broadcast
```

`INIT_FILE` JSON contains `initialCR`, `secretary`, `advocate`, `successors`,
`members`, `subgroups`, and `calendar`. Member/subgroup tuples follow the A01
struct field order. Calendar boundaries must be generated from the named IANA
zone (see `CALENDAR.md`), verified off-chain, and include enough future months
for premium windows, Stage 3, and N−3 refund maturity. The deployer can append
more contiguous months later; it cannot alter existing boundaries.

## EIP-170 deployment status

The community contract is deployable. Its runtime and initcode are below EIP-170
and EIP-3860, and the Foundry profile uses the default code-size limit.

| Contract | Runtime (bytes) | Initcode (bytes) |
| --- | ---: | ---: |
| TandaPay | 16,383 | 17,466 |
| TandaPayLifecycleLib | 16,650 | 16,684 |
| TandaPayMemberLib | 19,240 | 19,274 |
| TandaPayClaimLib | 22,945 | 22,980 |
| TandaPaySettlementLib | 17,705 | 17,739 |
| TandaPayRoleLib | 11,531 | 11,565 |
| TandaPayViewLib | 6,429 | 6,464 |

`contracts/script/Deploy.s.sol` deploys a small factory and all linked logic
libraries, size-checks each deployment, links the community initcode, deploys
one community address, and verifies its runtime size before optional A01
initialization. The UI continues to use only the `TandaPay` address and its
unchanged ABI. Run `forge build --sizes` to reproduce the size report.

The script never grants the deployer fund authority. A01 is a separate signed
transaction from construction. Failed A01 leaves an uninitialized instance.
