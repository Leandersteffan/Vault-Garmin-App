import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Shows the decrypted secret. UP/DOWN change the page, START opens the menu,
// BACK locks the vault.
class SecretView extends WatchUi.View {

    private const COLUMNS = 9;
    private const ROWS = 5;

    private var _page as Number = 0;

    function initialize() {
        View.initialize();
    }

    private function _pages() as Number {
        var perPage = COLUMNS * ROWS;
        return Session.text.length <= perPage ? 1 : (Session.text.length + perPage - 1) / perPage;
    }

    function turn(step as Number) as Void {
        _page = (_page + step + _pages()) % _pages();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        var text = Session.text;
        var start = _page * COLUMNS * ROWS;
        var columns = text.length < COLUMNS ? text.length : COLUMNS;
        var left = dc.getWidth() / 2 - (columns - 1) * Cells.WIDTH / 2;
        var rowHeight = 33;
        var rows = (text.length - start + COLUMNS - 1) / COLUMNS;
        rows = rows > ROWS ? ROWS : rows;
        var top = dc.getHeight() / 2 - (rows - 1) * rowHeight / 2;
        for (var i = 0; i < COLUMNS * ROWS && start + i < text.length; i++) {
            Cells.draw(dc, left + (i % COLUMNS) * Cells.WIDTH, top + (i / COLUMNS) * rowHeight, text.bytes[start + i]);
        }
        if (_pages() > 1) {
            Ui.text(dc, 92, Graphics.FONT_XTINY, Ui.DIM, (_page + 1) + "/" + _pages());
        }
    }
}

class SecretDelegate extends WatchUi.BehaviorDelegate {

    private var _view as SecretView;

    function initialize(view as SecretView) {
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
        Flow.secretMenu();
        return true;
    }

    function onMenu() as Boolean {
        Flow.secretMenu();
        return true;
    }

    function onBack() as Boolean {
        Nav.lockAndGoHome();
        return true;
    }
}
