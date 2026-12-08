"""fw_proto_kit: the AXI4 and AXI4-Lite kit descriptors, against golden copies.

The golden is refreshed with FW_PROTO_REGEN=1 and reviewed in the diff."""
import json
import os
import subprocess
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
KITS = {
    "axi4": ["src/core/fw_proto_axi4_defs_pkg.sv", "src/core/fw_proto_axi4_core_pkg.sv",
             "src/checker/axi4_checker.sv", "src/rules/fw_proto_axi4_rules_pkg.sv"],
    "axi4l": ["src/core/fw_proto_axi4l_defs_pkg.sv", "src/core/fw_proto_axi4l_core_pkg.sv",
              "src/checker/axi4l_checker.sv"],
    "axi4s": ["src/core/fw_proto_axi4s_defs_pkg.sv", "src/core/fw_proto_axi4s_core_pkg.sv",
              "src/checker/axi4s_checker.sv"],
}


@pytest.mark.parametrize("name", sorted(KITS))
def test_golden(tmp_path, name):
    sources = KITS[name]
    golden = os.path.join(HERE, "golden", name + ".kit.json")
    out = str(tmp_path / (name + ".kit.json"))
    env = dict(os.environ)
    env["PYTHONPATH"] = os.pathsep.join(
        [os.path.join(ROOT, "fw_proto", "python")] + [p for p in [env.get("PYTHONPATH")] if p])
    subprocess.run([sys.executable, "-m", "fw_proto_kit", "--root", ROOT, "--package", "fw-proto-axi",
                    "--rev", "GOLDEN", "-I", "fw_proto/src", "-I", "src/core", "-I", "src/rules",
                    "-o", out] + sources, cwd=ROOT, env=env, check=True)
    with open(out) as fp:
        text = fp.read()
    kit = json.loads(text)
    assert kit["source"]["files"] == sources
    if os.environ.get("FW_PROTO_REGEN"):
        with open(golden, "w") as fp:
            fp.write(text)
    with open(golden) as fp:
        assert text == fp.read(), "kit differs from %s (FW_PROTO_REGEN=1 to refresh)" % golden
