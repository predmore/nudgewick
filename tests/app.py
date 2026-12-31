"""One run of the packaged app without a screen: loads dist/nudgewick/resources.rcc under a random prefix, as AppLoad does,
taps with the mouse or a finger, and looks at what is there. Used by the tests and by tools."""
import faulthandler, json, os, pathlib, sys, time
faulthandler.dump_traceback_later(int(os.environ.get("WATCHDOG", 240)), exit=True)     # a test that hangs says where
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ["QT_QUICK_BACKEND"] = "software"
os.environ["QML_DISABLE_DISK_CACHE"] = "1"
from PySide6.QtCore import QPoint, QPointF, QResource, Qt, QUrl, qInstallMessageHandler
from PySide6.QtGui import QGuiApplication
from PySide6.QtQuick import QQuickView
from PySide6.QtTest import QTest

ROOT = pathlib.Path(__file__).resolve().parent.parent
PACKAGE = ROOT / os.environ.get("OUT", "dist") / "nudgewick"
warnings = []
qInstallMessageHandler(lambda kind, context, text: warnings.append(text) if "propagateSizeHints" not in text else None)
gui = QGuiApplication.instance() or QGuiApplication(sys.argv[:1])
finger = QTest.createTouchDevice()


class App:
    serial = 0

    def __init__(self, folder, width=1620, height=2160, wait=True):
        App.serial += 1
        self.prefix = f"/TEST{App.serial}"
        assert QResource.registerResource(str(PACKAGE / "resources.rcc"), self.prefix)
        self.view = QQuickView()
        self.view.setResizeMode(QQuickView.SizeRootObjectToView)
        self.view.setInitialProperties({"saveFile": QUrl.fromLocalFile(str(pathlib.Path(folder) / "nudgewick.ini")), "screenArea": 1620 * 2160})
        self.view.resize(width, height)
        self.view.setSource(QUrl("qrc:" + self.prefix + json.loads((PACKAGE / "manifest.json").read_text())["entry"]))
        self.root = self.view.rootObject()
        assert self.root, warnings
        self.view.show()
        QTest.qWaitForWindowExposed(self.view)
        if wait: self.settle()

    def settle(self, most=60, spare=True):
        """Until no puzzle is being made any more; with spare=False only until nobody waits for one."""
        QTest.qWait(1)
        end = time.time() + most
        while self.root.property("busy") if not spare else not self.root.property("idle"):
            assert time.time() < end, "it is still working"
            QTest.qWait(1)
        QTest.qWait(1)

    def close(self):
        self.root.unloading()
        self.view.close()
        self.view.deleteLater()
        QTest.qWait(20)
        QResource.unregisterResource(str(PACKAGE / "resources.rcc"), self.prefix)

    def items(self, item=None):
        for child in (item or self.root).childItems():
            if child.isVisible() and child.opacity():
                yield child
                yield from self.items(child)

    def find(self, name):
        for item in self.items():
            if item.objectName() == name: return item
        raise AssertionError("not on the screen: " + name)

    def has(self, name): return any(i.objectName() == name for i in self.items())
    def text(self, name): return self.find(name).property("text")
    def middle(self, name): i = self.find(name); return i.mapToScene(QPointF(i.width() / 2, i.height() / 2))

    def tap(self, p, touch=False, wait=True):
        p = QPoint(round(p.x()), round(p.y()))
        if touch:
            QTest.touchEvent(self.view, finger).press(0, p, self.view).commit()
            QTest.touchEvent(self.view, finger).release(0, p, self.view).commit()
        else: QTest.mouseClick(self.view, Qt.LeftButton, Qt.NoModifier, p)
        if wait: self.settle()

    def press(self, name, **how): self.tap(self.middle(name), **how)

    # ---- on the board
    def page(self): return self.root.findChild(type(self.root), "play")
    def js(self, item, name):
        v = item.property(name)
        return v.toVariant() if hasattr(v, "toVariant") else v
    def cell(self, n, right=0, down=0):
        """The middle of a cell of the board, in the window."""
        board = self.find("board"); size = board.property("cell"); columns = board.property("columns"); rim = board.property("rim")
        return board.mapToScene(QPointF(rim + (n % columns + 0.5 + right) * size, rim + (n // columns + 0.5 + down) * size))
    def swipe(self, n, right, down):
        a, b = self.cell(n).toPoint(), self.cell(n, right, down).toPoint()
        QTest.mousePress(self.view, Qt.LeftButton, Qt.NoModifier, a); QTest.mouseMove(self.view, b); QTest.mouseRelease(self.view, Qt.LeftButton, Qt.NoModifier, b)
        self.settle()
    def puzzle(self): return self.js(self.find("play"), "puzzle")
    def game(self): return self.js(self.find("play"), "game")

    def hits(self):
        """Everything that answers a finger: [(name, rectangle in the window)]."""
        return [(i.parentItem().objectName() or i.objectName(), i.mapRectToScene(i.boundingRect())) for i in self.items() if i.objectName().startswith("hit")]

    def shot(self, path):
        path = pathlib.Path(path)
        path.parent.mkdir(parents=True, exist_ok=True)
        assert self.view.grabWindow().save(str(path)), path
