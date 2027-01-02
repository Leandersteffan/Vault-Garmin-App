import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// A menu. Items are pairs of [id, label].
class ListView extends WatchUi.View {

    private var _title as String;
    private var _items as Array;
    private var _selected as Number;

    function initialize(title as String, items as Array, selected as Number) {
        View.initialize();
        _title = title;
        _items = items;
        _selected = selected < items.size() ? selected : 0;
    }

    function turn(step as Number) as Void {
        _selected = (_selected + step + _items.size()) % _items.size();
        WatchUi.requestUpdate();
    }

    function selectedId() as Object {
        return (_items[_selected] as Array)[0] as Object;
    }

    private function _label(index as Number) as String {
        if (index < 0 || index >= _items.size()) {
            return "";
        }
        return (_items[index] as Array)[1] as String;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 16, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, _title);
        Ui.wheel(dc, 53, _label(_selected - 1), _label(_selected), _label(_selected + 1));
        if (_items.size() > 3) {
            Ui.text(dc, 90, Graphics.FONT_XTINY, Ui.DIM, (_selected + 1) + "/" + _items.size());
        }
    }
}

class ListDelegate extends WatchUi.BehaviorDelegate {

    private var _view as ListView;
    private var _pick as Method(id as Object) as Void;
    private var _back as Method() as Void;

    function initialize(view as ListView, pick as Method(id as Object) as Void, back as Method() as Void) {
        BehaviorDelegate.initialize();
        _view = view;
        _pick = pick;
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
        _pick.invoke(_view.selectedId());
        return true;
    }

    function onBack() as Boolean {
        _back.invoke();
        return true;
    }
}
