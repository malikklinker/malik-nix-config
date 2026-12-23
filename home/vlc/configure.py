"""Seed writable VLC preferences while preserving user-customized settings."""

import argparse
import os
from pathlib import Path
import re
import tempfile


KEY_LINE_RE = re.compile(r"^(\s*)(#?)\s*([A-Za-z0-9_-]+)=(.*)$")
SECTION_RE = re.compile(r"^\s*\[([^\]]+)\]\s*$")


def atomic_write(path: Path, content: str) -> None:
    """Write text atomically with user-only permissions."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        mode="w", encoding="utf-8", dir=path.parent, delete=False
    ) as file:
        os.chmod(file.name, 0o600)
        file.write(content)
        tmp_path = Path(file.name)
    tmp_path.replace(path)


def update_vlcrc(path: Path, font: str) -> None:
    """Merge default VLC settings and theme font into writable vlcrc."""
    sections: dict[str, dict[str, str]] = {
        "qt": {
            "qt-privacy-ask": "0",
            "qt-updates-notif": "0",
            "qt-bgcone": "0",
            "qt-video-autoresize": "0",
            "qt-name-in-title": "1",
            "qt-system-tray": "0",
            "qt-continue": "1",
            "qt-fs-controller": "1",
            "qt-fs-opacity": "0.82",
        },
        "core": {
            "one-instance": "1",
            "one-instance-when-started-from-file": "1",
            "metadata-network-access": "0",
            "mouse-hide-timeout": "1500",
            "video-title-show": "0",
            "aout": "pulse",
            "volume-step": "12.8",
        },
        "avcodec": {
            "avcodec-hw": "any",
        },
        "freetype": {
            "freetype-font": font,
            "freetype-rel-fontsize": "18",
            "freetype-color": "16777215",
            "freetype-outline-thickness": "2",
            "freetype-shadow-opacity": "140",
            "freetype-background-opacity": "0",
        },
    }
    always_sync = {"freetype-font"}
    key_to_value = {
        key: value for entries in sections.values() for key, value in entries.items()
    }

    lines = path.read_text(encoding="utf-8").splitlines() if path.exists() else []
    handled: set[str] = set()
    seen_sections: set[str] = set()
    output: list[str] = []
    current_section: str | None = None

    def flush_section(section: str | None) -> None:
        if section not in sections:
            return
        missing = [
            f"{key}={value}"
            for key, value in sections[section].items()
            if key not in handled
        ]
        if not missing:
            return
        # Insert before trailing blank lines of the section so spacing stays clean.
        trailing_blanks = 0
        while trailing_blanks < len(output) and output[-1 - trailing_blanks] == "":
            trailing_blanks += 1
        insert_at = len(output) - trailing_blanks
        output[insert_at:insert_at] = missing
        for key in sections[section]:
            handled.add(key)

    for line in lines:
        sec_match = SECTION_RE.match(line)
        if sec_match:
            flush_section(current_section)
            current_section = sec_match.group(1).strip()
            seen_sections.add(current_section)
            output.append(line)
            continue

        key_match = KEY_LINE_RE.match(line)
        if key_match:
            _, hash_mark, key, _ = key_match.groups()
            if key in key_to_value and key not in handled:
                handled.add(key)
                if hash_mark == "" and key not in always_sync:
                    output.append(line)
                else:
                    output.append(f"{key}={key_to_value[key]}")
                continue

        output.append(line)

    flush_section(current_section)

    for section, entries in sections.items():
        if section in seen_sections:
            continue
        remaining = [
            f"{key}={value}" for key, value in entries.items() if key not in handled
        ]
        if not remaining:
            continue
        if output and output[-1] != "":
            output.append("")
        output.append(f"[{section}]")
        output.extend(remaining)
        for key in entries:
            handled.add(key)

    atomic_write(path, "\n".join(output) + "\n")


def update_qt_interface_conf(path: Path) -> None:
    """Seed MainWindow defaults in vlc-qt-interface.conf without mangling QSettings values."""
    lines = path.read_text(encoding="utf-8").splitlines() if path.exists() else []
    in_main_window = False
    found_main_window = False
    has_status_bar = False
    insert_index: int | None = None

    for idx, line in enumerate(lines):
        sec_match = SECTION_RE.match(line)
        if sec_match:
            if in_main_window and insert_index is None:
                insert_index = idx
            section_name = sec_match.group(1).strip()
            in_main_window = section_name == "MainWindow"
            if in_main_window:
                found_main_window = True
            continue
        if in_main_window and re.match(r"^\s*status-bar-visible\s*=", line):
            has_status_bar = True

    if has_status_bar:
        return

    output = list(lines)
    if found_main_window:
        if insert_index is None:
            insert_index = len(output)
        while insert_index > 0 and output[insert_index - 1] == "":
            insert_index -= 1
        output.insert(insert_index, "status-bar-visible=false")
    else:
        if output and output[-1] != "":
            output.append("")
        output.extend(["[MainWindow]", "status-bar-visible=false"])

    atomic_write(path, "\n".join(output) + "\n")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--vlcrc", type=Path, required=True)
    parser.add_argument("--qt-conf", type=Path, required=True)
    parser.add_argument("--font", required=True)
    args = parser.parse_args()
    update_vlcrc(args.vlcrc, args.font)
    update_qt_interface_conf(args.qt_conf)


if __name__ == "__main__":
    main()
