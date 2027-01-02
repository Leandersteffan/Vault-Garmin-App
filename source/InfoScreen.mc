import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Explains something on a few pages. UP/DOWN turn the page, START goes to the
// next page and leaves after the last one, BACK leaves.
class InfoView extends WatchUi.View {

    private var _title as String;
    private var _pages as Array<ResourceId>;
    private var _page as Number = 0;

    function initialize(title as String, pages as Array<ResourceId>) {
        View.initialize();
        _title = title;
        _pages = pages;
    }

    function turn(step as Number) as Void {
        _page = (_page + step + _pages.size()) % _pages.size();
        WatchUi.requestUpdate();
    }

    function isLastPage() as Boolean {
        return _page == _pages.size() - 1;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 14, Graphics.FONT_SMALL, Ui.ACCENT, _title);
        Ui.text(dc, 52, Graphics.FONT_TINY, Graphics.COLOR_WHITE, Ui.str(_pages[_page]));
        Ui.text(dc, 92, Graphics.FONT_XTINY, Ui.DIM, (_page + 1) + "/" + _pages.size());
    }
}

class InfoDelegate extends WatchUi.BehaviorDelegate {

    private var _view as InfoView;
    private var _next as Method() as Void;

    function initialize(view as InfoView, next as Method() as Void) {
        BehaviorDelegate.initialize();
        _view = view;
        _next = next;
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
        if (_view.isLastPage()) {
            _next.invoke();
        } else {
            _view.turn(1);
        }
        return true;
    }

    function onBack() as Boolean {
        _next.invoke();
        return true;
    }
}
