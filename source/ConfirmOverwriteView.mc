import Toybox.Graphics;
import Toybox.WatchUi;

// Two options: Yes / No for "Replace existing secret?"
class ConfirmOverwriteView extends WatchUi.View {

    var _selected; // 0 = Yes, 1 = No

    function initialize() {
        View.initialize();
        _selected = 0;
    }

    function setSelected(index) {
        _selected = index;
    }

    function getSelected() {
        return _selected;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, 24, Graphics.FONT_SMALL, "Replace secret?", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var c0 = (_selected == 0) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 45) / 100, Graphics.FONT_MEDIUM, "Yes", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var c1 = (_selected == 1) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c1, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 65) / 100, Graphics.FONT_MEDIUM, "No", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
