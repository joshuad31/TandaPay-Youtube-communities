# Contributing

Keep community preference choices separate from protocol constraints. No new default profile without explicitly documenting that choice and the party authorized to adopt it.

For helper changes run root unittest and doctor. For runtime changes use its full appropriate suites, document source/build/profile updates and update the integrity snapshot only with an explicit reviewed change; do not rewrite hashes to conceal drift.

Use synthetic fixtures, not real private claim records. NotebookLM connector work belongs to the future-registry interface and must not be described as implemented before a real authorized integration is tested.

## Protocol sidecars

Keep charter/adoption authority in this repository and executable protocol mechanics in Deploy. Update `docs/PROTOCOL-REFERENCE.md` and `docs/CHARTER-SPEC-CROSSWALK.md` without changing adopted charter/pledge/export bytes. Preserve the historical `runtime/` snapshot unless a separate runtime migration is explicitly authorized. Run `python tools/check_sidecars.py`.
