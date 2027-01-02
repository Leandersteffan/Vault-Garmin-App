import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.System;

// Encryption of the vault. Only Garmin's built-in AES-256, HMAC-SHA256 and
// random generator are used. See SECURITY.md for the full description.
module VaultCrypto {

    const SALT_BYTES = 16;
    const IV_BYTES = 16;
    const TAG_BYTES = 32;

    function hmac(key as ByteArray, message as ByteArray) as ByteArray {
        var mac = new Cryptography.HashBasedMessageAuthenticationCode({
            :algorithm => Cryptography.HASH_SHA256,
            :key => key
        });
        mac.update(message);
        return mac.digest();
    }

    // Two independent keys from the derived seed: [encryption key, MAC key].
    function splitSeed(seed as ByteArray) as Array<ByteArray> {
        return [hmac(seed, [0x65, 0x6e, 0x63]b), hmac(seed, [0x6d, 0x61, 0x63]b)] as Array<ByteArray>;
    }

    // The data must be a multiple of 16 bytes long.
    function encrypt(key as ByteArray, iv as ByteArray, data as ByteArray) as ByteArray {
        return _cipher(key, iv).encrypt(data);
    }

    function decrypt(key as ByteArray, iv as ByteArray, data as ByteArray) as ByteArray {
        return _cipher(key, iv).decrypt(data);
    }

    // Takes the same time no matter where the first difference is.
    function equal(a as ByteArray, b as ByteArray) as Boolean {
        if (a.size() != b.size()) {
            return false;
        }
        var diff = 0;
        for (var i = 0; i < a.size(); i++) {
            diff |= a[i] ^ b[i];
        }
        return diff == 0;
    }

    function wipe(bytes as ByteArray?) as Void {
        if (bytes == null) {
            return;
        }
        var size = bytes.size();
        var i = 0;
        for (; i + 4 <= size; i += 4) {
            bytes.encodeNumber(0, Lang.NUMBER_FORMAT_UINT32, { :offset => i });
        }
        for (; i < size; i++) {
            bytes[i] = 0;
        }
    }

    // A random number from 0 to count - 1, each equally likely.
    function random(count as Number) as Number {
        var limit = 256 - 256 % count;
        var value = Cryptography.randomBytes(1)[0];
        while (value >= limit) {
            value = Cryptography.randomBytes(1)[0];
        }
        return value % count;
    }

    // An ID that is different for every watch and every app. It is mixed into
    // the key, so a copied vault file alone is not enough to guess the code.
    function deviceId() as String? {
        return System.getDeviceSettings().uniqueIdentifier;
    }

    function _cipher(key as ByteArray, iv as ByteArray) as Cryptography.Cipher {
        return new Cryptography.Cipher({
            :algorithm => Cryptography.CIPHER_AES256,
            :mode => Cryptography.MODE_CBC,
            :key => key,
            :iv => iv
        });
    }
}
