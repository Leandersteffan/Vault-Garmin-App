import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class HomeView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        var exists = VaultFile.exists();
        _drawLock(dc, dc.getWidth() / 2, dc.getHeight() * 30 / 100, exists ? Ui.ACCENT : Ui.DIM);
        Ui.text(dc, 54, Graphics.FONT_LARGE, Graphics.COLOR_WHITE, Ui.str(Rez.Strings.AppName));

        var wait = exists ? Guard.remainingSeconds() : 0;
        if (wait > 0) {
            var time = (wait / 60) + ":" + (wait % 60).format("%02d");
            Ui.text(dc, 69, Graphics.FONT_SMALL, Ui.WARNING, Ui.str(Rez.Strings.Wait) + " " + time);
        } else {
            Ui.text(dc, 69, Graphics.FONT_SMALL, Graphics.COLOR_WHITE,
                Ui.str(exists ? Rez.Strings.StartUnlock : Rez.Strings.StartCreate));
        }
        Ui.text(dc, 84, Graphics.FONT_XTINY, Ui.DIM, Ui.str(Rez.Strings.HoldUpMenu));
    }

    private function _drawLock(dc as Graphics.Dc, x as Number, y as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(6);
        dc.drawArc(x, y - 8, 14, Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.fillRectangle(x - 17, y - 9, 6, 12);
        dc.fillRectangle(x + 11, y - 9, 6, 12);
        dc.fillRoundedRectangle(x - 24, y, 48, 36, 6);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y + 15, 5);
        dc.fillRectangle(x - 2, y + 17, 4, 10);
        dc.setPenWidth(1);
    }
}

class HomeDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        if (!VaultFile.exists()) {
            Flow.editText();
        } else if (Guard.remainingSeconds() > 0) {
            Ui.buzz();
        } else {
            Flow.enterCode(:unlock);
        }
        return true;
    }

    function onMenu() as Boolean {
        Flow.homeMenu();
        return true;
    }

    // Leaves the app.
    function onBack() as Boolean {
        return false;
    }
}
