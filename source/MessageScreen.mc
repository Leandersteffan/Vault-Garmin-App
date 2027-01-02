import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class MessageView extends WatchUi.View {

    private var _title as String;
    private var _body as String;

    function initialize(title as String, body as String) {
        View.initialize();
        _title = title;
        _body = body;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 30, Graphics.FONT_MEDIUM, Ui.ACCENT, _title);
        Ui.text(dc, 57, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, _body);
    }
}

// Any of START and BACK continues.
class MessageDelegate extends WatchUi.BehaviorDelegate {

    private var _next as Method() as Void;

    function initialize(next as Method() as Void) {
        BehaviorDelegate.initialize();
        _next = next;
    }

    function onSelect() as Boolean {
        _next.invoke();
        return true;
    }

    function onBack() as Boolean {
        _next.invoke();
        return true;
    }
}

// Version and how much hashing one guess costs for the stored vault.
class AboutView extends WatchUi.View {

    private var _cost as String = "-";

    function initialize() {
        View.initialize();
        var file = VaultFile.load();
        if (file != null) {
            _cost = (file.units * KeyDeriver.UNIT_BYTES / 1048576.0).format("%.1f") + " MB";
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 22, Graphics.FONT_MEDIUM, Ui.ACCENT, Ui.str(Rez.Strings.Version));
        Ui.text(dc, 45, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, Ui.str(Rez.Strings.AboutBody));
        Ui.text(dc, 72, Graphics.FONT_XTINY, Ui.DIM, Ui.str(Rez.Strings.CostPerGuess));
        Ui.text(dc, 81, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, _cost);
    }
}
