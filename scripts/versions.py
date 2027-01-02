"""Read release metadata from package.blood and check tracked mirrors."""
import argparse
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
VERSION = r"(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)"


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


def require(ok, reason):
    if not ok:
        raise SystemExit(f"versions: {reason}")


def field(name):
    values = re.findall(rf'^\s*{name}: "({VERSION})"\s*$', read("package.blood"), re.M)
    require(len(values) == 1, f"expected one stable {name} in package.blood")
    return values[0]


def mirrors(version, blood, sync):
    patterns = {
        "main.blood": [(r'(?<=^priv const VERSION: str = ")' + VERSION + r'(?="$)', version)],
        "README.md": [(r"(?<=Use Blood )" + VERSION, blood)],
        "README.zh-CN.md": [(r"(?<=使用 Blood )" + VERSION, blood)],
        "docs/usage.md": [(r"(?<=Blood )" + VERSION + r"(?= needs a manifest entry)", blood)],
        "docs/install.md": [
            (r"(?<=archive=reblood-)" + VERSION, version),
            (r"(?<=Apple Silicon Mac with v)" + VERSION, version),
            (r"(?<=Blood )" + VERSION, blood),
            (r"(?<=anomalyco/blood/releases/tag/v)" + VERSION, blood),
            (r"(?<=anomalyco/blood/blob/v)" + VERSION, blood),
        ],
    }
    updates = {}
    for name, rules in patterns.items():
        original = text = read(name)
        for pattern, value in rules:
            text, count = re.subn(pattern, value, text, flags=re.M)
            require(count, f"missing version reference in {name}")
        if text != original:
            updates[name] = text
    if sync:
        for name, text in updates.items():
            (ROOT / name).write_text(text, encoding="utf-8")
    else:
        require(not updates, f"run scripts/versions.py --sync for {', '.join(updates)}")


def check(version, blood, tag):
    manifest = read("package.blood")
    lock = read("package.lock")
    for dep in re.findall(r'Dep \{ name: "([^"]+)", source: \.Blood', manifest):
        blocks = [b for b in lock.split("LockedDep {")[1:] if f'name: "{dep}"' in b]
        require(len(blocks) == 1 and f'ref: "refs/tags/v{blood}"' in blocks[0], f"stale lock for {dep}")
    require(read("install.sh").splitlines().count("release_version=") == 1, "installer version placeholder")
    installer = subprocess.check_output(["sh", "scripts/release-installer.sh", version], cwd=ROOT, text=True)
    require(installer == read("install.sh").replace("release_version=\n", f"release_version={version}\n"),
            "installer pin differs from manifest")
    if tag is not None:
        require(tag == f"v{version}", f"expected v{version}, got {tag}")
        header = f"## [{version}](https://github.com/Chanzhaoyu/reblood/releases/tag/{tag})"
        require(header in read("CHANGELOG.md").splitlines(), "missing changelog entry")
    print(f"ReBlood {version} / Blood {blood}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--sync", action="store_true")
    mode.add_argument("--field", choices=["version", "toolchain"])
    mode.add_argument("--tag")
    args = parser.parse_args()
    if args.field:
        print(field(args.field))
    else:
        version, blood = field("version"), field("toolchain")
        mirrors(version, blood, args.sync)
        check(version, blood, args.tag)
