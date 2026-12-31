"""Makes the title of the README from our icon, for GitHub's dark and light pages: it can't show coloured text.
Use: QT_QPA_PLATFORM=offscreen python3 scripts/make-title.py     Needs PySide6 and the font Noto Sans."""
import os

from PySide6.QtCore import QPointF, QRectF, Qt
from PySide6.QtGui import QBrush, QColor, QFont, QFontMetricsF, QGuiApplication, QImage, QLinearGradient, QPainter, QPainterPath
from PySide6.QtSvg import QSvgRenderer

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "icon"))
app = QGuiApplication([])
icon = QSvgRenderer("strembloom.svg")
assert icon.isValid()
font = QFont("Noto Sans")
font.setPixelSize(112)
font.setBold(True)
first = QFontMetricsF(font).horizontalAdvance("Strem")
width = first + QFontMetricsF(font).horizontalAdvance("Bloom")
for name, text, start in (("dark", "#F4F1EA", "#A58BFF"), ("light", "#1B1E28", "#7A4DFF")):
    title = QImage(int(200 + width + 8), 176, QImage.Format_ARGB32)
    title.fill(Qt.transparent)
    painter = QPainter(title)
    painter.setRenderHint(QPainter.Antialiasing)
    icon.render(painter, QRectF(4, 8, 160, 160))
    colours = QLinearGradient(QPointF(196 + first, 0), QPointF(196 + width, 0))
    colours.setColorAt(0, QColor(start))
    colours.setColorAt(1, QColor("#FF6FA8"))
    for word, x, brush in (("Strem", 196, QBrush(QColor(text))), ("Bloom", 196 + first, QBrush(colours))):
        path = QPainterPath()
        path.addText(QPointF(x, 126), font, word)
        painter.fillPath(path, brush)
    painter.end()
    assert title.save("title-{}.png".format(name))
