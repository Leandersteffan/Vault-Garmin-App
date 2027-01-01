import Toybox.Graphics;
import Toybox.WatchUi;

// Simple custom menu view: draws two options and highlights the selected one.
class MainMenuView extends WatchUi.View {

    var _selected; // 0 = Read, 1 = Edit, 2 = Test crypto, 3 = Test storage, 4 = Clear vault, 5 = Write demo vault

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
        // If a picker/delegate queued an action, handle it when we return to menu.
        try {
            var pending = NavQueue.consumePending();
            if (pending != null) {
                if (pending[:kind] == "secret") {
                    var v = new SecretView(pending[:payload]);
                    WatchUi.pushView(v, new SecretDelegate(v), WatchUi.SLIDE_LEFT);
                    return;
                } else if (pending[:kind] == "message") {
                    WatchUi.pushView(new MessageView("Vault", pending[:payload]), new MessageDelegate(), WatchUi.SLIDE_LEFT);
                    return;
                }
            }
        } catch (e) {
            // ignore
        }

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();

        // Title
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            w / 2,
            h / 4,
            Graphics.FONT_MEDIUM,
            "Vault",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Option 1: Read secret
        var c0 = (_selected == 0) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 40) / 100, Graphics.FONT_MEDIUM, "Read secret", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Option 2: Edit / Create
        var c1 = (_selected == 1) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c1, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 55) / 100, Graphics.FONT_MEDIUM, "Edit / Create", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Option 3: Test crypto
        var c2 = (_selected == 2) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c2, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 65) / 100, Graphics.FONT_MEDIUM, "Test crypto", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Option 4: Test storage
        var c3 = (_selected == 3) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c3, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 68) / 100, Graphics.FONT_MEDIUM, "Test storage", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Option 5: Clear vault (for testing: see "Saved then read OK" after this)
        var c4 = (_selected == 4) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 80) / 100, Graphics.FONT_MEDIUM, "Clear vault", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Option 6: Write demo vault (password: 1234)
        var c5 = (_selected == 5) ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE;
        dc.setColor(c5, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h * 92) / 100, Graphics.FONT_SMALL, "Write demo vault", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

