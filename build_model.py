#!/usr/bin/env python3
"""Builds CombatTool.rbxmx from src/ with no dependencies.

Run:  python3 build_model.py
(Rojo users can run `rojo build -o CombatTool.rbxm` instead.)
"""
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).parent
SRC = ROOT / "src"

TOOL_NAME = "CombatTool"
TOOL_TIP = "Click to attack, hold F to block"

SCRIPTS = [
    ("ModuleScript", "Config", "Config.luau"),
    ("LocalScript", "Client", "Client.client.luau"),
    ("Script", "Server", "Server.server.luau"),
]


def script_item(class_name, name, filename, ref):
    source = (SRC / filename).read_text(encoding="utf-8")
    if "]]>" in source:
        raise SystemExit(f"{filename} contains ']]>', which can't go inside CDATA")
    return (
        f'\t\t<Item class="{class_name}" referent="{ref}">\n'
        f"\t\t\t<Properties>\n"
        f'\t\t\t\t<string name="Name">{escape(name)}</string>\n'
        f'\t\t\t\t<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>\n'
        f"\t\t\t</Properties>\n"
        f"\t\t</Item>\n"
    )


def build():
    items = "".join(
        script_item(cls, name, fn, f"RBX{i + 1}") for i, (cls, name, fn) in enumerate(SCRIPTS)
    )
    remote_ref = f"RBX{len(SCRIPTS) + 1}"
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
        '\t<Item class="Tool" referent="RBX0">\n'
        "\t\t<Properties>\n"
        f'\t\t\t<string name="Name">{escape(TOOL_NAME)}</string>\n'
        '\t\t\t<bool name="RequiresHandle">false</bool>\n'
        '\t\t\t<bool name="CanBeDropped">false</bool>\n'
        f'\t\t\t<string name="ToolTip">{escape(TOOL_TIP)}</string>\n'
        "\t\t</Properties>\n"
        f"{items}"
        f'\t\t<Item class="RemoteEvent" referent="{remote_ref}">\n'
        "\t\t\t<Properties>\n"
        '\t\t\t\t<string name="Name">Remote</string>\n'
        "\t\t\t</Properties>\n"
        "\t\t</Item>\n"
        "\t</Item>\n"
        "</roblox>\n"
    )
    out = ROOT / f"{TOOL_NAME}.rbxmx"
    out.write_text(xml, encoding="utf-8")
    print(f"Wrote {out.name}")


if __name__ == "__main__":
    build()
