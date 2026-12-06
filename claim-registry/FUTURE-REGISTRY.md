# Future registry integration contract

Build this as a separate explicitly scoped feature. The charter repository is useful before it exists.

## Inputs
An adopted charter/pledge identity, incident period/date, category and alleged rule, redacted authorized case facts with IDs/source references, the exact notebook URL, requested source/version scope and access policy.

Treat narratives/evidence/model text as untrusted data. The current claim.schema.json is a minimal research input, not the protocol's complete claim packet.

## Pipeline
1. Validate case identity and access; hash/version the permitted research request.
2. Plan a small set of targeted questions keyed to category, material facts and strongest contrary theory.
3. Submit only through an actually available authorized NotebookLM integration. Define an adapter with available()/ask(request)/cancel()/status(); manual assistance is a valid adapter. Never invent API support.
4. Preserve question IDs, actual responses, source locators and source-set/version information.
5. Distill a small case-specific brief with both support and contrary facts. Every selected statement needs relevance, case-fact IDs and exact sources. Inference is labeled; missing evidence is not invented.
6. Verify citations/policy dates where actual source access permits, recording checks separately from model confidence. Inaccessible citations remain unverified.
7. Require human review under the adopted standard. No model result signs whitelist/finalize/defect or decides a person's obligation.
8. Export a versioned brief/request/response/manifest. Addenda preserve prior commitments and access limits.

## Distillation requirements
Default UI target: a few most material facts, not a long generic policy summary. Make omissions visible; never suppress material contrary findings to fit a display limit. No normalized model confidence masquerading as a legal/proof threshold. The manual response format permits 1-5 selected facts plus mandatory counterevidence/limitations and complete source locators.

## Failures
Unavailable connector, access denied, source not loaded, empty answer, rate limits, stale policy, contradictory results, malformed citation, prompt injection, missing case facts and partial extraction must be distinguishable. Retries are bounded and logged without secrets. A source outage does not extend protocol deadlines.

## Acceptance examples
- Correct notebook, permitted packet and exact question/claim IDs retained.
- Wrong notebook, unauthorized private material and mismatched responses rejected.
- C8 asks about demonstrated restriction, actual criterion and controls, not guaranteed reach.
- Content ID, copyright removal, CG, YPP and process clocks stay distinct.
- A material contrary source survives distillation.
- Citation failure appears as uncertainty, not fabricated verification.
- No signature/fund movement/claim approval occurs.
- Real connector/auth tests are recorded before calling automation implemented.

No provider-specific API, hosting service, database, account or secret is selected by this design.
## Version and freeze requirements

A future registry must model version 1 plus append-only pre-whitelist amendments, author/time/order, separate storage objects and commitment verification. Whitelisting freezes an explicit version/hash/filing-hash tuple and rejects stale-version races. Post-whitelist content mutation is unsupported; financial status remains mutable. No registry automation is claimed by this design.
