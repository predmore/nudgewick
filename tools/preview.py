"""Draws the screens of the game in preview/, by playing it. Part of ./build.sh test."""
import pathlib, sys, tempfile
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "tests"))
from app import App, ROOT
from PySide6.QtCore import Q_ARG, QMetaObject

OUT = ROOT / "preview"
a = App(tempfile.mkdtemp())


def go(*steps):
    QMetaObject.invokeMethod(a.root, "show", Q_ARG("QVariant", [{"screen": "home"}, *steps]))
    a.settle()


def play(tier, level, moves=None):
    """Solves a puzzle, or makes some moves of it, without the help of hints: the app's own solver tells the way."""
    go({"screen": "play", "tier": tier, "level": level})
    page = a.find("play")
    while not page.property("won") and moves != 0:
        a.press("hint")
        hint = a.js(page, "hint")
        QMetaObject.invokeMethod(page, "forget")
        a.press(f"block-{int(hint['index'])}")
        for _ in range(12):
            if page.property("won") or int(a.game()["at"][int(hint["index"])]) == int(hint["to"]): break
            a.press(f"block-{int(hint['index'])}")
        if moves: moves -= 1


def blocks(i):
    """Taps block i; true when it cannot move, and so pulls a face."""
    before = list(a.game()["at"]); a.press(f"block-{i}")
    if list(a.game()["at"]) == before: return True
    a.press("undo"); return False


def person(name):
    go({"screen": "people"})
    a.press("add")
    for c in name: a.press("key-" + c.upper())
    a.press("save")


a.shot(OUT / "first.png")
go({"screen": "people"}); a.press("rename-p1")
for _ in range(8): a.press("key-erase")
a.press("key-shift")
for c in "BEN": a.press("key-" + c)
a.press("save")
for level in (1, 2, 3, 5): play(1, level)
play(2, 1)
person("Ada")
for level in range(1, 9): play(1, level)
for level in (1, 2, 3): play(2, level)
play(3, 1); a.shot(OUT / "solved.png")
go({"screen": "levels", "tier": 1, "page": 0}); a.shot(OUT / "levels.png")
play(4, 7, 3); a.shot(OUT / "expert.png")
play(3, 3, 5); a.shot(OUT / "play.png")
next(i for i in range(len(a.puzzle()["pieces"])) if blocks(i))      # the first block that cannot move
a.shot(OUT / "blocked.png")
a.press("hint"); a.shot(OUT / "hint.png")
a.press("restart"); a.shot(OUT / "asking.png"); a.press("cancel")
go({"screen": "people"}); a.shot(OUT / "people.png"); a.press("add"); a.press("key-C"); a.shot(OUT / "name.png")
go({"screen": "help"}); a.shot(OUT / "help.png")
go({"screen": "levels", "tier": 3, "page": -1}); a.press("jump"); a.press("key-1"); a.press("key-2"); a.shot(OUT / "jump.png")
go(); a.shot(OUT / "home.png")
a.view.resize(2160, 1620); go(); a.shot(OUT / "home-wide.png"); a.press("continue"); a.shot(OUT / "play-wide.png")
play(2, 4); a.shot(OUT / "solved-wide.png")
a.view.resize(600, 800); go(); a.shot(OUT / "home-window.png"); a.press("continue"); a.shot(OUT / "play-window.png")
