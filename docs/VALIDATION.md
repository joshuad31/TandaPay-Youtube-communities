# Packaging validation

December 4, 2026. See [machine-readable results](PACKAGING-VALIDATION.json).

- 47 charter helper tests passed.
- 62 runtime TypeScript tests passed; the 41 current-profile tests are included in that count.
- Runtime typecheck and web/simulator builds passed.
- Exact solc 0.8.24 produced the ABI used by the web parity test. Native Foundry tests were not run; Forge/Anvil are unavailable here.
- Source integrity checks cover 101 pinned files. Root documentation file links resolve.
- No contract deployment, funding, real-wallet/HTTPS journey, NotebookLM login/content check, GitHub publication or GitHub Actions run is claimed.

For a fresh clone, run forge build before npm test because the ABI parity test reads the compiled artifact. Generated ABI/build/dependency files used in packaging were excluded from the repository copy.

These results establish the documented packaging/tooling checks, not adoption by a community or production acceptance.
