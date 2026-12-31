"""Puts the screens of preview/ on a tablet for the README: docs/showcase/*.webp.   .deps/venv/bin/python tools/showcase.py
The tablet is drawn here from sizes in millimeters: an 11.8 inch screen in a plain body. No photo, logo or artwork of
reMarkable is used. The screens are not retouched, only laid on paper white instead of pure white."""
import os, pathlib
os.environ["QT_QPA_PLATFORM"] = "offscreen"
from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QColor, QGuiApplication, QImage, QLinearGradient, QPainter

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCREEN = QRectF(9, 9, 179.8, 239.7)             # 1620 x 2160 at 229 dots to the inch, inside the bezel
BODY = QRectF(0, 0, 201.8, 257.7)


def tablet(p, name, x, y, k):
    """At x, y; one unit is a millimeter, k pixels wide."""
    p.save()
    p.translate(x, y)
    p.scale(k, k)
    p.setPen(Qt.NoPen)
    for n in range(14):                         # a soft shadow, from thin layers
        p.setBrush(QColor(0, 0, 0, 7))
        p.drawRoundedRect(BODY.adjusted(-n * .9, 1 - n * .5, n * .9, 2.5 + n * 1.1), 7 + n, 7 + n)
    metal = QLinearGradient(QPointF(0, 0), BODY.bottomRight())
    metal.setColorAt(0, QColor("#a39e96")); metal.setColorAt(1, QColor("#5f5b55"))
    p.setBrush(metal)
    p.drawRoundedRect(BODY, 6.5, 6.5)
    p.setBrush(QColor("#45423e"))
    p.drawRoundedRect(BODY.adjusted(.9, .9, -.9, -.9), 5.6, 5.6)
    screen = QImage(str(ROOT / f"preview/{name}.png")).convertToFormat(QImage.Format_RGB32)
    q = QPainter(screen)
    q.setCompositionMode(QPainter.CompositionMode_Multiply)
    q.fillRect(screen.rect(), QColor("#faf8f3"))
    q.end()
    screen = screen.scaled(round(SCREEN.width() * k), round(SCREEN.height() * k), Qt.IgnoreAspectRatio, Qt.SmoothTransformation)
    p.drawImage(SCREEN, screen)
    p.restore()


def scene(out, width, height, *tablets):
    image = QImage(width, height, QImage.Format_ARGB32_Premultiplied)
    image.fill(Qt.transparent)
    p = QPainter(image)
    p.setRenderHints(QPainter.Antialiasing | QPainter.SmoothPixmapTransform)
    for t in tablets: tablet(p, *t)
    p.end()
    path = ROOT / f"docs/showcase/{out}.webp"
    path.parent.mkdir(parents=True, exist_ok=True)
    assert image.save(str(path), "WEBP", 90)
    print(path.relative_to(ROOT), path.stat().st_size // 1024, "KB")


app = QGuiApplication(["showcase"])
scene("hero", 1800, 1340, ("home", 50, 165, 3.7), ("solved", 1750 - 3.7 * BODY.width(), 165, 3.7), ("play", 900 - 4.75 * BODY.width() / 2, 38, 4.75))
for name in ("home", "expert", "levels", "people"):
    scene(name, 960, 1200, (name, 480 - 4.2 * BODY.width() / 2, 42, 4.2))
