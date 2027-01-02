"""ForkOS (GPL-3.0-or-later): cose comuni alle app di ForkOS (Impostazioni, Note,
Promemoria, Calcolatrice, Centro software).

Colonna a sinistra trasparente con lo sfondo sfocato, come su macOS: il resto
della finestra è pieno (lo disegna il QML di ogni app).

La percentuale è "Transparency" nel gruppo [Style] di forkosrc (0 = piene).
forkos-style la copia in "TransparencyShown" quando la applica davvero: le app
aperte seguono quella, così cambiano insieme a barre del titolo e altre app.
La sfocatura la fa KWin: si chiede con KWindowEffects, la stessa funzione usata
dalle app di KDE. Se manca, le finestre restano piene.
"""
import ctypes
import os
import sys

_FN = "_ZN14KWindowEffects16enableBlurBehindEP7QWindowbRK7QRegion"


def _blur_function():
    try:
        fn = getattr(ctypes.CDLL("libKF6WindowSystem.so.6"), _FN)
    except (OSError, AttributeError):
        return None
    fn.argtypes = [ctypes.c_void_p, ctypes.c_bool, ctypes.c_void_p]
    fn.restype = None
    return fn


def _config():
    return os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")


def transparency():
    """0-50, dalla scelta dell'utente o dal valore di serie"""
    dirs = [_config(), "/usr/share/forkos/xdg"]
    for d in dirs:
        group, found = "", {}
        try:
            with open(d + "/forkosrc", encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if line.startswith("["):
                        group = line
                    elif group == "[Style]" and line.startswith("Transparency"):
                        key, _, value = line.partition("=")
                        found[key] = max(0, min(50, int(value)))
        except (OSError, ValueError):
            pass
        for key in ("TransparencyShown", "Transparency"):
            if key in found:
                return found[key]
    return 20


def opacity(t):
    """dalla percentuale scelta (0-50) a quanto è piena la colonna: 20 -> 0.72"""
    return max(0.3, 1 - t * 0.014)


def prepare(engine):
    """prima di caricare il QML: canale alfa e opacità della colonna ("glass")"""
    from PySide6.QtQuick import QQuickWindow
    ok = _blur_function() is not None
    QQuickWindow.setDefaultAlphaBuffer(ok)
    engine.rootContext().setContextProperty("glass", opacity(transparency()) if ok else 1.0)
    engine.rootContext().setContextProperty("glassAvailable", ok)
    if ok:
        _follow(engine)


def _follow(engine):
    """le finestre già aperte seguono la trasparenza scelta nelle Impostazioni"""
    from PySide6.QtCore import QFileSystemWatcher, QTimer
    shown = [transparency()]
    # si guarda la cartella: KDE sostituisce il file a ogni scrittura
    watcher = QFileSystemWatcher([_config()], engine)
    timer = QTimer(engine)
    timer.setSingleShot(True)
    timer.setInterval(40)

    def check():
        t = transparency()
        if t != shown[0]:
            shown[0] = t
            engine.rootContext().setContextProperty("glass", opacity(t))
            blur(engine)
    timer.timeout.connect(check)
    watcher.directoryChanged.connect(lambda _path: timer.start())


def _free_search(engine):
    """Un clic fuori da una casella di testo (o Esc) la lascia, come su macOS.
    Solo per le caselle a una riga: l'area delle note tiene il cursore."""
    from PySide6.QtCore import QEvent, QObject, QPointF, Qt
    from PySide6.QtQuick import QQuickWindow

    class Filter(QObject):
        def eventFilter(self, win, ev):
            kind = ev.type()
            if kind not in (QEvent.Type.MouseButtonPress, QEvent.Type.ShortcutOverride):
                return False
            item = win.activeFocusItem()
            if item is None or not item.inherits("QQuickTextInput"):
                return False
            # ShortcutOverride arriva prima di tutto, anche dove Esc è una scorciatoia
            if kind == QEvent.Type.ShortcutOverride:
                if ev.key() == Qt.Key.Key_Escape:
                    item.setFocus(False)
                return False
            # la cornice della casella è il suo contenitore: lì dentro si continua a scrivere
            box = item.parentItem() or item
            p = box.mapFromScene(QPointF(ev.position()))
            if not (0 <= p.x() <= box.width() and 0 <= p.y() <= box.height() and box.height() < 80) \
                    and not item.contains(item.mapFromScene(QPointF(ev.position()))):
                item.setFocus(False)
            return False
    f = Filter(engine)
    for w in engine.rootObjects():
        if isinstance(w, QQuickWindow):
            w.installEventFilter(f)


def blur(engine, on=None):
    """dopo il caricamento: sfoca lo sfondo dietro le finestre dell'app"""
    if on is None and not getattr(engine, "_forkos_caselle", False):
        engine._forkos_caselle = True
        _free_search(engine)
    fn = _blur_function()
    if fn is None:
        return
    from PySide6.QtGui import QRegion, QWindow
    from shiboken6 import Shiboken
    region = QRegion()
    for w in engine.rootObjects():
        if isinstance(w, QWindow):
            fn(Shiboken.getCppPointer(w)[0], transparency() > 0 if on is None else on, Shiboken.getCppPointer(region)[0])


if __name__ == "__main__":
    sys.exit(0 if _blur_function() else 1)
