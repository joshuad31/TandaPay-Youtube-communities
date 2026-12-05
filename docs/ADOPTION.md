# Record decisions, then accept exact artifacts

The authoring contract has one source for each community rule: **decisions.json contains its complete adopted Markdown clause**. HANDOFF.md retains exactly one standalone {{KEY}} line for each governance field. Render inserts that clause verbatim at its slot. Configuration fields remain short single-line values; the separate pledge digest is computed.

Each policy record needs the community’s actual selection, consequence discussion and acceptance record. The internal-law/forum choice is substantive too; its clause is in Article 23.1. No choice is supplied by a mutable operating record.

In decisions.json:

- selection identifies the chosen or custom option.
- text is the full adopted clause: paragraphs, lists, Markdown tables and level-four subheadings are supported. In JSON strings encode paragraph breaks as \n\n. Outer whitespace is trimmed and CRLF is normalized to LF; internal Markdown is preserved. Do not include unresolved fields, extraction comments, code fences or replacement article headings.
- consequences records the actual explanation.
- approval_record points to a real meeting, chat or other acceptance record.
- adoption_process describes the community’s agreed procedure.

Edit HANDOFF.md for surrounding definitions, positive criteria, examples, forms, prompts and consistent cross-references, with community approval. **Keep all template slots in place; never manually inline the rule and delete its slot.** Missing, duplicated, unknown or embedded governance slots stop rendering. A coherent charter still requires editorial review of the complete result.

Render produces review/charter.md, review/pledge.md, manifest.json and a pending approval.request.json. Manifest version 2 records every policy field’s emitted text, SHA-256 and UTF-8 byte span in decisionClauses. Verify checks those spans against the artifact; export also compares their field-to-clause mapping with the current decisions. This binds the text audit to the output, not the truth of the adoption record or semantic consistency.

Ask the community to review the actual standalone texts, including every paragraph of structured rules. Create approval.json separately, recording accepted status, unchanged artifactHashes, process, actual approvedBy identifiers and record. The tool checks shape and hash equality; it cannot establish participants’ authority or real consent.

Export refuses pending, stale or mismatched acceptance and never overwrites a release. Use a new workspace/version for a subsequent adoption. Changes outside the core boundaries do not alter exported charter bytes. Pledge edits change its digest, the pinned charter field and the charter digest.

## Existing workspaces and releases

Older workspace templates used inline drafting prompts and are incompatible with the new standalone-slot contract. Create a fresh workspace from the current template. Transfer the community’s actual complete clauses into its new decisions.json, retain the original discussion and acceptance records, and reapply approved surrounding prose edits without removing slots. Re-render and review the resulting bytes before requesting acceptance. Do not turn an old approval into acceptance of changed hashes.

Previously exported version-1 manifests remain readable by verify. They have no clause audit and must not be described as having one. Preserve published artifacts and receipts unchanged; prepare a new version when changes are adopted.

Ordinary case-form blanks may remain fillable; unresolved charter governance/configuration fields cannot. Final editorial review remains necessary.
