# TandaPay YouTube Charter Technology

A copyright claim blocks your video. A strike threatens your channel. Monetization disappears, or an appeal leaves important questions unanswered. Before other creators can help, they need to understand what happened, which rule applies, and whether the evidence supports your account.

TandaPay lets **a community of 12–70 members in v1.0** write its own clear rules for evaluating YouTube grievances and put money behind its judgments. Members can then support a creator through documentation, appeal assistance and accurate public advocacy. Each community chooses its scope, evidence standard, privacy arrangements and other charter rules before adopting them.

## What a paid claim means

A paid claim is a **financially backed attestation under a published charter**. Its meaning depends on that charter, the evidence available to reviewers, the recorded member outcomes and the community's independence.

It is evidence for others to assess—not proof that the creator is right, that YouTube broke a rule, or that every member actively reviewed the case. Silence finalizes under the pledge. The record must distinguish explicit decisions from that default.

The payment is a fixed commitment under the protocol, not a calculation of lost ad revenue. Its purpose is to give the community a reason to examine the grievance seriously and support the claimant beyond the payout. It does not guarantee reinstatement, monetization or a successful appeal.

## Why dissent matters

Members pledge to reject claims they believe fail their charter. During the permitted Stage 3 window, an eligible member who has not already explicitly finalized can defect, permanently leave and receive their own funds back. The resulting shortfalls and structural consequences affect those who remain.

At least 12% defection among the covered incident-period members triggers fracture. Fracture creates pressure; it does not automatically terminate the community or prove a claim false. A community can fracture and recover. Termination can also result from funding or subgroup failures rather than a demonstrated false allegation.

Survival alone is not a credibility guarantee: controlled wallets, loyalty blocs, outside funding or off-chain inducements can weaken the signal. An outsider should examine the actual charter, public evidence, meaningful financial participation, membership independence and the history of claims, dissent, funding and recovery.

Read [what a TandaPay verdict means—and its limits](docs/WHAT-A-VERDICT-MEANS.md).

## What this repository helps your community do

This is **charter technology**: templates, guided community decisions, research workflows and deployment tools. An agent helps founders compare choices and understand consequences, then implements the rules they actually adopt. The agent does not choose the community's judgments for it.

The [NotebookLM corpus](https://notebook.google.com/notebook/d09be407-90d6-4c5a-acfa-7efc57b44823) supports source research about a particular grievance. It does not decide the claim. Manual question-pack and cited-brief helpers are included; the custom automated claim registry is still future work.

**v1.0 community limit: 70 members.** A community still needs at least three valid subgroups of 4–7 members. Larger examples or capacities in legacy runtime material do not expand this release's supported community size.

## Give this repository to your agent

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

The new workspace has HANDOFF.md, blank decision records, notebook configuration and a deployment-input skeleton. **No governance choices are preselected.** Put each complete adopted rule in decisions.json; paragraphs, lists and tables are supported. Retain its standalone slot in HANDOFF.md and edit surrounding glossary, criteria, examples and prompts consistently with community approval. See [the authoring and adoption contract](docs/ADOPTION.md), including migration of older workspaces. Render records an exact clause-to-artifact byte audit.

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
