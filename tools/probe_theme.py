"""Creates Purrlescence once for each set of settings given, and prints the values each one resolves to, as JSON.

python probe_theme.py <YASB source checkout> <themes folder> '<JSON list of settings objects>'

Each settings object holds Purrlescence's properties, such as {"flavor": "mocha"}, and may hold "scheme": "dark" or
"light" (the default) for Windows' mode. "settingsJson" is written to the settings file the theme reads, which is
otherwise a file that doesn't exist, so the user's own is never read; "rewriteJson" replaces it once the theme is
made, and then the theme's reloadSettings() runs, unless "reload" is false. Run it with the checkout's own Python (its
.venv), which has YASB's packages. It opens no window.
"""

import json
import os
import sys
import tempfile

yasb_source, themes, settings_list = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])
sys.path.insert(0, os.path.join(yasb_source, "src"))
os.environ["YASB_CONFIG_HOME"] = tempfile.mkdtemp(prefix="catelier-probe-")
SETTINGS_FOLDER = tempfile.mkdtemp(prefix="catelier-probe-settings-")
# Windows' own platform, not "offscreen": only it can switch between dark and light mode. No window is opened.

from PyQt6.QtCore import QMetaObject, Qt, QUrl  # noqa: E402
from PyQt6.QtGui import QColor, QGuiApplication  # noqa: E402
from PyQt6.QtQml import QJSValue, QQmlComponent, QQmlEngine  # noqa: E402

from core.qml_types import register_qml_types  # noqa: E402  # type: ignore
from settings import QML_IMPORT_PATH  # noqa: E402  # type: ignore

COLORS = ["text", "textSecondary", "textTertiary", "textDisabled", "textOnAccent", "background", "backgroundSecondary",
          "card", "cardBorder", "border", "divider", "hover", "pressed", "selected", "control", "controlHover",
          "controlPressed", "controlBorder", "smoke", "accent", "success", "warning", "critical"]
GROUPS = {"colors": COLORS, "bar": ["background", "border"], "popup": ["background", "border", "radius"],
          "menu": ["background", "border", "radius"]}
EXTRAS = ["flavor", "pill", "radius", "pillRadius", "itemRadius", "compact", "pillInset", "pillGap", "pillPadding",
          "iconPillPadding", "widgetSpacing", "rowSpacing", "popupPadding", "workspacePaddingX", "workspacePaddingY",
          "workspaceSpacing", "barBorderWidth"]


def plain(value):
    return value.name(QColor.NameFormat.HexArgb) if isinstance(value, QColor) else value


app = QGuiApplication([])
register_qml_types()
engine = QQmlEngine()
engine.addImportPath(QML_IMPORT_PATH)

def write_text(path, text):
    with open(path, "w", encoding="utf-8") as file:
        file.write(text)


results = []
for number, settings in enumerate(settings_list):
    settings_file = os.path.join(SETTINGS_FOLDER, f"{number}.json").replace("\\", "/")
    if "settingsJson" in settings:
        write_text(settings_file, settings.pop("settingsJson"))
    rewrite = settings.pop("rewriteJson", None)
    reload = settings.pop("reload", True)
    settings.setdefault("settingsFile", settings_file)
    scheme = Qt.ColorScheme.Dark if settings.pop("scheme", "light") == "dark" else Qt.ColorScheme.Light
    app.styleHints().setColorScheme(scheme)
    app.processEvents()
    if app.styleHints().colorScheme() != scheme:
        sys.exit(f"Qt did not switch to the {scheme.name} color scheme")
    body = "".join(f"    {key}: {json.dumps(value)}\n" for key, value in settings.items())
    component = QQmlComponent(engine)
    # A file in the themes folder, so the import finds Purrlescence the way the user's catelier.qml does
    component.setData(f'import "avodahrwx.purrlescence"\n\nPurrlescence {{\n{body}}}\n'.encode(),
                      QUrl.fromLocalFile(os.path.join(themes, "probe.qml")))
    theme = component.create()
    if theme is None:
        sys.exit("\n".join(error.toString() for error in component.errors()))
    if rewrite is not None:
        write_text(settings_file, rewrite)
        if reload:
            QMetaObject.invokeMethod(theme, "reloadSettings")
        app.processEvents()
    result = {group: {name: plain(theme.property(group).property(name)) for name in names}
              for group, names in GROUPS.items()}
    result["bar"]["font"] = theme.property("bar").property("font").family()
    extras = theme.property("purrlescence")
    result["purrlescence"] = {name: plain(extras.property(name)) for name in EXTRAS}
    # The entries the theme offers the Prefs widget, and the section and file they go to
    items = theme.property("prefsItems")
    result["prefsItems"] = items.toVariant() if isinstance(items, QJSValue) else items
    result["settingsId"] = theme.property("settingsId")
    results.append(result)
    theme.deleteLater()

print(json.dumps(results))
