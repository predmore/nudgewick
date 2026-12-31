"""Opens the built game in a window on this computer, the way AppLoad loads it. ./build.sh run
  python tools/run.py [--size 810x1080] [--save FOLDER]
Plays are kept in .deps/play, or in FOLDER. The mouse is the finger."""
import argparse, json, os, pathlib, sys
from PySide6.QtCore import QResource, QUrl
from PySide6.QtGui import QGuiApplication
from PySide6.QtQuick import QQuickView

ROOT = pathlib.Path(__file__).resolve().parent.parent
options = argparse.ArgumentParser()
options.add_argument("--size", default="810x1080", help="of the window; the Paper Pro has 1620x2160")
options.add_argument("--save", default=str(ROOT / ".deps/play"), help="folder for what is saved")
options = options.parse_args()
width, height = map(int, options.size.split("x"))

app = QGuiApplication(sys.argv[:1])
assert QResource.registerResource(str(ROOT / os.environ.get("OUT", "dist") + "/nudgewick/resources.rcc"), "/local")
view = QQuickView()
view.setTitle("Nudgewick")
view.setResizeMode(QQuickView.SizeRootObjectToView)
view.setInitialProperties({"saveFile": QUrl.fromLocalFile(f"{options.save}/nudgewick.ini"), "screenArea": width * height})
view.resize(width, height)
view.setSource(QUrl("qrc:/local" + json.loads((ROOT / "manifest.json").read_text())["entry"]))
view.rootObject().close.connect(app.quit)
view.show()
app.exec()
