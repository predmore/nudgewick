"""Makes the two typefaces in ui/fonts from Rubik (SIL Open Font License, ui/fonts/OFL.txt): one weight each, Latin letters
only, and a name of their own, so they never meet a font of the tablet. Only needed to change them.
  uv run --with fonttools python tools/fonts.py 'Rubik[wght].ttf'       from github.com/google/fonts, ofl/rubik"""
import pathlib, sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

OUT = pathlib.Path(__file__).resolve().parent.parent / "ui/fonts"
LATIN = [*range(0x20, 0x7F), *range(0xA0, 0x180), *range(0x2010, 0x2027), 0x20AC, 0x2212]


def make(source, weight, family, name):
    font = instancer.instantiateVariableFont(TTFont(source, recalcTimestamp=False), {"wght": weight})
    options = subset.Options()
    options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
    options.layout_features = ["kern", "mark", "mkmk", "ccmp", "locl"]
    options.hinting = False
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=LATIN)
    subsetter.subset(font)
    names = {1: family, 2: "Regular", 3: family, 4: family, 6: family.replace(" ", "")}
    for n in list(font["name"].names):
        if n.nameID in names:
            font["name"].setName(names[n.nameID], n.nameID, n.platformID, n.platEncID, n.langID)
    font["OS/2"].usWeightClass = 400        # each is a family of its own, so Qt need not look for a weight
    font["OS/2"].fsSelection = font["OS/2"].fsSelection & ~0x61 | 0x40
    font["head"].macStyle = 0
    font.save(OUT / name)
    print(name, (OUT / name).stat().st_size, "bytes")


make(sys.argv[1], 450, "Nudgewick Text", "text.ttf")
make(sys.argv[1], 750, "Nudgewick Display", "display.ttf")
