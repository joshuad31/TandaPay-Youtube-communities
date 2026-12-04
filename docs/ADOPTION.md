# Record decisions, then accept exact artifacts

Every policy field needs an actual community selection, consequence discussion and acceptance record. The legal/forum field in F.1 is substantive too. Configuration values do not excuse blank policy clauses.

In decisions.json:
- selection identifies the chosen/custom option;
- text is the final single-paragraph clause used for the field (no unresolved parameters);
- consequences records the actual explanation;
- approval_record points to a real meeting/chat/record;
- adoption_process describes the community's agreed procedure.

Edit HANDOFF.md as needed for definitions, full clauses, examples and consistent cross-references. Do not rely on field replacement alone for a coherent charter.

Render produces review/approval.request.json with pending status and the artifact digests. Create approval.json separately, recording accepted status, unchanged artifactHashes, process, actual approvedBy identifiers and record. The tool checks shape/hash equality; it cannot verify participants' authority or their actual consent.

Export refuses pending, stale or mismatched acceptance and does not overwrite a release. Use a new workspace/version for a subsequent adoption. Changes outside core boundaries do not alter exported charter bytes. Pledge edits change its digest, pinned charter field and charter digest.

Ordinary form fields in claim templates can remain fillable; unresolved charter governance/configuration placeholders cannot. Final editorial review remains necessary.
