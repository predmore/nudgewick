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


def circle(x, y, r):
    path = QPainterPath()
    path.addEllipse(QPointF(x, y), r, r)
    return path


UNDO = [line((15, 8), (6, 17), (15, 26)), line((6, 17), (29, 17), (43, 17, 43, 38, 29, 38), (17, 38))]
# On a field of 46 x 46: lines, and what is filled.
ICONS = {
    "back": ([line((28, 9), (14, 23), (28, 37))], []),
    "next": ([line((18, 9), (32, 23), (18, 37))], []),
    "undo": (UNDO, []),
    "redo": (UNDO, []),         # mirrored below
    "plus": ([line((23, 8), (23, 38)), line((8, 23), (38, 23))], []),
    "check": ([line((8, 25), (18, 35), (38, 12))], []),
    "close": ([line((11, 11), (35, 35)), line((35, 11), (11, 35))], []),
    "restart": ([line((37, 6), (37, 17), (26, 17)), line((36.5, 16.5), (30, 5, 13, 5, 8, 18), (4, 31, 15, 41, 25, 40), (32, 39, 37, 34, 38, 28))], []),
    "hint": ([line((16, 31), (16, 26, 9, 24, 9, 16), (9, 0, 37, 0, 37, 16), (37, 24, 30, 26, 30, 31), (16, 31)), line((17, 37), (29, 37)), line((20, 42.5), (26, 42.5))], []),
    "help": ([line((14, 15), (14, 3, 33, 3, 33, 15), (33, 23, 23, 22, 23, 30))], [circle(23, 39, 3)]),
}


def icons():
    for name, (lines, filled) in ICONS.items():
        for suffix, color in (("", "black"), ("-white", "white")):
            image, p = canvas(138, 46)
            if name == "redo":
                p.translate(46, 0)
                p.scale(-1, 1)
            p.setPen(QPen(QColor(color), 4.6, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin))
            for path in lines:
                p.drawPath(path)
            for path in filled:
                p.fillPath(path, QColor(color))
            p.end()
            image.save(str(ROOT / f"ui/icons/{name}{suffix}.png"))
    for name, fill, pen in (("star", "#ffff00", "black"), ("star-off", "white", "#8a8a8a")):
        image, p = canvas(138, 46)
        p.setPen(QPen(QColor(pen), 3.2, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin))
        p.setBrush(QColor(fill))
        p.drawPath(star(23, 25, 20))
        p.end()
        image.save(str(ROOT / f"ui/icons/{name}.png"))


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
app_icon()
