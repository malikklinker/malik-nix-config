"""Exercise the patched Helix in a real terminal: python3 this_file /path/to/hx."""

import fcntl
import os
import pty
import select
import signal
import struct
import subprocess
import sys
import tempfile
import termios
import time
from pathlib import Path


class Editor:
    def __init__(self, executable, directory, files, enabled=True):
        self.directory = directory
        config = directory / "config.toml"
        config.write_text("[editor]\nauto-reload = " + str(enabled).lower() + "\n")
        self.master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 32, 120, 0, 0))
        env = dict(os.environ, TERM="xterm-256color")
        self.process = subprocess.Popen(
            [
                executable,
                "-c",
                str(config),
                "--log",
                str(directory / "helix.log"),
                *map(str, files),
            ],
            stdin=slave,
            stdout=slave,
            stderr=slave,
            env=env,
            start_new_session=True,
        )
        os.close(slave)
        self.output = b""
        self.pump(1)
        os.write(self.master, b"\x1b[1;1R")
        self.pump(1)
        assert self.process.poll() is None, self.output.decode(errors="replace")

    def pump(self, seconds):
        end = time.monotonic() + seconds
        while time.monotonic() < end:
            if select.select([self.master], [], [], min(0.05, end - time.monotonic()))[
                0
            ]:
                try:
                    self.output += os.read(self.master, 65536)
                except OSError:
                    break

    def keys(self, keys):
        os.write(self.master, keys.encode())
        self.pump(0.6)

    def contents(self):
        snapshot = self.directory / "snapshot.txt"
        self.keys(f":write! {snapshot}\r")
        deadline = time.monotonic() + 5
        while not snapshot.exists() and time.monotonic() < deadline:
            self.pump(0.1)
        assert snapshot.exists(), self.output[-2000:].decode(errors="replace")
        return snapshot.read_text()

    def close(self):
        self.process.send_signal(signal.SIGTERM)
        self.pump(0.5)
        try:
            self.process.wait(timeout=2)
        except subprocess.TimeoutExpired:
            self.process.kill()
            self.process.wait(timeout=2)
        os.close(self.master)


def scenario(executable, name, run, enabled=True, second=False):
    with tempfile.TemporaryDirectory(prefix="helix-auto-reload-") as temp:
        directory = Path(temp)
        source = directory / "source.txt"
        source.write_text("first\nsecond\nthird\n")
        files = [source]
        if second:
            other = directory / "other.txt"
            other.write_text("other buffer\n")
            files.append(other)
        editor = Editor(executable, directory, files, enabled)
        try:
            run(editor, source)
            assert editor.process.poll() is None
        finally:
            editor.close()
        print("PASS:", name, flush=True)


def external_write(editor, source):
    source.write_text("external contents\n")
    editor.pump(2.2)
    assert editor.contents() == "external contents\n"


def atomic_replace(editor, source):
    replacement = source.with_suffix(".new")
    replacement.write_text("atomic replacement\n")
    replacement.replace(source)
    editor.pump(2.2)
    assert editor.contents() == "atomic replacement\n"


def unsaved_edits(editor, source):
    editor.keys("iLOCAL-\x1b")
    source.write_text("external contents\n")
    editor.pump(2.2)
    assert editor.contents() == "LOCAL-first\nsecond\nthird\n"
    assert source.read_text() == "external contents\n"


def undo_reload(editor, source):
    source.write_text("external contents\n")
    editor.pump(2.2)
    editor.keys("u")
    editor.pump(2.2)
    assert editor.contents() == "first\nsecond\nthird\n"


def cursor_position(editor, source):
    editor.keys("2j")
    source.write_text("first\nsecond\nthird\nfourth\n")
    editor.pump(2.2)
    editor.keys("iHERE-\x1b")
    assert editor.contents() == "first\nsecond\nHERE-third\nfourth\n"


def deleted_then_recreated(editor, source):
    source.unlink()
    editor.pump(1.2)
    assert editor.process.poll() is None
    source.write_text("recreated\n")
    editor.pump(2.2)
    assert editor.contents() == "recreated\n"


def inactive_buffer(editor, source):
    editor.keys(f":open {source.with_name('other.txt')}\r")
    source.write_text("updated inactive buffer\n")
    editor.pump(2.2)
    editor.keys(f":open {source}\r")
    actual = editor.contents()
    assert actual == "updated inactive buffer\n", repr(actual)


def disabled(editor, source):
    source.write_text("external contents\n")
    editor.pump(2.2)
    assert editor.contents() == "first\nsecond\nthird\n"


if __name__ == "__main__":
    executable = str(Path(sys.argv[1]).resolve())
    for name, run in [
        ("external write reloads without a keypress", external_write),
        ("atomic replacement reloads", atomic_replace),
        ("unsaved edits are preserved", unsaved_edits),
        ("reload is undoable and stays undone", undo_reload),
        ("cursor position is preserved", cursor_position),
        ("deleted files survive and recreation reloads", deleted_then_recreated),
    ]:
        scenario(executable, name, run)
    scenario(executable, "inactive buffers reload", inactive_buffer, second=True)
    scenario(executable, "auto-reload can be disabled", disabled, enabled=False)
