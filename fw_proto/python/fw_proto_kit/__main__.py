"""python -m fw_proto_kit [-I dir]... [-D x]... [--root R] [--package P --rev REV] -o out.kit.json files..."""
import argparse
import json
import os
import subprocess

from . import generate


def main(argv=None):
    ap = argparse.ArgumentParser(prog="fw_proto_kit", description=__doc__)
    ap.add_argument("files", nargs="+")
    ap.add_argument("-I", dest="incdirs", action="append", default=[])
    ap.add_argument("-D", dest="defines", action="append", default=[])
    ap.add_argument("--root", default="", help="package root: file paths in the descriptor are relative to it")
    ap.add_argument("--package", help="source.package (with --rev, or the git rev of --root)")
    ap.add_argument("--rev")
    ap.add_argument("-o", "--out", required=True)
    a = ap.parse_args(argv)
    root = os.path.abspath(a.root) if a.root else ""
    files = [os.path.abspath(f) for f in a.files]
    source = None
    if a.package:
        rev = a.rev or subprocess.run(["git", "-C", root or ".", "rev-parse", "--short", "HEAD"],
                                      capture_output=True, text=True, check=True).stdout.strip()
        source = {"package": a.package, "rev": rev,
                  "files": [f[len(root):].lstrip("/") if root else f for f in files]}
    kit = generate(files, a.incdirs, a.defines, relto=root, source=source)
    with open(a.out, "w") as fp:
        json.dump(kit, fp, indent=1)
        fp.write("\n")


if __name__ == "__main__":
    main()
