# Bundled protocol runtime

This is the existing TandaPay implementation source export, pinned by SNAPSHOT.json. Code/config/test files were copied without modifying protocol behavior. No node_modules, compiled artifacts, wallet material, deployment records or active local web runtime-config.json were copied.

Start with [root deployment instructions](../docs/DEPLOYMENT.md). The root repository prepares approved charter/pledge artifacts and the exact schema-compatible community config; this runtime performs the actual build and authorized transaction workflow.

The snapshot includes contracts, deployment/calendar/verification tooling, static web app, simulator, tests and protocol documents. It also preserves the older kernel source/tests because the package uses them; they are not the current contract.

Original snapshot documentation may refer to earlier repository locations or incomplete release checkpoints. Use the current specification plus later owner reply as the profile. Do not follow a broken external relative link or assume old acceptance statements prove the intended deployment.

Setup: Node 20+, npm, Foundry as configured in foundry.toml; then npm ci and forge build before the TypeScript tests (ABI parity reads the compiled contract artifact). Run the documented suites/builds. Public testnet, real wallet, explorer and hosting checks remain environment-specific.

SNAPSHOT.json is an integrity record, not a security audit. There is no claimed upstream commit or remote URL.
