#!/usr/bin/env python3
"""
BlaiseVue Ecosystem Registry Verification Script

Validates entries in `registry/index.json` (both `packages` and `tools`):
  1. Schema v1.0 checks, SemVer, safe subdir, reserved namespace protection, uniqueness.
  2. Manifest validation (`package.json` for packages, `tool.json` for tools).
  3. Canonical LF-normalized directory SHA-256 checksum (matches `ComputePackageChecksum`
     in BlaiseVue's `bin/bv.pas` bit-for-bit).
  4. Entry & script validation:
       - `.pas` units compiled with Free Pascal (`fpc -MObjFPC -Sh`) when not browser-only (JS/Web/BlaiseVue)
       - `.bv` SFC components checked for non-empty `<template>` or `<script>` blocks
       - `.dels` modules checked with `delsafec check` (when available)
       - `bin` and `scripts/*.py` tool runners validated with `python -m py_compile`
"""

import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

SEMVER_RE = re.compile(r"^v?(\d+)\.(\d+)\.(\d+)(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$")
NAME_RE = re.compile(r"^[a-z0-9][a-z0-9_-]*$")
BROWSER_USES_RE = re.compile(r"\buses\b[^;]*\b(JS|Web|BlaiseVue|BV\w*)\b", re.IGNORECASE | re.DOTALL)
SKIP_DIRS = {".git", "bin", "build", "dist", "generated", "__pycache__", ".delsafe", "node_modules"}
SKIP_EXTS = {".o", ".ppu", ".exe", ".pyc", ".pyo", ".pyd", ".zip", ".sha256"}

RESERVED_PREFIXES = ("blaise-", "bv-")
RESERVED_NAMES = {
    "core", "sdk", "tools", "pas2js", "framework", "std", "runtime",
    "themes", "icons", "ui", "charts", "reports", "studio", "ui-mobile",
}


def sha256_file_canonical(path: str) -> str:
    """Canonical LF-normalized SHA-256 for text files (matches SHA256FileCanonical in bv.pas)."""
    with open(path, "rb") as f:
        data = f.read()
    if b"\x00" not in data:
        data = data.replace(b"\r\n", b"\n")
    return hashlib.sha256(data).hexdigest().lower()


def compute_package_checksum(pkg_dir: str) -> str:
    """Computes canonical directory SHA-256 matching ComputePackageChecksum in bv.pas bit-for-bit."""
    entries = []
    root = os.path.abspath(pkg_dir)
    for cur_dir, dir_names, file_names in os.walk(root):
        dir_names[:] = [d for d in dir_names if d.lower() not in SKIP_DIRS]
        for fname in file_names:
            ext = os.path.splitext(fname)[1].lower()
            if ext in SKIP_EXTS:
                continue
            full_path = os.path.join(cur_dir, fname)
            rel_path = os.path.relpath(full_path, root).replace("\\", "/")
            entries.append((rel_path, full_path))
    entries.sort(key=lambda item: item[0])
    combined = "".join(f"{rel}:{sha256_file_canonical(full)};" for rel, full in entries)
    return hashlib.sha256(combined.encode("utf-8")).hexdigest().lower()


def is_safe_subdir(subdir: str) -> bool:
    norm = subdir.strip().replace("\\", "/")
    if not norm:
        return True
    if norm.startswith("/") or ":" in norm:
        return False
    return all(seg not in ("..", ".") for seg in norm.split("/"))


def is_reserved_name(name: str) -> bool:
    low = name.strip().lower()
    if low in RESERVED_NAMES:
        return True
    return any(low.startswith(p) for p in RESERVED_PREFIXES)


def find_fpc(explicit_fpc: str = "") -> str:
    if explicit_fpc and os.path.isfile(explicit_fpc):
        return explicit_fpc
    found = shutil.which("fpc")
    if found:
        return found
    for cand in (
        r"C:\lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe",
        r"C:\lazarus\fpc\3.2.0\bin\x86_64-win64\fpc.exe",
        r"C:\FPC\3.2.2\bin\i386-win32\fpc.exe",
        "/usr/bin/fpc",
        "/usr/local/bin/fpc",
        "/opt/homebrew/bin/fpc",
    ):
        if os.path.isfile(cand):
            return cand
    return ""


def find_delsafec(explicit_ds: str = "") -> str:
    if explicit_ds and os.path.isfile(explicit_ds):
        return explicit_ds
    env_ds = os.environ.get("BLAISE_DELSAFE_EXE", "").strip()
    if env_ds and os.path.isfile(env_ds):
        return env_ds
    return shutil.which("delsafec") or ""


def validate_section_schema(items: list, kind: str) -> None:
    seen = set()
    for idx, item in enumerate(items):
        if not isinstance(item, dict):
            raise ValueError(f"{kind}[{idx}] must be a JSON object")
        name = str(item.get("name", "")).strip()
        ver = str(item.get("version", "")).strip()
        classification = str(item.get("classification", "community")).strip().lower()
        if not NAME_RE.match(name):
            raise ValueError(f"{kind}[{idx}] invalid name: {name!r}")
        if is_reserved_name(name) and classification not in ("official", "co-official"):
            raise ValueError(f"{kind}[{idx}] '{name}' uses a reserved official namespace")
        if not SEMVER_RE.match(ver):
            raise ValueError(f"{kind} {name}: invalid SemVer version: {ver!r}")
        key = (name.lower(), ver)
        if key in seen:
            raise ValueError(f"Duplicate {kind} registry entry for {name}@{ver}")
        seen.add(key)


def entry_key(item: dict) -> tuple:
    return (str(item.get("name", "")).strip().lower(), str(item.get("version", "")).strip())


def resolve_pkg_dir(item: dict, local_root: str, tmp_dir: str) -> str:
    subdir = str(item.get("subdir", "")).strip()
    if not is_safe_subdir(subdir):
        raise ValueError(f"{item.get('name')}@{item.get('version')}: unsafe 'subdir': {subdir!r}")

    if local_root:
        target = os.path.join(os.path.abspath(local_root), subdir.replace("/", os.sep)) if subdir else os.path.abspath(local_root)
        if not os.path.isdir(target):
            raise ValueError(f"{item.get('name')}@{item.get('version')}: local subdir not found: {target}")
        return target

    git_url = str(item.get("git") or item.get("repository") or "").strip()
    if not git_url:
        raise ValueError(f"{item.get('name')}@{item.get('version')}: entry must define 'git' (or pass --local-root)")
    repo_dir = os.path.join(tmp_dir, "repo")
    subprocess.run(["git", "clone", "--depth", "1", git_url, repo_dir], check=True)
    ref = str(item.get("commit") or item.get("tag") or "").strip()
    if ref:
        subprocess.run(["git", "-C", repo_dir, "checkout", "--quiet", ref], check=True)
    target = os.path.join(repo_dir, subdir.replace("/", os.sep)) if subdir else repo_dir
    if not os.path.isdir(target):
        raise ValueError(f"{item.get('name')}@{item.get('version')}: subdir missing in cloned repo: {target}")
    return target


def verify_py_syntax(path: str, label: str) -> None:
    res = subprocess.run([sys.executable, "-m", "py_compile", path], capture_output=True, text=True)
    if res.returncode != 0:
        raise ValueError(f"{label}: py_compile failed for {path}:\n{res.stderr}")


def verify_entry(item: dict, kind: str, local_root: str, fpc_exe: str, delsafec_exe: str, skip_compile: bool) -> None:
    name = str(item.get("name", "")).strip()
    ver = str(item.get("version", "")).strip()
    desc = str(item.get("description", "")).strip()
    lic = str(item.get("license", "")).strip()
    entry_rel = str(item.get("entry", "")).strip()
    bin_rel = str(item.get("bin", "")).strip()
    expected_checksum = str(item.get("checksum", "")).strip().lower()
    label = f"{kind} {name}@{ver}"

    if not desc:
        raise ValueError(f"{label}: missing 'description'")
    if not lic:
        raise ValueError(f"{label}: missing 'license'")

    manifest_name = "package.json" if kind == "packages" else "tool.json"
    tmp_dir = tempfile.mkdtemp(prefix=f"bv_verify_{name}_")
    try:
        pkg_dir = resolve_pkg_dir(item, local_root, tmp_dir)

        manifest_path = os.path.join(pkg_dir, manifest_name)
        if not os.path.isfile(manifest_path):
            raise ValueError(f"{label}: missing {manifest_name} in {pkg_dir}")

        with open(manifest_path, "r", encoding="utf-8") as mf:
            manifest = json.load(mf)
        m_name = str(manifest.get("name", "")).strip()
        m_ver = str(manifest.get("version", "")).strip()
        if m_name.lower() != name.lower():
            raise ValueError(f"{label}: {manifest_name} name mismatch ({m_name!r})")
        if m_ver != ver:
            raise ValueError(f"{label}: {manifest_name} version mismatch ({m_ver!r})")

        actual_checksum = compute_package_checksum(pkg_dir)
        if not expected_checksum:
            raise ValueError(f"{label}: missing 'checksum' (computed: {actual_checksum})")
        if actual_checksum != expected_checksum:
            raise ValueError(
                f"{label}: SHA-256 checksum mismatch (expected {expected_checksum}, got {actual_checksum})"
            )

        # Validate entry unit / module
        if entry_rel:
            entry_path = os.path.join(pkg_dir, entry_rel.replace("/", os.sep))
            if not os.path.isfile(entry_path):
                raise ValueError(f"{label}: entry file missing: {entry_rel}")
            if not skip_compile:
                ext = os.path.splitext(entry_path)[1].lower()
                if ext == ".pas":
                    with open(entry_path, "r", encoding="utf-8", errors="ignore") as pf:
                        pas_src = pf.read()
                    # Only compile with native FPC when the unit does not depend on browser-only Pas2JS units
                    if fpc_exe and not BROWSER_USES_RE.search(pas_src):
                        out_dir = os.path.join(tmp_dir, "fpc_out")
                        os.makedirs(out_dir, exist_ok=True)
                        res = subprocess.run(
                            [fpc_exe, "-MObjFPC", "-Sh", f"-FU{out_dir}", f"-FE{out_dir}", entry_path],
                            capture_output=True,
                            text=True,
                        )
                        if res.returncode != 0:
                            raise ValueError(
                                f"{label}: FPC compilation failed for {entry_rel}:\n{res.stdout}\n{res.stderr}"
                            )
                elif ext == ".dels":
                    if delsafec_exe:
                        res = subprocess.run([delsafec_exe, "check", entry_path], capture_output=True, text=True)
                        if res.returncode != 0:
                            raise ValueError(
                                f"{label}: delsafec check failed for {entry_rel}:\n{res.stdout}\n{res.stderr}"
                            )

        # Validate .bv SFC components inside packages
        if kind == "packages":
            for cur_dir, dir_names, file_names in os.walk(pkg_dir):
                dir_names[:] = [d for d in dir_names if d.lower() not in SKIP_DIRS]
                for fname in file_names:
                    if fname.lower().endswith(".bv"):
                        bv_path = os.path.join(cur_dir, fname)
                        with open(bv_path, "r", encoding="utf-8", errors="ignore") as bf:
                            bv_src = bf.read().lower()
                        if "<template" not in bv_src and "<script" not in bv_src:
                            raise ValueError(f"{label}: invalid .bv component {fname} (missing <template> and <script>)")

        # Validate Python runner & declared lifecycle scripts for tools
        checked_scripts = set()
        if bin_rel:
            bin_path = os.path.join(pkg_dir, bin_rel.replace("/", os.sep))
            if not os.path.isfile(bin_path):
                raise ValueError(f"{label}: runner file missing: {bin_rel}")
            if bin_path.lower().endswith(".py"):
                verify_py_syntax(bin_path, label)
                checked_scripts.add(os.path.normpath(bin_path))

        if kind == "tools" and isinstance(manifest.get("scripts"), dict):
            for script_key, script_rel in manifest["scripts"].items():
                if not isinstance(script_rel, str) or not script_rel.strip():
                    continue
                script_path = os.path.join(pkg_dir, script_rel.replace("/", os.sep))
                if not os.path.isfile(script_path):
                    raise ValueError(f"{label}: declared script '{script_key}' missing: {script_rel}")
                norm = os.path.normpath(script_path)
                if script_path.lower().endswith(".py") and norm not in checked_scripts:
                    verify_py_syntax(script_path, label)
                    checked_scripts.add(norm)

        print(f"  [OK] {kind[:-1]} {name}@{ver} (sha256: {actual_checksum[:12]}...)")
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify BlaiseVue ecosystem registry entries.")
    parser.add_argument("--index", default="registry/index.json", help="Path to registry/index.json")
    parser.add_argument("--base-index", default="", help="Optional base registry index JSON to diff against")
    parser.add_argument("--local-root", default="", help="Verify subdirs directly under this local repo path")
    parser.add_argument("--fpc", default="", help="Path to fpc executable")
    parser.add_argument("--delsafec", default="", help="Path to delsafec executable")
    parser.add_argument("--all", action="store_true", help="Verify all entries even when --base-index is passed")
    parser.add_argument("--skip-compile", action="store_true", help="Skip FPC/DelSafe compilation checks")
    parser.add_argument("--stamp-checksums", action="store_true", help="Compute and write checksums into --index")
    args = parser.parse_args()

    with open(args.index, "r", encoding="utf-8") as f:
        index_data = json.load(f)

    if str(index_data.get("schema_version", "")) != "1.0":
        raise ValueError(f"Unsupported schema_version: {index_data.get('schema_version')!r} (expected '1.0')")

    packages = index_data.get("packages", [])
    tools = index_data.get("tools", [])
    if not isinstance(packages, list) or not isinstance(tools, list):
        raise ValueError("'packages' and 'tools' must be JSON arrays")

    validate_section_schema(packages, "packages")
    validate_section_schema(tools, "tools")

    if args.stamp_checksums:
        root = args.local_root or "."
        for kind, items in (("packages", packages), ("tools", tools)):
            for item in items:
                subdir = str(item.get("subdir", "")).strip()
                pkg_dir = os.path.join(os.path.abspath(root), subdir.replace("/", os.sep)) if subdir else os.path.abspath(root)
                if not os.path.isdir(pkg_dir):
                    raise ValueError(f"Cannot stamp {kind} {item.get('name')}: missing dir {pkg_dir}")
                cs = compute_package_checksum(pkg_dir)
                item["checksum"] = cs
                print(f"  [STAMP] {kind[:-1]} {item.get('name')}@{item.get('version')} -> {cs}")
        index_data["updated_at"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        with open(args.index, "w", encoding="utf-8", newline="\n") as f:
            json.dump(index_data, f, indent=2)
            f.write("\n")
        return 0

    base_packages = {}
    base_tools = {}
    if args.base_index and os.path.isfile(args.base_index) and not args.all:
        with open(args.base_index, "r", encoding="utf-8") as bf:
            base_data = json.load(bf)
        for p in base_data.get("packages", []):
            base_packages[entry_key(p)] = p
        for t in base_data.get("tools", []):
            base_tools[entry_key(t)] = t

    fpc_exe = find_fpc(args.fpc)
    delsafec_exe = find_delsafec(args.delsafec)
    print(f"Verifying {args.index} (fpc={fpc_exe or 'not found'}, delsafec={delsafec_exe or 'not found'})...")

    checked = 0
    for kind, items, base_map in (("packages", packages, base_packages), ("tools", tools, base_tools)):
        for item in items:
            k = entry_key(item)
            if base_map and base_map.get(k) == item:
                continue
            verify_entry(item, kind, args.local_root, fpc_exe, delsafec_exe, args.skip_compile)
            checked += 1

    print(f"Verification complete: {checked} entry(ies) verified successfully.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        sys.exit(1)
