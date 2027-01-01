import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.System;

// Encryption of the vault. Only Garmin's built-in AES-256, HMAC-SHA256 and
// random generator are used. See SECURITY.md for the full description.
module VaultCrypto {

    const SALT_BYTES = 16;
    const IV_BYTES = 16;
    const TAG_BYTES = 32;

    // The text is always stored in a frame of this size (1 length byte + text
    // + zeros), so the file size does not reveal how long the secret is.
    const FRAME_BYTES = 256;
    const TEXT_MAX = 250;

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

    function encryptText(kEnc as ByteArray, iv as ByteArray, text as ByteArray, length as Number) as ByteArray {
        var frame = new [FRAME_BYTES]b;
        frame[0] = length;
        for (var i = 0; i < length; i++) {
            frame[i + 1] = text[i];
        }
        var ciphertext = _cipher(kEnc, iv).encrypt(frame);
        wipe(frame);
        return ciphertext;
    }

    // Writes the text into `text` and returns its length, or -1 if the frame
    // is not valid. Only call this after the MAC was verified.
    function decryptText(kEnc as ByteArray, iv as ByteArray, ciphertext as ByteArray, text as ByteArray) as Number {
        var frame = _cipher(kEnc, iv).decrypt(ciphertext);
        var length = frame[0];
        if (length > TEXT_MAX) {
            length = -1;
        }
        for (var i = 0; i < length; i++) {
            text[i] = frame[i + 1];
        }
        wipe(frame);
        return length;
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
        if (bytes != null) {
            for (var i = 0; i < bytes.size(); i++) {
                bytes[i] = 0;
            }
        }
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
