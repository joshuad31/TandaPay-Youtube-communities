# TandaPay YouTube Charter Technology

Give this repository's GitHub address to your agent and say:

> Read AGENTS.md and START-HERE.md. Help our founding community customize and adopt its charter using the facilitation guide. Explain options and consequences; do not choose our governance rules. Produce verified charter/pledge artifacts and prepare an authorized deployment using the bundled runtime. Our NotebookLM corpus is already loaded; use the configured notebook for manual source research. Do not claim a registry or NotebookLM API exists.

**This is a repository for community-owned charter technology.** It includes a portable template, neutral decision menus, offline artifact tools, a pinned deployment-runtime snapshot, and a manual claim-research workflow.

[Start here](START-HERE.md) · [Agent instructions](AGENTS.md) · [Community facilitation](agent/COMMUNITY-FACILITATION.md) · [Deployment](docs/DEPLOYMENT.md) · [NotebookLM](https://notebook.google.com/notebook/d09be407-90d6-4c5a-acfa-7efc57b44823)

## First commands

From the cloned repository root, use Python 3.11+ (`py -3` on Windows if needed). Root tools use only the standard library.

```sh
python tools/charter.py doctor
python -m unittest discover -s tests -v
python tools/charter.py new my-community
python tools/charter.py status --workspace workspaces/my-community
```

The new workspace has HANDOFF.md, blank decision records, notebook configuration and a deployment-input skeleton. **No governance choices are preselected.** Follow Appendix M / the facilitation guide, improve the actual glossary/criteria/examples/prompts with community approval, and update all coupled clauses.

After actual selections and review:

```sh
python tools/charter.py render --workspace workspaces/my-community
# Community reviews review/charter.md and review/pledge.md.
# Complete a separate acceptance record from review/approval.request.json.
python tools/charter.py export --workspace workspaces/my-community --approval workspaces/my-community/approval.json
python tools/charter.py verify --bundle workspaces/my-community/release
# Fill the real deployment.input.json, including founding roster.
python tools/charter.py prepare-deployment --workspace workspaces/my-community
```

Render is a review candidate; export validates a recorded acceptance of exact hashes. The tool cannot establish that a person truly consented. It never signs, spends funds, publishes, or operates NotebookLM.

## What is ready and what remains

| Component | Status |
|---|---|
| Charter/community facilitation and offline artifact workflow | Included, with tests |
| Immutable charter and separate pledge boundaries | Enforced by export tools; mutable deadline references excluded |
| Existing TandaPay runtime source, tests, web app, simulator and deploy tools | Bundled under runtime/, pinned by file hashes |
| A particular community's rules/roster/chain/token | Must be chosen and verified by that community |
| Public testnet, wallet and production acceptance | Must be evidenced for the intended build/environment; not implied by this repository |
| NotebookLM corpus | Owner reports it is loaded at the configured URL; account access must be checked |
| Automated claim registry / NotebookLM question-and-answer connector | **Not implemented**; manual query-pack/answer-format helpers and an integration contract are included |

The clean handoff is authoritative as a starting template. The consolidated draft is a **historical comparison**, not an alternative deployment source.

## Repository map

- TANDAPAY-YOUTUBE-CHARTER-CLEAN-HANDOFF.md — editable starting technology.
- TANDAPAY-YOUTUBE-CHARTER-CONSOLIDATED-DRAFT.md — historical predecessor.
- agent/ — community facilitation.
- docs/ — architecture, adoption, deployment, provenance, publishing and operational handoff.
- config/ — configuration shapes and mapping of choices.
- tools/charter.py and tests/ — deterministic, offline artifact tooling.
- research/notebooklm.json — exact shared notebook address and access/automation status.
- claim-registry/ — manual research workflow, data contracts and future automation specification.
- runtime/ — licensed source snapshot; follow root deployment instructions before upstream historical docs.
- workspaces/ — generated private community work; ignored by Git.
- old/ — pre-existing local archive retained on disk and ignored by Git.

The large source corpus is not republished here. Private evidence, decisions, identities, RPC credentials, generated deployments and wallet material should not be accidentally committed. Publish intended artifacts deliberately under the community's chosen policy.

No contract was deployed by creating this repository. See [license and provenance](THIRD-PARTY-NOTICES.md).
