# Gemini review resolution — December 4, 2026

The review was checked against the complete local repository, including the pinned Solidity runtime. Its principal charter-authoring findings were correct. This pass changes the authoring template, root tooling, guidance and CI; it does not modify the 101-file runtime snapshot or deploy a community.

| Finding | Resolution |
|---|---|
| Inline drafting prompts produce grammar collisions | All 23 policy fields now have exactly one standalone block slot. Policy clauses come from decisions.json; short configuration fields retain inline substitution. Duplicate channel-relationship placement was consolidated in Article 5.1, legal/forum selection moved to Article 23.1, and evidence-access rules moved out of a table cell. |
| Structured rules cannot fit a single line | Policy text supports LF paragraphs, lists, tables and level-four headings. The JSON schema now describes the exact configuration/decision inventory and rejects unknown fields. |
| A deleted slot silently ignores an accepted decision | Render rejects missing, duplicated, unknown or embedded policy slots. Version-2 manifests record each clause’s text, digest and UTF-8 byte span; verify checks those bytes, and export checks the current field-to-clause mapping. Human consistency/consent review remains necessary. |
| Bad decimals RPC data throws ValueError | Chain/decimals hex values are validated before conversion. Empty hex, wrong types and malformed data return a method-specific STOP without a traceback. |
| Founding rosters can exceed 70 | Root deployment preparation now requires 12–70 founders, independently of the legacy runtime schema. The template adds the owner-specified ongoing 70-member norm. No on-chain cap is claimed for the unchanged contract. |
| Secretary self-succession might be forbidden | The conditional premise is false for this snapshot. Both initialize and setSecretarySuccessors require active, unique, in-range IDs but do not exclude the secretary; _succeedAtImpl also handles the incumbent. Root preflight warns about an incumbent entry so founders can review effective backups; it does not invent a contract prohibition. |
| Five editorial scars | Corrected admission wording, finalize/defect punctuation, capitalized Defection, clarified the role-replacement table and capitalized Claim filing receipt. |
| Verdict introduction may be missing | docs/WHAT-A-VERDICT-MEANS.md is present in this revision with the YouTube introduction and 70-member scope explanation. Repository inclusion and publication to GitHub are separate; this pass does not claim a remote push. |
| Copied workspace links break | new rebases relative Markdown links outside the charter core; tests verify local destinations and unchanged core/pledge interiors. The contradictory header sentence was removed and provenance now acknowledges core edits. |
| Foundry/testnet evidence is missing | Added a Linux CI job that compiles with Foundry before ABI parity tests, runs Solidity and TypeScript tests, typecheck and both builds. This is configured coverage, not an observed CI pass. Foundry and actual testnet/wallet acceptance remain unexecuted here. |

## Authoring migration

See [ADOPTION.md](ADOPTION.md). Start older inline-slot workspaces from the current template, transfer actual adopted clauses and process records, reconcile surrounding prose, render and review again. Keep old releases/receipts intact. New artifact hashes require actual acceptance; an agent cannot infer it from an older approval. No community governance option has been selected in this pass.

## Evidence and remaining gates

- Root regression suite: 61 tests passed on Windows/Python 3.13.
- Doctor validates all 101 pinned runtime files and the template/decision-map/schema inventory.
- Previous 62 TypeScript tests, typecheck, builds and solc ABI checks are retained as historical packaging results; runtime source was unchanged and those checks were not rerun for this pass.
- Native Foundry, Linux CI execution, real testnet deployment, explorer/wallet/HTTPS acceptance and NotebookLM account access are not asserted. Complete the relevant [deployment checks](DEPLOYMENT.md) for the community’s chosen build and authorized target.

Contract references: [TandaPay.sol](../runtime/contracts/TandaPay.sol), initialize, setSecretarySuccessors and _succeedAtImpl. CI installation follows the official [Foundry toolchain action](https://github.com/foundry-rs/foundry-toolchain); each run records the actual stable version installed.
