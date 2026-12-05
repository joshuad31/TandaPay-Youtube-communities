# Review of "TandaPay YouTube Creator Community Charter (Boilerplate v1.0)"

**Reviewed:** December 4, 2026, against YOUTUBE-CHARTER-SPECIFICATION.md, the Governing Principles (GP) and TANDAPAY-COMPLETE-SPECIFICATION.md (SPEC). No legal review.

## Verdict

It helps a lot. The draft follows the specification's outline section for section (front matter, Articles 1–23, Schedules A–J). It adopts the recommended default for every owner decision (OD-1 to OD-9) as a `[BRACKETED FIELD]`. It writes real text for almost every sub-section the spec marked missing or partial. It also resolves nearly all of the 21 conflicts in the spec's conflict register; the CR signing window and the emergency hand-off tie-break are still slightly off (R-1, R-3).

What is left is a short list of corrections (below), a pledge that should be replaced with PLEDGE.md, and a handful of legal and deadline statements that come from outside the NotebookLM corpus and need checking.

## What it fills

Text now exists for every sub-section the spec marked 🔴 or 🟡, including:

- **Scope and exclusions:** Art. 2.1–2.5, with the OD-1, OD-7, OD-8 and OD-9 defaults as fields.
- **Membership:** eligibility, channel verification, conflicts of interest and pre-existing incidents (Art. 5.1–5.3, 5.5, 5.8).
- **Roles:** every role in the six-part (a)–(f) format, plus the Corpus Steward, Evidence Custodian and Deployer Agent (Art. 7).
- **Criteria for validity:** the full Art. 8, with C1–C11 criteria quoted from the corpus (Content Manager prohibitions, CG strike ladder, reused vs inauthentic content, Made for Kids override limits), the incident-date rule, reversals and worked examples.
- **Burden of proof:** the full Art. 9, covering standard of proof, authentication, comparators, weight of YouTube statements and privacy.
- **Member evaluation:** the Stage 3 decision checklist and LLM rules (Art. 12.2–12.3).
- **Advocacy guardrails:** prohibited pressure tactics quoted from the harassment, spam and fake-engagement policies (Art. 14.4).
- **Data protection:** retention, leaks and data-subject requests (Art. 15.5–15.8).
- **Discipline and disputes:** the full Art. 16, including quorums for the internal dispute body.
- **Charter management:** migration instead of amendment, the Operating Schedule and errata (Art. 21).
- **Records and legal notices:** the transparency report (Art. 22.2) and Art. 23.2–23.8.
- **Schedules:** A (with the leap-year row), C, D, E and F.

## Corrections needed (conflicts with GP or the contract spec)

| # | Where | Draft says | Correct rule | Authority |
|---|---|---|---|---|
| R-1 | Art. 4.5, 7.1(a), 13.1 | CR change may be signed "Day 16 through the close of Stage 1" | Day 16 **until Stage 1 opens**. Art. 13.1 should also state the effect timing: with no claim whitelisted it applies at the coming Stage 1; with a claim whitelisted, at the Stage 1 at the end of next month. | GP-18; SPEC CR-01, CR-02 |
| R-2 | Art. 7.5(e) | A member who can't judge a claim may "Gracefully Exit before Stage 3" | A graceful exit does not escape a claim in the present period: the exiter keeps the pledge and must finalize or defect | GP-14; PL 6 |
| R-3 | Art. 7.2(a), 20.4 | If the two emergency nominations differ, "the higher-ranked Successor" takes office | The **top-ranked successor on the list** takes office | GP-20; SPEC ROLE-01 (A26) |
| R-4 | Art. 7.3(d), 20.6 | Advocate is replaceable by "simple-majority Subgroup Leader resolution" | Only the **Secretary** signs A28 (setAdvocate). A leader resolution can only be a norm asking the Secretary to sign. | SPEC A28 |
| R-5 | Art. 7.4(d), 20.6 | Leaders are replaced by "simple majority of their Subgroup, registered on-chain" | On-chain, A29 is signed by the **outgoing leader**, or by the **Secretary after 7 days of leader inactivity**. A subgroup vote is a norm only. | SPEC A29 |
| R-6 | Art. 13.6, 6.5 | All shortfalls from defections **or quits** go subgroup-first | Subgroup-first applies only to **defector** shortfalls. Unpaid-invalid and paid-invalid shortfalls go community-wide. Only members covered for that escrow's period pay, and there are exactly two checks. | GP-08; SPEC ACC-06, ACC-07 |
| R-7 | Art. 3.2 "Quit", 17.2 | A paid-invalid member's "failure to regroup" is a Quit | GP and SPEC do not define this as a quit: paid-invalid holds the premium as a refund and does not reset recovery. Remove it, or confirm with the owner. | GP-04, GP-15; SPEC MEM-03, MEM-06 |
| R-8 | Art. 7.1(c) | Secretary "cannot add/remove members" | True unless the Secretary also holds the Advocate role, which is allowed at any size. Add "unless also Advocate". | GP-19; SPEC ROLE-01 |
| R-9 | F.5, Art. 17.2 | "Any member may leave at any time via Graceful Exit" | An exit is graceful only if the subgroup still has 4 or more members after it (reorgs before the next premium window count); otherwise it is a quit | GP-14 |
| R-10 | F.5 | Savings top-up "up to 1.2× initial base premium" | 1.2× the premium **at the time the CR was last set** (Art. 13.2 has this right) | GP §3 |
| R-11 | Art. 12.5 | Claimants share CR ÷ K | Add: the integer remainder goes to the lowest claimant IDs, and no claim is paid partially | CP §7; SPEC CLM-05 |

## Pledge (Schedule B)

Schedule B is a new 7-point pledge that leaves out several items in PLEDGE.md. Missing are: silence finalizes even if the member is offline or has lost keys; no abstention or revocation; leaving never escapes a debt already covered; fracture consequences; underpayment counts as nonpayment; and autopay is only assistance. PLEDGE.md is GP-aligned and is what the deployment flow commits by hash (A08). **Recommendation:** use PLEDGE.md as Schedule B, adding Schedule B's points 1, 5 and 6 (honesty, lawful advocacy, dignity) as extra numbered items.

## Statements to verify (not from the NotebookLM corpus)

These may be correct, but no source in the corpus supports them, so they need a source added or counsel review before the charter hash is frozen.

- **CCB figures** (Art. 3.5, 14.6, 23.4): $30,000 cap, $5,000 smaller-claims track, 60-day opt-out. The CASE Act is still missing from the corpus (gap G-1).
- **NDA law** (Art. 9.9(2), 23.4(4)): Speak Out Act, Ending Forced Arbitration Act, CA SB 331. Nothing in the corpus covers this; counsel review needed.
- **Schedule F deadlines** marked "live Help Center": CG strike appeal 6 months (the corpus snapshot says 90 days), CG removal 1 year, and termination appeal 1 year with at most 2 appeals (the corpus states no termination deadline). Either refresh the corpus snapshots or cite the live pages with a capture date.
- **Art. 8.5 C6:** "updated February 1, 2027 YPP terms" is a future-dated reference. Confirm the source.
- **Art. 8.5 C11 / 14.2:** "EU Routing ID: FWJA" is cited to policies-current-049. Confirm it appears there.
- **Art. 8.1(2) triage numbers** (30% revenue drop over 7 days, under 50,000 subscribers): these are invented defaults, which is fine as `[FIELD]`s but should be labeled `[INFERRED]`.

## Still open

- **Owner decisions:** the draft fills OD-1 to OD-9 with the spec's recommended defaults. You still need to confirm them, since they will be frozen by hash.
- **Corpus gaps** G-1 (CASE Act), G-2 (YPP Terms), G-3 (Restricted Mode and recommendations), G-7 to G-11 (data protection, defamation, insurance and securities regulation, tax, evidence authentication). The draft writes around them, but the clauses that depend on them are unsourced.
- **Schedule G** has only the standard claim-evaluation prompt. The per-article drafting prompts from the spec are not carried over; they are optional now that the text exists.
- **Counsel review** of Art. 1.5, 9.9, 14.3, 15, 23 before any community adopts it.
