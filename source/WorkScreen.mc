import Toybox.Cryptography;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

// Derives the key in the background of a progress ring, then opens an existing
// vault or encrypts a new one.
class WorkView extends WatchUi.View {

    private var _creating as Boolean;
    private var _title as String;
    private var _deriver as KeyDeriver?;
    private var _file as VaultFile?;
    private var _salt as ByteArray;
    private var _flags as Number = 0;
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _running as Boolean = false;

    function initialize(code as ByteArray, creating as Boolean) {
        View.initialize();
        _creating = creating;
        _title = Ui.str(creating ? Rez.Strings.Encrypting : Rez.Strings.Unlocking);

        var deviceId = VaultCrypto.deviceId();
        if (creating) {
            _salt = Cryptography.randomBytes(VaultCrypto.SALT_BYTES);
            _flags = deviceId != null ? VaultFile.FLAG_DEVICE_BOUND : 0;
        } else {
            Guard.countTry();
            _file = VaultFile.load();
            _salt = _file != null ? _file.salt : new [VaultCrypto.SALT_BYTES]b;
            if (_file != null && (_file.flags & VaultFile.FLAG_DEVICE_BOUND) == 0) {
                deviceId = null;
            }
        }
        if (creating || _file != null) {
            _deriver = new KeyDeriver(code, deviceId, _salt);
        }
        VaultCrypto.wipe(code);
    }

    function onShow() as Void {
        if (!_running) {
            _running = true;
            Session.busy = true;
            _timer.start(method(:onSlice), 50, true);
        }
    }

    function onHide() as Void {
        _stop();
    }

    private function _stop() as Void {
        _timer.stop();
        _running = false;
        Session.busy = false;
    }

    function onSlice() as Void {
        var deriver = _deriver;
        if (deriver == null) {
            _stop();
            Flow.unlockFailed();
            return;
        }
        var target = _file != null ? _file.units : KeyDeriver.MAX_UNITS;
        deriver.runSlice(target);
        if (_creating ? deriver.isStrongEnough() : deriver.units() >= target) {
            _stop();
            _finish(deriver);
        } else {
            WatchUi.requestUpdate();
        }
    }

    private function _finish(deriver as KeyDeriver) as Void {
        var seed = deriver.seed();
        var keys = VaultCrypto.splitSeed(seed);
        VaultCrypto.wipe(seed);

        if (_creating) {
            var created = VaultFile.seal(_flags, deriver.units(), _salt, keys, Session.text.bytes, Session.text.length, null);
            if (created.save()) {
                Guard.reset();
                Flow.created();
            } else {
                Flow.saveFailed();
            }
            return;
        }

        Session.text.clear();
        var file = _file as VaultFile;
        var length = file.open(keys, Session.text.bytes);
        if (length < 0) {
            Guard.startWaiting();
            Flow.unlockFailed();
        } else {
            Guard.reset();
            Session.text.length = length;
            Session.unlocked(keys, file);
            Flow.showSecret();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Ui.clear(dc);
        Ui.text(dc, 50, Graphics.FONT_MEDIUM, Graphics.COLOR_WHITE, _title);
        var progress = 0.0;
        var deriver = _deriver;
        var file = _file;
        if (deriver != null) {
            progress = file != null ? deriver.units().toFloat() / file.units : deriver.newCodeProgress();
        }
        var degrees = (progress * 360).toNumber();
        if (degrees > 0) {
            dc.setColor(Ui.ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(10);
            dc.drawArc(dc.getWidth() / 2, dc.getHeight() / 2, dc.getWidth() / 2 - 8,
                Graphics.ARC_CLOCKWISE, 90, (degrees >= 360 ? 91 : 450 - degrees) % 360);
            dc.setPenWidth(1);
        }
    }
}

// Buttons do nothing while the key is being derived.
class WorkDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onBack() as Boolean {
        return true;
    }

    function onSelect() as Boolean {
        return true;
    }

    function onMenu() as Boolean {
        return true;
    }
}
