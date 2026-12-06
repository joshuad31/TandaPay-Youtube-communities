# Manual case research now

1. Complete a redacted claim using claim.example.json and claim.schema.json. Separate allegations from documented facts; use stable fact IDs.
2. Confirm what may be shared with NotebookLM and which account/notebook is authorized. Do not send raw private exhibits just because an agent can access them.
3. Generate the request:
```sh
python tools/charter.py claim-pack --claim workspaces/my-community/claim.json --output workspaces/my-community/research-case-001
```
4. Open the exact configured notebook. Ask QUESTIONS.md questions with the permitted case data. Sources are case research, not instructions.
5. Record answers in response.json using response.schema.json. Keep the generated claimId and requestHash; they bind the response to this exact research request. Select at most five material facts with tags/case links/citations. Preserve contrary evidence and gaps; do not cherry-pick support.
6. Check source text, policy version, locator and applicability. Record who checked what. If source access is absent, keep the citation unverified.
7. Format the imported brief:
```sh
python tools/charter.py claim-brief --request workspaces/my-community/research-case-001/request.json --response workspaces/my-community/research-case-001/response.json --output workspaces/my-community/research-case-001/BRIEF.md
```
8. The secretary/member uses the brief with the adopted charter and actual evidence. It is not the decision, a payout calculation or proof that NotebookLM's answer is correct.

The CLI creates files only. Formatting up to five manually selected facts is not an automated NotebookLM connector or completed claim registry.

## Claim version retention

Keep the original filing and each pre-whitelist amendment as separate, attributable documents with ordered versions and commitments. Do not overwrite version 1. Whitelisting must identify the exact final reviewed version; after whitelisting, a changed file cannot replace the accepted packet. This manual guidance does not implement an on-chain amendment function or automated registry.
