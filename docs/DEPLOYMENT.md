# From community charter to deployed instance

Use the facilitation guide and root tools first. Community decisions are not implementation defaults.

## 1. Root workflow
Create a workspace, record actual choices and update the working HANDOFF.md. Render review candidates; obtain acceptance of the exact hashes under the founders' process. Export once per adopted version. The immutable release includes charter.md, pledge.md, manifest.json and approval.json.

The admission/approval records can contain personal information. Workspaces are Git-ignored. Only publish artifacts/records that are intended for that audience.

## 2. Prepare actual runtime input
Fill workspace/deployment.input.json with the selected chain, token, RPC, community ID, initial CR, founding roster, roles, ordered successors and confirmations. No sample addresses are real choices.

Charter identity strings must include the exact chain ID and token symbol/address; amounts are positive integer six-decimal token base units. The tool checks identities against the approved charter, the bundled runtime schema and the founding groups, and enforces the v1.0 12–70 founding-roster range. This root check does not add an on-chain cap to the unchanged runtime. An incumbent secretary in the successor list produces a warning because the bundled contract permits it; review the ranking and real backups. It fills only blank charter/pledge hashes; a conflicting nonblank hash is rejected.

```sh
python tools/charter.py prepare-deployment --workspace workspaces/my-community
python tools/charter.py prepare-deployment --workspace workspaces/my-community --rpc
```

The second command makes read-only RPC checks for chain ID, token code and decimals. Those checks do not establish conventional token behavior, complete contract correctness or production readiness. No transaction is sent. Treat the generated config as private if its endpoint carries credentials.

## 3. Validate the pinned runtime
From runtime/ use Node.js 20+ / npm and the configured Foundry/Solidity tooling:

```sh
npm ci
forge build             # web ABI parity tests require compiled artifacts
npm test
npm run test:p03
npm run typecheck
npm run build
npm run test:contracts
```

The package preserves historical kernel tests as well as the current-profile tests; historical tests alone do not validate the current contract.

Use a local EVM first, then an approved public testnet. Review code/build identity and actual schema/calendar. Source snapshot checks do not replace these tests.

## 4. Execute an authorized target
The existing wrapper supports local Anvil, Base Sepolia, Base and Polygon presets. Do not claim arbitrary chain support without adapter work.

While in runtime/, provide an absolute path to the generated config or a correct relative path:

```sh
npm run deploy:local -- --config ../workspaces/my-community/deployment/community-config.json
npm run deploy:testnet -- --config ../workspaces/my-community/deployment/community-config.json --account APPROVED_KEYSTORE_NAME
```

Run only the command matching the approved config/environment. For L2 targets use the runtime's deploy:l2 command with its explicit matching chain. Do not run both examples as an automatic sequence. Local Anvil's well-known testing key is not a real-funds signer. Nonlocal targets use the wrapper's keystore/hardware-wallet flow; no raw private keys.

Initialization is separate from contract creation. A failed initialization does not produce a configured community.

## 5. Verify and hand off
Use the bundled verifier and direct RPC reads. Inspect charterHash and each founding joiningPledgeHash, chain/token/zone/CR, founders/groups/leaders, secretary/Advocate/successors, initial balances and initialization event. Confirm the actual library/build identity and expected initialization savings-only profile. Document receipt finality and any discrepancy.

Generate the web runtime configuration from the actual verified deployment. No active local runtime-config.json was copied into this repository. Do not publish the static app with guessed addresses. Use the runtime web/server guides for hosting after review.

Return accepted artifacts, deployment/initialization receipts, configuration, actual checks, costs, hosting/evidence owners and unresolved items. No root tool here performs a live deployment. Public testnet, explorer, real-wallet and HTTPS acceptance require actual evidence.

The bundled upstream deployment prose contains historical references/status. Root instructions and the pinned current specification govern this packaged workflow. See runtime/README.md.
