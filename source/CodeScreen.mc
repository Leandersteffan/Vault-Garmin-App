import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Enter the code: UP/DOWN turn the wheel, START takes the digit, BACK deletes.
// OK is on the wheel between 9 and 0. Holding UP is a shortcut for OK.
class CodeView extends WatchUi.View {

    private const OK = 10;

    private var _purpose as Symbol;
    private var _title as String;
    private var _code as TextBuffer = new TextBuffer(CodeRules.MAX_DIGITS);
    private var _position as Number = 0;

    function initialize(purpose as Symbol) {
        View.initialize();
        _purpose = purpose;
        _title = Ui.str(purpose == :unlock ? Rez.Strings.EnterCode
            : (purpose == :create ? Rez.Strings.NewCode : Rez.Strings.RepeatCode));
        _position = WheelStart.next();
    }

    function onHide() as Void {
        _code.clear();
    }

    function turn(step as Number) as Void {
        _position = (_position + step + 11) % 11;
        WatchUi.requestUpdate();
    }

    function select() as Void {
        if (_position == OK) {
            submit();
        } else if (_code.add(0x30 + _position)) {
            _position = WheelStart.next();
            WatchUi.requestUpdate();
        } else {
            Ui.buzz();
        }
    }

    function submit() as Void {
        if (_code.length < CodeRules.MIN_DIGITS) {
            Ui.buzz();
            return;
        }
        var code = _code.bytes.slice(0, _code.length);
        _code.clear();
        Flow.codeEntered(_purpose, code);
    }

    function back() as Void {
        if (_code.length == 0) {
            Flow.codeCancelled();
        } else {
            _code.removeLast();
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 14, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, _title);
        _drawDots(dc);
        Ui.wheel(dc, 57, _label(_position - 1), _label(_position), _label(_position + 1));

        var hint = "";
        var color = Ui.DIM;
        if (_code.length < CodeRules.MIN_DIGITS) {
            hint = Ui.str(Rez.Strings.MinDigits);
        } else if (_purpose == :create) {
            var strong = _code.length >= 12;
            hint = Ui.str(strong ? Rez.Strings.Strong : Rez.Strings.LongerIsBetter);
            color = strong ? Graphics.COLOR_GREEN : Ui.WARNING;
        } else {
            hint = Ui.str(Rez.Strings.HoldUpOk);
        }
        Ui.text(dc, 87, Graphics.FONT_XTINY, color, hint);
    }

    private function _label(position as Number) as String {
        var p = (position + 11) % 11;
        return p == OK ? Ui.str(Rez.Strings.Ok) : p.toString();
    }

    private function _drawDots(dc as Graphics.Dc) as Void {
        var count = _code.length > CodeRules.MIN_DIGITS ? _code.length : CodeRules.MIN_DIGITS;
        var gap = count > 12 ? 8 : 16;
        var radius = count > 12 ? 3 : 5;
        var x = dc.getWidth() / 2 - (count - 1) * gap / 2;
        var y = dc.getHeight() * 27 / 100;
        for (var i = 0; i < count; i++) {
            if (i < _code.length) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + i * gap, y, radius);
            } else {
                dc.setColor(Ui.DIM, Graphics.COLOR_TRANSPARENT);
                dc.drawCircle(x + i * gap, y, radius);
            }
        }
    }
}

class CodeDelegate extends WatchUi.BehaviorDelegate {

    private var _view as CodeView;

    function initialize(view as CodeView) {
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
        Session.touch();
        _view.submit();
        return true;
    }

    function onBack() as Boolean {
        Session.touch();
        _view.back();
        return true;
    }
}
