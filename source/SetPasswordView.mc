import Toybox.Graphics;
import Toybox.WatchUi;

// Same 4-digit PIN entry as PinEntryView but stores plaintext to encrypt on confirm.
class SetPasswordView extends WatchUi.View {

    var _digits;
    var _pos;
    var _plaintext;

    function initialize(plaintext) {
        View.initialize();
        _digits = [0, 0, 0, 0];
        _pos = 0;
        _plaintext = (plaintext != null) ? plaintext : "";
    }

    function incDigit() {
        _digits[_pos] = (_digits[_pos] + 1) % 10;
    }

    function decDigit() {
        _digits[_pos] = (_digits[_pos] + 9) % 10;
    }

    function nextPos() {
        if (_pos < 3) { _pos++; }
    }

    function prevPos() {
        if (_pos > 0) { _pos--; }
    }

    function getPos() {
        return _pos;
    }

    function isLastPos() {
        return _pos == 3;
    }

    function getPinString() {
        return "" + _digits[0] + _digits[1] + _digits[2] + _digits[3];
    }

    function getPlaintext() {
        return _plaintext;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, 16, Graphics.FONT_SMALL, "PIN (4 Ziffern)", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var y = (h / 2);
        var spacing = 22;
        var startX = (w / 2) - (spacing * 3 / 2);

        for (var i = 0; i < 4; i++) {
            var x = startX + (i * spacing);
            var s = "" + _digits[i];
            dc.drawText(x, y, Graphics.FONT_LARGE, s, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            if (i == _pos) {
                dc.drawLine(x - 8, y + 18, x + 8, y + 18);
            }
        }
    }
}
