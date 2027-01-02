<h1 align="center">Nudgewick</h1>

<p align="center"><b>A sliding-block puzzle for the reMarkable Paper Pro. Nudge the sleepy neighbors aside and bring Wick to bed.</b></p>

<p align="center">
  <img src="docs/showcase/hero.webp" width="900" alt="Nudgewick on three tablets: the first screen, a puzzle halfway through, and Wick asleep at home with three stars">
</p>

Nudgewick is a village where everybody is asleep, except Wick, the big red one. Wick wants to go to bed, and the sleeping
neighbors lie in the way. Tap a block and it slides into the opening beside it. That is all there is to learn, and some of
these puzzles take eighty moves.

There is also [Nudgewick for KOReader](https://github.com/predmore/nudgewick.koplugin), for Kindle, Kobo and other e-readers, black and white or color, with the same puzzles.

- **Puzzles without end.** Five difficulties, 999,999 puzzles in each. The first 60 of each come with the game; the tablet makes all the others, mostly before you get to them.
- **The same for everyone.** Hard 12 is the same puzzle on every tablet, for ever. Dare a friend.
- **Too easy?** Every difficulty is a house on the street: tap the next one. Nothing is locked.
- **Always solvable.** That is proven when a puzzle is made. A hint shows the next step of a shortest way home, from wherever you are.
- **Several people, one tablet.** Everyone has their own stars and their own unfinished puzzles.
- **Saved after every move.** Close it whenever you like.
- **Made for paper.** Flat, strong colors and heavy lines for the color panel. No animation, no timer, no network, no ads. A move redraws the block and little else.

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/showcase/home.webp" alt="The first screen with the puzzle to go on with and five difficulties"><br><b>The village at night.</b> Five houses, from a hut to a crooked tower.</td>
    <td width="50%" align="center"><img src="docs/showcase/expert.webp" alt="An Expert puzzle with stones"><br><b>Stones never move.</b> The neighbors do.</td>
  </tr>
  <tr>
    <td width="50%" align="center"><img src="docs/showcase/levels.webp" alt="The puzzles of one difficulty, with stars"><br><b>Nothing is locked.</b> Go to any number.</td>
    <td width="50%" align="center"><img src="docs/showcase/people.webp" alt="The list of people"><br><b>Who is playing?</b></td>
  </tr>
</table>

<sub>These are the game's own screens in a frame drawn for this page. They show screen colors; the Paper Pro's color e-ink shows them softer.</sub>

## How to play

- **Tap a block** and it slides into the opening beside it. Tap it again and it goes on to the next place it can reach, and at last back.
- Or **swipe** it, and it slides that way as far as it goes. Or tap an opening with a dot.
- **Bring Wick to the pink bed.** Its frame shows even when somebody lies on it. Black stones never move.
- **Fewer moves, more stars.** Three stars are for the shortest way to bed, without a hint. Sliding a block too far and putting it right later costs nothing.

## Install

You need a reMarkable Paper Pro with developer mode, [xovi](https://github.com/asivery/xovi), qt-resource-rebuilder and
[AppLoad](https://github.com/asivery/rm-appload). Get the files from the
[latest release](https://github.com/predmore/nudgewick/releases/latest) and put its number in place of `VERSION`.

**With the ZIP.** On your computer, with the tablet connected by USB:

```sh
unzip nudgewick-VERSION.zip
scp -r nudgewick root@10.11.99.1:/home/root/xovi/exthome/appload/
```

Open AppLoad, tap its reload button once, then **Nudgewick**. Update the same way. To remove it, delete
`/home/root/xovi/exthome/appload/nudgewick`.

**With [Vellum](https://github.com/vellum-dev/vellum).** Nudgewick is not in Vellum's index. The APK of the release is an unsigned local
package for Vellum, not an Android app; compare it with `SHA256SUMS`, copy it to the tablet and run there:

```sh
vellum add --allow-untrusted ./nudgewick-VERSION-r0.apk
```

Use one of the two ways, not both. To leave the game, tap **Close** on the first screen.

**Your games** are in `/home/root/.config/nudgewick`: `nudgewick.ini` (and its copy) holds the people, `players/p1` what one of them has solved and begun.
Copy the folder to back it up. `puzzles.ini` only saves the tablet work and can be deleted.

## Not yet known

- **It has not been on a real tablet yet.** It is tested with the same version of Qt that InkBloom uses, on Linux and macOS. How the panel shows a move, and how fast
  puzzles are made there, is still to be seen.
- It opens at once with the name of the village, and the rest of the first screen follows. How long that takes on the tablet is still to be seen.
- The first 60 puzzles of each difficulty come with the game and open at once. Any other puzzle takes a computer a tenth of a second to make
  in Qt's JavaScript, or a whole one in the worst case; the tablet is slower, perhaps ten times. So the next puzzle, and the next one of every
  house, is made ahead while you play or look, and taps are answered meanwhile. Only a jump to a far number may need some patience.
- People have no passwords and cannot be deleted in the app.

## How the puzzles are made

The difficulty and the number are the seed of a small random generator that uses whole numbers only, so it gives the same everywhere.
Then, in [`ui/Engine.js`](ui/Engine.js):

1. Fill a board at random: Wick, a few stones, two or three openings, and blocks everywhere else.
2. Walk through every position that can be reached from there, usually some hundreds or thousands. Give up early when there are too many: a board where everything
   moves freely is easy, and slow to search.
3. Pick a home for Wick and count, from all solved positions backwards, how many moves each position needs.
4. Start from a position that needs as many moves as this level asks for. Prefer those where Wick has far to go, moves often, and where
   there is more than one good way on. If there is none, go back to 1.
5. Mirror it, so that home is in another corner from one level to the next.

A move is one block, however far it slides before another one is touched. This is how many the difficulties ask for, at the least; the first
puzzles of each are the gentlest, and after 20 to 30 it stays at its full height:

| | Moves | Boards |
|---|---|---|
| Easy | 4 to 12 | 4 x 4 to 5 x 5, three openings |
| Medium | 9 to 22 | 4 x 5 and 5 x 5, soon only two openings |
| Hard | 22 to 40 | up to 4 x 6 |
| Expert | 38 to 58 | up to 5 x 6 |
| Master | 55 to 84 | up to 5 x 5 and 4 x 6 |

The game does not show these numbers. It gives three stars for the smallest number, two for up to half as many again, and one for getting home at all.
For the stars, two slides of a block count as one move where a single slide would have done, with everything in between just as it was. So a block that
went too far, or not far enough, can be put right later for nothing. There and back again still counts, unless Undo takes it back.

So a puzzle can always be solved, and its smallest number of moves comes with it. Hints use the same walk from where you are. Levels
near each other are never the same puzzle, not even mirrored; of the first 150 of each difficulty, 148 or more are unlike any other of them.

`tests/puzzles.json` holds 34 puzzles of each difficulty. The tests check that they never change, in two JavaScript engines, and an
independent solver confirms their smallest numbers of moves. The puzzles that come with the game, in `ui/Book.js`, are checked to be the very ones it would make.

## Build and test

Nudgewick is plain QML and JavaScript, without a helper process, in the manner of [InkBloom](https://github.com/predmore/inkbloom).

```sh
./build.sh setup    # once: Qt's Python package into .deps/venv, with uv or else python3 and pip (needs network)
./build.sh run      # build it and play it in a window on this computer
./build.sh test     # build, then all tests, without a screen; also draws the pictures in preview/
./build.sh          # only build: dist/nudgewick/, the ZIP and the APK
```

It needs bash, zip and python3 (3.10 or newer), and node for the tests. They take under a minute. `./build.sh run --size 1620x2160` opens the full size.

| | |
|---|---|
| `ui/Engine.js` | makes and solves puzzles |
| `ui/Book.js` | the first puzzles of each difficulty, made beforehand by `node tests/puzzles.mjs lock` |
| `ui/Game.js`, `ui/People.js` | the rules of play; the people and their results |
| `ui/Store.qml`, `ui/Workshop.qml` | what is saved; long work in small pieces |
| `ui/Board.qml`, `ui/Block.qml`, `ui/House.qml`, `ui/Night.qml`, `ui/*Page.qml` | the village |
| `tests/` | rules in node, and the packaged app played with mouse and finger, restarts, broken files, every screen in ten window sizes |
| `tools/` | the window, the packages, icons, fonts and pictures |

Changing how puzzles are made changes everybody's puzzles. If that must be, raise `EDITION` in `ui/Engine.js` and run `node tests/puzzles.mjs lock`, which
writes `tests/puzzles.json` and `ui/Book.js` anew.

## License

[MIT](LICENSE). The typeface is a cut of [Rubik](https://github.com/googlefonts/rubik) under the [SIL Open Font License](ui/fonts/OFL.txt).
Nudgewick is an independent project, not made or endorsed by reMarkable.
