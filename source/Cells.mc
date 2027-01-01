import Toybox.Graphics;
import Toybox.Lang;

// Draws one character of the secret in a cell of fixed width. Digits are blue
// and symbols orange, so 0/O and 1/l/I cannot be mixed up when copying a
// password. Spaces are drawn as a small tray.
module Cells {

    const WIDTH = 20;

    function draw(dc as Graphics.Dc, x as Number, y as Number, code as Number) as Void {
        if (code == 0x20) {
            dc.setColor(Ui.DIM, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x - 6, y + 10, x + 6, y + 10);
            dc.drawLine(x - 6, y + 5, x - 6, y + 10);
            dc.drawLine(x + 6, y + 5, x + 6, y + 11);
            return;
        }
        var color = Ui.WARNING;
        if (code >= 0x30 && code <= 0x39) {
            color = Ui.ACCENT;
        } else if ((code >= 0x41 && code <= 0x5a) || (code >= 0x61 && code <= 0x7a)) {
            color = Graphics.COLOR_WHITE;
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_MEDIUM, code.toChar().toString(), Ui.CENTER);
    }
}
