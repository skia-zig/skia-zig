#!/usr/bin/env python3
"""Minimal, self-contained Skia fetch/build/upgrade tool for skia-zig.

Commands:
  check-updates                    List latest chrome/m* branches from Skia upstream.
  upgrade --milestone chrome/mNNN  Update skia.lock.json to the branch HEAD.
  fetch                            Clone/checkout pinned Skia commit & sync required deps.
  build [--profile release|debug] [--bridge-only]
                                   Build Skia + csrc bridge via GN/Ninja and write manifest.json.
  package --out <dir>              Bundle static libs, headers, and manifest.json for prebuilt use.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCK_FILE = ROOT / "skia.lock.json"
SKIA_DIR = ROOT / ".skia"
SKIA_SRC = SKIA_DIR / "src"
CSRC_DIR = ROOT / "csrc"

ROOT_HOOK_MARKER = "# === SKIA-ZIG BRIDGE HOOK ==="
ROOT_HOOK_SNIPPET = """
# === SKIA-ZIG BRIDGE HOOK ===
declare_args() {
  skia_zig_enable = false
}
if (skia_zig_enable) {
  group("skia_zig_all") {
    deps = [ "//bindings/skia_zig:skia_zig_c" ]
  }
}
"""

REQUIRED_EXTERNALS = [
    "third_party/externals/zlib",
    "third_party/externals/libpng",
    "third_party/externals/libjpeg-turbo",
    "third_party/externals/libwebp",
    "third_party/externals/wuffs",
    "third_party/externals/expat",
    "third_party/externals/icu",
    "third_party/externals/harfbuzz",
    "third_party/externals/freetype",
    "third_party/externals/brotli",
    "third_party/externals/partition_alloc",
]


def run(cmd: list[str], cwd: Path | None = None, env: dict[str, str] | None = None) -> None:
    print(f"+ {' '.join(cmd)}", flush=True)
    subprocess.run(cmd, cwd=cwd, env=env, check=True)


def run_capture(cmd: list[str], cwd: Path | None = None) -> str:
    return subprocess.check_output(cmd, cwd=cwd, text=True).strip()


def load_lock() -> dict:
    return json.loads(LOCK_FILE.read_text(encoding="utf-8"))


def save_lock(data: dict) -> None:
    LOCK_FILE.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def host_gn_target() -> tuple[str, str, str]:
    sys_name = platform.system().lower()
    machine = platform.machine().lower()
    gn_os = {"darwin": "mac", "linux": "linux", "windows": "win"}.get(sys_name, sys_name)
    if machine in ("arm64", "aarch64"):
        gn_cpu = "arm64"
        zig_arch = "aarch64"
    elif machine in ("x86_64", "amd64"):
        gn_cpu = "x64"
        zig_arch = "x86_64"
    else:
        gn_cpu = machine
        zig_arch = machine
    zig_os = {"mac": "macos", "linux": "linux", "win": "windows"}.get(gn_os, gn_os)
    return gn_os, gn_cpu, f"{zig_arch}-{zig_os}"


def cmd_check_updates(_args: argparse.Namespace) -> None:
    lock = load_lock()
    out = run_capture(["git", "ls-remote", "--heads", lock["skia"]["url"], "chrome/m*"])
    milestones: list[tuple[int, str, str]] = []
    for line in out.splitlines():
        sha, ref = line.split("\t")
        m = re.fullmatch(r"refs/heads/(chrome/m(\d+))", ref)
        if m:
            milestones.append((int(m.group(2)), m.group(1), sha))
    milestones.sort()
    print(f"Current pinned: {lock['skia']['milestone']} ({lock['skia']['commit'][:12]})")
    print("Latest upstream chrome milestones:")
    for _, name, sha in milestones[-10:]:
        marker = " <-- pinned" if name == lock["skia"]["milestone"] else ""
        print(f"  {name:12s} {sha}{marker}")


def cmd_upgrade(args: argparse.Namespace) -> None:
    lock = load_lock()
    ref = f"refs/heads/{args.milestone}"
    out = run_capture(["git", "ls-remote", lock["skia"]["url"], ref])
    if not out:
        sys.exit(f"error: milestone '{args.milestone}' not found on {lock['skia']['url']}")
    sha = out.splitlines()[0].split("\t")[0]
    lock["skia"]["milestone"] = args.milestone
    lock["skia"]["commit"] = sha
    save_lock(lock)
    print(f"Updated skia.lock.json -> {args.milestone} ({sha})")


def parse_skia_deps(deps_file: Path) -> dict[str, tuple[str, str]]:
    """Parse string entries in Skia's DEPS dict into {rel_path: (url, sha)}."""
    ns: dict = {}
    ns["Var"] = lambda k: ns.get("vars", {}).get(k, "")
    exec(deps_file.read_text(encoding="utf-8"), ns)
    result: dict[str, tuple[str, str]] = {}
    for rel, spec in ns.get("deps", {}).items():
        if isinstance(spec, str) and "@" in spec:
            url, sha = spec.rsplit("@", 1)
            result[rel] = (url, sha)
    return result


def sync_single_repo(rel_path: str, url: str, sha: str) -> None:
    dest = SKIA_SRC / rel_path
    if (dest / ".git").exists():
        try:
            cur = run_capture(["git", "rev-parse", "HEAD"], cwd=dest)
            if cur == sha:
                print(f"  [ok] {rel_path} ({sha[:10]})", flush=True)
                return
        except subprocess.CalledProcessError:
            pass
    elif dest.exists():
        shutil.rmtree(dest)

    dest.mkdir(parents=True, exist_ok=True)
    if not (dest / ".git").exists():
        subprocess.run(["git", "init", "-q"], cwd=dest, check=True)
        subprocess.run(["git", "remote", "add", "origin", url], cwd=dest, check=True)
    else:
        subprocess.run(["git", "remote", "set-url", "origin", url], cwd=dest, check=True)

    for attempt in range(1, 5):
        for lock_file in (dest / ".git").glob("*.lock"):
            lock_file.unlink(missing_ok=True)
        r = subprocess.run(
            ["git", "fetch", "--depth=1", "origin", sha],
            cwd=dest,
            capture_output=True,
            text=True,
        )
        if r.returncode == 0:
            subprocess.run(["git", "checkout", "-q", "--force", sha], cwd=dest, check=True)
            print(f"  [fetched] {rel_path} ({sha[:10]})", flush=True)
            return
        print(f"  [retry {attempt}/4] {rel_path}: {r.stderr.strip().splitlines()[-1] if r.stderr.strip() else 'failed'}", flush=True)
        time.sleep(1.5 * attempt)

    raise RuntimeError(f"Failed to fetch {rel_path} from {url}@{sha}")


def sync_required_deps(gn_os: str, features: dict) -> None:
    all_deps = parse_skia_deps(SKIA_SRC / "DEPS")
    wanted = list(REQUIRED_EXTERNALS)
    if gn_os in ("linux", "win") and features.get("gpu", False):
        wanted += [
            "third_party/externals/vulkan-headers",
            "third_party/externals/vulkanmemoryallocator",
            "third_party/externals/opengl-registry",
            "third_party/externals/egl-registry",
        ]

    tasks = [(rel, *all_deps[rel]) for rel in wanted if rel in all_deps]
    print(f"Syncing {len(tasks)} required Skia externals (shallow, 3-way parallel)...", flush=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        futs = [pool.submit(sync_single_repo, rel, url, sha) for rel, url, sha in tasks]
        for f in futs:
            f.result()


def ensure_skia_checkout(skip_deps: bool = False) -> dict:
    lock = load_lock()
    url = lock["skia"]["url"]
    commit = lock["skia"]["commit"]
    gn_os, _, _ = host_gn_target()
    SKIA_DIR.mkdir(parents=True, exist_ok=True)

    if not (SKIA_SRC / ".git").exists():
        SKIA_SRC.mkdir(parents=True, exist_ok=True)
        run(["git", "init"], cwd=SKIA_SRC)
        run(["git", "remote", "add", "origin", url], cwd=SKIA_SRC)

    current = ""
    try:
        current = run_capture(["git", "rev-parse", "HEAD"], cwd=SKIA_SRC)
    except subprocess.CalledProcessError:
        pass

    if current != commit:
        run(["git", "fetch", "--depth=1", "origin", commit], cwd=SKIA_SRC)
        run(["git", "checkout", "--force", commit], cwd=SKIA_SRC)

    gn_bin = SKIA_SRC / "bin" / "gn"
    if not gn_bin.exists():
        run([sys.executable, "bin/fetch-gn"], cwd=SKIA_SRC)

    if not skip_deps:
        sync_required_deps(gn_os, lock["features"])

    return lock


def ensure_bridge_mount() -> None:
    bindings_dir = SKIA_SRC / "bindings"
    bindings_dir.mkdir(parents=True, exist_ok=True)
    link_path = bindings_dir / "skia_zig"
    if link_path.is_symlink():
        if link_path.resolve() != CSRC_DIR.resolve():
            link_path.unlink()
            link_path.symlink_to(CSRC_DIR)
    elif link_path.exists():
        shutil.rmtree(link_path)
        link_path.symlink_to(CSRC_DIR)
    else:
        link_path.symlink_to(CSRC_DIR)

    root_gn = SKIA_SRC / "BUILD.gn"
    text = root_gn.read_text(encoding="utf-8")
    if ROOT_HOOK_MARKER not in text:
        root_gn.write_text(text.rstrip() + "\n" + ROOT_HOOK_SNIPPET, encoding="utf-8")


def gn_bool(v: bool) -> str:
    return "true" if v else "false"


def build_gn_args(lock: dict, profile: str, gn_os: str, gn_cpu: str) -> list[str]:
    feats = lock["features"]
    is_release = profile == "release"
    args = [
        f'target_os="{gn_os}"',
        f'target_cpu="{gn_cpu}"',
        f"is_official_build={gn_bool(is_release)}",
        f"is_debug={gn_bool(not is_release)}",
        "is_component_build=false",
        "skia_enable_tools=false",
        "skia_use_system_expat=false",
        "skia_use_system_icu=false",
        "skia_use_system_harfbuzz=false",
        "skia_use_system_libjpeg_turbo=false",
        "skia_use_system_libpng=false",
        "skia_use_system_libwebp=false",
        "skia_use_system_zlib=false",
        f"skia_use_libpng_decode={gn_bool(feats['codecs'])}",
        f"skia_use_libpng_encode={gn_bool(feats['codecs'])}",
        f"skia_use_libjpeg_turbo_decode={gn_bool(feats['codecs'])}",
        f"skia_use_libjpeg_turbo_encode={gn_bool(feats['codecs'])}",
        f"skia_use_libwebp_decode={gn_bool(feats['codecs'])}",
        f"skia_use_libwebp_encode={gn_bool(feats['codecs'])}",
        "skia_use_wuffs=true",
        "skia_use_zlib=true",
        "skia_use_dng_sdk=false",
        "skia_use_piex=false",
        f"skia_enable_pdf={gn_bool(feats['pdf'])}",
        f"skia_enable_svg={gn_bool(feats['svg'])}",
        f"skia_use_expat={gn_bool(feats['svg'])}",
        f"skia_use_icu={gn_bool(feats['paragraph'])}",
        f"skia_use_harfbuzz={gn_bool(feats['paragraph'])}",
        f"skia_enable_skunicode={gn_bool(feats['paragraph'])}",
        f"skia_enable_skshaper={gn_bool(feats['paragraph'])}",
        f"skia_enable_skparagraph={gn_bool(feats['paragraph'])}",
        f"skia_enable_skottie={gn_bool(feats['skottie'])}",
        f"skia_enable_ganesh={gn_bool(feats['gpu'])}",
        f"skia_enable_graphite={gn_bool(feats.get('graphite', False))}",
        f"skia_enable_precompile={gn_bool(feats.get('graphite', False))}",
        "skia_zig_enable=true",
        'extra_cflags_cc=["-std=c++20","-fno-exceptions","-fno-rtti"]',
    ]

    if gn_os == "mac":
        args += [
            "skia_use_fonthost_mac=true",
            "skia_use_freetype=false",
            f"skia_use_metal={gn_bool(feats['gpu'])}",
            "skia_use_gl=false",
            "skia_use_vulkan=false",
            "skia_use_icu4x=false",
            "skia_use_client_icu=false",
            "skia_use_libgrapheme=false",
        ]
    elif gn_os == "linux":
        args += [
            "skia_use_freetype=true",
            "skia_enable_fontmgr_custom_empty=true",
            "skia_enable_fontmgr_custom_directory=true",
            "skia_use_fontconfig=true",
            f"skia_use_gl={gn_bool(feats['gpu'])}",
            f"skia_use_vulkan={gn_bool(feats['gpu'])}",
        ]
        if shutil.which("clang") and shutil.which("clang++"):
            args += ['cc="clang"', 'cxx="clang++"']
    elif gn_os == "win":
        args += [
            "skia_use_directwrite=true",
            f"skia_use_vulkan={gn_bool(feats['gpu'])}",
        ]

    return args


def collect_link_closure(gn_bin: Path, out_dir: Path, gn_os: str) -> dict:
    archives = sorted(p.name for p in out_dir.glob("*.a"))

    def sort_key(name: str) -> tuple[int, str]:
        if name == "libskia_zig_c.a":
            return (0, name)
        if name in ("libskottie.a", "libsvg.a", "libskparagraph.a"):
            return (1, name)
        if name in ("libsksg.a", "libskresources.a", "libskshaper.a", "libjsonreader.a"):
            return (2, name)
        if name == "libskunicode_icu.a":
            return (3, name)
        if name.startswith("libskunicode"):
            return (4, name)
        if name in ("libpathops.a", "libskia.a"):
            return (5, name)
        return (6, name)

    archives.sort(key=sort_key)

    frameworks: set[str] = set()
    sys_libs: set[str] = set()
    args_gn = (out_dir / "args.gn").read_text(encoding="utf-8")
    if gn_os == "mac":
        frameworks.update([
            "ApplicationServices",
            "CoreFoundation",
            "CoreGraphics",
            "CoreText",
            "CoreServices",
            "Foundation",
            "AppKit",
        ])
        if re.search(r"skia_use_metal\s*=\s*true", args_gn):
            frameworks.update(["Metal", "QuartzCore", "IOSurface"])
    elif gn_os == "linux":
        sys_libs.update(["pthread", "dl", "m", "fontconfig", "freetype"])
        if re.search(r"skia_use_gl\s*=\s*true", args_gn):
            sys_libs.add("GL")

    return {
        "archives": archives,
        "frameworks": sorted(frameworks),
        "system_libraries": sorted(sys_libs),
    }


def cmd_fetch(args: argparse.Namespace) -> None:
    ensure_skia_checkout(skip_deps=args.skip_deps)
    print(f"Skia checkout & required externals ready at {SKIA_SRC}")


def cmd_build(args: argparse.Namespace) -> None:
    lock = ensure_skia_checkout(skip_deps=args.skip_deps)
    ensure_bridge_mount()

    gn_os, gn_cpu, target_triple = host_gn_target()
    out_dir = SKIA_DIR / "out" / f"{target_triple}-{args.profile}"
    out_dir.mkdir(parents=True, exist_ok=True)
    gn_bin = SKIA_SRC / "bin" / "gn"

    if not args.bridge_only or not (out_dir / "build.ninja").exists():
        gn_args = build_gn_args(lock, args.profile, gn_os, gn_cpu)
        run(
            [str(gn_bin), "gen", str(out_dir), f"--args={' '.join(gn_args)}"],
            cwd=SKIA_SRC,
        )

    ninja = shutil.which("ninja") or "ninja"
    jobs = args.jobs or os.cpu_count() or 4
    run([ninja, "-C", str(out_dir), f"-j{jobs}", "skia_zig_all"], cwd=SKIA_SRC)

    closure = collect_link_closure(gn_bin, out_dir, gn_os)
    manifest = {
        "skia_milestone": lock["skia"]["milestone"],
        "skia_commit": lock["skia"]["commit"],
        "abi_major": lock["abi"]["major"],
        "abi_minor": lock["abi"]["minor"],
        "target": target_triple,
        "profile": args.profile,
        "features": lock["features"],
        "archives": closure["archives"],
        "frameworks": closure["frameworks"],
        "system_libraries": closure["system_libraries"],
    }
    manifest_path = out_dir / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Built successfully. Manifest: {manifest_path}")
    print(f"Archives ({len(closure['archives'])}): {', '.join(closure['archives'])}")


def cmd_package(args: argparse.Namespace) -> None:
    _, _, target_triple = host_gn_target()
    out_dir = SKIA_DIR / "out" / f"{target_triple}-{args.profile}"
    manifest_path = out_dir / "manifest.json"
    if not manifest_path.exists():
        sys.exit(f"error: {manifest_path} not found; run `python3 scripts/skia.py build` first")
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    dest = Path(args.out).resolve()
    dest.mkdir(parents=True, exist_ok=True)
    for archive in manifest["archives"]:
        shutil.copy2(out_dir / archive, dest / archive)
    shutil.copy2(manifest_path, dest / "manifest.json")
    inc_dest = dest / "include"
    inc_dest.mkdir(exist_ok=True)
    for header in (CSRC_DIR / "include").glob("*.h"):
        shutil.copy2(header, inc_dest / header.name)
    print(f"Packaged prebuilt Skia artifacts to {dest}")


def main() -> None:
    parser = argparse.ArgumentParser(description="skia-zig Skia build & upgrade tool")
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("check-updates", help="List latest upstream Chrome Skia milestones")

    p_up = sub.add_parser("upgrade", help="Update skia.lock.json to a milestone branch HEAD")
    p_up.add_argument("--milestone", required=True, help="e.g. chrome/m157")

    p_fetch = sub.add_parser("fetch", help="Fetch pinned Skia checkout and sync required deps")
    p_fetch.add_argument("--skip-deps", action="store_true")

    p_build = sub.add_parser("build", help="Build Skia + C bridge via GN/Ninja")
    p_build.add_argument("--profile", choices=["release", "debug"], default="release")
    p_build.add_argument("--skip-deps", action="store_true")
    p_build.add_argument("--bridge-only", action="store_true", help="Skip gn gen and rebuild bridge incrementally")
    p_build.add_argument("-j", "--jobs", type=int, default=0)

    p_pkg = sub.add_parser("package", help="Export prebuilt static libs + manifest.json")
    p_pkg.add_argument("--profile", choices=["release", "debug"], default="release")
    p_pkg.add_argument("--out", required=True)

    args = parser.parse_args()
    {
        "check-updates": cmd_check_updates,
        "upgrade": cmd_upgrade,
        "fetch": cmd_fetch,
        "build": cmd_build,
        "package": cmd_package,
    }[args.command](args)


if __name__ == "__main__":
    main()
