"""fw_proto kit generator: `<proto>.kit.json` from a protocol core's annotations.

Protocol-agnostic. Reads the SV sources with pyslang, syntax only (no elaboration:
the bundle and type classes are generic), and collects:

- the bundle class (`fw_proto_bundle`, `fw_roles`, `fw_pin_fmt`) and its channel
  members (`fw_fwd` / `fw_rev`, type `fw_<hs>_ch #(t::<x>_t)`);
- the payload structs `<x>_t`: every member, `fw_opt` where given;
- facts: a checker statement with `fw_fact` (the first carrier of an id defines it,
  with `fw_channels`, `fw_spec`, `fw_binds`, `fw_fact_kind`; its statement is the
  first sentence of the comment above), and rule classes with `fw_facts`.

The descriptor format is fw-hdl-analysis's `kit.schema.json`.
"""
import re
from typing import Any

import pyslang as ps
from pyslang import driver as drv

SK = ps.syntax.SyntaxKind
_ATTR = re.compile(r'(\w+)\s*(?:=\s*"([^"]*)")?')
_SPEC_PFX = re.compile(r'^[A-Z]\d[\w.]*(\s*(,|/)\s*[A-Z]\d[\w.]*)*\s*:\s*')
_CHK = re.compile(r'_CHK_([MS])\b')


def _attrs(node) -> dict[str, str]:
    """Attributes of an AttributeInstance: name -> value ('' when no value)."""
    body = str(node).strip()
    body = body[body.index("(*") + 2: body.rindex("*)")]
    return {m.group(1): m.group(2) or "" for m in _ATTR.finditer(body)}


def _comment_above(text: str) -> str:
    """First sentence of the `//` block just above the first `(*` of `text`."""
    lines = text[: text.index("(*")].rstrip().split("\n")
    block = []
    for ln in reversed(lines):
        ln = ln.strip()
        if not ln.startswith("//"):
            break
        block.insert(0, ln.lstrip("/").strip())
    s = _SPEC_PFX.sub("", " ".join(block))
    m = re.match(r"(.*?\.)(\s|$)", s)
    s = m.group(1) if m else s
    return s[:1].upper() + s[1:]


_LINES: dict[str, list[str]] = {}


def _lines(path: str) -> list[str]:
    if path not in _LINES:
        with open(path) as fp:
            _LINES[path] = fp.read().split("\n")
    return _LINES[path]


def _parse(files: list[str], incdirs: list[str], defines: list[str]):
    d = drv.Driver()
    d.addStandardArgs()
    args = ["slang", "-Wnone", "--ignore-unknown-modules"]
    for i in incdirs:
        args += ["-I", i]
    for x in defines:
        args += ["-D", x]
    assert d.parseCommandLine(" ".join(args + files), drv.CommandLineOptions())
    assert d.processOptions()
    if not d.parseAllSources():
        raise RuntimeError("parse failed")
    return d  # the trees' text lives in the driver's source manager: keep it alive


def _walk(tree, kinds) -> list:
    out = []

    def v(n):
        if n.kind in kinds:
            out.append(n)
        return ps.ast.VisitAction.Advance
    tree.root.visit(v)
    return out


def generate(files: list[str], incdirs: list[str] = (), defines: list[str] = (),
             relto: str = "", source: dict[str, Any] | None = None,
             inherits: list[str] = ("rv",)) -> dict[str, Any]:
    """The kit descriptor for the one `fw_proto_bundle` class in `files`."""
    d = _parse(list(files), list(incdirs), list(defines))
    trees = d.syntaxTrees
    bundle, channels, structs = None, [], {}
    facts: dict[str, dict] = {}
    rules: list[tuple[str, list[str]]] = []

    def rel(path: str) -> str:
        return path[len(relto):].lstrip("/") if relto and path.startswith(relto) else path

    for tree in trees:
        sm = tree.sourceManager
        for ai in _walk(tree, {SK.AttributeInstance}):
            a, p = _attrs(ai), ai.parent
            if "fw_proto_bundle" in a and p.kind == SK.ClassDeclaration:
                bundle = a
                for item in p.items:
                    ia = {}
                    for x in getattr(item, "attributes", []):
                        ia.update(_attrs(x))
                    if "fw_fwd" not in ia and "fw_rev" not in ia:
                        continue
                    txt = re.sub(r"\(\*.*?\*\)", "", str(item)).strip()
                    m = re.match(r"fw_(\w+)_ch\s*#\(\s*(?:\w+::)?(\w+)\s*\)\s*(\w+)\s*;", txt)
                    channels.append({"name": m.group(3), "dir": "fwd" if "fw_fwd" in ia else "rev",
                                     "handshake": m.group(1), "_type": m.group(2)})
            elif "fw_fact" in a:
                fid = a["fw_fact"]
                path_abs = str(sm.getFullPath(ai.sourceRange.start.buffer))
                path = rel(path_abs)
                f = facts.get(fid)
                if f is None:
                    # macros are expanded in the tree: read the side from the source text
                    lc = sm.getLineNumber(ai.sourceRange.start) - 1
                    m = _CHK.search("\n".join(_lines(path_abs)[lc: lc + 8]))
                    f = facts[fid] = {"id": fid, "_chk": m.group(1) if m else "M",
                                      "channels": [c for c in a.get("fw_channels", "").split(",") if c],
                                      "stmt": _comment_above(str(p)), "spec": a.get("fw_spec"),
                                      "kind": a.get("fw_fact_kind") or None,
                                      "binds": a.get("fw_binds") or None, "carriers": []}
                ref = {"kind": "checker", "ref": f"{path}#{fid}"}
                if ref not in f["carriers"]:
                    f["carriers"].append(ref)
            elif "fw_facts" in a and p.kind == SK.ClassDeclaration:
                rules.append((p.name.valueText, [x.strip() for x in a["fw_facts"].split(",")]))
        for td in _walk(tree, {SK.TypedefDeclaration}):
            if td.type.kind not in (SK.StructType, SK.UnionType):
                continue
            fields = []
            for mem in td.type.members:
                ma = {}
                for x in mem.attributes:
                    ma.update(_attrs(x))
                for dcl in mem.declarators:
                    fd = {"name": dcl.name.valueText}
                    if ma.get("fw_opt"):
                        fd["opt"] = ma["fw_opt"]
                    fields.append(fd)
            structs.setdefault(td.name.valueText, fields)

    if bundle is None:
        raise RuntimeError("no class with (* fw_proto_bundle *)")
    roles = [r.strip() for r in bundle.get("fw_roles", "").split(",") if r.strip()]
    for c in channels:
        c["fields"] = structs.get(c.pop("_type"))
    for cls, ids in rules:
        for fid in ids:
            if fid not in facts:
                raise RuntimeError(f"{cls}: fw_facts names '{fid}', which no checker statement defines")
            facts[fid]["carriers"].append({"kind": "rule", "ref": cls})
    out_facts = []
    for f in facts.values():
        chk = f.pop("_chk")
        f["binds"] = f["binds"] or roles[0 if chk == "M" else 1 % len(roles)]
        out_facts.append({k: v for k, v in f.items() if v is not None})
    kit = {"kit": bundle["fw_proto_bundle"], "version": 1}
    if source:
        kit["source"] = source
    kit.update({"inherits": list(inherits), "roles": roles,
                "pin_fmt": [x.strip() for x in bundle.get("fw_pin_fmt", "{ch}{field}").split(",")],
                "channels": channels, "facts": out_facts})
    return kit
