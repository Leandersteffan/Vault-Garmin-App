import Toybox.Application;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class VaultApp extends Application.AppBase {

    private var _timer as Timer.Timer?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        Guard.startWaiting();
        // One timer for the whole app: auto-lock and the lockout countdown.
        var timer = new Timer.Timer();
        timer.start(method(:onSecond), 1000, true);
        _timer = timer;
    }

    function onStop(state as Dictionary?) as Void {
        if (_timer != null) {
            _timer.stop();
        }
        Session.lock();
    }

    function onSecond() as Void {
        Session.lockIfIdle();
        if (!Nav.isOpen() && Guard.waitSeconds(Guard.failures()) > 0) {
            WatchUi.requestUpdate();
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new HomeView(), new HomeDelegate()];
    }
}
