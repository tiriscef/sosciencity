#!/usr/bin/env python3
"""Checks that the pure core (enums/, constants/, domain/) only depends inward.

Like an architecture test (NetArchTest in C#), run by the pre-commit hook:

- requires: every file may only require modules of its own layer or an inner one
  (enums < constants < domain). Never classes/, prototypes/ or anything else.
- Factorio API: no file in the core may use the runtime/data stage globals listed in
  FACTORIO_GLOBALS, except the known exceptions in ALLOWED_GLOBALS.
- Test files under tests/ whose first line is a comment with the tag [pure] follow the same
  rules and may require the core and tirislib. They are the tests that run without the game
  (e.g. in a standalone Lua), and this keeps them that way.

Usage: check_architecture.py [files...]   (no files: checks the whole core)
Exit code 1 if a rule is broken.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# layer -> the module prefixes its files may require
LAYERS = {
    "enums": {"enums"},
    "constants": {"enums", "constants"},
    "domain": {"enums", "constants", "domain"},
}
# what tests tagged with [pure] may require
PURE_TEST_REQUIRES = {"enums", "constants", "domain", "tirislib"}
PURE_TAG = re.compile(r"--.*\[pure\]")

# globals of the Factorio API (control and data stage) that the core must not touch
FACTORIO_GLOBALS = {
    "game", "script", "storage", "prototypes", "rendering", "defines", "remote", "commands",
    "rcon", "helpers", "settings", "mods", "data",
}

# known exceptions: file -> globals it may use, with the reason
ALLOWED_GLOBALS = {
    # AgeGroup.current_day reads game.tick
    "domain/groups/age-group.lua": {"game"},
    # its test compares with game.tick (stubbed in the testlab)
    "tests/controlstage/groups.lua": {"game"},
    # detects the companion mods in both stages (mods in the data stage, script.active_mods in control)
    "constants/companion-mods.lua": {"mods", "script"},
    # remove entries whose prototypes don't exist at control stage
    "constants/drinking-water.lua": {"prototypes"},
    "constants/food.lua": {"prototypes"},
}

LONG_BRACKET = re.compile(r"\[(=*)\[")
REQUIRE = re.compile(r"""\brequire\s*\(?\s*["']([^"']+)["']""")
IDENTIFIER = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
LOCAL_NAMES = re.compile(r"\blocal\s+(?:function\s+)?([A-Za-z_][A-Za-z0-9_\s,]*)")
PARAMETERS = re.compile(r"\bfunction\b[^(]*\(([^)]*)\)")
FOR_NAMES = re.compile(r"\bfor\s+([A-Za-z_][A-Za-z0-9_\s,]*?)\s*(?:=|\bin\b)")


def strip(source, keep_strings):
    """Replaces comments (and strings unless keep_strings) by spaces, keeping line numbers intact."""
    out = []
    i = 0
    n = len(source)

    def blank(text):
        return re.sub(r"[^\n]", " ", text)

    while i < n:
        c = source[i]
        if source.startswith("--", i):
            m = LONG_BRACKET.match(source, i + 2)
            if m:
                end = source.find("]" + m.group(1) + "]", m.end())
                end = n if end < 0 else end + len(m.group(1)) + 2
            else:
                end = source.find("\n", i)
                end = n if end < 0 else end
            out.append(blank(source[i:end]))
            i = end
        elif c in "\"'":
            j = i + 1
            while j < n and source[j] != c and source[j] != "\n":
                j += 2 if source[j] == "\\" else 1
            end = min(j + 1, n)
            out.append(source[i:end] if keep_strings else c + blank(source[i + 1:end - 1]) + c)
            i = end
        elif c == "[" and LONG_BRACKET.match(source, i):
            m = LONG_BRACKET.match(source, i)
            end = source.find("]" + m.group(1) + "]", m.end())
            end = n if end < 0 else end + len(m.group(1)) + 2
            out.append(source[i:end] if keep_strings else blank(source[i:end]))
            i = end
        else:
            out.append(c)
            i += 1

    return "".join(out)


def declared_names(code):
    """Names declared as locals, parameters or loop variables anywhere in the file. A global of the
    same name can't be told apart from them with a token scan, so those names are skipped."""
    names = set()
    for pattern in (LOCAL_NAMES, PARAMETERS, FOR_NAMES):
        for m in pattern.finditer(code):
            names.update(name.strip() for name in m.group(1).split(",") if name.strip())
    return names


def check_file(path):
    relative = path.relative_to(ROOT).as_posix()
    layer = relative.split("/")[0]
    allowed_layers = PURE_TEST_REQUIRES if layer == "tests" else LAYERS[layer]
    source = path.read_text(encoding="utf-8")
    problems = []

    with_strings = strip(source, keep_strings=True)
    for m in REQUIRE.finditer(with_strings):
        module = m.group(1)
        prefix = module.split(".")[0]
        if prefix not in allowed_layers:
            line = with_strings.count("\n", 0, m.start()) + 1
            problems.append(f"{relative}:{line}: requires '{module}' - {layer}/ may only require "
                            f"{', '.join(sorted(allowed_layers))}")

    code = strip(source, keep_strings=False)
    allowed = ALLOWED_GLOBALS.get(relative, set())
    candidates = FACTORIO_GLOBALS - declared_names(code)
    used_exceptions = set()
    for m in IDENTIFIER.finditer(code):
        name = m.group(0)
        if name not in candidates:
            continue
        before = code[:m.start()].rstrip()
        # a field (x.game, x:game) or a table key ({game = 1}) isn't the global
        if before.endswith((".", ":")) and not before.endswith(".."):
            continue
        after = code[m.end():].lstrip()
        if after.startswith("=") and not after.startswith("==") and before.endswith(("{", ",")):
            continue
        if name in allowed:
            used_exceptions.add(name)
            continue
        line = code.count("\n", 0, m.start()) + 1
        problems.append(f"{relative}:{line}: uses the Factorio global '{name}' - the core must not touch the game")

    for name in sorted(allowed - used_exceptions):
        problems.append(f"{relative}: doesn't use '{name}' anymore - remove the exception from ALLOWED_GLOBALS "
                        f"in hooks/check_architecture.py")

    return problems


def is_pure_test(path):
    with path.open(encoding="utf-8") as f:
        return PURE_TAG.match(f.readline()) is not None


def is_checked(path):
    if path.suffix != ".lua" or not path.exists():
        return False
    layer = path.relative_to(ROOT).parts[0]
    return layer in LAYERS or (layer == "tests" and is_pure_test(path))


def core_files():
    for layer in LAYERS:
        yield from sorted((ROOT / layer).rglob("*.lua"))
    yield from (path for path in sorted((ROOT / "tests").rglob("*.lua")) if is_pure_test(path))


def main(arguments):
    if arguments:
        files = [f for f in ((ROOT / a).resolve() for a in arguments) if is_checked(f)]
    else:
        files = list(core_files())

    problems = [problem for f in files for problem in check_file(f)]
    for problem in problems:
        print(problem)
    if problems:
        print("\nThe pure core (enums/, constants/, domain/) and the [pure] tests must only depend inward, "
              "see domain/CLAUDE.md.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
