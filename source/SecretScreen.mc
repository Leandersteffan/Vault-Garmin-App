import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Shows one entry. UP/DOWN change the page, START opens its menu, BACK returns
// to the list.
class SecretView extends WatchUi.View {

    private const COLUMNS = 9;
    private const ROWS = 5;

    private var _index as Number;
    private var _page as Number = 0;

    function initialize(index as Number) {
        View.initialize();
        _index = index;
    }

    private function _text() as ByteArray {
        return Session.entries.text(_index);
    }

    private function _pages() as Number {
        var perPage = COLUMNS * ROWS;
        return _text().size() <= perPage ? 1 : (_text().size() + perPage - 1) / perPage;
    }

    function turn(step as Number) as Void {
        _page = (_page + step + _pages()) % _pages();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        if (_index >= Session.entries.size()) {
            return;
        }
        var text = _text();
        var start = _page * COLUMNS * ROWS;
        var columns = text.size() < COLUMNS ? text.size() : COLUMNS;
        var left = dc.getWidth() / 2 - (columns - 1) * Cells.WIDTH / 2;
        var rowHeight = 33;
        var rows = (text.size() - start + COLUMNS - 1) / COLUMNS;
        rows = rows > ROWS ? ROWS : rows;
        var top = dc.getHeight() * 51 / 100 - (rows - 1) * rowHeight / 2;
        for (var i = 0; i < COLUMNS * ROWS && start + i < text.size(); i++) {
            Cells.draw(dc, left + (i % COLUMNS) * Cells.WIDTH, top + (i / COLUMNS) * rowHeight, text[start + i]);
        }
        Ui.text(dc, 12, Graphics.FONT_XTINY, Ui.DIM, Flow.entryName(_index));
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
        Flow.entryMenu();
        return true;
    }

    function onMenu() as Boolean {
        Flow.entryMenu();
        return true;
    }

    function onBack() as Boolean {
        Flow.entryList();
        return true;
    }
}
