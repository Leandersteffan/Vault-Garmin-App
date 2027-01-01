import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.System;

// Turns the code into a key, slowly on purpose:
//
//   seed = HMAC-SHA256(key = code || 0x00 || device ID, message = salt, repeated)
//
// The message is several megabytes long, so every guess costs that much
// hashing. Long messages are used instead of many small PBKDF2 rounds because
// the watch hashes large blocks in fast native code, while each round would
// mostly waste time in the Monkey C interpreter.
//
// The work is done in short slices so the watchdog never stops the app.
class KeyDeriver {

    static const UNIT_BYTES = 4096;
    static const MIN_UNITS = 512;      // 2 MB
    static const MAX_UNITS = 8192;     // 32 MB
    static const TARGET_MS = 3000;

    private const SLICE_MS = 120;
    private const SLICE_UNITS = 256;

    private var _mac as Cryptography.HashBasedMessageAuthenticationCode;
    private var _unit as ByteArray;
    private var _units as Number = 0;
    private var _started as Number;

    function initialize(code as ByteArray, deviceId as String?, salt as ByteArray) {
        var key = []b;
        key.addAll(code);
        if (deviceId != null) {
            key.add(0);
            var chars = deviceId.toCharArray();
            for (var i = 0; i < chars.size(); i++) {
                key.add(chars[i].toNumber() & 0xff);
            }
        }
        _mac = new Cryptography.HashBasedMessageAuthenticationCode({
            :algorithm => Cryptography.HASH_SHA256,
            :key => key
        });
        VaultCrypto.wipe(key);

        _unit = []b;
        _unit.addAll(salt);
        while (_unit.size() < UNIT_BYTES) {
            _unit.addAll(_unit.slice(0, null));
        }
        _started = System.getTimer();
    }

    function units() as Number {
        return _units;
    }

    // Works for one slice, but never beyond `target` units.
    function runSlice(target as Number) as Void {
        var begin = System.getTimer();
        var n = 0;
        while (_units < target && n < SLICE_UNITS && System.getTimer() - begin < SLICE_MS) {
            _mac.update(_unit);
            _units++;
            n++;
        }
    }

    // For a new code: true once enough time was spent for this watch.
    function isStrongEnough() as Boolean {
        return _units >= MAX_UNITS
            || (_units >= MIN_UNITS && System.getTimer() - _started >= TARGET_MS);
    }

    // 0.0 to 1.0 while a new code is being processed.
    function newCodeProgress() as Float {
        var time = (System.getTimer() - _started).toFloat() / TARGET_MS;
        var work = _units.toFloat() / MIN_UNITS;
        var progress = time < work ? time : work;
        return progress > 1.0 ? 1.0 : progress;
    }

    function seed() as ByteArray {
        return _mac.digest();
    }
}
