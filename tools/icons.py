"""Draws ui/icons/*.png and icon.png, the app's icon in AppLoad. python tools/icons.py
Icons come in black and in white, for a pressed button. They are pictures and not drawn by the app, so they are there at once."""
import math, os, pathlib
os.environ["QT_QPA_PLATFORM"] = "offscreen"
from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QColor, QGuiApplication, QImage, QPainter, QPainterPath, QPainterPathStroker, QPen, QTransform

ROOT = pathlib.Path(__file__).resolve().parent.parent
app = QGuiApplication(["icons"])


def canvas(size, units, background=Qt.transparent):
    image = QImage(size, size, QImage.Format_ARGB32_Premultiplied)
    image.fill(background)
    p = QPainter(image)
    p.setRenderHint(QPainter.Antialiasing)
    p.scale(size / units, size / units)
    return image, p


def line(*points):
    path = QPainterPath(QPointF(*points[0]))
    for q in points[1:]:
        path.lineTo(*q) if len(q) == 2 else path.cubicTo(*q)
    return path


def star(x, y, r):
    path = QPainterPath()
    for k in range(10):
        a, s = math.pi * (k / 5 - 0.5), r * (0.5 if k % 2 else 1)
        point = QPointF(x + s * math.cos(a), y + s * math.sin(a))
        path.lineTo(point) if k else path.moveTo(point)
    path.closeSubpath()
    return path


def rounded(x, y, w, h):
    path = QPainterPath()
    path.addRoundedRect(QRectF(x, y, w, h), 3.5, 3.5)
    return path


def circle(x, y, r):
    path = QPainterPath()
    path.addEllipse(QPointF(x, y), r, r)
    return path


# On a field of 46 x 46: lines, and what is filled.
ICONS = {
    "back": ([line((28, 9), (14, 23), (28, 37))], []),
    "next": ([line((18, 9), (32, 23), (18, 37))], []),
    "plus": ([line((23, 8), (23, 38)), line((8, 23), (38, 23))], []),
    "help": ([line((14, 15), (14, 3, 33, 3, 33, 15), (33, 23, 23, 22, 23, 30))], [circle(23, 39, 3)]),
    "street": ([line((3, 40), (3, 24), (10, 16), (17, 24), (17, 40)), line((17, 40), (17, 18), (25, 9), (33, 18), (33, 40)), line((33, 40), (33, 26), (38.5, 20), (44, 26), (44, 40)),
                line((1, 40), (45, 40)), line((23, 40), (23, 32), (27, 32), (27, 40))], []),
}


def icons():
    for name, (lines, filled) in ICONS.items():
        for suffix, color in (("", "black"), ("-white", "white")):
            image, p = canvas(138, 46)
            p.setPen(QPen(QColor(color), 5.6, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin))
            for path in lines:
                p.drawPath(path)
            for path in filled:
                p.fillPath(path, QColor(color))
            p.end()
            image.save(str(ROOT / f"ui/icons/{name}{suffix}.png"))
    # Stars are drawn larger: a won puzzle shows them at 130 px. One not won yet is white, with the same black outline.
    for name, fill in (("star", "#ffff00"), ("star-off", "white")):
        image, p = canvas(276, 46)
        p.setPen(QPen(Qt.black, 3.2, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin))
        p.setBrush(QColor(fill))
        p.drawPath(star(23, 25, 20))
        p.end()
        image.save(str(ROOT / f"ui/icons/{name}.png"))
    # Under the night sky a star not won yet is an outline in white.
    image, p = canvas(276, 46)
    p.setPen(QPen(Qt.white, 2.6, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin))
    p.setBrush(Qt.black)
    p.drawPath(star(23, 25, 20))
    p.end()
    image.save(str(ROOT / "ui/icons/star-dark.png"))
    image, p = canvas(276, 46)
    p.setPen(QPen(QColor("#ffff00"), 2.6, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin))
    p.setBrush(QColor("#ffff00"))
    p.drawPath(star(23, 25, 20))
    p.end()
    image.save(str(ROOT / "ui/icons/star-night.png"))
    pictures()


# ---- Things of the village, in color, drawn to stand in the night: a white rim goes around each, so that black lines
# stay seen on black. "-white" is for a pressed button; "-off", gray lines only, for a thing that cannot be used now.
YELLOW, ORANGE, SAND, GREEN, RED, ROSE, BLUE = "#ffff00", "#ff7600", "#ffd473", "#00be00", "#ff0000", "#ff8dd6", "#0057ff"
OFF = "#707070"           # Look.FADED
RIM = 3.4                 # the width of the white rim, beyond the line
mode = ""                 # "rim" while the rim is drawn, "off" for gray lines


def shape(p, path, fill, ink, width=2.6):
    if mode == "rim":
        p.setPen(QPen(Qt.white, width + RIM if ink else RIM, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin)); p.setBrush(Qt.white if fill else Qt.NoBrush)
    elif mode == "off":
        p.setPen(QPen(QColor(OFF), width, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin)); p.setBrush(Qt.NoBrush)
    else:
        p.setPen(QPen(QColor(ink), width, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin) if ink else Qt.NoPen); p.setBrush(QColor(fill) if fill else Qt.NoBrush)
    p.drawPath(path)


def box(x, y, w, h, r=2.0):
    path = QPainterPath()
    path.addRoundedRect(QRectF(x, y, w, h), r, r)
    return path


def lantern(p, ink):            # a hint: a lantern on its post, glowing
    shape(p, box(33, 4, 5.5, 41.5, 1.5), SAND, ink, 2.2)
    shape(p, box(14, 3, 24, 4.6, 1.5), SAND, ink, 2.2)
    shape(p, line((20, 7.5), (20, 11)), None, ink, 2.2)
    for a, b in (((8, 21), (4, 19)), ((8, 28), (3.5, 28.5)), ((10, 36), (6, 39))):
        shape(p, line(a, b), None, YELLOW if mode == "" else ink, 2.2)
    shape(p, box(12, 11, 16, 4, 1.5), ink, ink)
    shape(p, box(13, 15, 14, 18, 4), YELLOW, ink)
    shape(p, line((20, 30), (16.5, 26, 18.5, 22, 20, 19), (21.5, 22, 23.5, 26, 20, 30)), ORANGE, ink, 1.6)
    shape(p, box(11, 33, 18, 4, 1.5), ink, ink)


def broom(p, ink):              # to sweep the board clean and start over: a broom, leaning
    p.save(); p.translate(22, 45); p.rotate(22); p.translate(-22, -45)
    shape(p, box(20, 1, 5, 28, 2), SAND, ink, 2.2)
    shape(p, line((13, 33.5), (32, 33.5), (37, 45.5), (8, 45.5), (13, 33.5)), ORANGE, ink, 2.2)
    for x in (16.5, 22.5, 28.5):
        shape(p, line((x, 36.5), (x + (x - 22.5) * 0.3, 43)), None, ink, 1.6)
    shape(p, box(12.5, 29.5, 20, 4.5, 1.3), ink, ink)
    p.restore()


def foot(x, y, k=1.0):
    """A footprint coming down: the sole, and four toes in front."""
    path = QPainterPath()
    path.addEllipse(QPointF(x, y), 4.4 * k, 2.8 * k)
    for dx, dy, r in ((-5.4, -2.6, 1.1), (-6.1, 0, 1.15), (-5.6, 2.4, 1.0), (-4.1, 4.1, 0.85)):
        path.addEllipse(QPointF(x + dx * k, y + dy * k), r * k, r * k)
    t = QTransform().translate(x, y).rotate(-35).translate(-x, -y)
    return t.map(path)


def band(p, path, fill, ink, width):
    """A road of even width along a line, with its edges drawn."""
    if mode == "rim":
        p.setPen(QPen(Qt.white, width + 2.2 + RIM, Qt.SolidLine, Qt.FlatCap, Qt.RoundJoin)); p.setBrush(Qt.NoBrush); p.drawPath(path)
        return
    if mode == "off":           # only its edges
        stroker = QPainterPathStroker(); stroker.setWidth(width); stroker.setCapStyle(Qt.FlatCap); stroker.setJoinStyle(Qt.RoundJoin)
        p.setPen(QPen(QColor(OFF), 2.2, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin)); p.setBrush(Qt.NoBrush); p.drawPath(stroker.createStroke(path).simplified())
        return
    for color, w in ((ink, width + 2.2), (fill, width - 2.2)):
        p.setPen(QPen(QColor(color), w, Qt.SolidLine, Qt.FlatCap, Qt.RoundJoin)); p.setBrush(Qt.NoBrush); p.drawPath(path)


def steps(p, ink):              # undo: a bold arrow that curves back to the left, closed at its end
    stroker = QPainterPathStroker(); stroker.setWidth(12); stroker.setCapStyle(Qt.FlatCap); stroker.setJoinStyle(Qt.RoundJoin)
    body = stroker.createStroke(line((38, 44), (40, 28, 32, 19, 18, 19)))
    head = line((19, 7), (3, 19), (19, 31)); head.closeSubpath()
    shape(p, body.united(head).simplified(), SAND, ink, 2.6)


def hill(p, ink):               # harder: up the hill
    shape(p, line((3, 42), (14, 18, 24, 10, 30, 13), (36, 16, 41, 30, 44, 42), (3, 42)), GREEN, ink)
    shape(p, line((28, 13), (28, 2)), None, ink, 2.4)
    shape(p, line((28, 2.5), (37, 5.5), (28, 9)), RED, ink, 2)


def brush(p, ink):              # to paint a new name on the plate
    p.save(); p.translate(23, 23); p.rotate(40); p.translate(-23, -23)
    shape(p, box(20.5, 1, 5, 22, 2.5), SAND, ink)
    shape(p, box(19.5, 22, 7, 6, 1), ink, ink)
    shape(p, line((19.5, 28), (26.5, 28), (27, 36, 23, 44, 23, 44), (23, 44, 19, 36, 19.5, 28)), BLUE, ink)
    p.restore()


def moon(p, ink):               # the night: a yellow crescent
    path = QPainterPath(); path.addEllipse(QPointF(23, 23), 19, 19)
    bite = QPainterPath(); bite.addEllipse(QPointF(32, 16), 17, 17)
    shape(p, path.subtracted(bite), YELLOW, None)


def sparkle(p, ink):            # a star in the sky, only to look at
    path = line((23, 3), (25.5, 20.5), (43, 23), (25.5, 25.5), (23, 43), (20.5, 25.5), (3, 23), (20.5, 20.5), (23, 3))
    shape(p, path, YELLOW, None)


def tuft(p, ink):               # grass at the edge of the meadow: green blades, lined only where they are blades
    blades = line((4, 46), (8, 30), (13, 41), (19, 22), (24, 40), (30, 28), (34, 42), (40, 33), (42, 46))
    solid = QPainterPath(blades); solid.closeSubpath()
    shape(p, solid, GREEN, None)


def way():
    """The path from the house on the hill down to the street: 0.62 as wide as high, and sharp at the size of the first
    screen. It begins above the picture's edge, so the house can stand on it."""
    image, p = canvas(900, 100)
    curve = line((36, -5), (36, 22, 52, 28, 50, 50), (47, 74, 14, 66, 16, 105))
    for pen, color in ((21, "black"), (15.6, SAND)):
        p.setPen(QPen(QColor(color), pen, Qt.SolidLine, Qt.FlatCap, Qt.RoundJoin)); p.setBrush(Qt.NoBrush); p.drawPath(curve)
    p.end()
    small(image.copy(0, 0, 620, 900)).save(str(ROOT / "ui/icons/path.png"))


# name: (drawing, with a white rim, variants)
PICTURES = {"lantern": (lantern, True, ("", "-off")), "broom": (broom, True, ("", "-off")), "steps": (steps, True, ("", "-off")),
            "hill": (hill, False, ("", "-white")), "brush": (brush, True, ("", "-white")), "moon": (moon, False, ("",)),
            "sparkle": (sparkle, False, ("",)), "tuft": (tuft, False, ("",))}


def pictures():
    global mode
    for name, (draw, rim, variants) in PICTURES.items():
        for suffix in variants:
            image, p = canvas(276 if rim else 184, 46)
            p.translate(23, 23); p.scale(0.92, 0.92); p.translate(-23, -23)       # room for the rim
            for mode in (["rim", ""] if rim and not suffix else ["off"] if suffix == "-off" else [""]):
                draw(p, "white" if suffix == "-white" else "black")
            mode = ""
            p.end()
            image.save(str(ROOT / f"ui/icons/{name}{suffix}.png"))


# ---- Roofs over the board, one for each difficulty and board width. In cells: the board is `columns` + 0.17 wide, the roof
# stands out 0.22 on each side and is 0.85 high (ui/Board.qml uses the same numbers).
TIERS = ["#a1ffcb", "#009aff", "#ffff00", "#ff7600", "#ff0000"]      # Easy in mint, to stand out on the meadow


def small(image):
    """Few colors are used: as a picture of at most 256, a large roof stays small in bytes."""
    return image.convertToFormat(QImage.Format_Indexed8, Qt.ThresholdDither | Qt.AvoidDither)


def roofs():
    """Wide roofs over the board, one for each difficulty and width, as large as the largest cell on a full screen, so they are
    never enlarged. The attic window is drawn by ui/Board.qml: dark while playing, lit at home."""
    k = 330                                     # pixels to a cell
    for tier, color in enumerate(TIERS, 1):
        for columns in (4, 5):
            w, h = columns + 0.17 + 0.44, 0.85
            image = QImage(round(w * k), round(h * k), QImage.Format_ARGB32_Premultiplied)
            image.fill(Qt.transparent)
            p = QPainter(image)
            p.setRenderHint(QPainter.Antialiasing)
            p.scale(k, k)
            for pen, fill in ((QPen(Qt.white, 0.13, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin), Qt.white), (QPen(Qt.black, 0.07, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin), QColor(color))):
                p.setPen(pen); p.setBrush(fill)          # first a white rim, to be seen against the night
                p.drawRoundedRect(QRectF(w * 0.7, 0.08, 0.34, 0.6), 0.06, 0.06)          # the chimney, behind
                gable = line((0.08, h - 0.08), (w / 2, 0.1), (w - 0.08, h - 0.08)); gable.closeSubpath()
                p.drawPath(gable)
            p.end()
            small(image).save(str(ROOT / f"ui/icons/roof-{tier}-{columns}.png"))


def gables():
    """The roof of a house in the street, in every color of ui/Look.js: steeper than the board's, 1.2 wide and 0.62 high
    to a house 1 wide. Heavy lines for the small houses in the street, and `thin` ones, that go with the lines of their
    walls, for the large houses: as large as the one where a new name is painted."""
    colors = ("#009aff", "#ffff00", "#ff7600", "#ff0000", "#a1ffcb", "#0057ff", "#992aff", "#ff8dd6", "#ffd473", "#00be00")
    for color, name, k, rim, ink in [(c, "gable", 500, 0.07, 0.035) for c in colors] + [(c, "gable-thin", 1200, 0.028, 0.014) for c in colors]:
        image = QImage(round(1.2 * k), round(0.62 * k), QImage.Format_ARGB32_Premultiplied)
        image.fill(Qt.transparent)
        p = QPainter(image)
        p.setRenderHint(QPainter.Antialiasing)
        p.scale(k, k)
        for pen, fill in ((QPen(Qt.white, rim, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin), Qt.white), (QPen(Qt.black, ink, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin), QColor(color))):
            p.setPen(pen); p.setBrush(fill)
            p.drawRoundedRect(QRectF(0.78, 0.05, 0.15, 0.4), 0.03, 0.03)
            gable = line((0.045, 0.575), (0.6, 0.05), (1.155, 0.575)); gable.closeSubpath()
            p.drawPath(gable)
        p.end()
        small(image).save(str(ROOT / f"ui/icons/{name}-{color[1:]}.png"))


def app_icon():
    """Wick at home in the night."""
    image, p = canvas(512, 256, Qt.black)
    p.setPen(Qt.NoPen); p.setBrush(QColor(GREEN)); p.drawRect(QRectF(0, 222, 256, 34))
    p.setBrush(QColor(YELLOW))
    for x, y, r in ((30, 40, 9), (226, 30, 6), (20, 118, 6), (238, 128, 8)):
        p.save(); p.translate(x - r, y - r); p.scale(r / 23, r / 23)
        p.drawPath(line((23, 3), (26.5, 19.5), (43, 23), (26.5, 26.5), (23, 43), (19.5, 26.5), (3, 23), (19.5, 19.5), (23, 3))); p.restore()
    roof = line((26, 104), (128, 22), (230, 104)); roof.closeSubpath()
    for pen, fill in ((QPen(Qt.white, 20, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin), Qt.white), (QPen(Qt.black, 10, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin), QColor(YELLOW))):
        p.setPen(pen); p.setBrush(fill)
        p.drawRect(QRectF(182, 34, 16, 40)); p.drawPath(roof)
    p.setPen(Qt.NoPen); p.setBrush(Qt.white); p.drawRoundedRect(QRectF(41, 101, 174, 143), 16, 16)
    p.setBrush(Qt.black); p.drawRoundedRect(QRectF(46, 104, 164, 135), 12, 12)
    p.setBrush(QColor(RED)); p.drawRoundedRect(QRectF(54, 112, 148, 114), 8, 8)
    for x in (98, 158):
        p.setPen(QPen(Qt.black, 6)); p.setBrush(Qt.white); p.drawEllipse(QPointF(x, 156), 21, 21)
        p.setPen(Qt.NoPen); p.setBrush(Qt.black); p.drawEllipse(QPointF(x, 162), 11, 11)
    p.setPen(QPen(Qt.black, 6, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush); p.drawArc(QRectF(108, 176, 40, 30), 200 * 16, 140 * 16)
    p.end()
    image.convertToFormat(QImage.Format_RGB32).save(str(ROOT / "icon.png"))


icons()
way()
roofs()
gables()
app_icon()
