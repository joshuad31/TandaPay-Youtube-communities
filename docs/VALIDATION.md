# Packaging and review validation

December 4, 2026. See [machine-readable results](PACKAGING-VALIDATION.json) and [review dispositions](GEMINI-REVIEW-RESOLUTION.md).

## Final polish — December 5, 2026

64 root tests pass, including direct two-subgroup rejection, full-line link rebasing despite prose marker mentions, and adopted export wording. Doctor still verifies all 101 pinned runtime files. The owner confirms the notebook is public; historical unverified packaging access is not a claim that the notebook is private. Foundry/CI execution is not claimed by this local polish pass.

## Revision 4 validation — December 4, 2026

- 61 root helper tests passed on Windows/Python 3.13. They cover structured rule insertion and UTF-8 byte audits, slot/schema drift, stale/tampered exports, malformed RPC values, the 70-member roster boundary, incumbent-successor warnings, and copied-workspace links, alongside the existing acceptance/research tests.
- Doctor checks the template/decision map/schema inventory and the exact bytes of all 101 pinned runtime files.
- Root documentation links resolve. The verdict introduction is included.
- Linux CI now installs Foundry and compiles contracts before ABI parity tests, then runs Solidity tests, TypeScript tests, typecheck and web/simulator builds. This new job has not been observed running; CI configuration is not a pass. The toolchain action follows its [official installation documentation](https://github.com/foundry-rs/foundry-toolchain), and logs the actual versions.

## Historical initial packaging checks

- 47 root tests passed before the authoring revision.
- 62 runtime TypeScript tests passed, including 41 current-profile tests; runtime typecheck and web/simulator builds passed.
- Exact solc 0.8.24 produced the ABI used by the web parity test. This was not a Foundry execution suite.
- Runtime source did not change in the current pass, so those runtime tests/builds were not rerun.

Native Foundry, actual local/testnet/mainnet transactions, funding, real-wallet/HTTPS journeys and NotebookLM account/content access remain unexecuted or unverified here. This revision makes no GitHub push or Actions-success claim. Initial publication status in the JSON is a historical packaging observation, not a statement that no remote exists today.

For a fresh clone, run forge build before npm test because ABI parity reads the compiled artifact. Generated ABI/build/dependency files used in initial packaging remain excluded. These checks establish tooling and source-integrity evidence, not community adoption or production acceptance.


## Protocol sidecar validation

Run `python tools/check_sidecars.py` with root tests and doctor. It verifies required sidecars, the pinned Deploy commit, legacy-runtime wording and all `runtime/SNAPSHOT.json` file hashes. It does not certify charter adoption, contract conformance or deployment.
