"""fw_proto_kit: the AXI4 kit descriptor, against a golden copy.

The golden is refreshed with FW_PROTO_REGEN=1 and reviewed in the diff."""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
GOLDEN = os.path.join(HERE, "golden", "axi4.kit.json")
SOURCES = ["src/core/fw_proto_axi4_defs_pkg.sv", "src/core/fw_proto_axi4_core_pkg.sv",
           "src/checker/axi4_checker.sv", "src/rules/fw_proto_axi4_rules_pkg.sv"]


def test_golden(tmp_path):
    out = str(tmp_path / "axi4.kit.json")
    env = dict(os.environ)
    env["PYTHONPATH"] = os.pathsep.join(
        [os.path.join(ROOT, "fw_proto", "python")] + [p for p in [env.get("PYTHONPATH")] if p])
    subprocess.run([sys.executable, "-m", "fw_proto_kit", "--root", ROOT, "--package", "fw-proto-axi",
                    "--rev", "GOLDEN", "-I", "fw_proto/src", "-I", "src/core", "-I", "src/rules",
                    "-o", out] + SOURCES, cwd=ROOT, env=env, check=True)
    with open(out) as fp:
        text = fp.read()
    kit = json.loads(text)
    assert kit["source"]["files"] == SOURCES
    if os.environ.get("FW_PROTO_REGEN"):
        with open(GOLDEN, "w") as fp:
            fp.write(text)
    with open(GOLDEN) as fp:
        assert text == fp.read(), "kit differs from %s (FW_PROTO_REGEN=1 to refresh)" % GOLDEN
