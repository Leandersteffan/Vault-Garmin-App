import Toybox.Application;
import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.StringUtil;

// The encrypted vault as it is stored on the watch:
//
//   header:  version(1) | flags(1) | units(4) | salt(16)
//   slot 0:  iv(16) | ciphertext(2048) | tag(32)
//   slot 1:  iv(16) | ciphertext(2048) | tag(32)
//
// One slot holds the real entries. The other one holds the decoy entries or, if
// there is no decoy, random bytes. Both look the same without the code, and
// which one is the real one is chosen at random. So the file does not reveal
// whether a decoy exists.
//
// The tag is an HMAC over the header, the slot number, the IV and the
// ciphertext. It is checked before anything is decrypted.
class VaultFile {

    static const VERSION = 3;
    static const FLAG_DEVICE_BOUND = 1;
    static const STORAGE_KEY = "vault";
    static const OLD_STORAGE_KEY = "v";    // test data written by version 1

    static const HEADER_BYTES = 22;
    static const SLOT_BYTES = 2096;
    static const TOTAL_BYTES = 4214;

    var flags as Number;
    var units as Number;
    var salt as ByteArray;
    private var _header as ByteArray;
    private var _slots as Array<ByteArray>;

    private function initialize(header as ByteArray, slots as Array<ByteArray>) {
        _header = header;
        _slots = slots;
        flags = header[1];
        units = _units(header);
        salt = header.slice(6, HEADER_BYTES);
    }

    private static function _units(header as ByteArray) as Number {
        return (header[2] << 24) | (header[3] << 16) | (header[4] << 8) | header[5];
    }

    // A new vault in which both slots are still random bytes.
    static function create(flags as Number, units as Number, salt as ByteArray) as VaultFile {
        var header = [VERSION, flags, (units >> 24) & 0xff, (units >> 16) & 0xff, (units >> 8) & 0xff, units & 0xff]b;
        header.addAll(salt);
        return new VaultFile(header, [_randomSlot(), _randomSlot()] as Array<ByteArray>);
    }

    private static function _randomSlot() as ByteArray {
        var bytes = []b;
        while (bytes.size() < SLOT_BYTES) {
            bytes.addAll(Cryptography.randomBytes(VaultCrypto.SALT_BYTES));
        }
        return bytes;
    }

    // Returns null if this cannot be a vault.
    static function parse(bytes as ByteArray) as VaultFile? {
        if (bytes.size() != TOTAL_BYTES || bytes[0] != VERSION) {
            return null;
        }
        var header = bytes.slice(0, HEADER_BYTES);
        if (_units(header) < 1 || _units(header) > KeyDeriver.MAX_UNITS) {
            return null;
        }
        return new VaultFile(header, [
            bytes.slice(HEADER_BYTES, HEADER_BYTES + SLOT_BYTES),
            bytes.slice(HEADER_BYTES + SLOT_BYTES, null)
        ] as Array<ByteArray>);
    }

    private function _tag(slot as Number, macKey as ByteArray, body as ByteArray) as ByteArray {
        var message = _header.slice(0, null);
        message.add(slot);
        message.addAll(body);
        return VaultCrypto.hmac(macKey, message);
    }

    // Encrypts a frame into the slot with a fresh random IV. Only the tests
    // pass an IV.
    function seal(slot as Number, keys as Array<ByteArray>, frame as ByteArray, iv as ByteArray?) as Void {
        var bytes = iv != null ? iv.slice(0, null) : Cryptography.randomBytes(VaultCrypto.IV_BYTES);
        bytes.addAll(VaultCrypto.encrypt(keys[0], bytes.slice(0, null), frame));
        bytes.addAll(_tag(slot, keys[1], bytes));
        _slots[slot] = bytes;
    }

    // Returns the decrypted frame, or null if the key does not fit.
    function open(slot as Number, keys as Array<ByteArray>) as ByteArray? {
        var end = SLOT_BYTES - VaultCrypto.TAG_BYTES;
        var body = _slots[slot].slice(0, end);
        if (!VaultCrypto.equal(_tag(slot, keys[1], body), _slots[slot].slice(end, null))) {
            return null;
        }
        return VaultCrypto.decrypt(keys[0], body.slice(0, VaultCrypto.IV_BYTES), body.slice(VaultCrypto.IV_BYTES, null));
    }

    // Overwrites a slot with random bytes.
    function clearSlot(slot as Number) as Void {
        _slots[slot] = _randomSlot();
    }

    function bytes() as ByteArray {
        var all = _header.slice(0, null);
        all.addAll(_slots[0]);
        all.addAll(_slots[1]);
        return all;
    }

    static function exists() as Boolean {
        return Application.Storage.getValue(STORAGE_KEY) != null;
    }

    static function load() as VaultFile? {
        try {
            var stored = Application.Storage.getValue(STORAGE_KEY);
            if (!(stored instanceof String)) {
                return null;
            }
            return parse(StringUtil.convertEncodedString(stored as String, {
                :fromRepresentation => StringUtil.REPRESENTATION_STRING_BASE64,
                :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY
            }) as ByteArray);
        } catch (e) {
            return null;
        }
    }

    // Writes the vault and reads it back. If that fails, the previous vault is
    // put back and false is returned.
    function save() as Boolean {
        var previous = Application.Storage.getValue(STORAGE_KEY);
        try {
            var text = StringUtil.convertEncodedString(bytes(), {
                :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
                :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64
            }) as String;
            Application.Storage.setValue(STORAGE_KEY, text);
            if (text.equals(Application.Storage.getValue(STORAGE_KEY))) {
                Application.Storage.deleteValue(OLD_STORAGE_KEY);
                return true;
            }
        } catch (e) {
            // handled below
        }
        try {
            if (previous != null) {
                Application.Storage.setValue(STORAGE_KEY, previous);
            } else {
                Application.Storage.deleteValue(STORAGE_KEY);
            }
        } catch (e) {
            // nothing more can be done here; the caller reports the failure
        }
        return false;
    }

    // Removes the vault together with its settings and the count of wrong codes.
    static function erase() as Void {
        Application.Storage.deleteValue(STORAGE_KEY);
        Application.Storage.deleteValue(OLD_STORAGE_KEY);
        Settings.reset();
        Guard.reset();
    }
}
