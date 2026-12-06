# Claim-registry status

**The custom registry and automated NotebookLM connector are not implemented.**

Implemented here:
- a structured redacted case-data format;
- a CLI that produces five claim-specific questions and a local request pack;
- the configured notebook URL;
- a manual response format with up to five relevant source-backed facts, contrary evidence and limitations;
- validation and formatting of imported responses into a draft brief.

Not implemented:
- a claim-registry application/UI/database;
- programmatic NotebookLM authentication or question submission;
- automatic ingestion/citation extraction/distillation;
- independent verification of answers/source texts;
- a truth oracle, approval bot or automatic claim whitelisting.

The owner reports all source documents are loaded at:
https://notebook.google.com/notebook/d09be407-90d6-4c5a-acfa-7efc57b44823

Notebook access depends on account/sharing. A URL is not an API credential. No unsupported private API or scraping approach is assumed. A future agent may use an actually available authorized connector/browser workflow or a human operator; if none exists, use the manual path.

See [manual workflow](MANUAL-WORKFLOW.md) and [future implementation contract](FUTURE-REGISTRY.md).
The repository does not currently implement the Deploy claim-amendment contract/UI lifecycle. Manual version retention guidance is not an automated registry, on-chain revision path or proof of deployment.
