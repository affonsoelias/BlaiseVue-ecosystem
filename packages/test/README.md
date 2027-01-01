# `test` — BlaiseVue Ecosystem Verification Package

Official co-official reference package used to verify the BlaiseVue registry (`registry/index.json`), canonical LF-normalized SHA-256 digests, `bv.lock`, and `bv lib` lifecycle commands.

## Usage

```bash
bv lib install test
bv lib audit
```

## Contents

- `BlaiseTest.pas` — Exports `GetEcosystemTestVersion` (`'1.1.0'`).
- `BVTestEcho.bv` — Minimal echo component displaying a reactive `message` prop.
