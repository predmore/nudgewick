"""Plays the packaged app without a screen: mouse and touch, restarts, broken files, all screens in many sizes.
Run through ./build.sh test.   python tests/test_ui.py list   names the tests, so that they can run side by side;
python tests/test_ui.py UiTest.test_name   runs one."""
import json, pathlib, random, re, shutil, subprocess, sys, tempfile, time, unittest
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from app import App, ROOT, warnings
from PySide6.QtCore import Q_ARG, QMetaObject, QObject, QPointF, QRectF, QSettings, QUrl
from PySide6.QtGui import QImage
from PySide6.QtQml import QQmlComponent, QQmlEngine
from PySide6.QtTest import QTest

LOCKED = json.loads((ROOT / "tests/puzzles.json").read_text())
BOOK = dict(re.findall(r'"(\d-\d+)": "([^"]+)"', (ROOT / "ui/Book.js").read_text()))
def Engine(tier, level): return BOOK[f"{tier}-{level}"]
SLOPPY = [(3, 6), (4, 5), (5, 12), (4, 9), (3, 10)]        # Easy 2 in the fewest moves but for one slide too far
SIZES = [(1620, 2160), (2160, 1620), (1200, 1600), (1000, 1000), (810, 1080), (1080, 810), (700, 1400), (540, 720), (720, 540), (400, 533)]


class UiTest(unittest.TestCase):
    def setUp(self):
        self.folder = pathlib.Path(tempfile.mkdtemp())
        self.app = None
        warnings.clear()

    def tearDown(self):
        if self.app: self.app.close()
        shutil.rmtree(self.folder, ignore_errors=True)
        self.assertEqual([w for w in warnings if "font family aliases" not in w], [])

    def start(self, *size):
        if self.app: self.app.close()
        self.app = App(self.folder, *size)
        return self.app

    def go(self, *steps):
        QMetaObject.invokeMethod(self.app.root, "show", Q_ARG("QVariant", [{"screen": "home"}, *steps])); self.app.settle()

    def play(self, tier, level): self.go({"screen": "play", "tier": tier, "level": level})

    def hint(self):
        """Asks for a hint and follows it with a tap on the marked block."""
        a = self.app
        if not self.page("hint"): a.press("hint")
        hint = self.page("hint")
        a.press(f"block-{int(hint['index'])}")

    def solve(self):
        n = 0
        while not self.app.find("play").property("won"): self.hint(); n += 1
        return n

    def add(self, name):
        self.go({"screen": "people"}); self.app.press("add")
        for c in name: self.app.press("key-space" if c == " " else "key-" + c.upper())
        self.app.press("save")

    def moves(self): return len(self.app.game()["undo"])
    def page(self, name): return self.app.js(self.app.find("play"), name)

    # ---- playing
    def test_first_puzzle_by_taps(self):
        a = self.start()
        self.assertEqual(a.text("offer"), "Easy 1")
        a.press("continue")
        self.assertIn("Tap blocks aside", a.text("teach"))
        block = next(i for i, q in enumerate(a.puzzle()["pieces"]) if int(q["kind"]) == 3)
        a.press(f"block-{block}"); self.assertEqual(self.moves(), 1)
        self.assertEqual(a.text("teach"), "Tap it again to go farther" if self.page("further") else "Bring Wick to the pink bed")
        a.press(f"block-{block}"); self.assertNotIn("again", a.text("teach"), "once is enough")
        while self.moves(): a.press("undo")
        par = int(a.puzzle()["par"])
        self.assertEqual(self.solve(), par)
        self.assertEqual(self.moves(), par)
        self.assertFalse(a.has("teach"), "words only while somebody learns")
        self.assertEqual(a.find("stars").property("n"), 2, "a hint costs the third star")
        self.assertEqual(a.text("headline"), "Well done!")
        a.press("next")
        self.assertEqual(a.text("title"), "Easy 2"); self.assertFalse(a.has("teach"))
        a.press("back")
        self.assertEqual(a.text("offer"), "Easy 2")

    def solves(self, tier):
        a = self.start()
        self.play(tier, 3)
        self.assertEqual(self.solve(), a.puzzle()["par"])
        a.press("levels")
        self.assertTrue(a.has("level-3"))
        self.assertEqual(int(a.js(a.find("level-3"), "best")[1]), 2, "two stars on its roof: a hint was taken")
    def test_solves_easy(self): self.solves(1)
    def test_solves_medium(self): self.solves(2)
    def test_solves_hard(self): self.solves(3)
    def test_solves_expert(self): self.solves(4)
    def test_solves_master(self): self.solves(5)

    def test_houses_and_harder(self):
        """A house of the street plays at once; Harder goes up a difficulty, and Master has none."""
        a = self.start()
        a.press("tier-2"); self.assertEqual(a.text("title"), "Medium 1")
        self.solve(); a.press("harder"); self.assertEqual(a.text("title"), "Hard 1")
        self.hint(); a.press("back")
        a.press("tier-2"); self.assertEqual(a.text("title"), "Medium 2")
        a.press("back"); a.press("tier-3"); self.assertEqual(a.text("title"), "Hard 1", "the begun one is resumed")
        self.assertEqual(self.moves(), 1)
        self.play(5, 1); self.solve(); self.assertFalse(a.has("harder")); self.assertFalse(a.has("easier")); self.assertTrue(a.has("next"))

    def win(self, tier, level, stars):
        """Solves a puzzle along the shortest way, for 3 stars; with a hint for 2; for 1 the puzzle claims to need a single move."""
        a = self.app; self.play(tier, level); page = a.find("play")
        if stars == 1: page.setProperty("puzzle", {**a.puzzle(), "par": 1})
        if stars == 2: self.hint()
        if not page.property("won"):
            QMetaObject.invokeMethod(page, "walk", Q_ARG("QVariant", 0)); a.settle()
        self.assertEqual(a.find("stars").property("n"), stars)

    def test_a_slide_too_far_is_forgiven(self):
        """A block slid too far, another one, and the first put right: more moves to undo, and still a perfect win."""
        a = self.start(); self.play(1, 2); page = a.find("play")
        slide = lambda i, to: (QMetaObject.invokeMethod(page, "slide", Q_ARG("QVariant", i), Q_ARG("QVariant", to)), a.settle())
        for i, to in SLOPPY: slide(i, to)
        self.assertTrue(page.property("won")); par = int(a.puzzle()["par"]); self.assertGreater(self.moves(), par)
        self.assertEqual(a.find("stars").property("n"), 3); self.assertEqual(a.text("headline"), "Perfect!")
        a.press("levels"); self.assertEqual([int(x) for x in a.js(a.find("level-2"), "best")], [par, 3, 0])

    def test_signs_after_a_win(self):
        """Three or two stars lead up to a harder difficulty, one star down to an easier one; where there is none, only onward."""
        a = self.start()
        for tier, stars, there in ((2, 3, "harder"), (2, 2, "harder"), (2, 1, "easier"), (1, 1, None), (5, 3, None), (5, 2, None), (5, 1, "easier")):
            with self.subTest(f"{tier} with {stars}"):
                self.win(tier, 5 + stars, stars)
                self.assertTrue(a.has("next"))
                self.assertEqual([n for n in ("harder", "easier") if a.has(n)], [there] if there else [])
        a.press("easier"); self.assertTrue(a.text("title").startswith("Expert"))

    def test_tap_again_and_undo(self):
        a = self.start(); self.play(1, 1)
        start = list(a.game()["at"])
        moved = None
        for i in range(len(start)):
            a.press(f"block-{i}")
            if list(a.game()["at"]) != start: moved = i; break
            self.assertEqual(self.page("cross"), i, "a block that cannot move pulls a face"); self.assertEqual(self.moves(), 0)
            self.assertFalse(a.has("undo") or a.has("restart"), "nothing to undo yet")
        self.assertIsNotNone(moved)
        self.assertEqual(self.page("cross"), -1); self.assertEqual(self.moves(), 1)
        for _ in range(8):      # through all its places, and back
            a.press(f"block-{moved}")
            if list(a.game()["at"]) == start: break
            self.assertEqual(self.moves(), 1)
        self.assertEqual(self.moves(), 0); self.assertEqual(list(a.game()["at"]), start)
        a.press(f"block-{moved}"); there = list(a.game()["at"])
        a.press("undo"); self.assertEqual(list(a.game()["at"]), start)
        a.press(f"block-{moved}"); self.assertEqual(list(a.game()["at"]), there)
        # Start over at once; Undo brings the whole game back, until something moves.
        a.press("restart"); self.assertEqual(list(a.game()["at"]), start); self.assertTrue(a.has("undo"), "the way back")
        a.press("undo"); self.assertEqual(list(a.game()["at"]), there); self.assertEqual(self.moves(), 1)
        a = self.start(); self.play(1, 1); self.assertEqual(list(a.game()["at"]), there, "and it was saved again")
        a.press("restart"); a = self.start(); self.play(1, 1)       # also after leaving in between
        self.assertEqual(list(a.game()["at"]), start); a.press("undo"); self.assertEqual(list(a.game()["at"]), there)
        a.press("restart"); a.press(f"block-{moved}"); a.press("undo")
        self.assertEqual(list(a.game()["at"]), start); self.assertFalse(a.has("undo"), "after a move, Undo undoes only that")

    def test_swipe_finger_and_openings(self):
        a = self.start(); self.play(1, 3)
        p, game = a.puzzle(), a.game()
        a.press("hint"); hint = a.js(a.find("play"), "hint")
        i, to, at, w = int(hint["index"]), int(hint["to"]), int(game["at"][int(hint["index"])]), int(p["columns"])
        a.swipe(at, to % w - at % w, to // w - at // w)
        self.assertEqual(int(a.game()["at"][i]), to)
        a.press("undo")
        a.press(f"block-{i}", touch=True)
        self.assertNotEqual(int(a.game()["at"][i]), at)
        a.press("undo")
        openings = [c for c in range(w * int(p["rows"])) if self.blank(c)]
        a.tap(a.cell(openings[0]))
        self.assertLessEqual(self.moves(), 1)
        stones = int(p["stones"])
        self.assertTrue(stones, "Easy 3 has a stone")
        before = a.game()
        a.tap(a.cell(next(c for c in range(30) if stones >> c & 1)))
        self.assertEqual(a.game(), before, "a stone never moves")

    def test_short_swipes(self):
        """A short stroke is a swipe in its main direction, never a tap: it moves the block that way, or shows it blocked."""
        a = self.start(); self.play(1, 3)
        p, game = a.puzzle(), a.game(); w = int(p["columns"])
        a.press("hint"); hint = a.js(a.find("play"), "hint")
        i, to, at = int(hint["index"]), int(hint["to"]), int(game["at"][int(hint["index"])])
        dx, dy = to % w - at % w, to // w - at // w
        right, down = (0.2 if dx > 0 else -0.2, 0) if abs(dx) > abs(dy) else (0, 0.2 if dy > 0 else -0.2)
        a.swipe(at, right, down)
        now = int(a.game()["at"][i])
        self.assertNotEqual(now, at, "a stroke of a fifth of a cell moves the block")
        self.assertGreater((now % w - at % w) * right + (now // w - at // w) * down, 0, "in the stroke's direction")
        a.press("undo")
        for j, q in enumerate(p["pieces"]):         # a block at the left wall, stroked to the left
            if int(a.game()["at"][j]) % w == 0:
                before = list(a.game()["at"]); a.swipe(int(before[j]), -0.2, 0)
                self.assertEqual(list(a.game()["at"]), before, "it cannot go there")
                self.assertEqual(self.page("cross"), j, "and says so"); break

    def test_turning_the_window(self):
        """Turning the window between lying and upright gives what a fresh start in that size gives, without warnings."""
        def places(a):
            b = a.find("board"); r = b.mapRectToScene(b.boundingRect())
            return [round(v) for v in (r.x(), r.y(), r.width(), r.height(), a.find("play").property("meadowTop"), a.find("hint").mapRectToScene(a.find("hint").boundingRect()).x())]
        fresh = {}
        for size in ((2160, 1620), (1600, 1620)):
            a = self.start(*size); self.play(1, 4); fresh[size] = places(a)
        a = self.start(2160, 1620); self.play(1, 4)
        for size in ((1600, 1620), (2160, 1620), (1600, 1620)):
            a.view.resize(*size); QTest.qWait(30); a.settle()
            self.assertEqual(places(a), fresh[size], size)

    def blank(self, cell):
        a = self.app; at = a.cell(cell)
        for i in a.items():
            if i.objectName().startswith("block-") and i.mapRectToScene(i.boundingRect()).contains(at): return False
        return not int(a.puzzle()["stones"]) >> cell & 1

    def test_solved_board_is_quiet(self):
        """A solved board takes no more moves, and can be played again."""
        a = self.start(); self.play(1, 2); self.solve()
        at = list(a.game()["at"]); a.press("block-0"); self.assertEqual(list(a.game()["at"]), at)
        a.press("again"); self.assertEqual(self.moves(), 0); self.assertFalse(a.find("play").property("won"))
        self.assertTrue(a.has("hint")); self.assertFalse(a.has("undo"))

    def test_quick_taps(self):
        """Taps that come faster than the app can think: nothing is lost or mixed up."""
        a = self.start(); self.play(5, 1)
        for _ in range(3):
            a.press("hint", wait=False)
            for i in range(6): a.press(f"block-{i}", wait=False)
            if a.has("undo"): a.press("undo", wait=False)
        a.settle(); self.assertIsNone(a.js(a.find("play"), "hint"))
        a.press("back", wait=False); a.settle()
        self.assertTrue(a.has("home"))
        a.press("tier-5", wait=False); a.press("levels", wait=False); a.press("level-9", wait=False); a.press("back", wait=False); a.settle(); self.assertTrue(a.has("levels"))

    # ---- what stays
    def test_everything_is_kept(self):
        a = self.start(); self.play(2, 4)
        for _ in range(4): self.hint()
        before = a.game()
        a = self.start()        # nothing was closed in an orderly way: every move was written at once
        self.assertEqual(a.text("offer"), "Medium 4")
        a.press("continue")
        self.assertEqual(a.game(), before)
        a.press("undo"); self.assertEqual(self.moves(), 3)

    def test_killed_after_a_tap(self):
        script = f"""
import os, sys
sys.path.insert(0, {str(ROOT / 'tests')!r})
from app import App
a = App({str(self.folder)!r}); a.press("continue"); a.press("hint"); a.press("hint"); os.kill(os.getpid(), 9)"""
        subprocess.run([sys.executable, "-c", script], capture_output=True)
        a = self.start(); a.press("continue"); self.assertEqual(self.moves(), 1)

    def test_people_are_apart(self):
        a = self.start(); self.play(1, 1); self.solve()
        self.add("Ada")
        self.assertEqual(a.text("name"), "Ada"); self.assertEqual(a.find("house-1").property("lit"), 0); self.assertEqual(a.text("offer"), "Easy 1")
        a.press("continue"); self.assertEqual(self.moves(), 0); self.assertTrue(a.has("teach"), "Ada's first puzzle")
        self.solve()
        self.go({"screen": "people"}); a.press("person-p1"); self.assertEqual(a.text("name"), "Player 1"); self.assertGreater(a.find("house-1").property("lit"), 0, "the light is on in Easy")
        self.go({"screen": "people"}); a.press("rename-p1")
        for _ in range(8): a.press("key-erase")
        for c in "ada": a.press("key-" + c.upper())
        a.press("save"); self.assertIn("already", a.text("problem"))
        a.press("key-shift"); a.press("key-M"); a.press("save"); a.press("back")
        self.assertEqual(a.text("name"), "AdaM")
        a = self.start(); self.assertEqual(a.text("name"), "AdaM")

    def test_no_game_is_forgotten(self):
        a = self.start()
        for level in range(1, 46): self.play(1, level); self.hint()
        a = self.start()
        for level in (1, 2, 45): self.play(1, level); self.assertEqual(self.moves(), 1, level)

    def test_a_win_that_is_cut_off(self):
        """The app is stopped after the end of the game is written and before the record is: the stars are there all the same."""
        a = self.start(); self.play(1, 1); record = self.folder / "players/p1/record.ini"; before = record.read_bytes(); self.solve()
        a.close(); self.app = None; record.write_bytes(before)
        a = self.start(); self.assertEqual(a.text("offer"), "Easy 2"); self.assertGreater(a.find("house-1").property("lit"), 0)
        self.play(1, 1); self.assertEqual(self.moves(), 0)

    def test_a_damaged_win_does_not_count(self):
        """The result beside the games is changed on disk: the one in the record stands, and no other level is solved."""
        a = self.start(); self.play(1, 1); self.solve(); a.close(); self.app = None
        f = self.folder / "players/p1/games.ini"; text = f.read_text(); par = LOCKED["1-1"].split()[2]
        record = lambda: json.loads(QSettings(str(self.folder / "players/p1/record.ini"), QSettings.IniFormat).value("record"))["best"]
        true = record(); self.assertEqual(true["1-1"][1], 2, "with hints, two stars")
        for old, new in ((f"{par} 2 {par}", f"{par} 3 0"), ('level\\":1', 'level\\":7')):
            self.assertIn(old, text); f.write_text(text.replace(old, new))
            a = self.start(); self.play(1, 2); a.close(); self.app = None
            self.assertEqual(record(), true, new)

    def test_an_older_version_gets_a_copy(self):
        a = self.start(); self.add("Ada"); a.close(); self.app = None
        (self.folder / "nudgewick-copy.ini").unlink(); a = self.start()
        self.assertTrue((self.folder / "nudgewick-copy.ini").exists()); self.assertEqual(a.text("name"), "Ada")

    def test_help_keeps_everything(self):
        """Help in between changes nothing: not a win with its signs, and not a hint that has been paid for."""
        a = self.start(); self.play(1, 1); a.press("hint"); hint, game = self.page("hint"), a.game()
        a.press("help"); a.press("back"); self.assertEqual(self.page("hint"), hint); self.assertEqual(a.game(), game)
        a = self.start(); self.play(1, 1); self.assertEqual(self.page("hint"), hint, "nor does a break")
        self.solve(); signs = {n for n in ("next", "harder", "easier", "again") if a.has(n)}; stars, game = a.find("stars").property("n"), a.game()
        a.press("help"); a.press("back"); self.assertTrue(self.page("won")); self.assertEqual(a.find("stars").property("n"), stars); self.assertEqual(a.game(), game)
        self.assertEqual({n for n in ("next", "harder", "easier", "again") if a.has(n)}, signs)
        a.press("again"); self.assertEqual(self.moves(), 0); a.press("help"); a.press("back"); self.assertFalse(self.page("won"))

    def test_the_first_words_are_true(self):
        """Easy 1 in the ways a beginner may take: whenever the words say to tap again, that sends the block farther."""
        for way in ("hints", "swipes", "about"):
            shutil.rmtree(self.folder, ignore_errors=True); a = self.start(); self.play(1, 1); told = 0; wick = next(i for i, q in enumerate(a.puzzle()["pieces"]) if int(q["kind"]) == 3)
            if way == "about": a.press(f"block-{wick}"); self.back_again(wick)
            while not self.page("won"):
                a.press("hint"); h = self.page("hint"); i, to = int(h["index"]), int(h["to"]); w = int(a.puzzle()["columns"]); at = int(a.game()["at"][i])
                if way == "swipes": a.swipe(at, to % w - at % w, to // w - at // w)
                else: a.press(f"block-{i}")
                if a.has("teach") and "again" in a.text("teach"):
                    told += 1; far = lambda c: abs(c % w - at % w) + abs(c // w - at // w)
                    before = int(a.game()["at"][i]); a.press(f"block-{i}"); self.assertGreater(far(int(a.game()["at"][i])), far(before), way); a.press("undo"); break
    def back_again(self, i):
        while self.moves(): self.app.press(f"block-{i}")

    def test_start_over_and_a_hint(self):
        """A hint after Start over does not lose the game before, not even after a break."""
        a = self.start(); self.play(5, 1); self.hint(); self.hint(); at = list(a.game()["at"])
        a.press("restart"); a.press("hint"); self.assertTrue(a.has("undo"))
        a = self.start(); self.play(5, 1); a.press("undo"); self.assertEqual(list(a.game()["at"]), at); self.assertEqual(self.moves(), 2)

    def test_a_damaged_list_of_people(self):
        """Any number or name in one of the two lists is changed on disk: the other one is used, and people added later stay."""
        a = self.start()
        for name in ("Ada", "Ben"): self.add(name)
        a.close(); self.app = None; main, copy = self.folder / "nudgewick.ini", self.folder / "nudgewick-copy.ini"; text = main.read_text(); self.assertEqual(text, copy.read_text())
        for damaged in (main, copy):
            for old, new in (("p1", "p2"), ("p2", "p1"), ("p2", "q2"), ("p2", "p7"), ("p2", "p999999"), ("Ada", "Ben"), ("Ben", "Bfn"), ("next=4", "next=1"), ("[", "{"), (text, "")):
                self.assertIn(old, text); main.write_text(text); copy.write_text(text); damaged.write_text(text.replace(old, new, 1))
                a = self.start(); self.assertEqual(a.text("name"), "Ben", (old, new)); a.close(); self.app = None
                self.assertIn(text.strip(), main.read_text(), (old, new)); self.assertIn(text.strip(), copy.read_text(), (old, new))
        a = self.start(); self.add("Cy"); a = self.start(); self.assertEqual(a.text("name"), "Cy")

    def test_the_lesson_and_a_hint(self):
        """Easy 1 on Astra's way: while a hint is shown, the words do not say something else."""
        a = self.start(); self.play(1, 1)
        for cell in (1, 5, 0, 8): a.tap(a.cell(cell))
        self.assertIn("again", a.text("teach")); a.tap(a.cell(3)); a.tap(a.cell(3)); self.assertGreaterEqual(self.page("cross"), 0)
        self.assertNotIn("again", a.text("teach"), "not beside a block that has just refused")
        a.press("hint"); self.assertIsNotNone(self.page("hint")); self.assertNotIn("again", a.text("teach"))

    def wander(self, seed):
        """Two people play at random: moves, hints, Undo, Start over, other puzzles, wins, the app stopped at any time. After
        every step the app is asked again, and everybody must find what they left, and never fewer stars."""
        rnd = random.Random(seed); a = self.start(); self.add("Ada")
        left, stars, who, spots = {"p1": {}, "p2": {}}, {"p1": {}, "p2": {}}, "p2", [(1, 1), (1, 2), (2, 1), (3, 1)]
        def at(spot): self.play(*spot); return a.game()
        def same(spot):
            game, was = at(spot), left[who].get(spot)
            self.assertEqual(game, was) if was else self.assertEqual((game["undo"], game["hints"], game.get("before")), ([], 0, None))
        spot = spots[0]; at(spot)
        for n in range(90):
            what = rnd.random()
            if what < 0.12: spot = rnd.choice(spots); same(spot); continue
            if what < 0.2: who = "p1" if who == "p2" else "p2"; self.go({"screen": "people"}); a.press("person-" + who); same(spot); continue
            if what < 0.28: a = self.start(); self.assertEqual(a.text("name"), "Ada" if who == "p2" else "Player 1"); same(spot); continue
            if a.find("play").property("won"): a.press("again")
            elif what < 0.6: a.press(f"block-{rnd.randrange(len(a.puzzle()['pieces']))}")
            elif what < 0.7: a.press("undo") if a.has("undo") else None
            elif what < 0.76: a.press("restart") if a.has("restart") else None
            elif what < 0.79 and spot[0] == 1:
                while not a.find("play").property("won"): a.press("hint")
            else: a.press("hint"); a.press("hint") if rnd.random() < 0.7 and a.has("hint") else None
            if a.find("play").property("won"):
                left[who].pop(spot, None); now = a.find("stars").property("n"); stars[who][spot] = max(now, stars[who].get(spot, 0))
            else:
                game = a.game(); left[who][spot] = game
                if not game["undo"] and not game["hints"] and not game.get("before"): del left[who][spot]
            best = QSettings(str(self.folder / f"players/{who}/record.ini"), QSettings.IniFormat).value("record")
            self.assertEqual({k: b[1] for k, b in json.loads(best)["best"].items()}, {f"{t}-{l}": v for (t, l), v in stars[who].items()})
        a = self.start()
        for who in ("p1", "p2"):
            self.go({"screen": "people"}); a.press("person-" + who)
            for spot in spots: same(spot)
    def test_wander_1(self): self.wander(1)
    def test_wander_2(self): self.wander(2)
    def test_wander_3(self): self.wander(3)

    def test_who_plays_stays_in_sight(self):
        a = self.start()
        for name in ("Ada", "Bea", "Cy", "Dee", "Eli", "Gil"): self.add(name)
        self.go({"screen": "people"})
        for size in ((1620, 2160), (540, 720), (2160, 1620), (400, 533)):
            a.view.resize(*size); a.settle(); self.assertTrue(a.has("person-p7"), size)
        a.press("earlier"); self.assertFalse(a.has("person-p7")); a.press("later"); self.assertTrue(a.has("person-p7"))

    def test_nobody_gets_the_files_of_another(self):
        """The list of people is damaged: its copy knows them. Both are, and a record too: a new person still starts empty."""
        a = self.start(); self.add("Ada"); self.play(1, 1); self.hint(); a.close(); self.app = None
        people, copy = self.folder / "nudgewick.ini", self.folder / "nudgewick-copy.ini"
        people.write_bytes(b"[people]\nlist=[{")
        a = self.start(); self.assertEqual(a.text("name"), "Ada"); a.close(); self.app = None
        for f in (people, copy, self.folder / "players/p2/record.ini"): f.write_bytes(b"")
        a = self.start(); self.add("Bob"); self.play(1, 1); self.assertEqual(self.moves(), 0)

    def test_a_damaged_puzzle_is_made_again(self):
        a = self.start(); self.play(1, 100); whole = self.said(); a.close(); self.app = None
        f = self.folder / "puzzles.ini"; text = f.read_text(); home = whole.split()[1]
        f.write_text(text.replace(f" {home} ", " 0 ", 1)); self.assertNotEqual(f.read_text(), text)
        a = self.start(); self.play(1, 100); self.assertEqual(self.said(), whole)

    def test_playing_again_is_offered_again(self):
        a = self.start(); self.play(1, 1); self.solve(); a.press("again"); self.hint(); a.press("back")
        self.assertEqual(a.text("offer"), "Easy 1"); a.press("house-1"); self.assertEqual(self.moves(), 1)

    def test_the_street_in_another_window(self):
        """The level in sight stays in sight when the window changes, also at the very end of the street."""
        for level in (999999, 1000, 7):
            a = self.start(810, 1080); self.go({"screen": "levels", "tier": 1, "level": level})
            for size in ((1620, 2160), (2160, 1620), (400, 533), (810, 1080)):
                a.view.resize(*size); a.settle(); self.assertTrue(a.has(f"level-{level}"), (level, size))
            self.assertEqual(a.has("later"), level < 999999)

    def test_the_brush_leaves_the_name_alone(self):
        """All of the name plate chooses the person, also where the brush reaches under it in a small window."""
        self.start(); self.add("Maximilian Longe")
        for size in ((400, 533), (540, 720), (810, 1080)):
            a = self.start(*size)
            for corner in (0.04, 0.5, 0.96):
                self.go({"screen": "people"}); plate = a.find("person-p2")
                a.tap(plate.mapToScene(QPointF(plate.width() * corner, plate.height() * 0.9)))
                self.assertTrue(a.has("home"), f"{size}: the name at {corner} opens something else")

    def test_broken_files(self):
        a = self.start(); self.play(1, 61); self.hint(); self.play(1, 62); self.solve(); self.add("Ada"); self.go({"screen": "people"}); a.press("person-p1")      # not in the book: puzzles.ini
        a.close(); self.app = None
        files = sorted(self.folder.rglob("*.ini")); self.assertEqual(len(files), 6, files)
        whole = {f: f.read_bytes() for f in files}
        for broken in (b"", b"\x00\xff garbage [", b"[people]\nlist=[{]\n[General]\nrecord={\"best\":5}\ngames=[]\npuzzles={\"1-1\":\"4x4 0 1 B0B1\",\"1-2\":7}\nedition=1\n"):
            for f in files:
                for g, was in whole.items(): g.write_bytes(was)
                f.write_bytes(broken)
                a = self.start(); a.press("continue"); self.hint(); self.assertTrue(a.has("board"))

    # ---- finding a puzzle
    def test_levels_and_numbers(self):
        a = self.start(); a.press("tier-3"); self.assertEqual(a.text("title"), "Hard 1")
        a.press("levels")
        self.assertEqual(a.text("title"), "Hard"); self.assertFalse(a.has("earlier"), "nothing before the first page")
        a.press("later"); self.assertEqual(a.find("levels").property("at"), 1); self.assertTrue(a.has("earlier"))
        a.press("jump")
        for c in "012345": a.press("key-" + c)
        self.assertEqual(a.text("typed"), "12,345")
        a.press("key-erase"); a.press("key-5"); a.press("key-go")
        self.assertEqual(a.text("title"), "Hard 12,345"); self.assertEqual(self.said(), LOCKED["3-12345"])
        a.press("back"); self.assertEqual(a.text("title"), "Hard"); self.assertTrue(a.has("level-12345"))
        self.play(1, 999999); self.solve(); self.assertTrue(a.has("next"))
        a.press("next"); self.assertTrue(a.has("board"))

    def said(self):
        p = self.app.puzzle()
        letters = "STWBLR"
        return f"{int(p['columns'])}x{int(p['rows'])} {int(p['home'])} {int(p['par'])} " + "".join(letters[int(q["kind"])] + str(int(q["at"])) for q in p["pieces"]) + "".join(f"X{c}" for c in range(30) if int(p["stones"]) >> c & 1)

    def same_puzzles(self, tier):
        """Qt's JavaScript makes the very puzzles that node made for tests/puzzles.json."""
        engine = QQmlEngine(); c = QQmlComponent(engine)
        c.setData(f'import QtQml\nimport "{QUrl.fromLocalFile(str(ROOT / "ui/Engine.js")).toString()}" as E\nQtObject {{ property int t; property int l; property string made: t ? E.text(E.make(t, l)) : "" }}'.encode(), QUrl("file:///probe.qml"))
        probe = c.create(); self.assertIsNotNone(probe, c.errorString())
        for name, text in LOCKED.items():
            if name == "edition" or not name.startswith(f"{tier}-"): continue
            level = int(name.split("-")[1])
            if level <= 12 or level == 12345:
                probe.setProperty("t", 0); probe.setProperty("l", level); probe.setProperty("t", tier); self.assertEqual(probe.property("made"), text, name)

    # ---- the tablet
    def test_answers_while_it_works(self):
        """Making a puzzle never keeps a tap waiting: no piece of the work is long."""
        a = App(self.folder, wait=False); self.app = a
        QMetaObject.invokeMethod(a.root, "show", Q_ARG("QVariant", [{"screen": "home"}, {"screen": "play", "tier": 5, "level": 12345}]))
        # In processor time: how long this waits for other programs on a busy machine says nothing about the app.
        longest, last, end = 0, time.process_time(), time.time() + 60
        while not a.root.property("idle") and time.time() < end:
            QTest.qWait(1); now = time.process_time(); longest = max(longest, now - last); last = now
        self.assertTrue(a.root.property("idle")); self.assertLess(longest, 0.15)

    def test_a_tap_on_the_icon_is_answered_at_once(self):
        """The first frame is the name of the village alone, before anything is read or built; then the first screen."""
        a = App(self.folder, wait=False); self.app = a
        self.assertTrue(a.has("starting")); self.assertFalse(a.has("home"))
        a.settle(); self.assertTrue(a.has("home")); self.assertFalse(a.has("starting"))
        self.assertEqual(a.find("name").property("text"), "Player 1")

    def test_the_first_puzzles_come_with_it(self):
        """The first puzzles of every difficulty open at once, without any work, and are not saved; the next one is made."""
        a = self.start()
        for tier in range(1, 6):
            QMetaObject.invokeMethod(a.root, "show", Q_ARG("QVariant", [{"screen": "home"}, {"screen": "play", "tier": tier, "level": 60}]))
            self.assertFalse(a.root.property("busy")); self.assertEqual(self.said(), Engine(tier, 60))
        a.settle(); self.assertEqual(sorted(set(re.findall(r'\\"(\d-\d+)\\"', (self.folder / "puzzles.ini").read_text()))), [f"{t}-61" for t in range(1, 6)])

    def test_the_houses_are_ready(self):
        """One tap on any house opens its next puzzle at once: they are made ahead, also where the book ends."""
        (self.folder / "players/p1").mkdir(parents=True)
        best = ",".join(f'\\"2-{n}\\":[20,2,0]' for n in range(1, 61))
        (self.folder / "players/p1/record.ini").write_text('[General]\nrecord="{\\"v\\":1,\\"best\\":{' + best + '},\\"last\\":{\\"tier\\":1,\\"level\\":1}}"\n')
        a = self.start(); a.press("tier-2")
        self.assertEqual(a.text("title"), "Medium 61"); self.assertTrue(a.has("board"))

    def test_nothing_runs_when_idle(self):
        a = self.start(); frames = []
        a.view.frameSwapped.connect(lambda: frames.append(1))
        for steps in ([], [{"screen": "levels", "tier": 1, "level": 0}], [{"screen": "play", "tier": 1, "level": 1}], [{"screen": "people"}], [{"screen": "help"}]):
            self.go(*steps); QTest.qWait(150); frames.clear(); QTest.qWait(400)
            self.assertEqual(len(frames), 0, steps)

    def test_a_move_redraws_two_places(self):
        """Only the block, where it was and what tells about it change; the rest of the panel need not flash."""
        a = self.start(); self.play(3, 3); self.hint()
        before = a.view.grabWindow(); self.hint(); after = a.view.grabWindow()
        step = 9; points = [(x, y) for x in range(0, before.width(), step) for y in range(0, before.height(), step)]
        changed = sum(before.pixel(x, y) != after.pixel(x, y) for x, y in points)
        self.assertGreater(changed, 0); self.assertLess(changed / len(points), 0.2)

    # ---- every screen, in every size
    def geometry(self, n):
        """Every screen in one window size: nothing outside, too small, on something else, or under AppLoad's handle."""
        w, h = SIZES[n]
        a = self.start(w, h); self.play(1, 2); self.solve(); self.add("Maximilian Longe")
        for name, steps, act in (("home", [], None), ("levels", [{"screen": "levels", "tier": 1, "level": 1}], None), ("far", [{"screen": "levels", "tier": 5, "level": 299999}], None), ("jump", [{"screen": "jump", "tier": 1}], None),
                                 ("play", [{"screen": "play", "tier": 1, "level": 1}], None), ("restarted", [{"screen": "play", "tier": 1, "level": 3}], "restart"), ("won", [{"screen": "play", "tier": 1, "level": 2}], "win"),
                                 ("tall", [{"screen": "play", "tier": 4, "level": 1}], None), ("people", [{"screen": "people"}], None), ("name", [{"screen": "name", "who": ""}], None), ("help", [{"screen": "help"}], None)):
            self.go(*steps)
            if act == "restart": self.hint(); a.press("restart")
            if act == "win": self.solve()
            with self.subTest(f"{name} at {w} x {h}"): self.look(f"{name} at {w} x {h}", w, h)

    def look(self, where, w, h):
        a = self.app; window = QRectF(-1, -1, w + 2, h + 2)
        faces = [(i.parentItem().objectName(), i.mapRectToScene(i.boundingRect())) for i in a.items() if i.objectName() == "face"]
        whole = w * h >= 0.9 * 1620 * 2160
        for n, (name, r) in enumerate(faces):
            self.assertTrue(window.contains(r), f"{where}: {name} leaves the window: {r}")
            self.assertGreaterEqual(min(r.width(), r.height()), 34, f"{where}: {name} is too small: {r}")
            if not whole: self.assertFalse(r.intersects(QRectF(w - 100, h - 100, 100, 100)) and QRectF(w - 100, h - 100, 100, 100).contains(r.center()), f"{where}: {name} is under AppLoad's handle")
            for other, s in faces[:n]:
                x = r.intersected(s); self.assertFalse(x.width() > 1 and x.height() > 1, f"{where}: {name} lies on {other}")
        for i in a.items():
            if i.inherits("QQuickText") and i.property("text"):
                tall = i.property("contentHeight"); r = i.mapRectToScene(QRectF(0, (i.height() - tall) / 2 if i.objectName() != "words" else 0, i.width(), tall))
                self.assertLessEqual(i.property("contentWidth"), i.width() + 2, f"{where}: '{i.property('text')}' is cut off")
                self.assertTrue(window.contains(r) or not r.width(), f"{where}: '{i.property('text')}' leaves the window: {r}")
                self.assertGreaterEqual(i.property("fontInfo").property("pixelSize").toNumber(), 9, f"{where}: '{i.property('text')}' is tiny")
        if a.has("board"):
            b = a.find("board"); r = b.mapRectToScene(b.boundingRect())
            self.assertTrue(window.contains(r), f"{where}: the board leaves the window")
            for name, f in faces:
                x = r.intersected(f); self.assertFalse(x.width() > 1 and x.height() > 1, f"{where}: the board lies under {name}")


    def test_run_tool(self):
        """./build.sh run opens the game: it lives until it has saved a puzzle it made, one that does not come with it."""
        play = self.folder / "play"; play.mkdir()
        (play / "players/p1").mkdir(parents=True); (play / "players/p1/record.ini").write_text('[General]\nrecord="{\\"v\\":1,\\"best\\":{},\\"last\\":{\\"tier\\":1,\\"level\\":100}}"\n')      # Easy 100 is offered
        with open(self.folder / "log", "w+") as log:
            tool = subprocess.Popen([sys.executable, str(ROOT / "tools/run.py"), "--save", str(play)], stdout=log, stderr=log)
            try:
                end = time.monotonic() + 60
                while tool.poll() is None and not (play / "puzzles.ini").exists() and time.monotonic() < end: time.sleep(0.1)
                log.seek(0); said = log.read()
                self.assertIsNone(tool.poll(), said); self.assertTrue((play / "puzzles.ini").exists(), said)
            finally: tool.kill(); tool.wait()


# One test for each window size and each difficulty, so that they run side by side.
for _n, (_w, _h) in enumerate(SIZES): setattr(UiTest, f"test_geometry_{_w}x{_h}", lambda self, n=_n: self.geometry(n))
for _t in range(1, 6): setattr(UiTest, f"test_same_puzzles_{_t}", lambda self, t=_t: self.same_puzzles(t))

if __name__ == "__main__":
    if sys.argv[1:] == ["list"]: print("\n".join("UiTest." + n for n in unittest.TestLoader().getTestCaseNames(UiTest)))
    else: unittest.main()
