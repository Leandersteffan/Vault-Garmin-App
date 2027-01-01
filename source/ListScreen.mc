import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// A small menu. Items are pairs of [id, label resource].
class ListView extends WatchUi.View {

    private var _title as String;
    private var _items as Array;
    private var _selected as Number = 0;

    function initialize(title as ResourceId, items as Array) {
        View.initialize();
        _title = Ui.str(title);
        _items = items;
    }

    function turn(step as Number) as Void {
        _selected = (_selected + step + _items.size()) % _items.size();
        WatchUi.requestUpdate();
    }

    function selectedId() as Symbol {
        return (_items[_selected] as Array)[0] as Symbol;
    }

    private function _label(index as Number) as String {
        if (index < 0 || index >= _items.size()) {
            return "";
        }
        return Ui.str((_items[index] as Array)[1] as ResourceId);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 18, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, _title);
        Ui.wheel(dc, 55, _label(_selected - 1), _label(_selected), _label(_selected + 1));
    }
}

class ListDelegate extends WatchUi.BehaviorDelegate {

    private var _view as ListView;
    private var _back as Method() as Void;

    function initialize(view as ListView, back as Method() as Void) {
        BehaviorDelegate.initialize();
        _view = view;
        _back = back;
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
        Flow.picked(_view.selectedId());
        return true;
    }

    function onBack() as Boolean {
        _back.invoke();
        return true;
    }
}
