import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Suggests a random code in groups of four digits. UP/DOWN change the length,
// START takes it.
class RandomCodeView extends WatchUi.View {

    private const LENGTHS = [8, 12, 16, 20] as Array<Number>;
    private var _index as Number = 1;

    function initialize() {
        View.initialize();
        var code = Session.firstCode;
        if (code == null) {
            Session.setFirstCode(CodeRules.randomCode(LENGTHS[_index]));
        } else {
            // Back from repeating it: show the same code again.
            _index = code.size() / 4 - 2;
        }
    }

    function turn(step as Number) as Void {
        _index = (_index + step + LENGTHS.size()) % LENGTHS.size();
        Session.setFirstCode(CodeRules.randomCode(LENGTHS[_index]));
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 18, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, Ui.str(Rez.Strings.RememberThis));
        var code = Session.firstCode;
        if (code == null) {
            return;
        }
        var rows = (code.size() + 7) / 8;
        var top = dc.getHeight() * 46 / 100 - (rows - 1) * 18;
        for (var i = 0; i < code.size(); i++) {
            var row = i / 8;
            var inRow = code.size() - row * 8 < 8 ? 4 : 8;
            var column = i % 8;
            var width = (inRow - 1) * Cells.WIDTH + (inRow > 4 ? 18 : 0);
            var x = dc.getWidth() / 2 - width / 2 + column * Cells.WIDTH + (column > 3 ? 18 : 0);
            Cells.draw(dc, x, top + row * 36, code[i]);
        }
        Ui.text(dc, 71, Graphics.FONT_XTINY, Ui.DIM, Ui.str(Rez.Strings.ChangeLength));
        Strength.draw(dc, code.slice(0, null));
    }
}

class RandomCodeDelegate extends WatchUi.BehaviorDelegate {

    private var _view as RandomCodeView;

    function initialize(view as RandomCodeView) {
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
        Flow.enterCode(:repeat);
        return true;
    }

    function onBack() as Boolean {
        Flow.codeMenu();
        return true;
    }
}
