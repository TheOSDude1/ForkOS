"""ForkOS (GPL-3.0-or-later): finestre trasparenti con lo sfondo sfocato per le
app di ForkOS (Impostazioni, Note, Promemoria, Calcolatrice, Centro software).

La percentuale è "Transparency" nel gruppo [Style] di forkosrc (0 = piene).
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


def transparency():
    """0-50, dalla scelta dell'utente o dal valore di serie"""
    dirs = [os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "/usr/share/forkos/xdg"]
    for d in dirs:
        group = ""
        try:
            with open(d + "/forkosrc", encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if line.startswith("["):
                        group = line
                    elif group == "[Style]" and line.startswith("Transparency="):
                        return max(0, min(50, int(line.partition("=")[2])))
        except (OSError, ValueError):
            pass
    return 20


def prepare(engine):
    """prima di caricare il QML: canale alfa e opacità ("glass", 0.5-1)"""
    from PySide6.QtQuick import QQuickWindow
    ok = _blur_function() is not None
    QQuickWindow.setDefaultAlphaBuffer(ok)
    engine.rootContext().setContextProperty("glass", 1 - transparency() / 100 if ok else 1.0)
    engine.rootContext().setContextProperty("glassAvailable", ok)


def blur(engine, on=None):
    """dopo il caricamento: sfoca lo sfondo dietro le finestre dell'app"""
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
