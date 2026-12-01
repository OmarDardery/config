#!/usr/bin/env python3
"""Ensure Xournal++ maps stylus barrel buttons to eraser/hand when unset."""

from __future__ import annotations

import os
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

DEFAULTS: tuple[tuple[str, str, dict[str, str]], ...] = (
    ("eraser", "eraser", {"eraserMode": "none"}),
    ("stylus", "eraser", {"eraserMode": "none"}),
    ("stylus2", "hand", {}),
)


def find_named_child(parent: ET.Element, tag: str, name: str) -> ET.Element | None:
    for child in parent:
        if child.tag == tag and child.attrib.get("name") == name:
            return child
    return None


def set_string_attr(parent: ET.Element, name: str, value: str) -> bool:
    elem = find_named_child(parent, "attribute", name)
    if elem is None:
        ET.SubElement(parent, "attribute", {"name": name, "type": "string", "value": value})
        return True
    if elem.attrib.get("type") != "string" or elem.attrib.get("value") != value:
        elem.attrib["type"] = "string"
        elem.attrib["value"] = value
        return True
    return False


def ensure_button_defaults(root: ET.Element) -> bool:
    changed = False
    button_config = find_named_child(root, "data", "buttonConfig")
    if button_config is None:
        button_config = ET.SubElement(root, "data", {"name": "buttonConfig"})
        changed = True

    for button_name, default_tool, extra_attrs in DEFAULTS:
        entry = find_named_child(button_config, "data", button_name)
        if entry is None:
            entry = ET.SubElement(button_config, "data", {"name": button_name})
            changed = True

        tool_attr = find_named_child(entry, "attribute", "tool")
        current_tool = tool_attr.attrib.get("value") if tool_attr is not None else None
        if current_tool in (None, "", "none"):
            if set_string_attr(entry, "tool", default_tool):
                changed = True
            for attr_name, attr_value in extra_attrs.items():
                if find_named_child(entry, "attribute", attr_name) is None:
                    set_string_attr(entry, attr_name, attr_value)
                    changed = True

    return changed


def write_xml_atomic(tree: ET.ElementTree, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(tree, space="  ")
    fd, tmp_name = tempfile.mkstemp(prefix=".settings-", suffix=".xml", dir=path.parent)
    try:
        with os.fdopen(fd, "wb") as handle:
            tree.write(handle, encoding="UTF-8", xml_declaration=True)
            handle.write(b"\n")
        os.replace(tmp_name, path)
    except Exception:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        sys.stderr.write(f"usage: {argv[0]} <xournalpp-settings.xml>\n")
        return 2

    settings_path = Path(argv[1])
    created = not settings_path.exists()
    if created:
        root = ET.Element("settings")
        tree = ET.ElementTree(root)
    else:
        try:
            tree = ET.parse(settings_path)
        except ET.ParseError as exc:
            sys.stderr.write(f"xournalpp-tablet-buttons: skipping invalid XML ({exc})\n")
            return 0
        root = tree.getroot()
        if root.tag != "settings":
            sys.stderr.write(f"xournalpp-tablet-buttons: unexpected root <{root.tag}>, skipping\n")
            return 0

    changed = ensure_button_defaults(root)
    if created or changed:
        write_xml_atomic(tree, settings_path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
