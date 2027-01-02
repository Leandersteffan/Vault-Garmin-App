import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Types a text: UP/DOWN turn the wheel, START takes the character, BACK
// deletes, holding UP opens the menu with Done.
//
// Garmin's own TextPicker is not used. It closes whatever screen is on top
// after the text was confirmed, and it returns the text as a String that cannot
// be wiped from memory.
class TextEditView extends WatchUi.View {

    private const SHOWN = 10;

    private var _wheel as CharWheel;

    function initialize(forName as Boolean) {
        View.initialize();
        var done = Ui.str(Rez.Strings.Done);
        var space = Ui.str(Rez.Strings.Space);
        _wheel = forName
            ? new CharWheel([:done, :set, :space] as Array<Symbol>, [done, "", space] as Array<String>, CharWheel.LETTERS)
            : new CharWheel([:info, :gap, :done, :set, :space] as Array<Symbol>,
                [Ui.str(Rez.Strings.InfoItem), Ui.str(Rez.Strings.Gap), done, "", space] as Array<String>, CharWheel.LETTERS);
    }

    function turn(step as Number) as Void {
        _wheel.turn(step);
        WatchUi.requestUpdate();
    }

    function select() as Void {
        var special = _wheel.special();
        if (special == :done) {
            Flow.textDone();
            return;
        } else if (special == :info) {
            Flow.explainSplit();
            return;
        } else if (special == :set) {
            _wheel.nextSet();
        } else {
            var code = special == :gap ? Cells.GAP : (special == :space ? 0x20 : _wheel.character());
            if (!Session.draft.add(code)) {
                Ui.buzz();
            }
        }
        WatchUi.requestUpdate();
    }

    function back() as Void {
        if (Session.draft.length == 0) {
            Flow.textDiscarded();
        } else {
            Session.draft.removeLast();
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        var draft = Session.draft;
        Ui.text(dc, 10, Graphics.FONT_XTINY, Ui.DIM, draft.length + "/" + draft.limit);

        // The end of the text with a cursor behind it.
        var first = draft.length > SHOWN - 1 ? draft.length - (SHOWN - 1) : 0;
        var shown = draft.length - first + 1;
        var x = dc.getWidth() / 2 - (shown - 1) * Cells.WIDTH / 2;
        var y = dc.getHeight() * 25 / 100;
        for (var i = first; i < draft.length; i++) {
            Cells.draw(dc, x, y, draft.bytes[i]);
            x += Cells.WIDTH;
        }
        dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 7, y + 13, 14, 3);

        Ui.wheel(dc, 57, _wheel.label(-1), _wheel.label(0), _wheel.label(1));
        Ui.text(dc, 87, Graphics.FONT_XTINY, Ui.DIM, Ui.str(Rez.Strings.HoldUpMenu));
    }
}

class TextEditDelegate extends WatchUi.BehaviorDelegate {

    private var _view as TextEditView;

    function initialize(view as TextEditView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        Session.touch();
        _view.turn(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        Session.touch();
        _view.turn(-1);
        return true;
    }

    function onSelect() as Boolean {
        Session.touch();
        _view.select();
        return true;
    }

    function onMenu() as Boolean {
        Flow.typingMenu();
        return true;
    }

    function onBack() as Boolean {
        Session.touch();
        _view.back();
        return true;
    }
}
