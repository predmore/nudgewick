"""Draws ui/icons/*.png and icon.png, the app's icon in AppLoad. python tools/icons.py
Icons come in black and in white, for a pressed button. They are pictures and not drawn by the app, so they are there at once."""
import math, os, pathlib
os.environ["QT_QPA_PLATFORM"] = "offscreen"
from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QColor, QGuiApplication, QImage, QPainter, QPainterPath, QPen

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
    "grid": ([rounded(6, 6, 14, 14), rounded(26, 6, 14, 14), rounded(6, 26, 14, 14), rounded(26, 26, 14, 14)], []),
}


def icons():
    for name, (lines, filled) in ICONS.items():
        for suffix, color in (("", "black"), ("-white", "white")):
            image, p = canvas(138, 46)
            p.setPen(QPen(QColor(color), 4.6, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin))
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
    pictures()


# ---- Things of the village, in color. Each comes in black ink and in white ink, for a pressed button.
YELLOW, ORANGE, SAND, GREEN, RED, ROSE, BLUE = "#ffff00", "#ff7600", "#ffd473", "#00be00", "#ff0000", "#ff8dd6", "#0057ff"


OFF = "#707070"           # Look.FADED: a thing that cannot be used now is drawn in its gray, without color


def shape(p, path, fill, ink, width=2.6):
    if ink == OFF and fill and fill != OFF: fill = "white"
    p.setPen(QPen(QColor(ink), width, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin) if ink else Qt.NoPen)
    p.setBrush(QColor(fill) if fill else Qt.NoBrush)
    p.drawPath(path)


def box(x, y, w, h, r=2.0):
    path = QPainterPath()
    path.addRoundedRect(QRectF(x, y, w, h), r, r)
    return path


def lantern(p, ink):            # a hint: Wick holds up a lantern
    shape(p, line((17, 9), (17, 3, 29, 3, 29, 9)), None, ink, 2.6)
    shape(p, box(13, 9, 20, 5, 1.5), ink, ink)
    shape(p, box(14, 14, 18, 21, 4), YELLOW, ink)
    shape(p, line((23, 31), (18.5, 26, 21, 21, 23, 18), (25, 21, 27.5, 26, 23, 31)), ORANGE, ink, 1.8)
    shape(p, box(12, 35, 22, 5, 1.5), ink, ink)


def broom(p, ink):              # to sweep the board clean and start over
    p.save(); p.translate(23, 23); p.rotate(32); p.scale(0.86, 0.86); p.translate(-23, -23)
    shape(p, box(20.5, 1, 5, 25, 2), SAND, ink)
    shape(p, line((14, 30), (32, 30), (37, 44), (9, 44), (14, 30)), ORANGE, ink)
    for x in (18, 23, 28):
        shape(p, line((x, 33), (x + (x - 23) * 0.35, 41)), None, ink, 1.8)
    shape(p, box(14, 25.5, 18, 5, 1.5), ink, ink)
    p.restore()


def foot(x, y, k=1.0):
    """A footprint walking left: the sole and four toes in front."""
    path = QPainterPath()
    path.addEllipse(QPointF(x, y), 7.2 * k, 4.4 * k)
    for dx, dy, r in ((-8.6, -3.6, 1.7), (-9.6, 0, 1.8), (-8.8, 3.6, 1.6), (-6.6, 6.2, 1.3)):
        path.addEllipse(QPointF(x + dx * k, y + dy * k), r * k, r * k)
    return path


def steps(p, ink):              # undo: footprints that turn back
    shape(p, line((40, 13), (40, 4, 26, 4, 22, 9)), None, ink, 2.6)
    shape(p, line((26, 5), (21.5, 9.5), (27, 12)), None, ink, 2.6)
    shape(p, foot(25, 24), ink, None)
    shape(p, foot(36, 37), ink, None)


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


PICTURES = {"lantern": lantern, "broom": broom, "steps": steps, "hill": hill, "brush": brush, "moon": moon, "sparkle": sparkle}


def pictures():
    for name, draw in PICTURES.items():
        for suffix, ink in (("", "black"), ("-white", "white"), ("-off", OFF)):
            if suffix and name in ("moon", "sparkle"): continue
            image, p = canvas(184, 46)
            draw(p, ink)
            p.end()
            image.save(str(ROOT / f"ui/icons/{name}{suffix}.png"))


# ---- Roofs over the board, one for each difficulty and board width. In cells: the board is `columns` + 0.17 wide, the roof
# stands out 0.22 on each side and is 0.85 high (ui/Board.qml uses the same numbers).
TIERS = ["#00be00", "#009aff", "#ffff00", "#ff7600", "#ff0000"]


def roofs():
    k = 120                                     # pixels to a cell
    for tier, color in enumerate(TIERS, 1):
        for columns in (4, 5):
            w, h = columns + 0.17 + 0.44, 0.85
            image = QImage(round(w * k), round(h * k), QImage.Format_ARGB32_Premultiplied)
            image.fill(Qt.transparent)
            p = QPainter(image)
            p.setRenderHint(QPainter.Antialiasing)
            p.scale(k, k)
            ink = QPen(Qt.black, 0.07, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin)
            p.setPen(ink); p.setBrush(QColor(color))
            p.drawRoundedRect(QRectF(w * 0.7, 0.08, 0.34, 0.6), 0.06, 0.06)              # the chimney, behind
            p.drawPath(line((0.06, h - 0.03), (w / 2, 0.1), (w - 0.06, h - 0.03), (0.06, h - 0.03)))
            p.setBrush(QColor("#ffff00"))                                               # a light in the attic
            p.drawEllipse(QPointF(w / 2, h * 0.58), 0.17, 0.17)
            p.setPen(QPen(Qt.black, 0.035))
            p.drawLine(QPointF(w / 2, h * 0.58 - 0.17), QPointF(w / 2, h * 0.58 + 0.17))
            p.drawLine(QPointF(w / 2 - 0.17, h * 0.58), QPointF(w / 2 + 0.17, h * 0.58))
            p.end()
            image.save(str(ROOT / f"ui/icons/roof-{tier}-{columns}.png"))


def gables():
    """The roof of a house in the street, in every color of ui/Look.js: steeper than the board's, 1.2 wide and 0.62 high
    to a house 1 wide."""
    k = 300
    for color in ("#00be00", "#009aff", "#ffff00", "#ff7600", "#ff0000", "#a1ffcb", "#0057ff", "#992aff", "#ff8dd6", "#ffd473"):
        image = QImage(round(1.2 * k), round(0.62 * k), QImage.Format_ARGB32_Premultiplied)
        image.fill(Qt.transparent)
        p = QPainter(image)
        p.setRenderHint(QPainter.Antialiasing)
        p.scale(k, k)
        p.setPen(QPen(Qt.black, 0.035, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin)); p.setBrush(QColor(color))
        p.drawRoundedRect(QRectF(0.78, 0.05, 0.15, 0.4), 0.03, 0.03)
        p.drawPath(line((0.03, 0.6), (0.6, 0.04), (1.17, 0.6), (0.03, 0.6)))
        p.end()
        image.save(str(ROOT / f"ui/icons/gable-{color[1:]}.png"))


def block(p, x, y, w, h, color):
    """A block as in ui/Block.qml: a black lip below, the body above it."""
    p.setPen(Qt.NoPen)
    p.setBrush(Qt.black)
    p.drawRoundedRect(QRectF(x, y, w, h), 13, 13)
    p.setBrush(QColor(color))
    p.drawRoundedRect(QRectF(x + 4, y + 4, w - 8, h - 13), 9, 9)


def app_icon():
    image, p = canvas(512, 256, Qt.white)
    block(p, 14, 14, 74, 228, "#009aff")
    block(p, 94, 14, 148, 74, "#ffff00")
    block(p, 94, 94, 148, 148, "#ff0000")
    sleepy = QPen(Qt.black, 6, Qt.SolidLine, Qt.RoundCap)
    p.setBrush(Qt.NoBrush)
    for x, y in ((37, 116), (65, 116), (152, 44), (184, 44)):
        p.setPen(sleepy)
        p.drawArc(QRectF(x - 9, y - 9, 18, 18), 180 * 16, 180 * 16)
    for x in (142, 194):
        p.setPen(QPen(Qt.black, 5))
        p.setBrush(Qt.white)
        p.drawEllipse(QPointF(x, 154), 18, 18)
        p.setPen(Qt.NoPen)
        p.setBrush(Qt.black)
        p.drawEllipse(QPointF(x - 5, 158), 9, 9)
    p.setBrush(Qt.NoBrush)
    p.setPen(sleepy)
    p.drawArc(QRectF(150, 174, 36, 28), 200 * 16, 140 * 16)
    p.end()
    image.convertToFormat(QImage.Format_RGB32).save(str(ROOT / "icon.png"))


icons()
roofs()
gables()
app_icon()
