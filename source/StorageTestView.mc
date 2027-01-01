import Toybox.Graphics;
import Toybox.WatchUi;

// Shows result of storage test: "Stored OK", "Empty", "Save fail", etc.
class StorageTestView extends WatchUi.View {

    private var _message;

    function initialize(message) {
        View.initialize();
        _message = message;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.drawText(w / 2, h / 2 - 20, Graphics.FONT_MEDIUM, _message, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w / 2, h / 2 + 20, Graphics.FONT_SMALL, "Back to exit", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
