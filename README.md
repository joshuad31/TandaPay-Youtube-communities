# TandaPay YouTube Charter Technology

A copyright claim blocks your video. A strike threatens your channel. Monetization disappears, or an appeal leaves important questions unanswered. Before other creators can help, they need to understand what happened, which rule applies, and whether the evidence supports your account.

TandaPay lets **a community of 12–70 members in v1.0** write its own clear rules for evaluating YouTube grievances and put money behind its judgments. Members can then support a creator through documentation, appeal assistance and accurate public advocacy. Each community chooses its scope, evidence standard, privacy arrangements and other charter rules before adopting them.

## What a paid claim means

A paid claim is a **financially backed judgment under a published charter**. Members put their own money behind a decision that a creator’s grievance meets their agreed rules. The payment is a fixed community commitment, rather than a calculation of lost ad revenue.

It gives others evidence to assess. It does not prove that the creator is right, that YouTube broke a rule, or that every member read the case. Members who take no action are counted as accepting, so the record should distinguish active decisions from inaction. Payment does not guarantee reinstatement, monetization or a successful appeal.

## Privacy comes first

**Claims are redacted even within the community.** The claimant and secretary can review the full packet. Subgroup leaders receive only the material their charter authorizes, which may include unredacted evidence. Other members see a redacted claim and permitted supporting material.

**No claim or evidence is published outside the community unless the claimant agrees**, with any other necessary permissions also respected. Blockchain transactions and commitments remain public; that does not make the underlying claim public. Each community must provide its charter’s storage and access controls. This repository does not operate an evidence-hosting service. See [evidence access and storage](runtime/docs/EVIDENCE-STORAGE.md).

## Why a small honest minority is enough

A majority vote lets a large faction approve a claim over everyone else’s objections. TandaPay gives dissent a financial consequence: **an eligible member can refuse to fund a claim approved for payment, take their own funds back and leave permanently** during a short dissent window, provided they have not already committed to accepting it.

Their departure puts pressure on those who stay:

1. Remaining members’ savings must help cover the missing contribution to the claim.
2. A missing contribution to the next payment period creates another funding gap.
3. Keeping the same level of coverage with fewer members raises each person’s premium.
4. Groups that become too small can lose coverage and create further funding shortfalls.

Enough departures put the community into a restricted recovery period, with refunds delayed and strict conditions for continuing. Rising costs can prompt further exits. **A minority can make a disputed payout costly enough to bring down the community, even when a majority wanted it approved.**

In the project owner’s reported simulation scenario, a **60-member community lost roughly a quarter of its members to defection and formally terminated in 78% of runs**. Under those model assumptions, a minority of around 20–25% can make collapse more likely than survival. This is a simulation result, not a measured real-world collapse rate; the underlying run data is not bundled here and the figure has not been independently reproduced for this README.

**Why that deters collusion:** approving a bad claim is only part of a faction’s problem. It must also keep enough people willing and able to pay after objectors leave. Covering shortfalls or persuading others to stay can be expensive. Evidence of payments for support would undermine the verdict’s credibility, although secret collusion and off-chain bribes remain possible.

Collapse depends on funding, group structure and how members respond, rather than a single guaranteed headcount. That uncertainty is part of the intended deterrent. It also means collapse alone cannot establish that a claim was false, and survival cannot establish that nobody honestly objected.

**For outsiders:** when a claimant chooses to publish a claim, examine both its evidence and the community’s response. Payment followed by survival and collapse following dissent are different, costly signals. Neither is proof. Check the actual reasons for departures, funding failures and recovery before drawing a conclusion.

The signal weakens when one person controls many wallets, loyalty keeps a faction together regardless of the evidence, outside funding or off-chain bribes sustain it, or too few members are willing to object. Survival is especially open to those alternative explanations. Read [what a TandaPay verdict means—and its limits](docs/WHAT-A-VERDICT-MEANS.md).

## What this repository helps your community do

This is **charter technology**: templates, guided community decisions, research workflows and deployment tools. An agent helps founders compare choices and understand consequences, then implements the rules they actually adopt. The agent does not choose the community's judgments for it.

The public [NotebookLM corpus](https://notebook.google.com/notebook/d09be407-90d6-4c5a-acfa-7efc57b44823) supports source research about a particular grievance. It does not decide the claim. Manual question-pack and cited-brief helpers are included; the custom automated claim registry is still future work.

**v1.0 community limit: 70 member records and 17 subgroup records over the community lifetime.** Departures do not free a slot in the current Deploy-70 implementation. A community still needs at least three valid subgroups of 4–7 active members. Larger examples or capacities in legacy runtime material do not expand this release's supported community size; the bundled `runtime/` is a separate historical 256-member profile.

**Claim versions.** The original filing is version 1. Before whitelisting, the original filer may create separate, attributable amendments; the original and every intermediate version remain retained and viewable under the community's existing privacy permissions. Whitelisting freezes the exact reviewed final version. After whitelisting, claim content cannot be amended, although payout and other financial processing continue. A changed file at an existing URL must fail hash verification and cannot replace accepted content.

## Give this repository to your agent

Give this repository's GitHub address to your agent and say:

> Read AGENTS.md and START-HERE.md. Help our founding community customize and adopt its charter using the facilitation guide. Explain options and consequences; do not choose our governance rules. Produce verified charter/pledge artifacts and prepare an authorized deployment using the bundled runtime. Use the configured public NotebookLM notebook for manual source research; its corpus is already loaded. Do not claim a registry or NotebookLM API exists.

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
| NotebookLM corpus | Public notebook at the configured URL; sources are already loaded |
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
