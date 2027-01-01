<p align="center">
  <a href="https://github.com/affonsoelias/blaisevue-ecosystem">
    <img src="doc/brand/banner.png" alt="BlaiseVue Ecosystem: Official Packages, Registry & Developer Tools" width="100%">
  </a>
</p>

# 🌌 BlaiseVue Ecosystem & Package Hub

Central package hub, registry index, and community extensions/tools repository for **[BlaiseVue](https://github.com/affonsoelias/BlaiseVue)** (`affonsoelias/blaisevue-ecosystem`), following the same Registry `v1.0` and integrity standard as [`affonsoelias/BlaiseNotebook-ecosystem`](https://github.com/affonsoelias/BlaiseNotebook-ecosystem) and [`affonsoelias/DelSafe-ecosystem`](https://github.com/affonsoelias/DelSafe-ecosystem).

Unlike the core framework repository ([`affonsoelias/BlaiseVue`](https://github.com/affonsoelias/BlaiseVue)), this repository hosts external libraries, heavyweight graphics adapters, backend integrations, developer tools, and registry metadata without bloating the base SDK.

---

## 📦 Official Reference Packages & Tools

### Libraries (`packages/` -> `bv lib`)

| Package | Version | Language | License | Source | Summary |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`test`** | `1.1.0` | Pascal + `.bv` | Modified LGPL v2.1 | [`packages/test`](packages/test) | Co-official verification package for `registry/index.json`, SHA-256 audits, and `bv lib` |
| **`blaise-three`** | `1.3.0` | Pascal + `.bv` + opt-in DelSafe/WASM (npm `three`) | Modified LGPL v2.1 | [`packages/blaise-three`](packages/blaise-three) | Co-official Three.js WebGL 3D engine (declarative `:sceneObjects` bridge, DelSafe/WASM math, `InstancedMesh`, `CSS2DRenderer`, `OrthographicCamera`, Bloom, `AnimationMixer`, PBR/HDRI, `TransformControls`) |

### Developer Tools (`tools/` -> `bv tool`)

| Tool | Version | Language | License | Source | Summary |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`blaise-horse`** | `1.0.0` | Python + Pascal | MIT | [`tools/blaise-horse`](tools/blaise-horse) | Co-official Horse microframework backend integration (`server-horse/` scaffolding & `bv horse`) |
| **`test-tool`** | `1.0.0` | Python | MIT | [`tools/test-tool`](tools/test-tool) | Co-official verification tool for `registry/index.json`, SHA-256 audits, and `bv tool` |

### Quick CLI Usage

```bash
# Sync registry catalog (registry/index.json with ecosystem.json fallback)
bv repo sync

# Search packages & developer tools
bv lib search
bv tool search

# Install packages locally (./lib/ + ./bv.lock) or globally (~/.blaisevue/packages/ + ~/.blaisevue/bv.lock)
bv lib install test
bv lib install test --global

# Install & run developer tools (~/.blaisevue/tools/ + ~/.blaisevue/bv.lock)
bv tool install blaise-horse
bv tool install test-tool
bv tool run test-tool hello world

# Audit installed packages & tools against canonical SHA-256 digests
bv lib audit
bv lib audit --global
bv tool audit

# Check updates / upgrade
bv lib outdated
bv lib update
```

---

## 🏛️ Repository Structure

- **`doc/`**: Guides for installing, structuring, packaging, custom registries, and developer tools.
- **`doc/brand/`**: Official icon (`logo.png`, `logo-transparent.png`, `logo-dark.png`) and README banner (`banner.png`).
- **`packages/`**: Official, co-official, and community libraries (`.pas` / `.bv` / optional `.dels`), including [`packages/_template`](packages/_template).
- **`tools/`**: Auxiliary developer tools and backend integrations (`tool.json` + CLI scripts), including [`tools/_template`](tools/_template).
- **`examples/`**: Complete runnable BlaiseVue demo projects consuming ecosystem packages.
- **`registry/`**: Public Registry `v1.0` catalog:
  - [`registry/index.json`](registry/index.json) — Schema `v1.0` SemVer-indexed metadata mapping names to Git sources, release tags, download URLs, subdirectories, and canonical LF-normalized SHA-256 directory checksums.
- **`scripts/verify_registry_entry.py`**: Automated verifier checking schema, reserved namespaces, manifests, SHA-256 digests, native FPC/DelSafe compilation, `.bv` syntax, and Python runner syntax.
- **`.github/workflows/verify-registry-pr.yml`**: CI workflow validating every registry PR on Ubuntu and Windows.
- **`ecosystem.json`**: Legacy compatibility catalog pointing to `registry/index.json` for older `bv` CLI versions.

---

## 🔒 Security & Integrity Model

All packages and tools distributed through the BlaiseVue ecosystem follow four core safety guarantees:

1. **Cryptographic Lockfile (`bv.lock`)**: Installed dependencies record exact canonical SHA-256 directory digests, version, and source metadata for reproducible workspaces.
2. **Supply-Chain Auditing (`bv lib audit` / `bv tool audit`)**: Recomputes canonical LF-normalized SHA-256 checksums across installed files and flags tampered or untracked packages/tools.
3. **Reserved Official Namespace Protection**: Prefixes `blaise-*`, `bv-*` and core names (`core`, `sdk`, `tools`, `pas2js`, `framework`, `std`, `runtime`, `themes`, `icons`, `ui`, `charts`, `reports`, `studio`, `ui-mobile`) are blocked for third-party submissions.
4. **Automated PR Verification**: Every Pull Request touching `registry/index.json`, `packages/`, `tools/`, or `scripts/verify_registry_entry.py` is validated across Linux and Windows via `scripts/verify_registry_entry.py`.

---

## 📚 Documentation (`doc/`)

| Guide | Description |
| :--- | :--- |
| 🚀 [**01. Getting Started & Usage**](doc/01-getting-started.md) | Searching, installing, updating, auditing, and managing ecosystem packages. |
| 🧩 [**02. Package Anatomy**](doc/02-package-anatomy.md) | Standard file structure, `package.json`, Pascal units, `.bv` components, `setup.pas`, and docs/examples. |
| 🛠️ [**03. Creating a New Package**](doc/03-creating-packages.md) | Scaffolding libraries (`bv create --lib`), HMR sandbox development, and tests. |
| 📦 [**04. Packaging, Publishing & Examples**](doc/04-packaging-and-publishing.md) | Packaging with `bv lib pack`, stamping `registry/index.json`, PR verification, and demos. |
| 🌐 [**05. Custom & Private Registries**](doc/05-custom-registries.md) | Hosting and connecting custom corporate registries with `bv repo add`. |
| 🛠️ [**06. Developer Tools Ecosystem**](doc/06-developer-tools-ecosystem.md) | Complete guide for developer tools (`bv tool`), `tool.json`, lifecycle scripts, and publishing. |

---

## 📜 License

See the [LICENSE](LICENSE) file and each individual package/tool manifest (`package.json` / `tool.json`).
