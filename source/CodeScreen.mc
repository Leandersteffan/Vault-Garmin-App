import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Enter a code: UP/DOWN turn the wheel, START takes the character, BACK
// deletes. OK, other characters and, for a new code, an explanation are on the
// wheel above the first character. Holding UP is a shortcut for OK.
class CodeView extends WatchUi.View {

    private var _stage as Symbol;
    private var _title as String;
    private var _wheel as CharWheel;

    // Stages: :unlock, :first (new code) and :repeat (new code, second time).
    function initialize(stage as Symbol, title as String) {
        View.initialize();
        _stage = stage;
        _title = title;
        var ok = Ui.str(Rez.Strings.Ok);
        _wheel = stage == :first
            ? new CharWheel([:info, :set, :ok] as Array<Symbol>, [Ui.str(Rez.Strings.InfoItem), "", ok] as Array<String>, CharWheel.DIGITS)
            : new CharWheel([:set, :ok] as Array<Symbol>, ["", ok] as Array<String>, CharWheel.DIGITS);
        _spin();
    }

    private function _spin() as Void {
        _wheel.goToCharacter(WheelStart.next(_wheel.setSize()));
    }

    function turn(step as Number) as Void {
        _wheel.turn(step);
        WatchUi.requestUpdate();
    }

    function select() as Void {
        var special = _wheel.special();
        if (special == :ok) {
            submit();
            return;
        } else if (special == :info) {
            Flow.explainStrength();
            return;
        } else if (special == :set) {
            _wheel.nextSet();
        } else if (Session.code.add(_wheel.character())) {
            _spin();
        } else {
            Ui.buzz();
        }
        WatchUi.requestUpdate();
    }

    function submit() as Void {
        if (Session.code.length < CodeRules.MIN_LENGTH) {
            Ui.buzz();
            return;
        }
        var code = Session.code.copy();
        Session.code.clear();
        Flow.codeEntered(_stage, code);
    }

    function back() as Void {
        if (Session.code.length == 0) {
            Flow.codeCancelled(_stage);
        } else {
            Session.code.removeLast();
            WatchUi.requestUpdate();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 13, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, _title);
        _drawDots(dc);
        Ui.wheel(dc, 53, _wheel.label(-1), _wheel.label(0), _wheel.label(1));

        if (Session.code.length < CodeRules.MIN_LENGTH) {
            Ui.text(dc, 86, Graphics.FONT_XTINY, Ui.DIM, Ui.str(Rez.Strings.MinLength));
        } else if (_stage == :first) {
            Strength.draw(dc, Session.code.copy());
        } else {
            Ui.text(dc, 86, Graphics.FONT_XTINY, Ui.DIM, Ui.str(Rez.Strings.HoldUpOk));
        }
    }

    private function _drawDots(dc as Graphics.Dc) as Void {
        var count = Session.code.length;
        if (count < CodeRules.MIN_LENGTH) {
            count = CodeRules.MIN_LENGTH;
        }
        var gap = count > 12 ? 8 : 16;
        var radius = count > 12 ? 3 : 5;
        var x = dc.getWidth() / 2 - (count - 1) * gap / 2;
        var y = dc.getHeight() * 25 / 100;
        for (var i = 0; i < count; i++) {
            if (i < Session.code.length) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x + i * gap, y, radius);
            } else {
                dc.setColor(Ui.DIM, Graphics.COLOR_TRANSPARENT);
                dc.drawCircle(x + i * gap, y, radius);
            }
        }
    }
}

// Shows at the bottom of the screen how long a code would hold.
module Strength {

    const ONE_MONTH = 2600000.0d;
    const TEN_YEARS = 315576000.0d;

    function draw(dc as Graphics.Dc, code as ByteArray) as Void {
        var simple = CodeRules.isTooSimple(code);
        var seconds = CodeRules.secondsToCrack(code, code.size());
        VaultCrypto.wipe(code);
        var color = Graphics.COLOR_GREEN;
        if (simple || seconds < ONE_MONTH) {
            color = Graphics.COLOR_RED;
        } else if (seconds < TEN_YEARS) {
            color = Ui.WARNING;
        }
        Ui.text(dc, 81, Graphics.FONT_XTINY, color, simple ? Ui.str(Rez.Strings.EasyToGuess) : CodeRules.describe(seconds));
        Ui.text(dc, 89, Graphics.FONT_XTINY, Ui.DIM, Ui.str(simple ? Rez.Strings.TriedFirst : Rez.Strings.ToTryAll));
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
