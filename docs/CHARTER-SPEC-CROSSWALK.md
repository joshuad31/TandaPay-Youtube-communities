# Charter–protocol crosswalk (sidecar)

This crosswalk starts from `TANDAPAY-YOUTUBE-CHARTER-CLEAN-HANDOFF.md`. It does not edit the clean handoff, adopted charter, pledge or exported bytes. A future change to adopted clause text requires the normal version/adoption process.

| Clean-handoff clause | Protocol / spec IDs | Sidecar note |
| --- | --- | --- |
| §1.2 Meaning of a paid claim | GP-01, GP-16, CLM-05 | Payment is financial backing under the charter, not insurance or proof. |
| §7.5 Members and claimants | MEM-01–MEM-09, A03–A05 | Admission is completed at acceptance, not invitation. Deploy-70 counts lifetime records. |
| §9.5 Missing and later evidence | A10, A11, FIND-04 | Version 1 and all pre-whitelist amendments remain retained. The frozen packet cannot be replaced after whitelist. Any later community addendum is a separate record, not a claim-content amendment. |
| §10.1 Packet and commitment | A10, CLM-01 | Incident and funding periods are distinct; filing time is separate. Post-day-15 filings target the next whitelist period, and a missed current window permits one history-preserving rollover. |
| §10.3 Eligibility and remedies | CLM-01, MEM-05 | Claimants need completed admission by incident and funding-period coverage. |
| §11.3 Publication, signature and later changes | A11, CLM-02 | Secretary binds the exact reviewed version/hash/filing hash. Stale-version whitelisting fails. |
| §15.1 Access by purpose | EVIDENCE-STORAGE, CLM-02 | Version history does not widen privacy permissions. |
| §15.2 Storage and integrity | A10/A11 commitments | Store retrievable versioned objects/manifests, not hashes alone. |
| §15.3 Keys, corrections and incidents | FIND-04 | A changed file at an existing URL must fail verification and cannot replace accepted content. |

## Authority and runtime boundary

The December 5, 2026 owner amendment clarification controls the intended lifecycle. The pinned Deploy baseline `93fc108` predates the claim-fix working tree, and this repository's `runtime/` is an older 256-member export. This sidecar therefore describes intended integration and current gaps; it is not a conformance certificate for either deployed build.
