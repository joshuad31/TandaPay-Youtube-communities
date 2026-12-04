# Deployment decisions in plain English

Prepared for Joshua on **December 4, 2026**, from section 7 of [the completion brief](Updates/STEPFUN-COMPLETION-BRIEF.md) and [the latest acceptance report](../review/ACCEPTANCE-REPORT.md).

**D-1 through D-13 are checklist labels for deployment choices and account access. They are not thirteen missing software components.** No selection below has been approved merely by writing this document.

The numbered `D1` through `D5` engineering deliverables elsewhere in the handoff are a different list. For example, `D1` means deployer commands; `D-1` means the production network choice.

## A practical route forward

1. Continue local correctness, realistic initialization-gas checks, Docker-build checks where Docker is available, and browser-wallet testing against local Anvil. These do not require production hosting or mainnet community decisions. Use disposable local accounts only.
2. Approve a testnet-only configuration, create a separate test signing account, obtain faucet gas and configure RPC/explorer access. Public testnet uses test assets. Record actual transactions and explorer results.
3. When ready for the HTTPS acceptance step, choose hosting/domain and configure its account access. Test the hosted app with Rabby and MetaMask. Hosting purchases, account changes and public publication need their own authorization.
4. Decide real community parameters and mainnet deployment only after reviewing those results. Do not require every mainnet input before doing useful local or testnet preparation.

This is a proposed sequencing clarification. The older brief says to stop when any checklist input is missing; ask Joshua to approve this narrower, stage-specific approach before treating it as a replacement instruction.

## What the thirteen items mean

| Label | Plain-English meaning | Suggested next action; not yet approved |
|---|---|---|
| D-1 | Which blockchain will eventually hold real community money? | Defer the production decision until testnet acceptance. The brief proposes Base mainnet, but it is not selected. |
| D-2 | Which practice blockchain will we use? | Propose Base Sepolia, chain ID 84532, for approval. |
| D-3 | Which token will members pay? | For initial testnet checks, propose the repository's six-decimal TestToken. Select and verify a conventional stablecoin separately for production; the brief proposes native Circle USDC and calls out its upgrade/freeze powers. |
| D-4 | Which service lets the app and tools talk to the blockchain? | Supply a testnet RPC endpoint; choose provider/account access when needed. Keep privileged provider credentials in environment/secret storage; browser runtime configuration is public. |
| D-5 | Which computer on the internet hosts the website? | Defer until the HTTPS step. The existing package targets an owner-controlled Linux VPS; no server purchase is authorized here. |
| D-6 | Which website address, who controls DNS, and which certificate contact email? | Supply these before HTTPS hosting. Local wallet testing does not require a domain. |
| D-7 | Which account signs deployment transactions, and how is its key protected? | Create a separate test-only signing account. Use the implemented encrypted Foundry account or supported hardware signing path. The owner signs or provides controlled signing access; do not paste a private key or seed phrase into a chat or repository. |
| D-8 | Who can add future months if the original deployment key is lost? | Owner decision: retain deployer-only authority and accept its availability risk, or also authorize the current secretary. See below. |
| D-9 | Should a server hold a funded key and automatically process due transitions? | Propose no funded automation initially; a read-only monitor can report when a transaction is needed. |
| D-10 | Which explorer API account lets the tooling publish verified contract source? | Provide an explorer API key through secret/environment configuration before explorer verification. This is distinct from the wallet signing key. |
| D-11 | What are the actual community's founders, roles, subgroups, contribution requirement, charter and time zone? | Mainnet only. Generated, explicitly fictional test data can support testnet acceptance. Do not invent a real community roster. |
| D-12 | Which GitHub repository will hold the source, and how will deployment reach the server? | Select the repository/visibility when publishing is authorized. Server automation additionally needs a deploy-only SSH key and GitHub Actions secrets. A server key is not needed merely to upload source. |
| D-13 | Who receives operational alerts? | Supply an email or webhook before activating monitoring. |

Base's official [chain-ID documentation](https://docs.base.org/base-chain/api-reference/ethereum-json-rpc-api/eth_chainId) identifies Base Sepolia as 84532 and Base mainnet as 8453. This establishes the identifiers, not owner approval of either network.

## D-8: the design question that deserves an explicit answer

The contract is provisioned with 24 months of calendar boundaries. Adding future months requires an authorized signer. If only the original deployer may append months and that key is permanently lost, future calendar provisioning can become unavailable when the supplied calendar runs out.

Choose one:

- **A. Also allow the current secretary to append future months.** StepFun must implement and test this permission, including role succession and rejection of unauthorized callers. Preserve the existing restrictions against editing past months or adding noncontiguous/invalid boundaries. This grants calendar authority, not general custody or arbitrary contract administration.
- **B. Keep deployer-only permission.** Record acceptance of the key-loss risk and a key-backup/calendar-maintenance procedure. Do not claim this makes loss recoverable.

Calendar boundaries govern transaction windows, so this is an owner-approved authority change. It should not be silently selected by an agent.

**Owner selection: UNANSWERED.**

## Initialization gas remains an engineering check

StepFun reports 59,823,124 gas for initializing the 256-member fixture. Passing mature-community writes below five million gas does not establish that this initialization can be submitted on the intended chain.

Before public deployment, estimate and exercise initialization for the actual test/production founding roster and calendar configuration; confirm the selected chain's current per-transaction and block limits. Report the maximum demonstrated supported configuration. If initialization exceeds the limit, optimize it or propose an owner-reviewed staged initialization; do not label an impossible transaction an accepted exception. Do not silently reduce required founders, calendar provisioning or other protocol guarantees to fit.

[EIP-7825](https://eips.ethereum.org/EIPS/eip-7825) specifies a 16,777,216 per-transaction gas cap on networks implementing it, independent of the block limit. StepFun must check the actual selected network rather than assuming a local Anvil success establishes public-network feasibility.

## Suggested message to StepFun

The following is a **draft for Joshua to approve/send**, not authorization already granted:

> Treat the deployment decisions as stage-specific. Continue independent local work without waiting for production credentials: verify initialization gas for realistic founders/calendar and selected-chain limits, build the Docker images where available, and test the real UI with local Anvil and disposable wallets. State exactly which checks require owner action and why.
>
> Prepare a testnet-only plan using proposed Base Sepolia and the repository's six-decimal TestToken. Use generated test founders and label every artifact test-only. Show me the exact RPC/explorer setup and separate signer setup I need to complete, without requesting raw private keys or seed phrases. Do not create paid infrastructure, publish, deploy publicly, or spend funds until I authorize that step.
>
> Ask D-8 as one clear A/B question: current secretary may append future calendar months too, or deployer-only with documented loss risk. Do not change calendar authority without my answer.
>
> Production network/token and the real community roster remain deferred. Hosting, domain/DNS, CI access and alert destination become blockers at their relevant deployment steps. Keep the existing end-to-end acceptance requirements; do not mark unperformed checks passed. Report which next step is possible now and the smallest input that enables the following one.

## Minimum owner reply

- Testnet proposal (Base Sepolia + TestToken + generated founders): **approve / change / defer**.
- Calendar authority D-8: **A / B**.
- Hosting/domain: **already have these / choose later**.

The remaining credentials can then be configured in the appropriate tools when they are needed. Their secret values do not belong in this document.
