# TandaPay YouTube Creator Community Charter: Boilerplate Specification and Gap Analysis

**Prepared for:** Joshua (TandaPay owner) · **Date:** December 4, 2026 · **Status:** Specification draft for owner review. This is not the charter itself, and it has had no legal review.

**What this is.** A complete list of every article and sub-section that a reusable ("boilerplate") TandaPay charter for YouTube creator communities needs, with, for each one: what it must say, what existing material already covers it, what is missing or conflicts, and which sources in the NotebookLM corpus should ground it.

**Inputs reviewed.**

| Short name | Document |
|---|---|
| **DOCX** | *TandaPay Charter YouTube Communities Newer.docx* (the current draft charter; it ends after Section 4) |
| **TD** | *TandaPay Technical Description.docx* (its "Charter Description and Sections" list is the original 12-part charter outline) |
| **TPL** | `TandaPay Deploy/docs/YOUTUBE-CHARTER-TEMPLATE.md` (fill-in template aligned to the Governing Principles) |
| **CP** | `TandaPay Deploy/docs/CLAIM-PROCEDURE.md` |
| **ES** | `TandaPay Deploy/docs/EVIDENCE-STORAGE.md` |
| **PL** | `TandaPay Deploy/docs/PLEDGE.md` |
| **GP** | `TandaPay Deploy/docs/Updates/TandaPay-Governing-Principles.md` (top authority; GP-xx numbers below) |
| **SPEC** | `TandaPay Deploy/docs/TANDAPAY-COMPLETE-SPECIFICATION.md` (charter-hash and pledge-hash mechanics) |
| **INDEX** | `_INDEX.md` of the NotebookLM corpus (112 ranked sources) |
| **NLM sample** | The NotebookLM answer on the 15-second music clip grievance |

**Caveat on source mapping.** Source mappings below come from the INDEX descriptions and the NLM sample answer. I did not read the corpus files themselves, so each mapping says where a section's content should be drawn from, not that the passage has been checked. Schedule G gives a NotebookLM prompt for every section so the actual passages can be pulled and cited.

---

## Contents

1. [Headline findings](#1-headline-findings)
2. [Design requirements for a boilerplate charter](#2-design-requirements-for-a-boilerplate-charter)
3. [Legend](#3-legend)
4. [The full charter outline with gap analysis](#4-the-full-charter-outline-with-gap-analysis) (Front matter, Articles 1–23, Schedules A–J)
5. [Covered-grievance catalogue (the core of Articles 8 and 9)](#5-covered-grievance-catalogue)
6. [Conflict register: draft text that contradicts the Governing Principles](#6-conflict-register)
7. [Owner decisions needed before drafting](#7-owner-decisions-needed-before-drafting)
8. [Gaps in the NotebookLM corpus](#8-gaps-in-the-notebooklm-corpus)
9. [Coverage scorecard and recommended drafting order](#9-coverage-scorecard-and-recommended-drafting-order)
10. [Appendix: source short-ID register](#10-appendix-source-short-id-register)

---

## 1. Headline findings

1. **The draft charter stops halfway.** DOCX has Sections 1–4 (preamble, definitions, roles, claim timing). It cross-references Sections 5 (Criteria for Validity), 6 (Burden of Proof), 7 (self-governance), 8 (Defection and Fracture) and 9 (Coverage Requirement and amendments), but none of them exist. Those missing sections are the ones that make a charter usable for judging claims.
2. **The most important missing content is YouTube-specific.** Nothing yet says, category by category, what makes a wrongful Content ID claim, copyright strike, Community Guidelines strike, termination, demonetization, age restriction or "made for kids" designation a valid claim, or what evidence proves it. The corpus is strong enough to write most of this (Section 5 below maps it). TPL §6 gives only a one-paragraph list of grievance types.
3. **21 passages in DOCX and TD contradict the Governing Principles.** Examples: "defect at any time" (GP-02 allows defection only in Stage 3), the 90-day fracture recovery (GP-04 requires three stable periods), the 50% termination rule (GP-21 has only two triggers), and "Charter amendment proposals" (SPEC O-32 makes the charter hash immutable, so a new charter needs a new instance). TPL, CP, ES and PL are already aligned with the GP. The boilerplate should be built on TPL's mechanics and DOCX's explanatory voice. See the conflict register in Section 6.
4. **The charter cannot be amended after deployment.** The charter hash is committed at initialization and is immutable (SPEC O-32). The boilerplate therefore has to be complete and correct before a community launches. It needs a versioning-and-migration article in place of an amendment article, and it needs a decision on which operational details live in hashed text and which live in a changeable schedule (owner decision OD-6).
5. **The YouTube clock and the TandaPay clock collide.** A copyright dispute can run 30 days for the claimant's reply, then 7 days on appeal, then 10 business days after a counter-notification (NLM sample, citing policies-current-030, -031, -034, -035). That is longer than the 36-day incident-to-whitelist norm. The charter has to define "incident date" for multi-step YouTube processes, and decide whether the claimant must exhaust YouTube's remedies first (OD-2, OD-3).
6. **Advocacy rules need a safety rail.** "Organize agreed public pressure" (TPL §9) could lead members into mass-flagging, brigading or coordinated comments, which may themselves breach YouTube's harassment, spam and fake-engagement policies and get members' channels struck. The charter must forbid this explicitly (Article 14).
7. **Two new roles are needed:** a **Corpus Steward** (keeps the NotebookLM corpus and policy snapshots current and versioned) and, optionally, an **Evidence Custodian**. Policy versioning matters because YouTube policies change: a claim has to be judged against the policy text in force on the incident date.
8. **The corpus has gaps that matter to the charter itself, not just to claims.** Missing: the Copyright Claims Board statute (CASE Act, 17 U.S.C. §§ 1501–1511), which the NLM sample already relies on; the YouTube Partner Program Terms; YouTube's recommendation, borderline-content and Restricted Mode documentation, without which "shadow-restriction" claims have no policy basis; and any source on insurance, money-transmission or securities regulation, defamation, anti-SLAPP, data protection or tax, which the disclaimers and advocacy articles need. See Section 8.

---

## 2. Design requirements for a boilerplate charter

These requirements apply to every article.

| # | Requirement | Why |
|---|---|---|
| DR-C1 | **Consistent with the Governing Principles and the contract.** The charter must describe what the contract actually does. It may add norms but may not promise something the contract will not do. | GP is the top authority; GP-16 separates contract rules from app and charter norms. |
| DR-C2 | **Every fill-in is a `[bracketed field]`** with a stated default and allowed range. | A boilerplate is reused by many communities; deployment is done by an agent (GP-22). |
| DR-C3 | **Label each rule by who enforces it:** `[CONTRACT]` (enforced on-chain), `[APP]` (app warns or blocks), `[NORM]` (charter norm, enforced only by member judgment and defection). | GP-16; prevents members from thinking a norm is a guarantee. |
| DR-C4 | **Readable by humans and by an LLM.** Use numbered clauses, defined terms, MUST/SHOULD/MAY, worked examples and no unexplained cross-references. | DOCX already writes "NOTE TO LLM" passages; members validate claims with NotebookLM (TD §8). |
| DR-C5 | **Every validity criterion cites its source** in the corpus's tag style: `[POLICY]`, `[LAW]`, `[EMPIRICAL]`, `[COMMENTARY]`, `[INFERRED]`, plus a new `[TANDAPAY]` tag for protocol rules. | Matches the NLM sample, so charter clauses and NotebookLM answers can be checked against each other. |
| DR-C6 | **Version-pinned to YouTube policy.** The charter says which snapshot of each YouTube policy applies (the version in force on the incident date) and where snapshots are kept. | YouTube policies change; the corpus already holds 44 historical snapshots (INDEX, "Not selected"). |
| DR-C7 | **Complete at launch.** No "to be decided by the Secretary later" for anything that defines validity, money or rights. | Charter hash is immutable (SPEC O-32). |
| DR-C8 | **Jurisdiction-aware but US-default.** U.S. law (17 U.S.C. §§ 107, 512) is the default "applicable law"; EU, UK and Canadian rules apply when the creator is located there. | The corpus covers US, EU (DSA, Art. 17, P2B), UK (CDPA, OSA) and Canada. |
| DR-C9 | **No legal-advice posture.** The charter never tells a member to file a counter-notification or a lawsuit. It explains options and risks and points to independent counsel. | 17 U.S.C. § 512(g)(3) counter-notices require consent to federal jurisdiction under penalty of perjury (NLM sample). |

---

## 3. Legend

**Status**

| Mark | Meaning |
|---|---|
| ✅ HAVE | Existing text is usable with light editing |
| 🟡 PARTIAL | Some content exists but it is incomplete or only in one document |
| 🔴 MISSING | Nothing usable exists |
| ⚠️ CONFLICT | Existing text contradicts the GP or the contract; see Section 6 |

**Enforcement tags** (DR-C3): `[CONTRACT]`, `[APP]`, `[NORM]`.

**Source tags** (DR-C5): `[POLICY]` YouTube policy · `[LAW]` statute, regulation or case · `[EMPIRICAL]` transparency report or study data · `[COMMENTARY]` scholarship, NGO or guide · `[INFERRED]` reasoning not stated by a source · `[TANDAPAY]` GP, SPEC, TPL, CP, ES, PL, TD.

Corpus sources are cited by short ID (for example `policies-current-036` or `caselaw-028`); Section 10 maps each ID to its title.

---

## 4. The full charter outline with gap analysis

The proposed boilerplate has **front matter, 23 articles and 10 schedules**. TD's original 12-part outline maps onto it as follows: TD 1 → Art. 7; TD 2 → Art. 13; TD 3 → Art. 6; TD 4 → Art. 10; TD 5 → Arts. 11–12; TD 6 → Art. 8; TD 7 → Art. 9; TD 8 → Art. 12; TD 9 → Arts. 20–21; TD 10 → Arts. 5, 15, 16; TD 11 → Art. 18; TD 12 → Schedules.

### Front matter

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| F.1 | Identity block | Community name, contract address, chain ID, token (6-decimal) address and symbol, IANA time zone, charter version, charter hash, effective date | TPL §1 | ✅ | `[TANDAPAY]` TPL §1; SPEC A01/R01 |
| F.2 | Adoption record | Secretary, Advocate, subgroup leaders, ranked successors, adoption transaction | TPL "Adoption" | ✅ | TPL; GP-20, GP-22 |
| F.3 | Governing-document stack and precedence | Lists the documents bound by hash (Charter, Pledge) and those incorporated by reference (Claim Procedure, Evidence Storage, schedules). States that where the charter and the deployed contract differ, the contract's behavior controls and the difference is a charter defect. | None | 🔴 | GP-16; SPEC O-32 |
| F.4 | How to read this charter | Defined terms are capitalized; MUST/SHOULD/MAY; `[CONTRACT]/[APP]/[NORM]` tags; source tags; "NOTE TO LLM" convention | DOCX uses "NOTE TO LLM" informally | 🟡 | DR-C3–C5 |
| F.5 | Plain-language summary | One page: what we do, what a paid claim means, what members owe, how to leave | TPL §2 partly | 🟡 | TPL §2; PL |

### Article 1. Preamble, purpose and nature of the community

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 1.1 | Establishment | The community, its members, and that it runs its own TandaPay instance | DOCX 1.1; TPL §1 | ⚠️ | DOCX 1.1 calls the charter a "sovereign instrument, not bound by traditional jurisdictional constraints". Replace with TPL's "self-selecting community responsible for its own compliance" (C-19). |
| 1.2 | Purpose | Document and expose inconsistent or wrongful YouTube enforcement; support affected creators; build a verified public record | DOCX 1.2 (a)(b) | ✅ | `[COMMENTARY]` Santa Clara Principles (`reports-scholarship-004`), Suzor *Lawless*, Gillespie *Custodians* for the accountability rationale |
| 1.3 | What a paid claim means | A financially backed attestation that a grievance is real. Not indemnity, not computed from lost revenue, no promise to make anyone whole. | TPL §2; CP §1; PL 1 | ✅ | `[TANDAPAY]` SPEC §8.1 |
| 1.4 | Not affiliated with YouTube or Google | Non-affiliation and nominative-use trademark statement | None | 🔴 | `[POLICY]` `policies-current-060` (Trademark); `[LAW]` `statutes-012` (Lanham Act § 43) |
| 1.5 | Not insurance, not legal advice, no guaranteed outcome | Explains why "premium", "coverage" and "policyholder" are protocol terms, and that the community is not an insurer or law firm | DOCX 2.15–2.17 say "parametric coverage"; TPL §10 says "not an operated service" | 🟡 | No corpus source covers insurance regulation (gap G-9). TD "Regulatory Challenges". |
| 1.6 | Values and social contract | Conscientious minority, honesty over loyalty, why defection protects the community | TD "Contentious Claims", "Pledges"; DOCX 2.10 | 🟡 | `[TANDAPAY]` TD; GP FA-1–FA-4; Parable source in the Architecture Fix Package |

### Article 2. Scope

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 2.1 | Covered platform surfaces | YouTube main site, Shorts, Live, Community posts, comments; whether YouTube Music, YouTube Kids and Google AdSense are in scope | None | 🔴 | `[POLICY]` `policies-current-001` (ToS), `-002` (CG hub) |
| 2.2 | Who the grievance is against | YouTube only (DOCX 1.3) or also third parties acting through YouTube's systems: Content ID claimants, takedown senders, trademark, privacy and defamation complainants, impersonators, mass-flaggers | DOCX 1.3 (YouTube only); the NLM sample analyses a claimant's conduct | 🟡 | **OD-1.** `[LAW]` `statutes-002` § 512(f); `caselaw-028` Lenz; `[POLICY]` `policies-current-027`, `-039` |
| 2.3 | Covered grievance categories | List of categories C1–C11 (Section 5), each with a pointer to its criteria in Art. 8 | TPL §6 one-line list; CP §1 | 🟡 | See Section 5 |
| 2.4 | What counts as "applicable law" | U.S. law by default; EU, UK or Canadian law where the creator resides; order of precedence when they differ | TPL §6 mentions "applicable law" only | 🔴 | `[LAW]` `statutes-001`, `-002`, `-032` (DSA), `-038`/`-039` (Art. 17), `-040` (P2B), UK CDPA and OSA, Canada Copyright Act |
| 2.5 | Exclusions | Purely personal disputes; other platforms; off-platform conduct; incidents before coverage began; incidents the claimant caused by a genuine violation; claims about another member's channel; claims against fellow members | DOCX 1.3 (first two only) | 🟡 | `[POLICY]` `policies-current-068` (Creator responsibility, off-platform behavior) |

### Article 3. Definitions

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 3.1 | TandaPay roles | Secretary, Successor, Community Advocate, Subgroup Leader, Policyholder (Member), Claimant, Deployer Agent, Corpus Steward | DOCX 2.1–2.6 | ⚠️ | DOCX 2.4/2.5 understate leader powers and mislabel the Advocate (C-6, C-7) |
| 3.2 | TandaPay mechanics | Coverage Requirement, Premium, Savings Target, Escrow, Period, Stage 1/2A/2B/3, Whitelisting, Finalization, Defection, Graceful Exit, Quit, Unpaid-Invalid, Paid-Invalid, Fracture, Recovery, Termination, Emergency Window, Shortfall, Injection | DOCX 2.7–2.11, 2.15–2.17 | ⚠️ | DOCX 2.7, 2.8, 2.9 conflict (C-1, C-2, C-3). Rewrite from GP §3 parameters. |
| 3.3 | Claim terms | Incident, Incident Date, Adverse Action, Claim, Claim Packet, Write-up, Redacted Claim, Prima Facie Validity (Tier 1), Contextual Validity (Tier 2), Comparator, Meritorious Claim, Stale Claim | DOCX 2.13, 2.14 (Tier 1, Tier 2 only) | 🟡 | "Incident Date" is the critical missing definition (OD-2) |
| 3.4 | YouTube terms | Content ID claim; copyright removal request (takedown); copyright strike; Community Guidelines warning and strike; channel termination; dispute; appeal; scheduled removal request; retraction; counter-notification; Copyright School; YPP; limited/no ads; age restriction; made for kids; EDSA context; Content Manager; Copyright Match Tool | None | 🔴 | `[POLICY]` `policies-current-026`, `-028`, `-029`, `-030`, `-031`, `-032`, `-034`, `-036`, `-038`, `-039`, `-040`, `-047`, `-019`, `-055`, `-020`, `-065`, `-067`, `-090` |
| 3.5 | Legal terms | Fair use and the four factors; transformative use; fair dealing; § 512(f) misrepresentation; good-faith belief; Copyright Claims Board | None | 🔴 | `[LAW]` `statutes-001` § 107; `caselaw-001`, `-002`; `statutes-002`; `caselaw-028`, `-031`; UK CDPA ss. 29–30A; Canada ss. 29–29.21; CASE Act missing (G-1) |

### Article 4. Calendar (TandaPay Time Reference)

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 4.1 | Community time zone | All dates are in the deployer-set IANA zone, not the member's local time | TPL §1 field only | 🟡 | GP §3 "Period"; SPEC A01 |
| 4.2 | Period and stages | Stage 1 last 3 days of prior month; Stage 2A days 1–15; Stage 2B day 16 to month end; Stage 3 first 3 days of next month | DOCX 2.12 | ✅ | GP §3 |
| 4.3 | TPTR month table | The 12-month table, with leap-year February (Stage 1 for March becomes Feb 27–29) | DOCX 2.12 table | 🟡 | Leap-year row missing |
| 4.4 | Overlapping escrows | Two escrows, 6-day overlap; what "current", "next" and "last month" escrow mean | DOCX "Protocol Behavior During Period Transitions" | 🟡 | GP §3; DOCX wording on refunds conflicts (C-16) |
| 4.5 | Windows for each action | Table: pay premium, file claim, whitelist, sign CR change, request reorg (by 15th), emergency hand-off (days 16–26), finalize or defect (Stage 3), refunds (from day 4) | Scattered across DOCX, TPL, GP | 🟡 | GP-02, GP-18, GP-20, RD-2 |
| 4.6 | Worked calendar examples | One normal month, one month with a claim, one fractured month | DOCX Scenarios 1–2 (claims only) | 🟡 | — |

### Article 5. Membership

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 5.1 | Eligibility | Who may join: owns or operates a YouTube channel (or is a supporter without a channel?); minimum age (crypto wallets and pledges imply adults even though YouTube allows teens); technical competence | None | 🔴 | **OD-4.** `[POLICY]` `policies-current-001` (ToS age terms); GP-15 "TandaPay is not for communities with no technical skill" |
| 5.2 | Channel verification and attribution | How a member proves they control a channel (for example a code placed in the channel description); which channels a member's coverage attaches to; brand accounts, team channels and MCNs; one member per channel | None | 🔴 | **OD-4.** `[INFERRED]`; MCN or Content Manager context in `policies-current-039` |
| 5.3 | Conflicts of interest | Disclosure duty for YouTube/Google employees, rights-management agents, MCN staff, Content ID partners, and anyone with a stake in a claim | None | 🔴 | `[POLICY]` `policies-current-039` (Content Manager duties) |
| 5.4 | Admission process | Advocate invites; charter-consent hash; joining pledge recorded on-chain (A08); receiving subgroup leader approves; no subgroup is forced to take a member | TPL §3; DOCX 2.4–2.5 | ✅ | `[TANDAPAY]` GP-13, GP-19; SPEC A03, A08 |
| 5.5 | Coverage start and pre-existing incidents | A newcomer is covered only after full premium plus savings in a premium window; an incident before coverage began is never claimable, even if YouTube's process is still running | GP §3 "Newcomer"; nothing on pre-existing incidents | 🔴 | GP §3, E-4. Adverse-selection protection: `[INFERRED]` |
| 5.6 | Key custody | Members back up keys; TandaPay cannot recover them; lost keys do not excuse nonpayment | TPL §3.5; PL 9 | ✅ | GP-07, GP-15 |
| 5.7 | Admissions freeze during fracture | No new members while fractured | TPL §3.4 | ✅ | GP-04 |
| 5.8 | Member duties beyond money | Keep own channel compliant; disclose new strikes or claims that bear on pending claims; no off-platform harassment in the community's name | DOCX 3.3.1 (money and voting only) | 🟡 | `[POLICY]` `policies-current-068` |

### Article 6. Subgroups

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 6.1 | Size and validity | 4–7 paid members at premium-window close; at least three valid subgroups or the community terminates | DOCX 2.3; TPL §3.1 | ✅ | GP-12 `[CONTRACT]` |
| 6.2 | Formation and trust norm | Subgroups admit only people they trust; how founding subgroups form | TD "Subgroups"; DOCX 2.4 | ✅ | TD |
| 6.3 | Regrouping and new subgroups | Takes effect next period; receiving leader approves on-chain; secretary and Advocate cannot override; reorg requests by the 15th | TPL §3.3–3.4 | ✅ | GP-13, RD-2 |
| 6.4 | Subgroup's role in claims | Discussion during Stage 2B; what may and may not be shared; how leaders relay questions to the secretary | DOCX 3.2.1(b); TD "Discussion Period" | 🟡 | CP §7 |
| 6.5 | Subgroup shortfall liability | Defector's remaining subgroup pays first, then the covered community | TPL §8; PL 7 | ✅ | GP-08 `[CONTRACT]` |

### Article 7. Roles and responsibilities

Each role needs the same six sub-sections: **(a)** on-chain powers, **(b)** charter duties, **(c)** limits, **(d)** selection and removal, **(e)** conflicts and recusal, **(f)** compensation (whether a role may be paid and from where, since the escrow cannot pay roles).

| § | Role | Existing | Status | Gaps |
|---|---|---|---|---|
| 7.1 | Secretary | DOCX 3.1; TPL §5 | ⚠️ 🟡 | DOCX 3.1.1(a) has the secretary deploying (C-8); missing GP-17 limits (cannot change architecture, cancel a signed CR change or end the community), injection rules (GP-09), self-claim consultation (GP-17), (e) recusal, (f) compensation |
| 7.2 | Successors | DOCX 3.1.1(d), 3.1.2; TPL §5 | ⚠️ 🟡 | Ranking, the one-sided hand-off and automatic succession are missing; the DOCX emergency hand-off lacks the days 16–26, once-per-period and 24-hour rules (C-9). Full detail goes in Art. 20. |
| 7.3 | Community Advocate | DOCX 2.5, 3.4; TPL §5 | ⚠️ | DOCX 3.4.1 calls it "informal" and 3.4.2 says the protocol does not recognize it, yet it admits and removes members on-chain (C-7). External-liaison duties (DOCX 3.4.1 a–d) are good and should stay. |
| 7.4 | Subgroup Leaders | DOCX 2.4, 3.2; TPL §5 | ⚠️ 🟡 | DOCX says leaders have no app privileges, but leaders approve incoming regroups on-chain (C-6). The vibe-check needs a defined quorum and threshold (OD-5). |
| 7.5 | Policyholders | DOCX 3.3 | ⚠️ 🟡 | "Defect at any time" (C-1); premium formula omits the savings top-up (C-11); "amendment proposals" right (C-12) |
| 7.6 | Claimant | DOCX 3.5 | ✅ | Add the duty to disclose YouTube reversals or new facts before Stage 3, and the duty not to publish third parties' private data |
| 7.7 | Corpus Steward (new) | None | 🔴 | Maintains the NotebookLM corpus, policy snapshots by date, the source register (Schedule H), and the corpus URL; publishes a change log. Needed for DR-C6. |
| 7.8 | Evidence Custodian (optional, new) | ES implies the secretary does this | 🔴 | Holds the encrypted local exports, verifies manifests, runs retention and deletion |
| 7.9 | Deployer Agent | TPL none; GP-22 | 🔴 | One paragraph: who deployed, which preconditions were verified, where the deployment record lives |
| 7.10 | Management style | DOCX 3.1.2(d) (BDFL, consensus, lazy consensus) | ✅ | Add GP-16: any app vote has no on-chain effect |

### Article 8. Criteria for validity

This is the largest gap. DOCX 2.13 and 2.14 define Tier 1 and Tier 2 but point to a "Section 5" that was never written.

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 8.1 | General test | A claim is valid when (i) the claimant was covered for the incident period, (ii) the incident falls in a covered category, (iii) it was reported on time, (iv) it passes Tier 1 and Tier 2 for its category, and (v) no exclusion applies | TPL §6 (one sentence); TD §6 headings | 🟡 | `[TANDAPAY]` TD §6; GP-05 |
| 8.2 | Tier 1: prima facie validity | The claim, taken as true, shows a plausible conflict with a specific YouTube rule or applicable law, cited by section | DOCX 2.13 definition only | 🟡 | Per-category tests in Section 5 |
| 8.3 | Tier 2: contextual validity | The claim survives contrary evidence: YouTube's stated reason, the full video, comparators, the policy text in force on the incident date, EDSA context | DOCX 2.14 definition only | 🟡 | `[POLICY]` `policies-current-020` (EDSA), `-050` |
| 8.4 | Whose wrong counts | When a third party (for example a Content ID claimant) caused the harm, the claim is framed as YouTube's failure to enforce its own claimant rules, or as the third party's misuse, depending on OD-1 | None | 🔴 | `[POLICY]` `policies-current-027` (Content ID exclusivity), `-039` (Content Manager misuse penalties); `[LAW]` § 512(f), Lenz, Rossi |
| 8.5 | Per-category criteria | One sub-section per category C1–C11 (Section 5) | None | 🔴 | Section 5 |
| 8.6 | Policy version rule | Judge against the policy text in force on the incident date; the Corpus Steward supplies the snapshot | None | 🔴 | INDEX notes 44 historical snapshots in `sources\N2` (not yet in NotebookLM; G-12) |
| 8.7 | Timeliness | The 36-day incident-to-whitelist norm `[NORM]`, with the app warning `[APP]`; a stale whitelisted claim is grounds for defection | DOCX "Claim Processing Timeline"; TPL §6; CP §5 | ✅ | GP-16; Decision Log P21 |
| 8.8 | Disqualifications | Claimant genuinely violated the rule; claimant caused the harm (for example uploading unlicensed full songs); claim already paid for the same adverse action; evidence fabricated; claimant not covered | TD §6 "Potential Disqualifications" (heading only) | 🔴 | `[INFERRED]` |
| 8.9 | Mixed outcomes | YouTube reverses its action before whitelisting, between whitelisting and Stage 3, or after payment | None | 🔴 | **OD-3** |

### Article 9. Burden of proof and evidence standards

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 9.1 | Who bears the burden | The claimant | DOCX 3.5.1 | ✅ | — |
| 9.2 | Standard of proof | Name it (for example "more likely than not") and explain it in plain words with an example | None | 🔴 | **OD-5.** `[INFERRED]`. Note: the Lenz/Rossi subjective good-faith standard applies to the claimant's conduct in § 512(f) suits, not to our standard (NLM sample). |
| 9.3 | Required evidence by category | Minimum packet for each category C1–C11 | CP §3 (general 12-item list) | 🟡 | Section 5 "Minimum evidence" column |
| 9.4 | Authenticity | Screenshots are easy to fake. Prefer YouTube Studio exports, original notification emails with headers, Google Takeout records, screen recordings showing the URL; label any unauthenticated item | None | 🔴 | `[INFERRED]`; no corpus source on evidence authentication (G-11) |
| 9.5 | Comparator evidence | For inconsistent-enforcement claims: what makes a comparator valid (same policy, same period, similar content, similar channel size), how many are needed, how they are archived | DOCX 1.2(a), 2.14 mention it; CP §3.9 lists it | 🔴 | `[EMPIRICAL]` CG transparency report (2026 Q3) for base rates; `[COMMENTARY]` Caplan & Gillespie (`reports-scholarship-028`) |
| 9.6 | Weight of YouTube's own statements | How to treat YouTube's stated reason, an appeal denial, or a support reply | None | 🔴 | `[LAW]` Bartholomew v. YouTube (rank 101) on removal statements |
| 9.7 | Empirical context | How members may use base rates (for example that 67% of Content ID disputes succeed) without treating them as proof in a single case | None | 🔴 | `[EMPIRICAL]` copyright transparency report 2025; Urban et al.; NLM sample "Evidentiary Limits" |
| 9.8 | Missing or unavailable evidence | Missing evidence is not proof for or against; what happens when storage fails | ES §8 | ✅ | `[TANDAPAY]` ES |
| 9.9 | Special conditions | Rules that raise or lower the burden: children's content, privacy of third parties, revenue data | TD §7 heading only | 🔴 | `[LAW]` `statutes-015` (COPPA); `[POLICY]` `policies-current-061` |

### Article 10. Claim filing

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 10.1 | Step-by-step filing | From incident to filing: preserve evidence, notify secretary, assemble packet, commit hashes (A10) | CP §§3–5; DOCX Scenarios | ✅ | `[TANDAPAY]` CP, ES |
| 10.2 | Incident date rule | Which YouTube event starts the clock in multi-step processes (claim → dispute → appeal → strike → counter-notice) | None | 🔴 | **OD-2.** `[POLICY]` `policies-current-030`, `-031`, `-034`, `-035`, `-036` |
| 10.3 | Early and standard claims | Days 1–3 incidents whitelisted the same month; days 4–31 the following month; the leader-quorum exception | DOCX "Claim Processing Timeline", Scenarios 1–2 | ✅ | Reconcile with CP §5 (filing open in 2A and 2B) |
| 10.4 | Secretary's 10-day review minimum | Secretary gets at least 10 days from report to whitelist decision | DOCX | ✅ | — |
| 10.5 | Interaction with YouTube remedies | Whether the claimant must first dispute, appeal or request retraction; that the charter never requires a counter-notification or lawsuit; YouTube deadlines in Schedule F | None | 🔴 | **OD-3.** `[LAW]` § 512(g)(3) jurisdiction consent; `[COMMENTARY]` Urban et al. on why targets rarely counter-notify |
| 10.6 | One claim per claimant per period | And how repeated adverse actions in one month are bundled | CP §5 | ✅ | SPEC CLM-01 |
| 10.7 | Eligible claimants | Covered for the incident period, including a graceful exiter's final period | CP §5; GP-14 | ✅ | — |

### Article 11. Claim review and whitelisting

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 11.1 | Secretary's initial review | Tier 1 and Tier 2 tests against Art. 8 and 9 | TD "Secretary's Initial Validation"; CP §6 | ✅ | — |
| 11.2 | Write-up format | Mandatory headings: alleged action, YouTube rule or law cited, supporting and contrary evidence, corpus citations with tags, comparators, redactions, questions, proposed claimants, leader-consultation record | CP §6 (list); no template | 🟡 | Schedule E; NLM sample shows the citation format |
| 11.3 | "Meritorious but not whitelisted" | Every meritorious claim gets a write-up, but only claims meeting Art. 8 and 9 are whitelisted; what happens to the others (published as record? kept private?) | DOCX (highlighted sentence) | 🟡 | Decide what a declined write-up is used for |
| 11.4 | Subgroup leaders' vibe-check | Who participates, quorum, threshold ("supermajority" undefined), how abstention counts, that it is consultation, not an on-chain vote | TD (supermajority or abstain); TPL §5 (consultation) | 🟡 | **OD-5.** GP-16 |
| 11.5 | Leader access level | Whether leaders see unredacted material, and the trust test for giving a leader a redacted copy | TD; TPL §7 `[charter-permitted subset]` | 🟡 | ES §2 |
| 11.6 | Secretary is claimant | Must consult the other leaders and record it; app warns | TPL §5; CP §6 | ✅ | GP-17, Decision Log P27 |
| 11.7 | Other conflicts and recusal | A leader who is the claimant, or in the claimant's subgroup, or adverse to the claimant | None | 🔴 | `[INFERRED]` |
| 11.8 | Redaction and publication | Redacted claim safe to leak; what is always redacted (revenue figures, emails, addresses, minors) | TD "Redacted Publication"; CP §2; ES §2 | ✅ | `[LAW]` `statutes-015` COPPA for minors |
| 11.9 | Whitelisting act | Days 1–15 only; freezes claimants, evidence version and review hashes (A11) | CP §6 | ✅ | GP-17 `[CONTRACT]` |
| 11.10 | Reconsideration | Whether a declined claimant can refile in the next window with new evidence, within the 36-day norm | None | 🔴 | `[INFERRED]` |

### Article 12. Member evaluation and Stage 3

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 12.1 | Discussion period norms | What subgroups discuss, no pressure or vote-buying, no off-record lobbying by the claimant | TD "Discussion Period" | 🟡 | — |
| 12.2 | Member decision guide | A short checklist: Is the category covered? Was the claimant covered? Is it timely? Does Tier 1 hold? Does Tier 2 hold? Is the evidence authentic? If any "no", defect. | TD §8 headings only | 🔴 | Draft from Art. 8 and 9 |
| 12.3 | Using NotebookLM or another LLM | Which corpus and version; required prompt template; citation tags; that `[INFERRED]` statements are opinions; that LLM output is advisory and each member decides | TD §8 "LLM-Enabled Validation" heading; TPL §6 corpus URL | 🔴 | NLM sample format; Schedule G |
| 12.4 | Finalize, do nothing, or defect | Silence finalizes; defection only in Stage 3; one outcome across all claims in the period; no abstention or revocation | TPL §4; CP §7; PL 4–5 | ✅ | GP-01, GP-02 `[CONTRACT]` |
| 12.5 | Multiple claims in one period | Claimants share one CR equally | CP §7; DOCX 2.7 | ✅ | GP §3 |

### Article 13. Money: coverage requirement, premiums, savings, refunds and shortfalls

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 13.1 | Coverage requirement | Amount `[field]`, why it is modest, who changes it and when (day 16 to premium window; not during fracture; timing when a claim is whitelisted) | TPL §2; DOCX 2.7 | ⚠️ 🟡 | DOCX defers to non-existent Sections 3 and 9 (C-2). GP-18. |
| 13.2 | Premium and savings | Premium = CR ÷ members, rounded up; savings target 1.2 × premium at last CR set; exact-payment rule | PL 2; DOCX 3.3.1(a) (premium only) | 🟡 | GP-07, GP §3 |
| 13.3 | Autopay | Signed on the member's own device; conditions; failure counts as nonpayment | None in charter docs | 🔴 | GP-15 |
| 13.4 | Nonpayment | Outside fracture: one period's grace, then a quit; during fracture: first miss is a quit | PL 8 (fracture only) | 🟡 | GP-15 |
| 13.5 | Refunds | Normal from day 4; fracture queue N−3 | TPL §8 | ⚠️ | DOCX "refunds issued during stage 3" (C-16) |
| 13.6 | Shortfalls and the two checks | Order of debits; no protocol-created shortfalls | TPL §8; PL 7 | ✅ | GP-07, GP-08 |
| 13.7 | Emergencies and injection | 72-hour claim emergency, 24-hour premium emergency; secretary may inject only then; injection is visible and is not consensus | CP §8; TPL §8 | ✅ | GP-06, GP-09 |
| 13.8 | Stray tokens | Never counted | TPL §10 | ✅ | GP-11 |
| 13.9 | Tax and reporting | That members are responsible for any tax treatment of payouts and refunds | None | 🔴 | No corpus source (G-10) |

### Article 14. After a paid claim: support and advocacy

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 14.1 | Commitments | Amplify the claimant and verified facts, help with appeals and documentation, preserve the record, treat the claimant with dignity, promise no outcome | TPL §9; CP §9 | ✅ | — |
| 14.2 | Escalation routes to YouTube | Which channels the Advocate uses (Studio appeals, TeamYouTube, Creator Liaison, partner managers) and the EU DSA routes (Art. 20 internal complaints, Art. 21 out-of-court dispute settlement) | DOCX 2.5(d) (general) | 🔴 | `[LAW]` `statutes-032` DSA Arts. 20–21; `statutes-040` P2B; UK OSA s. 21 (rank 110); `[POLICY]` `policies-current-066`, `-067`, `-048`, `-049` |
| 14.3 | Public communication rules | Who may speak for the community; the claimant's consent; facts only, sourced; no claims about third parties beyond the committed record | DOCX 2.5(a) | 🔴 | Defamation law not in corpus (G-8); `[POLICY]` `policies-current-062`, `-063` |
| 14.4 | Prohibited pressure tactics | No mass-flagging, brigading, coordinated dislikes or comments, doxxing, or harassment of rightsholders, reviewers or other creators. These breach YouTube policy and could get members' channels struck. | None (TPL §9 "organize agreed public pressure" is unqualified) | 🔴 | `[POLICY]` `policies-current-004` (Harassment), `-003` (Spam), `-045` (Fake engagement) |
| 14.5 | Retaliation protection | How the Advocate shields claimants (DOCX 2.5(c)); what members do if a claimant faces retaliation | DOCX 2.5(c) | 🟡 | — |
| 14.6 | Legal referrals | Pointers to independent counsel and clinics; the risks of counter-notification and § 512(f) suits explained neutrally | None | 🔴 | `[COMMENTARY]` Citizen's Guide to the DMCA (`guides-004`); `[LAW]` § 512(g), Lenz, Rossi |
| 14.7 | Paid-claim record | Printable record with private material removed | CP §9 | ✅ | — |
| 14.8 | Later reversal | If YouTube reverses after payment, the record is updated; the payment stands | None | 🔴 | **OD-3** |

### Article 15. Confidentiality, evidence and data protection

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 15.1 | Access tiers | Claimant, secretary, leaders, covered members, public | ES §2; CP §2 | ✅ | — |
| 15.2 | Storage adapter and URL | `[field]`; may change without a contract change | TPL §7; ES §9 | ✅ | — |
| 15.3 | Encryption and keys | Client-side encryption for private items | ES §6 | ✅ | — |
| 15.4 | Versioning and no silent replacement | Corrections are new versions; deletion never rewrites history | ES §7 | ✅ | — |
| 15.5 | Retention period | `[field]` with a default | ES §7 says the charter must choose | 🔴 | Data-protection law not in corpus (G-7) |
| 15.6 | Third-party personal data | Other creators, commenters, minors, rightsholder staff in screenshots | None | 🔴 | `[LAW]` `statutes-015` (COPPA); `[POLICY]` `policies-current-061` (Privacy complaints) |
| 15.7 | Leaks | What a member must do on a leak; a leak by a member as grounds for removal | None | 🔴 | — |
| 15.8 | Data-subject requests | How a member asks for deletion of access, within ES §7's limits | ES §7 (deletion of access) | 🟡 | G-7 |

### Article 16. Member conduct, discipline and internal disputes

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 16.1 | Code of conduct | Honesty, confidentiality, no harassment, no coercion over finalize or defect choices | None | 🔴 | — |
| 16.2 | Grounds for removal | Fabricated evidence, leaks, repeated disruption, harassment, undisclosed conflict | TD §10 heading only | 🔴 | — |
| 16.3 | Removal process | Advocate removes; effective next premium period; notice and a chance to respond `[NORM]` | DOCX 2.5 (power only) | 🟡 | GP-13, GP-19 |
| 16.4 | Internal (non-claim) disputes | Advocate manages; subgroup leaders have final authority | DOCX 2.4 (leaders mediate) | 🟡 | GP-19 |
| 16.5 | Supporting a claimant whose claim fails | Guidance on support whether or not the claim is approved | TD §10 heading only | 🔴 | — |

### Article 17. Leaving the community

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 17.1 | Right to leave | Always open | TPL §8 | ✅ | GP-14 |
| 17.2 | Graceful exit vs quit | Definitions; reorg deadline; final-period claim rights | TPL §8; PL 6 | ✅ | GP-14, RD-2 |
| 17.3 | Defection | Only in Stage 3; immediate return of all own funds; permanent | TPL §4 | ⚠️ | DOCX 2.8 and 3.3.2(b) conflict (C-1) |
| 17.4 | Removal | Effective next period; funds after final debits | TPL §3 | ✅ | GP-10, GP-13 |
| 17.5 | When funds are released | Defectors immediately; others after final debits | TPL §8 | ✅ | GP-10 |

### Article 18. Fracture and recovery

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 18.1 | Threshold and denominator | 12% or more, counted once across claims, against members covered for the incident period | TPL §8 | ⚠️ | DOCX 2.9 says "more than 12%" (C-3) |
| 18.2 | Effects | No admissions, no CR changes, N−3 refunds, missed premium = quit | TPL §8; PL 8 | ✅ | GP-04 |
| 18.3 | Recovery | Three consecutive periods with no defections or quits | TPL §8 | ⚠️ | TD says 90 days with no one leaving (C-4) |
| 18.4 | What a fracture means for the claim | Fracture does not by itself make a claim invalid; recovery confirms it; termination implies the community rejected it | TD "Resolution" | ⚠️ 🟡 | TD's ">50% loss terminates" (C-5) |
| 18.5 | Collapse thresholds (explanatory) | 15%, 21%, 25% ranges | TD; GP FA-4 | ✅ | GP FA-4 |
| 18.6 | Member guidance during fracture | What members should do: keep paying, regroup if needed, how to read the on-chain record | None | 🔴 | — |

### Article 19. Termination

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 19.1 | Triggers | Uncured emergency; fewer than three valid subgroups | TPL §10 | ✅ | GP-21 `[CONTRACT]` |
| 19.2 | No manual collapse | The secretary cannot end the community | TPL §5 | ✅ | GP-17, GP-21 |
| 19.3 | Settlement | Funds handled as quits; claimant keeps finalized funds | TPL §10 | ✅ | GP-21 |
| 19.4 | After termination | Records kept where; how members may start a new instance | None | 🔴 | SPEC O-32 |

### Article 20. Succession and leadership change

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 20.1 | Successor list | At least two ranked before the first covered period; six or more recommended above 35 members; spread across subgroups | DOCX 3.1.1(d); TPL §5 | 🟡 | GP-20, RD-3 |
| 20.2 | Smooth hand-off | Both sign within 24 hours | None in charter docs | 🔴 | GP-20 |
| 20.3 | One-sided hand-off | Top-ranked successor if the nominee does not accept within 24 hours | TPL §5 | ✅ | GP-20 |
| 20.4 | Emergency hand-off | Two successors, within 24 hours, days 16–26, once per period; differing nominations go to the top-ranked successor | DOCX 3.1.2(c) | ⚠️ | C-9 |
| 20.5 | Automatic succession | On the secretary's exit | TPL §5 | ✅ | GP-20 |
| 20.6 | Advocate and leader replacement | How the Advocate is replaced; how leaders are chosen or replaced | DOCX 3.2.2 (leaders) | 🟡 | — |

### Article 21. Charter versioning and migration (replaces "amendments")

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 21.1 | Immutability | The charter hash is fixed at deployment; no amendment transaction exists | TPL §10 | ✅ | SPEC O-32 |
| 21.2 | Migration to a new instance | How a community moves to a new charter: proposal, notice, new deployment, members join the new instance, old instance winds down through ordinary exits | None | 🔴 | **OD-6** |
| 21.3 | Changeable schedules | Which details live outside the hash (corpus URL, storage URL, contacts) and how they change | None | 🔴 | **OD-6** |
| 21.4 | Errata | How a typo or a contradiction with the contract is handled (contract controls; errata published) | None | 🔴 | DR-C1 |

### Article 22. Records, transparency and reporting

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 22.1 | Public record | Events, claim records, receipts, export location `[field]` | TPL §10 | ✅ | — |
| 22.2 | Periodic community report | Claims filed, whitelisted, paid, declined, by category; defection rates | None | 🔴 | Model on `[EMPIRICAL]` YouTube transparency reports; `[COMMENTARY]` Santa Clara Principles |
| 22.3 | On-chain record as testimony | Payments are the evidence of consensus | TD "Why use smart contracts" | ✅ | TD |

### Article 23. Legal and compliance provisions

| § | Sub-section | Must contain | Existing | Status | Sources |
|---|---|---|---|---|---|
| 23.1 | Compliance responsibility | Each community is responsible for its own legal choices | TPL §10; CP §10 | ✅ | — |
| 23.2 | Governing law and forum for internal matters | `[field]`, or an explicit statement that none is chosen | None (DOCX 1.1 disclaims jurisdiction) | ⚠️ 🔴 | C-19 |
| 23.3 | No legal advice | And no attorney-client relationship with any role holder | None | 🔴 | — |
| 23.4 | Counter-notification and litigation warning | Plain explanation of § 512(g)(3) consent to jurisdiction and perjury statement; the decision is the creator's | None | 🔴 | `[LAW]` `statutes-002`; `[COMMENTARY]` Urban et al. part 3 |
| 23.5 | Limitation of liability | No role holder is liable for an outcome on YouTube | None | 🔴 | — |
| 23.6 | Regulatory status | Not insurance, not a security, not a money transmitter, subject to counsel review | None | 🔴 | G-9 |
| 23.7 | Trademark notice | YouTube is a trademark of Google LLC; nominative use | None | 🔴 | `policies-current-060`; `statutes-012` |
| 23.8 | Severability and interpretation | If a clause is invalid or conflicts with the contract | None | 🔴 | — |
| 23.9 | Open-source software notice | Software is provided as-is; no operated service | TPL §10 | ✅ | LICENSE in repo |

### Schedules

| Sch. | Title | Must contain | Existing | Status |
|---|---|---|---|---|
| A | TandaPay Time Reference | 12-month table with leap year; stage and action windows | DOCX 2.12 | 🟡 |
| B | Pledge | PL text | PL | ✅ |
| C | Claim filing form | Fields from CP §3 plus category-specific fields | CP §3 list | 🟡 |
| D | Evidence checklists by category | One checklist per category C1–C11 (Section 5) | None | 🔴 |
| E | Secretary write-up template | Headings from Art. 11.2, with the citation style of the NLM sample | None | 🔴 |
| F | YouTube remedies and deadlines | For each category: dispute, appeal, retraction, counter-notice paths; deadlines; source | Copyright deadlines only, in the NLM sample | 🟡 |
| G | NotebookLM protocol and prompt pack | Corpus version, standard grievance prompt, per-article drafting prompts, citation legend | NLM sample prompt | 🟡 |
| H | Source register | Short ID, title, snapshot date, file name, category | INDEX | ✅ (needs snapshot dates) |
| I | Role-holder and successor register | Names or keys, ranked successors | TPL "Adoption" | ✅ |
| J | Adoption and deployment record | Date, transaction, deployer preconditions | TPL "Adoption"; GP-22 | 🟡 |

---

## 5. Covered-grievance catalogue

This is the content Articles 8, 9 and Schedules D and F need. For each category: the adverse action, a draft Tier 1 test, the minimum evidence, YouTube's own remedy path, and the corpus sources. Deadlines come only from the NLM sample; every other deadline is marked **[extract]** and should be pulled from the named source.

### C1. Wrongful Content ID claim (match, monetization diversion, block)

- **Tier 1 test (draft).** The claimed segment is (a) the creator's own or licensed work, (b) public domain, (c) not a real match, or (d) a fair use or fair dealing that a reasonable reviewer would recognize; or the claimant did not meet YouTube's Content ID eligibility or claim-quality rules.
- **Tier 2 context.** Length and role of the clip, transformative purpose, whether the clip is the object of commentary or just background, market substitution.
- **Minimum evidence.** Claim notice from YouTube Studio (claimant, asset, timestamps, policy applied); dispute text and outcome; the video or a timestamped description; license or proof of ownership if relied on; revenue effect (redacted).
- **YouTube path.** Dispute → claimant has 30 days → appeal → claimant has 7 days → claimant may file a scheduled removal request, with a 7-day window to cancel the appeal or remove the segment (NLM sample).
- **Sources.** `[POLICY]` `policies-current-026`, `-027`, `-028`, `-029`, `-030`, `-031`, `-039`, `-050`, `-080`. `[LAW]` `statutes-001` § 107; `caselaw-001` Campbell; `caselaw-002` Warhol; `caselaw-004` Harper & Row; `caselaw-006` Hosseinzadeh; `caselaw-007` Equals Three; `caselaw-010` Seltzer; UK CDPA s. 30, 30A; Canada ss. 29–29.21. `[EMPIRICAL]` copyright transparency report 2025 (dispute rates and outcomes). `[COMMENTARY]` `guides-001` CMSI Code; `reports-scholarship-001` EFF *Unfiltered*; Aufderheide & Jaszi; Perel & Elkin-Koren; Gray *Google Rules*.

### C2. Wrongful copyright takedown and copyright strike

- **Tier 1 test (draft).** The removal request targeted non-infringing material (own, licensed, public domain or fair use), or the sender could not have formed a good-faith belief of infringement, or it is a fraudulent or extortionate notice.
- **Tier 2 context.** Whether fair use was considered (Lenz); the subjective good-faith standard (Rossi) affects a § 512(f) lawsuit but not the community's own validity judgment `[INFERRED]`; pattern of abusive notices.
- **Minimum evidence.** Strike notice; removal request details as shown by YouTube; prior Content ID history for the video; any retraction request and reply; counter-notification if filed (optional, never required).
- **YouTube path.** Retraction request; counter-notification (claimant has 10 U.S. business days to show legal action); or let the strike expire after 90 days with Copyright School (NLM sample).
- **Sources.** `[POLICY]` `policies-current-032`, `-034`, `-035`, `-036`, `-090`, `-038`. `[LAW]` `statutes-002` § 512(c)(3), (f), (g); `caselaw-028` Lenz; `caselaw-031` Rossi; `caselaw-030` Diebold; `statutes-024` Section 512 Report; CASE Act (missing, G-1). `[EMPIRICAL]` copyright transparency report 2025 (removal-request outcomes, counter-notices). `[COMMENTARY]` Urban et al.; `guides-004` Citizen's Guide; `guides-005` Hall of Shame; `casestudies-008` (Brady).

### C3. Wrongful Community Guidelines warning, strike or video removal

- **Tier 1 test (draft).** The content does not violate the cited sub-policy as written on the incident date, or an EDSA exception plainly applies, or YouTube cited no specific policy.
- **Tier 2 context.** Full video context, EDSA framing visible in title, description and narration, comparator treatment.
- **Minimum evidence.** Warning or strike notice with the policy named; the video or transcript; appeal text and outcome; comparators if alleging inconsistency.
- **YouTube path.** Appeal **[extract]** from `policies-current-066`; strike expiry rules **[extract]** from `-065`, `-090`.
- **Sources.** `[POLICY]` `policies-current-002` to `-018`, `-045`, ranks 102–105, `-020` (EDSA), `-065`, `-066`, `-090`. `[EMPIRICAL]` CG transparency report 2026 Q3 (removals by reason, appeals, reinstatements). `[COMMENTARY]` Santa Clara Principles; Gillespie *Custodians*; Suzor *Lawless*.

### C4. Wrongful channel or account termination

- **Tier 1 test (draft).** The termination rests on strikes that were themselves wrongful (C2, C3), on a misidentified "severe abuse" or spam finding, or on off-platform conduct outside `policies-current-068`.
- **Minimum evidence.** Termination notice; strike history; appeal and outcome; proof of channel ownership (Art. 5.2).
- **YouTube path.** Termination appeal **[extract]** from `policies-current-067`.
- **Sources.** `[POLICY]` `policies-current-001` (ToS termination and appeal language), `-067`, `-068`, `-003`. `[LAW]` `caselaw-048` Song Fi; `caselaw-062` Lewis; `caselaw-064` Newman; `caselaw-061` Prager; `caselaw-066` Moody; `statutes-009` § 230; DSA Arts. 17, 20, 21; P2B Arts. 4, 11. These cases mostly show that suits against YouTube fail, which is why the charter's remedy is attestation and advocacy, not litigation `[INFERRED]`.

### C5. Wrongful demonetization or limited ads ("yellow icon")

- **Tier 1 test (draft).** The video meets the advertiser-friendly guidelines as written, and human review was requested and refused or unreasonably upheld.
- **Minimum evidence.** Monetization status history; human-review request and outcome; video or transcript; redacted revenue effect.
- **YouTube path.** Human review **[extract]** from `policies-current-048`.
- **Sources.** `[POLICY]` `policies-current-042`, `-043`, `-047`, `-048`. `[COMMENTARY]` `reports-scholarship-028` Caplan & Gillespie. `[LAW]` `caselaw-063` Divino.

### C6. Wrongful YPP suspension or rejection (including "reused" or "inauthentic" content)

- **Tier 1 test (draft).** The channel meets the monetization policies, and the reused-content finding ignores original commentary or transformation.
- **Minimum evidence.** YPP decision notice; appeal and outcome; representative videos.
- **YouTube path.** YPP appeal **[extract]** from `policies-current-049`.
- **Sources.** `[POLICY]` `policies-current-040`, `-041`, `-049`. YPP Terms missing (G-2).

### C7. Wrongful age restriction or "made for kids" designation

- **Tier 1 test (draft).** Content does not meet the age-restriction criteria, or YouTube overrode the creator's audience setting on content not directed to children.
- **Minimum evidence.** Restriction or designation notice; appeal; video; audience setting history.
- **Sources.** `[POLICY]` `policies-current-019`, `-055`, `-056`, `-007`, `-008`. `[LAW]` `statutes-015` COPPA Rule.

### C8. Visibility restriction ("shadow-restriction", Restricted Mode, search or recommendation suppression)

- **Tier 1 test (draft).** Hard to state: YouTube's ranking and borderline-content rules are not in the corpus. A defensible test would need objective evidence (for example Restricted Mode visibility checks or a YouTube statement), not analytics drops alone `[INFERRED]`.
- **Sources.** `[LAW]` `caselaw-061` Prager (Restricted Mode); `caselaw-063` Divino. YouTube policy sources missing (G-3). **Recommendation:** list C8 as covered only with a strict evidence floor, or exclude it until sources are added (OD-7).

### C9. Inconsistent or selective enforcement (comparator claims)

- **Tier 1 test (draft).** YouTube treated the claimant's content differently from materially similar content under the same policy in the same period, and the difference is not explained by any stated factor.
- **Minimum evidence.** At least `[N]` archived comparators with URLs, capture dates and the policy at issue (Art. 9.5).
- **Sources.** `[POLICY]` `policies-current-002`, `-050`. `[EMPIRICAL]` CG transparency report (base rates). `[COMMENTARY]` Caplan & Gillespie; Gillespie; Suzor.

### C10. Abuse of YouTube's complaint systems by third parties

Trademark, privacy, defamation and impersonation complaints, mass-flagging, and fraudulent takedowns (the Brady pattern).

- **Tier 1 test (draft).** The complaint did not meet YouTube's own complaint requirements, or was filed to harass or extort.
- **Sources.** `[POLICY]` `policies-current-013`, `-060`, `-061`, `-062`, `-063`. `[LAW]` `statutes-012` Lanham § 43; § 512(f). `[COMMENTARY]` `casestudies-008`; `guides-005`. Depends on OD-1.

### C11. Failed or defective appeal process (procedural overlay)

Applies on top of C1–C10 when YouTube missed its own timeline, gave no reason, or gave a reason unrelated to the content.

- **Sources.** `[POLICY]` the appeal pages above. `[LAW]` DSA Art. 17 (statement of reasons), Art. 20; P2B Art. 4, 11; UK OSA s. 21. `[COMMENTARY]` Santa Clara Principles. Note: outside the EU and UK, YouTube's procedural duties come only from its own terms `[INFERRED]`.

### Exclusions to state explicitly

Genuine violations; disputes with other creators that do not involve YouTube's systems; hacked-channel losses (unless the charter chooses to cover them); off-platform harassment; claims about channels the member does not control; incidents before coverage began; non-YouTube platforms.

---

## 6. Conflict register

Every entry below is text in DOCX or TD that contradicts the Governing Principles, the contract spec, or the draft's own other sections. TPL, CP, ES and PL already state the correct rule.

| # | Where | Draft says | Correct rule | Authority |
|---|---|---|---|---|
| C-1 | DOCX 2.8, 3.3.2(b) | Members may defect "at any time" | Defection only during Stage 3 | GP-02 |
| C-2 | DOCX 2.7 | CR set "in accordance with Sections 3 and 9" (Section 9 does not exist); CR "equal to the sum of all premiums" | CR changes signed from day 16 to the premium window, not during fracture, with timing rules when a claim is whitelisted | GP-18 |
| C-3 | DOCX 2.9 | Fracture when "more than twelve percent" defect | 12% **or more**, against members covered for the incident period, counted once | GP-03 |
| C-4 | TD "Consensus Evaluation", §11 | Recovery after 90 days with no one leaving | Three consecutive periods with no defections or quits; graceful exits and paid-invalid do not reset | GP-04 |
| C-5 | TD "Resolution" | Losing more than 50% of members while fractured terminates | Only two triggers: uncured emergency, fewer than three valid subgroups; 50% is a rule of thumb | GP-21 |
| C-6 | DOCX 2.4, 2.5 | Subgroup leaders have no app privileges | Receiving leader approves regroups on-chain and cannot be overridden | GP-13 |
| C-7 | DOCX 3.4.1, 3.4.2 | Advocate is "informal"; protocol recognizes only Secretary, successors and Policyholders | Advocate admits and removes members on-chain | GP-19; SPEC A03 |
| C-8 | DOCX 3.1.1(a) | Secretary deploys the community | An agentic deployer deploys; preconditions are three valid subgroups, a CR and two successors | GP-22 |
| C-9 | DOCX 3.1.2(c) | Two successors invoke emergency hand-off when the secretary is "deemed unfit by community consensus" | Emergency hand-off only days 16–26, once per period, two signatures within 24 hours; plus smooth, one-sided and automatic succession | GP-20 |
| C-10 | DOCX 3.1.1(d) | Successors "must be in different Subgroups" | Spread is guidance; a ranked list of at least two is required | GP-20, RD-3 |
| C-11 | DOCX 3.3.1(a) | Premium = CR ÷ members | Plus rounding up and the savings top-up to 1.2× | GP-07, GP §3 |
| C-12 | DOCX 3.3.2(c); TD §9 | Members may propose Charter amendments | Charter hash is immutable; a new charter needs a new instance | SPEC O-32; TPL §10 |
| C-13 | DOCX 2.2, 2.8 | Defectors' premiums "returned" and departing members refunded "upon exit" | Defectors get all funds immediately; other leavers wait for final debits | GP-10 |
| C-14 | DOCX "Claim Processing Timeline" | 36-day limit with "no exceptions ever permitted" | It is a charter and app norm the contract does not enforce; wording should say members should defect against a stale whitelisted claim | GP-16; Decision Log P21 |
| C-15 | DOCX Scenario 2 | Lists "Stage one of Period N+2 … withdraw funds (if defecting)" before Stage 3 of N+1 | Defection happens in Stage 3 and pays out immediately; order the steps chronologically | GP-02, GP-10 |
| C-16 | DOCX "Protocol Behavior" | Refunds issued during Stage 3 if no claims | Normal refunds available from day 4; N−3 during fracture | GP §3, GP-04 |
| C-17 | DOCX 2.4; TD | Leaders' "quorum" or "supermajority" vibe-check approves whitelisting | Consultation only; secretary alone whitelists; no on-chain vote. A charter quorum may be a norm. | GP-16, GP-17 |
| C-18 | DOCX 2.12 | Stage 1 dates for March are "Feb 26–28" | Correct in common years; add leap years (Feb 27–29) and state the IANA zone | GP §3 |
| C-19 | DOCX 1.1 | Charter is "sovereign … not bound by traditional jurisdictional constraints" | Each community is responsible for its own compliance and legal choices | TPL §10; CP §10 |
| C-20 | DOCX 2.16 | Escrow holds premiums "until a claim is whitelisted" | Escrow holds premiums through Stage 3 finalization or refund; whitelisting only freezes the claim | GP-08; SPEC |
| C-21 | DOCX 3.4.2 vs 2.5 | Advocate "has no direct authority" vs has whitelisting-of-members authority | Internal contradiction; resolve per C-7 | GP-19 |

---

## 7. Owner decisions needed before drafting

Each has a recommended default so drafting can proceed.

| # | Decision | Options | Recommended default |
|---|---|---|---|
| OD-1 | **Who can a grievance be against?** | (a) YouTube only; (b) YouTube plus third parties acting through YouTube's systems (Content ID claimants, takedown senders, complainants) | **(b), framed as YouTube's failure to enforce its own rules against them.** Most creator harm in copyright starts with a third party, and the NLM sample already analyses claimant conduct. Framing it against YouTube keeps DOCX 1.3's scope. |
| OD-2 | **What is the incident date** in multi-step YouTube processes? | (a) first adverse action; (b) the action being claimed (each escalation is its own incident); (c) when YouTube's process becomes final | **(b).** Each distinct adverse action (claim, strike, termination) is its own incident. Report immediately; the 36-day norm runs from that action. Avoids waiting out YouTube's 30-, 7- and 10-business-day clocks. |
| OD-3 | **Must the claimant exhaust YouTube remedies,** and what if YouTube reverses? | (a) Exhaustion required; (b) first-step remedy required (dispute or appeal), never counter-notice or lawsuit; (c) nothing required | **(b).** Reversal before whitelisting ends the claim; reversal between whitelisting and Stage 3 must be disclosed and members decide; reversal after payment leaves the payment and updates the record. |
| OD-4 | **Membership eligibility and channel verification** | Minimum age; channel required or supporters allowed; one member per channel; MCNs and brand accounts | Adults only; supporters allowed but cannot be claimants; one member per channel; verification by a code in the channel description at admission |
| OD-5 | **Standard of proof and leader vibe-check rule** | Preponderance, clear-and-convincing; quorum and threshold numbers | "More likely than not" for members; leader consultation with a two-thirds threshold, abstention counted as non-objection (matching TD), recorded as a norm |
| OD-6 | **What is hashed and what can change** | Everything in the hashed charter; or hashed charter plus a changeable schedule of operational details | Hash everything that affects validity, money or rights. Keep a changeable "Operating Schedule" only for URLs, contacts and the corpus version log, and require it to be published with a change log. |
| OD-7 | **Is visibility restriction (C8) covered?** | Cover with a strict evidence floor; exclude until sources exist | **Exclude** from the first boilerplate; revisit after G-3 sources are added |
| OD-8 | **Coverage of hacked-channel losses and impersonation** | Cover, exclude | Exclude hacked channels; include impersonation only under C10 |
| OD-9 | **Which law applies** for non-U.S. creators | U.S. only; creator's jurisdiction | U.S. default plus the creator's jurisdiction where the corpus covers it (EU, UK, Canada) |

---

## 8. Gaps in the NotebookLM corpus

These are sources the charter itself needs that are not among the 112 indexed sources.

| # | Missing source | Needed for | Priority |
|---|---|---|---|
| G-1 | CASE Act, 17 U.S.C. §§ 1501–1511, and Copyright Claims Board rules | Art. 3.5, C2, Art. 23.4. The NLM sample already cites CCB actions. | High |
| G-2 | YouTube Partner Program Terms (the contract) and AdSense terms | C5, C6 | High |
| G-3 | YouTube documentation on recommendations, borderline content, Restricted Mode and search visibility | C8 | High if C8 is covered |
| G-4 | CG appeal and strike-expiry deadlines, termination-appeal and YPP-appeal deadlines | Schedule F | High (probably in existing sources; extract) |
| G-5 | YouTube's "Copyright exceptions", "Remove copyrighted content" (trim, erase song) and Audio Library license pages | C1 remedies | Medium |
| G-6 | YouTube hacked-channel and account-recovery policy | OD-8 | Low |
| G-7 | Data-protection law (GDPR core articles; CCPA/CPRA) | Art. 15 retention, third-party data, deletion requests | Medium |
| G-8 | Defamation law basics and anti-SLAPP statutes | Art. 14.3 public statements | Medium |
| G-9 | Insurance, money-transmission and securities regulation sources on parametric and peer-to-peer models | Art. 1.5, 23.6 | Medium (counsel review needed anyway) |
| G-10 | Tax treatment of community payouts | Art. 13.9 | Low |
| G-11 | Evidence authentication (for example Federal Rule of Evidence 901 or practical guides on screenshot authentication) | Art. 9.4 | Low |
| G-12 | Historical policy snapshots (already in `sources\N2`, not loaded into NotebookLM) | Art. 8.6 policy-version rule | Medium |
| G-13 | Canadian fair-dealing cases (CCH, SOCAN v. Bell): files hold navigation only | Canada coverage | Low |
| G-14 | Klonick *The New Governors* and other empty or abstract-only articles (INDEX) | Commentary depth | Low |

---

## 9. Coverage scorecard and recommended drafting order

**Scorecard** (sub-sections in Section 4, excluding schedules):

| Status | Count | Share |
|---|---:|---|
| ✅ HAVE | 53 | 34% |
| 🟡 PARTIAL | 38 | 24% |
| 🔴 MISSING | 57 | 36% |
| ⚠️ CONFLICT only (existing text must be rewritten) | 9 | 6% |
| **Total sub-sections** | **157** | |

A further 7 partial or missing rows also carry a ⚠️ mark, so 16 sub-sections in all touch a conflict. The mechanical articles (money, exit, fracture, termination, evidence storage) are mostly done in TPL, CP, ES and PL. The judgment articles (scope, criteria, burden of proof, member decision guide, LLM rules, advocacy rules) are mostly missing.

**Recommended drafting order**

1. **Owner decisions OD-1 to OD-6** (they change Articles 2, 5, 8, 9, 10 and 21).
2. **Article 8 and Section 5 catalogue** (criteria for validity), using Schedule G prompts to pull and cite the actual passages.
3. **Article 9** (burden of proof) and **Schedule D** (evidence checklists).
4. **Schedule F** (YouTube deadlines) after extracting G-4.
5. **Articles 12.2–12.3** (member decision guide and LLM rules) and **Schedule E** (write-up template).
6. **Article 14** (advocacy and prohibited tactics) and **Article 15** gaps.
7. **Merge**: rewrite DOCX Sections 1–4 against the conflict register, adopt TPL/CP/ES/PL mechanics, add Articles 16–23.
8. **Counsel review** of Articles 1.5, 14.3, 15, 23 before any community adopts it.

### Schedule G preview: NotebookLM prompts for drafting

Use these in the existing notebook. Each asks for the same tagged citation style as the NLM sample.

- **Art. 8 / C1:** "Using only these sources, list every condition under which a Content ID claim is invalid or improper under YouTube's own policies (including Content ID eligibility and Content Manager responsibilities) and under 17 U.S.C. § 107. Tag each with [POLICY], [LAW], [EMPIRICAL], [COMMENTARY] or [INFERRED] and cite each source by name and section."
- **Schedule F:** "Using only these sources, give every deadline that applies to a creator and to YouTube in (a) Community Guidelines strike appeals, (b) channel termination appeals, (c) limited-ads human review, (d) YPP appeals, (e) age-restriction appeals. Cite each source by name and section. Say 'not stated' where a source gives no deadline."
- **Art. 9.5:** "Using only these sources, what evidence do YouTube's transparency reports and the scholarship treat as showing inconsistent enforcement? What would make two videos comparable under the same policy? Tag and cite."
- **Art. 14.4:** "Using only these sources, which coordinated audience actions (mass reporting, coordinated comments, coordinated likes or dislikes, links to a target's channel) could violate YouTube's spam, harassment or fake engagement policies? Tag and cite."
- **Art. 14.2:** "Using only these sources, what complaint and out-of-court dispute settlement routes do the DSA, P2B Regulation and UK Online Safety Act give a creator against YouTube? Tag and cite."
- **C4:** "Using only these sources, what have courts held about creators' contract, tort and constitutional claims against YouTube for removal, demonetization and termination? Tag and cite each case."

---

## 10. Appendix: source short-ID register

Short IDs are the file-name prefixes in the NotebookLM corpus (INDEX).

| Short ID | Title |
|---|---|
| policies-current-001 | YouTube Terms of Service |
| policies-current-002 | YouTube Community Guidelines (hub) |
| policies-current-003 | Spam policy |
| policies-current-004 | Harassment & cyberbullying policies |
| policies-current-005 – -012 | Hate speech; Harmful or dangerous; Violent or graphic; Nudity & sexual; Child safety (Italian); Suicide & self-harm; Violent extremist; Firearms |
| policies-current-013 | Impersonation policy |
| policies-current-014 – -016 | Misinformation; Medical misinformation; Elections misinformation |
| policies-current-017, -018 | External links; Thumbnails |
| policies-current-019 | Age-restricted content |
| policies-current-020 | EDSA (Educational, Documentary, Scientific, Artistic) context |
| policies-current-025 | Copyright on YouTube |
| policies-current-026 | How Content ID works |
| policies-current-027 | Qualify for Content ID |
| policies-current-028 | Learn about copyright claims |
| policies-current-029 | What is a claim? |
| policies-current-030 | Dispute a copyright claim |
| policies-current-031 | Appeal a copyright claim |
| policies-current-032 | Submit a copyright removal request |
| policies-current-034 | Submit a copyright counter notification |
| policies-current-035 | Respond to a counter notification |
| policies-current-036 | Understand copyright strikes |
| policies-current-038 | Enterprise Copyright Match Tool |
| policies-current-039 | Content Manager responsibilities and feature access |
| policies-current-040 | YPP overview & eligibility |
| policies-current-041 | Channel monetization policies (reused, inauthentic) |
| policies-current-042 | Advertiser-friendly content guidelines |
| policies-current-043 | What kind of content can I monetize? |
| policies-current-045 | Fake engagement policy |
| policies-current-047 | Limited or no ad earnings explained |
| policies-current-048 | Appeal limited / no ad earnings |
| policies-current-049 | Appeal YPP suspension or rejection |
| policies-current-050 | How policies are applied (Content ID) |
| policies-current-055, -056 | Made for kids; Set audience |
| policies-current-060 | Trademark |
| policies-current-061 | Privacy complaint process |
| policies-current-062, -063 | Defamation (US); Defamation complaint requirements |
| policies-current-065 | Community Guidelines strike basics |
| policies-current-066 | Appeal a CG strike or video removal |
| policies-current-067 | Channel or account terminations |
| policies-current-068 | Creator responsibility |
| policies-current-080 | Content ID and Fair Use |
| policies-current-090 | Strikes FAQ |
| Ranks 102–105 | Child safety (English); Playlists; Vulgar language; Illegal or regulated goods |
| caselaw-001 | Campbell v. Acuff-Rose (1994) |
| caselaw-002 | Andy Warhol Foundation v. Goldsmith (2023) |
| caselaw-003 | Google v. Oracle (2021) |
| caselaw-004 | Harper & Row v. Nation (1985) |
| caselaw-005 | Sony v. Universal (1984) |
| caselaw-006 | Hosseinzadeh v. Klein (2017) |
| caselaw-007 | Equals Three v. Jukin Media (2015) |
| caselaw-008 | Authors Guild v. Google (2015) |
| caselaw-009 | Cariou v. Prince (2013) |
| caselaw-010 | Seltzer v. Green Day (2013) |
| caselaw-028 | Lenz v. Universal (9th Cir. 2016) |
| caselaw-030 | Online Policy Group v. Diebold (2004) |
| caselaw-031 | Rossi v. MPAA (2004) |
| caselaw-032 | Viacom v. YouTube (2012) |
| caselaw-047 | Garcia v. Google (2015) |
| caselaw-048 | Song Fi v. Google (2014) |
| caselaw-061 | Prager University v. Google (2020) |
| caselaw-062 | Lewis v. Google (2021) |
| caselaw-063 | Divino Group v. Google (2021) |
| caselaw-064 | Newman v. Google (2021) |
| caselaw-066 | Moody v. NetChoice (2024) |
| caselaw-067 | Gonzalez v. Google (2023) |
| caselaw-071 | YouTube v. Cyando (CJEU 2021) |
| Rank 101 | Bartholomew v. YouTube (Cal. Ct. App. 2017) |
| statutes-001 | 17 U.S.C. ch. 1 incl. § 107 (3 parts) |
| statutes-002 | 17 U.S.C. § 512 |
| statutes-007 | 17 U.S.C. § 1201 |
| statutes-009 | 47 U.S.C. § 230 |
| statutes-012 | 15 U.S.C. § 1125 (Lanham Act § 43) |
| statutes-015 | COPPA Rule, 16 C.F.R. Part 312 |
| statutes-024 | Section 512 Report of the Register of Copyrights (2020, 8 parts) |
| statutes-032 | EU Digital Services Act (3 parts) |
| statutes-038, -039 | EU Copyright Directive 2019/790; Art. 17 Guidance |
| statutes-040 | EU P2B Regulation 2019/1150 |
| Ranks 109–111 | UK CDPA ss. 28–31; UK Online Safety Act 2023; Canada Copyright Act fair dealing and notice-and-notice |
| Ranks 106–107 | YouTube CG Transparency Report 2026 Q3; YouTube Copyright Transparency Report 2025 |
| reports-scholarship-001 | EFF, *Unfiltered* (Content ID and fair use) |
| reports-scholarship-004 | Santa Clara Principles 2.0 |
| reports-scholarship-014 | Gray & Suzor, *Playing with Machines* |
| reports-scholarship-028 | Caplan & Gillespie, *Tiered Governance and Demonetization* |
| Rank 92 | Perel & Elkin-Koren, *Accountability in Algorithmic Copyright Enforcement* |
| Rank 108 | Urban, Karaganis & Schofield, *Notice and Takedown in Everyday Practice* |
| guides-001 | CMSI Code of Best Practices in Fair Use for Online Video |
| guides-004 | Citizen's Legal Guide to the DMCA |
| guides-005 | EFF Takedown Hall of Shame |
| casestudies-008 | EFF on YouTube v. Brady |
| Books | Aufderheide & Jaszi, *Reclaiming Fair Use*; Gray, *Google Rules*; Gillespie, *Custodians of the Internet*; Suzor, *Lawless* |
