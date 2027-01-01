# `test-tool` — BlaiseVue Ecosystem Verification Tool

Co-official verification tool used to validate `registry/index.json`, canonical SHA-256 digests, `bv.lock`, and `bv tool` lifecycle commands.

## Usage

```bash
bv tool install test-tool
bv tool run test-tool hello world
bv tool audit
```

## Contents

- `tool.json` — Tool manifest declaring `bin` and lifecycle scripts.
- `run.py` — Sample CLI runner script.
- `install.py`, `status.py`, `remove.py` — Lifecycle hooks.
