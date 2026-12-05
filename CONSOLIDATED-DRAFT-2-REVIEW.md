# Review of "TandaPay YouTube Creator Community Charter — Consolidated Review Draft 2"

**Reviewed:** December 4, 2026, against YOUTUBE-CHARTER-SPECIFICATION.md, BOILERPLATE-V1-REVIEW.md, the Governing Principles and TANDAPAY-COMPLETE-SPECIFICATION.md. No legal review.

## Verdict

The content is complete and the mechanics are correct. It is **not yet ready to hash and deploy**, for two reasons: the community decisions are still open, and editorial review text sits inside the part that would be frozen.

## What was fixed (verified)

- **All 11 corrections from the v1 review** are fixed. I checked each against the GP and the spec (CR window ends when Stage 1 opens, with the effect timing; graceful exit doesn't escape a claim; top-ranked successor; A28 and A29 signers; cause-specific shortfalls; paid-invalid is not a quit; secretary-as-Advocate; graceful exit is conditional; the savings target; the CR ÷ K remainder and full funding).
- **Pledge:** Schedule B is now PLEDGE.md word for word, plus one sentence on explicit early finalization and three added items (honesty, lawful advocacy, dignity). The early-finalization lockout matches SPEC CLM-04 and SEC-08 (A12 beats a later A13).
- **Unsupported claims:** the NDA-law conclusions, the CCB dollar caps and the "February 2027 YPP terms" reference are removed. The routing ID is no longer treated as a legal right. Schedule F deadlines now cite official YouTube pages, each marked as checked December 4, 2026.
- **Formulas** in Art. 13.2 match SPEC ACC-02 and ACC-03 exactly (original premium, 1.2× target as `ceil(6×p/5)`, founder and newcomer 1.1× savings-only payment, base premium, required payment).
- **Pinned digests** in F.2 match the six project-folder copies of GP, Reply, SPEC, CP, ES and PL byte for byte.
- **Owner reply alignment:** C8 visibility is included, and there is no legal-review gate. Both match Reply-to-StepFun-Build-Inputs.md ("shadow-restriction" is listed; "There will be no legal review for this release").

## What still blocks adoption

1. **28 unresolved `{{fields}}` in the core.**
   - 6 are deployment configuration: name, version, chain, token, time zone, initial CR.
   - 22 are community decisions (Appendix K): third-party scope, incident-date rule, remedy prerequisite, reversal treatment, proof standard, leader consultation rule, membership/supporters, minimum age, channel relationship, channel verification, pre-existing incidents, hacked channels, harassment-inaction (C12), adjacent services, legal scope, internal law/forum, leader selection, discipline process, leader evidence access, evidence retention, new-evidence rule, advocacy campaign rule.
   - The draft deliberately adopts no defaults, so every one needs your answer.
2. **Review commentary inside the hashed core.** The text between the BEGIN/END CHARTER CORE markers still contains drafting notes that would be frozen forever. Examples:
   - "C8 is included in this draft's baseline because…" (2.3)
   - "The attached draft's 'more likely than not'… are choices" (9.1)
   - "Do not label two-thirds or silence-as-approval as owner-approved" (11.2)
   - "The historical owner instruction is…" (11.4)
   - "The attached draft's three years, ninety days…" (15.4)
   - "*Sources:* R1, R2, C-SCOPE, C-PROOF…" lines that point to private Google Docs and ChatGPT chats members cannot open

   Once the decisions are made, these should be rewritten as plain member-facing rules, with source lines moved to Appendix L or removed.
3. **Many clauses still read as instructions to drafters** ("Do not…", "Select…", "Record uncertain applicability…") rather than rules for members. That is fine for a review draft, but the adopted text should tell a member what to do.

## Smaller points

- Appendix L links to CHARTER-RESOURCE-RECOVERY.md, CHARTER-SOURCE-REGISTER.md and `sources/*.json`. None of these is in the TandaPay Youtube communities folder, so check where they live before relying on those links. This does not affect the core.
- Schedule F now relies on live Help Center pages rather than the NotebookLM corpus. The corpus snapshot gives 90 days for a CG strike appeal, while the live page says 6 months. Add the December 4 captures to the corpus so members' NotebookLM answers agree with the charter.
- Outside the charter itself, the contract has not been deployed or tested against this text. The draft says so too.

## Recommended next step

Answer the 22 decisions. Then produce a clean adoption copy of the core:
- substitute the answers;
- strip the review commentary and private source lines;
- keep only member-facing rules and public citations;
- export and hash it under the Art. 21.1 convention.
