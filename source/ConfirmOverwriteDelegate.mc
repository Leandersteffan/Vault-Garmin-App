import Toybox.WatchUi;

class ConfirmOverwriteDelegate extends WatchUi.BehaviorDelegate {

    var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onSelect() {
        if (_view.getSelected() == 0) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            WatchUi.pushView(new WatchUi.TextPicker(""), new EditTextDelegate(), WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }

    function onNextPage() {
        _view.setSelected((_view.getSelected() + 1) % 2);
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() {
        _view.setSelected((_view.getSelected() + 1) % 2);
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
