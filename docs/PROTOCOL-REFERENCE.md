# Protocol reference for communities

This sidecar explains what the Deploy protocol enforces. It does not replace the charter, create contract powers or certify the bundled historical runtime.

**Pinned implementation:** [`joshuad31/TandaPay-YouTube-Deploy@93fc108e5df1d1a973a13c661fdbdc69906ecb66`](https://github.com/joshuad31/TandaPay-YouTube-Deploy/tree/93fc108e5df1d1a973a13c661fdbdc69906ecb66).

## Release identity

- Deploy v1.0 supports **70 member records / 17 subgroup records over the community lifetime**; departures do not free a slot in the current implementation.
- The bundled `runtime/` in this repository is a separate historical **256-member** export. It is not evidence that the Deploy-70 limits or claim lifecycle are deployed there.
- Local Anvil evidence is local. No verified public-testnet deployment is asserted here.

## Money and decisions

- A paid claim is a financially backed judgment under the adopted charter, not insurance, damages or proof of factual truth.
- The secretary whitelists after off-chain review; the contract records commitments and does not evaluate charter reasoning.
- Silence finalizes a covered non-defector at Stage 3 close. Defection is the affirmative exit and immediately returns the defector's original own funds.
- One funding-period CR is split among unique whitelisted claimants. The contract handles deadlines, accounting and structure; people judge validity under the charter.

## Claim timing and versions

The December 5 owner rule is: premiums provide the privilege of obtaining a whitelisted claim in the **present period**; the incident may precede that period, but no more than **36 days** may pass between incident and whitelisting. The 36-day maximum is a charter/app norm, not a contractual rejection. Claimants must have been admitted on the incident date and covered in the funding period.

The original filing is version 1. Before whitelisting, the original filer may create separate amendments; every version remains retained and viewable under existing permissions. Whitelisting freezes the exact reviewed final version. After whitelisting, no content amendment is permitted; financial processing continues.

A filing made after day 15 targets the next period's Stage 2A. A still-filed claim that misses its current day-15 window rolls once to the next period at the freeze. The claim ID, original filing, claimant set and complete amendment history are preserved; coverage and funding come from the actual whitelisting period. Missing that next window does not create a second rollover.

The pinned baseline predates the authorized claim-fix working tree. Until a new build is deployed, the baseline contract still requires the incident in the current month and has no amendment entry point. See Deploy `docs/spec/FINDINGS.md` FIND-02–04.
