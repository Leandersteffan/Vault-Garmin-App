import Toybox.Application;
import Toybox.WatchUi;

class VaultApp extends Application.AppBase {

    var _pending; // {:kind=>String, ...} or null

    function initialize() {
        Application.AppBase.initialize();
        _pending = null;
    }

    function setPending(kind, payload) {
        _pending = { :kind => kind, :payload => payload };
    }

    function consumePending() {
        var p = _pending;
        _pending = null;
        return p;
    }

    // Initial view is our own simple menu view (no Menu2).
    function getInitialView() {
        var view = new MainMenuView();
        var delegate = new MainMenuDelegate(view);
        return [ view, delegate ];
    }
}

