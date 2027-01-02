import Toybox.Application;
import Toybox.Lang;

// Settings are changed on the watch, inside the open vault. They are not app
// settings, so they never pass through a phone.
module Settings {

    const AUTO_LOCK_KEY = "autoLock";
    const SELF_ERASE_KEY = "selfErase";
    const AUTO_LOCK_CHOICES = [30, 60, 120, 300] as Array<Number>;
    const AUTO_LOCK_DEFAULT = 60;

    function autoLockSeconds() as Number {
        var value = Application.Storage.getValue(AUTO_LOCK_KEY);
        return value instanceof Number ? value : AUTO_LOCK_DEFAULT;
    }

    function setAutoLockSeconds(seconds as Number) as Void {
        Application.Storage.setValue(AUTO_LOCK_KEY, seconds);
    }

    // Erase everything after Guard.ERASE_AFTER wrong codes in a row?
    function selfErase() as Boolean {
        var value = Application.Storage.getValue(SELF_ERASE_KEY);
        return value instanceof Boolean ? value : false;
    }

    function setSelfErase(on as Boolean) as Void {
        Application.Storage.setValue(SELF_ERASE_KEY, on);
    }

    function reset() as Void {
        Application.Storage.deleteValue(AUTO_LOCK_KEY);
        Application.Storage.deleteValue(SELF_ERASE_KEY);
    }
}
