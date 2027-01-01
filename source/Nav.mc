import Toybox.Lang;
import Toybox.WatchUi;

// Navigation is kept flat on purpose: the home screen is the root and at most
// one screen sits on top of it. Every step replaces that screen. This way no
// screen can be closed by accident, and locking is always a single popView().
module Nav {

    var _open as Boolean = false;

    function isOpen() as Boolean {
        return _open;
    }

    function go(view as WatchUi.View, delegate as WatchUi.BehaviorDelegate) as Void {
        Session.touch();
        if (_open) {
            WatchUi.switchToView(view, delegate, WatchUi.SLIDE_IMMEDIATE);
        } else {
            _open = true;
            WatchUi.pushView(view, delegate, WatchUi.SLIDE_IMMEDIATE);
        }
    }

    // Wipes everything that was unlocked and returns to the home screen.
    function lockAndGoHome() as Void {
        Session.lock();
        if (_open) {
            _open = false;
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        WatchUi.requestUpdate();
    }
}
