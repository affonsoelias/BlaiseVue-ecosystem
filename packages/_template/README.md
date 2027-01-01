# `my-blaisevue-package`

Template package for the **BlaiseVue Ecosystem** (`registry/index.json` Schema v1.0).

## Quick Start

1. Copy `packages/_template` to `packages/<your-package-name>`.
2. Update `package.json`, `MyPackage.pas`, `BVMyWidget.bv`, `README.md`, and `CHANGELOG.md`.
3. Add an entry to `registry/index.json` and run:
   ```bash
   python scripts/verify_registry_entry.py --index registry/index.json --local-root . --stamp-checksums
   python scripts/verify_registry_entry.py --index registry/index.json --local-root . --all
   ```
4. Open a Pull Request targeting `main`.
