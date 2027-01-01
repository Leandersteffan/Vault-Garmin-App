import Toybox.Application;
import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.StringUtil;

// The encrypted vault as it is stored on the watch:
//
//   version(1) | flags(1) | units(4) | salt(16) | iv(16) | ciphertext(256) | tag(32)
//
// The tag is an HMAC over everything before it. It is checked before anything
// is decrypted. Stored as Base64 text.
class VaultFile {

    static const VERSION = 2;
    static const FLAG_DEVICE_BOUND = 1;
    static const STORAGE_KEY = "vault";
    static const OLD_STORAGE_KEY = "v";    // test data written by version 1

    static const HEADER_BYTES = 38;
    static const TOTAL_BYTES = 326;

    var flags as Number;
    var units as Number;
    var salt as ByteArray;
    private var _bytes as ByteArray;

    private function initialize(bytes as ByteArray, flags_ as Number, units_ as Number, salt_ as ByteArray) {
        _bytes = bytes;
        flags = flags_;
        units = units_;
        salt = salt_;
    }

    // Encrypts the text with a fresh random IV.
    static function seal(flags as Number, units as Number, salt as ByteArray, keys as Array<ByteArray>,
                         text as ByteArray, length as Number, iv as ByteArray?) as VaultFile {
        if (iv == null) {
            iv = Cryptography.randomBytes(VaultCrypto.IV_BYTES);
        }
        var bytes = [VERSION, flags, (units >> 24) & 0xff, (units >> 16) & 0xff, (units >> 8) & 0xff, units & 0xff]b;
        bytes.addAll(salt);
        bytes.addAll(iv);
        bytes.addAll(VaultCrypto.encryptText(keys[0], iv, text, length));
        bytes.addAll(VaultCrypto.hmac(keys[1], bytes));
        return new VaultFile(bytes, flags, units, salt);
    }

    // Returns null if this cannot be a vault.
    static function parse(bytes as ByteArray) as VaultFile? {
        if (bytes.size() != TOTAL_BYTES || bytes[0] != VERSION) {
            return null;
        }
        var units = (bytes[2] << 24) | (bytes[3] << 16) | (bytes[4] << 8) | bytes[5];
        if (units < 1 || units > KeyDeriver.MAX_UNITS) {
            return null;
        }
        return new VaultFile(bytes, bytes[1], units, bytes.slice(6, 6 + VaultCrypto.SALT_BYTES));
    }

    // Returns the text length, or -1 if the code is wrong or the data damaged.
    function open(keys as Array<ByteArray>, text as ByteArray) as Number {
        var body = _bytes.slice(0, TOTAL_BYTES - VaultCrypto.TAG_BYTES);
        var tag = _bytes.slice(TOTAL_BYTES - VaultCrypto.TAG_BYTES, null);
        if (!VaultCrypto.equal(VaultCrypto.hmac(keys[1], body), tag)) {
            return -1;
        }
        var iv = body.slice(HEADER_BYTES - VaultCrypto.IV_BYTES, HEADER_BYTES);
        return VaultCrypto.decryptText(keys[0], iv, body.slice(HEADER_BYTES, null), text);
    }

    function bytes() as ByteArray {
        return _bytes;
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
            Application.Storage.setValue(STORAGE_KEY, StringUtil.convertEncodedString(_bytes, {
                :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
                :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64
            }) as String);
            var check = load();
            if (check != null && VaultCrypto.equal(check.bytes(), _bytes)) {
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

    static function erase() as Void {
        Application.Storage.deleteValue(STORAGE_KEY);
        Application.Storage.deleteValue(OLD_STORAGE_KEY);
    }
}
