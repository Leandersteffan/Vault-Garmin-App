import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Types the secret: UP/DOWN turn the wheel, START takes the character, BACK
// deletes, holding UP opens the menu with Done.
//
// Garmin's own TextPicker is not used. It closes whatever screen is on top
// after the text was confirmed, and it returns the text as a String that cannot
// be wiped from memory.
class TextEditView extends WatchUi.View {

    private const DONE = 0;
    private const SWITCH = 1;
    private const SPACE = 2;
    private const SPECIALS = 3;
    private const SHOWN = 11;

    private const SETS = [
        "abcdefghijklmnopqrstuvwxyz",
        "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
        "0123456789",
        ".,-_!?@#$%&*+=/\\:;'\"()[]{}<>|^~`"
    ] as Array<String>;
    private const SET_NAMES = ["abc", "ABC", "123", "#$&"] as Array<String>;

    private var _set as Number = 0;
    private var _position as Number = SPECIALS;
    private var _done as String;
    private var _space as String;

    function initialize() {
        View.initialize();
        _done = Ui.str(Rez.Strings.Done);
        _space = Ui.str(Rez.Strings.Space);
    }

    private function _count() as Number {
        return SPECIALS + SETS[_set].length();
    }

    function turn(step as Number) as Void {
        _position = (_position + step + _count()) % _count();
        WatchUi.requestUpdate();
    }

    function select() as Void {
        if (_position == DONE) {
            if (Session.draft.length == 0) {
                Ui.buzz();
            } else {
                Flow.textDone();
            }
            return;
        }
        if (_position == SWITCH) {
            _set = (_set + 1) % SETS.size();
        } else {
            var code = 0x20;
            if (_position != SPACE) {
                code = SETS[_set].toCharArray()[_position - SPECIALS].toNumber();
            }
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

    private function _label(position as Number) as String {
        var p = (position + _count()) % _count();
        if (p == DONE) {
            return _done;
        } else if (p == SWITCH) {
            return SET_NAMES[(_set + 1) % SETS.size()];
        } else if (p == SPACE) {
            return _space;
        }
        return SETS[_set].substring(p - SPECIALS, p - SPECIALS + 1) as String;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        var draft = Session.draft;
        Ui.text(dc, 10, Graphics.FONT_XTINY, Ui.DIM, draft.length + "/" + VaultCrypto.TEXT_MAX);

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

        Ui.wheel(dc, 57, _label(_position - 1), _label(_position), _label(_position + 1));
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
