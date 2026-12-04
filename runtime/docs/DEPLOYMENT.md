# TandaPay Deployment Guide

**Audience:** communities and their deployment agents.  
**Status:** procedure for the target release. The current documentation snapshot does not contain a verified production deployment. Stop if required scripts/source are absent; see [BUILD-INPUTS.md](BUILD-INPUTS.md).

TandaPay is deployed and run by each community. There is no operated pilot, mandatory hosted backend, sponsored gas or TandaPay-operated evidence service. Each community is responsible for its own compliance and legal choices; this release has no legal review.

## 1. Deployment order

1. Local EVM deployment and full verification.
2. Public testnet deployment and full verification.
3. Community-selected EVM L2 deployment and full verification.
4. Static web app publication and wallet/RPC smoke test.
5. Community sign-off before any member funds the contract.

Do not skip directly to an L2. Base and Polygon are supported examples; the community may choose another compatible L2. The protocol uses one configurable chain and one conventional six-decimal stablecoin.

## 2. Required tools and artifacts

- Node.js 20+, npm and Git;
- Solidity toolchain/Foundry when contract source is present;
- local EVM RPC and funded local signer;
- public testnet RPC, funded test signer and faucet-funded conventional token;
- selected L2 RPC and funded deployer;
- verified token address/code/decimals;
- final charter and reproducible hash;
- IANA time zone;
- complete founding roster/subgroups/leaders/roles;
- CR and at least two ranked successors;
- evidence adapter configuration;
- deployment record location.

The root package must provide the commands below. A missing command/source/config is a stop condition, not permission to improvise a deployment.

## 3. Community configuration

Use a community-approved JSON file with:

```json
{
  "communityName": "[name]",
  "chain": "local|testnet|base|polygon",
  "chainId": 0,
  "rpcUrl": "[RPC]",
  "explorerUrl": "[explorer]",
  "tokenAddress": "[address]",
  "tokenDecimals": 6,
  "tokenSymbol": "[symbol]",
  "timeZone": "[IANA zone]",
  "charterFile": "[path]",
  "charterHash": "[SHA-256]",
  "initialCR": "[integer minor units]",
  "deployerAgent": "[address]",
  "secretary": "[address]",
  "advocate": "[address]",
  "successorMemberIds": "[ordered IDs, at least 2]",
  "initialMembers": "[unique key/subgroup/pledge rows]",
  "initialSubgroups": "[at least 3 groups, 4-7 founders each, leaders]",
  "evidenceAdapter": "local-export-community-url",
  "evidenceUrl": "[community URL]",
  "confirmationPolicy": "[blocks/finality]"
}
```

Keep private keys outside this file. `initialMembers` contains key, subgroup and joining-pledge hash. Subgroups contain leader member ID and metadata hash. All IDs/keys are unique/nonzero. The machine-readable schema is `docs/community-config.schema.json`; the deploy wrapper validates it before sending any transaction and generates 24 contiguous calendar months with `tools/calendar.ts` from the configured IANA zone. `communityId` and `charterHash` must be exact 32-byte hex values and are stored unchanged.

## 4. Preflight checks

The deployer must record a pass/fail and evidence for every check:

1. Final charter has no unresolved bracketed fields; recompute its hash from canonical bytes.
2. IANA zone is valid; show sample local/UTC period boundaries and DST behavior.
3. Chain ID/RPC/explorer agree.
4. Token has code, `decimals()==6`, and conventional non-rebasing/non-fee behavior.
5. CR is a positive integer in minor units and understood as commitment, not a loss calculation.
6. At least 12 unique founders; every key assigned exactly once.
7. At least three founding subgroups, each 4–7 founders with an active member leader.
8. One secretary and one Advocate are set; sharing is allowed at any size.
9. At least two unique active ranked successors; six or more recommended above 35 members.
10. Every founder pledge hash is present.
11. Evidence adapter and community URL are configured; no operated TandaPay service is assumed.
12. Deployer has gas and a finality/reorg policy.

A01 rejects an incomplete snapshot. A02–A05 cannot construct the founding roster after initialization.


## 5. Build and test gates

```bash
npm install
npm test
npm run test:p03
npm run typecheck
npm run build
npm run simulator:build
npm run test:contracts
```

Every command must exit successfully. Record versions/results. Historical TP-P0.2 tests do not validate TP-P0.3. Missing target source/config is a stop condition.

## 6. Local EVM

Start the repository's local EVM with configured chain ID/RPC. Fund the deployer from a local account only. Then:

```bash
npm run deploy:local -- --config <community-config.json>
```

The script deploys contract/factory and submits separate A01. Record address, bytecode hash, chain ID, hashes and receipts. Failed A01 leaves an uninitialized instance; stop rather than presenting it as configured. Reinitialize only a fresh instance after correcting input. The script never reads a raw `PRIVATE_KEY`. Outside Anvil, use exactly one of `--account <keystore-name>`, `--ledger`, or `--trezor`; the wrapper rejects raw keys on every non-31337 chain. The raw Anvil key path is local-only. Deployment records contain sanitized config only.

## 7. Public testnet

Use a community-approved public testnet and conventional six-decimal test token. Fund from a faucet; never use mainnet keys.

```bash
npm run deploy:testnet -- --config <community-config.json>
```

Repeat §8. Confirm testnet chain ID/explorer and record that funds are test funds. Exercise initialization, quote, A30 and approved test flows only. Do not operate a pilot.

## 8. Post-deployment checklist — every environment

Verify through direct RPC, not only logs:

1. Code exists and matches the reviewed build hash.
2. State moved `UNINITIALIZED` → `INITIALIZED` only after confirmed A01.
3. Immutable token, deployer, charter hash and IANA zone match config.
4. CR, membership at CR set, original premium, savings target and first-init payment match integer formulas.
5. Founder count and one subgroup assignment per member are exact.
6. At least three subgroups; each 4–7 founders with an active leader.
7. Secretary, Advocate and ordered successors match config.
8. `CommunityInitialized` contains full snapshot; founder `JoiningPledgeRecorded` commitments exist.
9. First period is savings-only with no coverage and correct quote.
10. All protocol balances start at zero; no unexpected transfer occurred.
11. App reads R01–R10 and verifies chain/community/token.
12. Wrong-network warning and “Process due transitions” work.
13. Browser reminder/prefill never submits without member signature.

Any mismatch is a stop condition before funding.

## 9. Base and Polygon

Base and Polygon are examples, not mandatory defaults. Obtain explicit approval of chain, RPC, token, explorer, gas budget and finality policy. Run only the selected profile:

```bash
npm run deploy:l2 -- --chain base --config <community-config.json>
npm run deploy:l2 -- --chain polygon --config <community-config.json>
```

Repeat §8 on the selected L2. Record chain ID, token code/decimals, community-paid gas and finality evidence. TandaPay does not sponsor gas. Mark an example untested if not actually deployed.

## 10. Static app and evidence

```bash
npm run build:web
```

Host static output on community infrastructure, IPFS or GitHub Pages. No backend is required. Configure RPC, chain ID, contract, token, explorer and evidence adapter. Never embed private keys.

Test with a clean injected-wallet profile: connect, wrong-network warning, direct reads, exact preview, separate approval, dropped/replaced recovery and A30 status. RPC remains authoritative if an indexer is unavailable.

Configure the [evidence adapter](EVIDENCE-STORAGE.md). Default: client-side encrypted local export plus community URL. The community owns hosting, access and retention. TandaPay runs no evidence service.

## 11. Deployment record

Record community/config and charter hash; chain ID/RPC/token/decimals/explorer/finality; contract/factory addresses and bytecode hashes; constructor/A01 hashes, blocks and receipts; all checks with evidence; test/build versions and exit codes; static URL/hosting owner; evidence adapter/URL/retention owner; gas payer; limitations; and explicit **PASS** or **STOP**.

Do not claim legal review, production audit, operated pilot, hosted evidence service or successful deployment without evidence. For agent-operated deployment, use [the AI guide](../DEPLOYING-WITH-AN-AI-AGENT.md).
