import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

// Slows down guessing on the watch itself. From the 5th wrong code on, there is
// a waiting time that doubles up to one hour. It only counts down while the app
// is open and uses the uptime of the watch, so changing the clock or restarting
// the app does not shorten it.
module Guard {

    const STORAGE_KEY = "fails";
    const FREE_TRIES = 4;
    const FIRST_WAIT = 60;
    const MAX_WAIT = 3600;
    const ERASE_AFTER = 10;

    var _waitingSince as Number = 0;

    function failures() as Number {
        var value = Application.Storage.getValue(STORAGE_KEY);
        return value instanceof Number ? value : 0;
    }

    function waitSeconds(failures as Number) as Number {
        var wait = failures > FREE_TRIES ? FIRST_WAIT : 0;
        for (var i = FREE_TRIES + 1; i < failures && wait < MAX_WAIT; i++) {
            wait *= 2;
        }
        return wait < MAX_WAIT ? wait : MAX_WAIT;
    }

    function startWaiting() as Void {
        _waitingSince = System.getTimer();
    }

    function remainingSeconds() as Number {
        var left = waitSeconds(failures()) - (System.getTimer() - _waitingSince) / 1000;
        return left > 0 ? left : 0;
    }

    // Counted before the code is checked, so closing the app during the check
    // does not give a free try.
    function countTry() as Void {
        Application.Storage.setValue(STORAGE_KEY, failures() + 1);
    }

    // Only used if self-erase is switched on.
    function triesLeft() as Number {
        var left = ERASE_AFTER - failures();
        return left > 0 ? left : 0;
    }

    function reset() as Void {
        Application.Storage.deleteValue(STORAGE_KEY);
    }
}
