import Toybox.Graphics;
import Toybox.WatchUi;

// Shows result of Crypto.runSelfTest(): "Crypto OK" or "Crypto fail".
class CryptoTestView extends WatchUi.View {

    private var _passed;

    function initialize(passed) {
        View.initialize();
        _passed = passed;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var msg = _passed ? "Crypto OK" : "Crypto fail";
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.drawText(w / 2, h / 2 - 20, Graphics.FONT_MEDIUM, msg, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w / 2, h / 2 + 20, Graphics.FONT_SMALL, "Back to exit", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
