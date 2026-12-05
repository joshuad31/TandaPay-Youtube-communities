# Start here

For YouTube creators, begin with [what a verdict means](docs/WHAT-A-VERDICT-MEANS.md). The v1.0 supported community range is **12–70 members**.

1. Read [AGENTS.md](AGENTS.md), [status/architecture](docs/ARCHITECTURE.md), and the [facilitation guide](agent/COMMUNITY-FACILITATION.md).
2. Run doctor and root tests. These do not validate a production deployment.
3. Create a private workspace with `python tools/charter.py new <slug>`.
4. Establish the founders' off-chain adoption process. Work through the choice cards in small batches. The community owns the rules.
5. Put complete adopted clauses, consequences and acceptance records in decisions.json. Retain every standalone rule slot in HANDOFF.md; edit its surrounding glossary, examples, forms and prompts consistently. Follow [the authoring contract](docs/ADOPTION.md), including migration of older workspaces.
6. Render exact review artifacts. Check the standalone texts, privacy, source versions and real consequences. No undeclared defaults or unresolved fields.
7. Obtain the community's actual acceptance of those hashes and export. Prior authorization remains valid for unchanged artifacts; do not invent consent.
8. Follow [DEPLOYMENT.md](docs/DEPLOYMENT.md). The runtime is bundled, but community configuration, wallet authorization and chain acceptance still matter.
9. Give the community an operating handoff and verified receipts.

The repository has two separate meanings of deployment:
- **Charter release:** render, acceptance, export and deliberate publication of exact charter/pledge bytes.
- **Protocol deployment:** run the reviewed bundled runtime against an explicitly selected environment, with local/testnet validation and verified on-chain initialization.

[NotebookLM](https://notebook.google.com/notebook/d09be407-90d6-4c5a-acfa-7efc57b44823) supplies research sources. It does not select community rules or decide a member's Stage 3 action. [Claim-registry status](claim-registry/STATUS.md) explains what is and is not automated.
