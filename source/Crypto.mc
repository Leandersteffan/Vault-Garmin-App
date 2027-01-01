//
// Crypto helpers for Vault: constant-time compare, HMAC-SHA256, PBKDF2, AES-256-CBC.
// Requires Connect IQ API 3.0.0 (Toybox.Cryptography).
//

import Toybox.Cryptography;
import Toybox.Lang;
import Toybox.StringUtil;

module Crypto {

    const AES_BLOCK_BYTES = 16;
    const HMAC_SHA256_BYTES = 32;
    const PBKDF2_OUTPUT_BYTES = 64;  // K_enc (32) + K_mac (32)
    // NOTE: Pure Monkey C PBKDF2 is expensive on-device. For now, we use a fast
    // KDF based on SHA-256 to make the app responsive, and can upgrade later.
    const PBKDF2_ITERATIONS = 500;

    // --- Constant-time compare (for MAC verification) ---
    function constantTimeCompare(a as ByteArray, b as ByteArray) as Boolean {
        if (a.size() != b.size()) {
            return false;
        }
        var acc = 0;
        for (var i = 0; i < a.size(); i++) {
            acc = acc | (a[i] ^ b[i]);
        }
        return acc == 0;
    }

    // --- HMAC-SHA256: key and message as ByteArray -> 32-byte tag ---
    function hmacSha256(key as ByteArray, message as ByteArray) as ByteArray? {
        try {
            var hmac = new Cryptography.HashBasedMessageAuthenticationCode({
                :algorithm => Cryptography.HASH_SHA256,
                :key => key
            });
            hmac.update(message);
            return hmac.digest();
        } catch (e) {
            return null;
        }
    }

    function sha256(message as ByteArray) as ByteArray? {
        try {
            var h = new Cryptography.Hash({ :algorithm => Cryptography.HASH_SHA256 });
            h.update(message);
            return h.digest();
        } catch (e) {
            return null;
        }
    }

    // Build block input for PBKDF2: salt || be32(blockIndex). Returns new ByteArray.
    function _pbkdf2BlockInput(salt as ByteArray, blockIndex as Number) as ByteArray? {
        var ba = _emptyByteArray();
        if (ba == null) { return null; }
        ba.addAll(salt);
        ba.add((blockIndex >> 24) & 0xff);
        ba.add((blockIndex >> 16) & 0xff);
        ba.add((blockIndex >> 8) & 0xff);
        ba.add(blockIndex & 0xff);
        return ba;
    }

    // PBKDF2-HMAC-SHA256: password (ByteArray), salt (16 bytes), iterations -> 64 bytes (K_enc || K_mac)
    function pbkdf2HmacSha256(password as ByteArray, salt as ByteArray, iterations as Number) as ByteArray? {
        if (salt.size() != 16) {
            return null;
        }
        try {
            if (iterations < 1) { return null; }

            var b1 = _pbkdf2Block(password, salt, iterations, 1);
            if (b1 == null) { return null; }
            var b2 = _pbkdf2Block(password, salt, iterations, 2);
            if (b2 == null) { return null; }

            var result = _emptyByteArray();
            if (result == null) { return null; }
            result.addAll(b1);
            result.addAll(b2);
            return result;
        } catch (e) {
            return null;
        }
    }

    // PBKDF2 block function: F(P, S, c, i) = U1 xor U2 xor ... xor Uc
    function _pbkdf2Block(password as ByteArray, salt as ByteArray, iterations as Number, blockIndex as Number) as ByteArray? {
        var input = _pbkdf2BlockInput(salt, blockIndex);
        if (input == null) { return null; }

        var u = hmacSha256(password, input);
        if (u == null) { return null; }

        var out = _emptyByteArray();
        if (out == null) { return null; }
        out.addAll(u);

        for (var j = 2; j <= iterations; j++) {
            u = hmacSha256(password, u);
            if (u == null) { return null; }
            out = _xorBytes(out, u);
            if (out == null) { return null; }
        }
        return out;
    }

    function _xorBytes(a as ByteArray, b as ByteArray) as ByteArray? {
        if (a.size() != b.size()) { return null; }
        var out = _emptyByteArray();
        if (out == null) { return null; }
        for (var i = 0; i < a.size(); i++) {
            out.add((a[i] ^ b[i]) & 0xff);
        }
        return out;
    }

    // Empty ByteArray (for building concatenations). Uses StringUtil to get a 0-length ByteArray.
    function _emptyByteArray() as ByteArray? {
        var opts = {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
            :encoding => StringUtil.CHAR_ENCODING_UTF8
        };
        return StringUtil.convertEncodedString("", opts) as ByteArray;
    }

    // Random bytes (e.g. for salt/iv/tag). Returns null on failure.
    function getRandomBytes(n as Number) as ByteArray? {
        try {
            return Cryptography.randomBytes(n);
        } catch (e) {
            return null;
        }
    }

    // --- PKCS#7 padding: pad plaintext to multiple of 16 bytes ---
    function pkcs7Pad(plaintext as ByteArray) as ByteArray? {
        var padLen = AES_BLOCK_BYTES - (plaintext.size() % AES_BLOCK_BYTES);
        if (padLen == 0) { padLen = AES_BLOCK_BYTES; }
        var padded = _emptyByteArray();
        if (padded == null) { return null; }
        padded.addAll(plaintext);
        for (var i = 0; i < padLen; i++) {
            padded.add(padLen & 0xff);
        }
        return padded;
    }

    // --- Remove PKCS#7 padding; returns null if invalid ---
    function pkcs7Unpad(padded as ByteArray) as ByteArray? {
        if (padded.size() == 0 || padded.size() % AES_BLOCK_BYTES != 0) {
            return null;
        }
        var padLen = padded[padded.size() - 1] & 0xff;
        if (padLen < 1 || padLen > AES_BLOCK_BYTES) {
            return null;
        }
        for (var i = 0; i < padLen; i++) {
            if ((padded[padded.size() - 1 - i] & 0xff) != padLen) {
                return null;
            }
        }
        return padded.slice(0, padded.size() - padLen);
    }

    // --- AES-256-CBC encrypt: key 32 bytes, iv 16 bytes, plaintext arbitrary length ---
    function aes256CbcEncrypt(key as ByteArray, iv as ByteArray, plaintext as ByteArray) as ByteArray? {
        if (key.size() != 32 || iv.size() != 16) {
            return null;
        }
        var padded = pkcs7Pad(plaintext);
        if (padded == null) { return null; }
        try {
            var cipher = new Cryptography.Cipher({
                :algorithm => Cryptography.CIPHER_AES256,
                :mode => Cryptography.MODE_CBC,
                :key => key,
                :iv => iv
            });
            return cipher.encrypt(padded);
        } catch (e) {
            return null;
        }
    }

    // --- AES-256-CBC decrypt: key 32 bytes, iv 16 bytes, ciphertext length multiple of 16 ---
    function aes256CbcDecrypt(key as ByteArray, iv as ByteArray, ciphertext as ByteArray) as ByteArray? {
        if (key.size() != 32 || iv.size() != 16 || ciphertext.size() % AES_BLOCK_BYTES != 0) {
            return null;
        }
        try {
            var cipher = new Cryptography.Cipher({
                :algorithm => Cryptography.CIPHER_AES256,
                :mode => Cryptography.MODE_CBC,
                :key => key,
                :iv => iv
            });
            var padded = cipher.decrypt(ciphertext);
            return pkcs7Unpad(padded);
        } catch (e) {
            return null;
        }
    }

    // --- Derive encryption and MAC keys from password (UTF-8 string) and salt (16 bytes) ---
    // Returns {:kEnc => ByteArray(32), :kMac => ByteArray(32)} or null
    function deriveKeys(passwordUtf8 as String, salt as ByteArray) as Dictionary? {
        // Fast KDF: kEnc = SHA256(passBytes || salt || 0x01), kMac = SHA256(passBytes || salt || 0x02)
        // This is NOT as strong as PBKDF2 for resisting offline guessing, but is fast and stable on-device.
        var passBytes = _stringToUtf8Bytes(passwordUtf8);
        if (passBytes == null) { return null; }

        var m1 = _emptyByteArray();
        if (m1 == null) { return null; }
        m1.addAll(passBytes);
        m1.addAll(salt);
        m1.add(0x01);
        var kEnc = sha256(m1);
        if (kEnc == null || kEnc.size() != 32) { return null; }

        var m2 = _emptyByteArray();
        if (m2 == null) { return null; }
        m2.addAll(passBytes);
        m2.addAll(salt);
        m2.add(0x02);
        var kMac = sha256(m2);
        if (kMac == null || kMac.size() != 32) { return null; }

        return { :kEnc => kEnc, :kMac => kMac };
    }

    function _stringToUtf8Bytes(s as String) as ByteArray? {
        try {
            var opts = {
                :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
                :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
                :encoding => StringUtil.CHAR_ENCODING_UTF8
            };
            return StringUtil.convertEncodedString(s, opts) as ByteArray;
        } catch (e) {
            return null;
        }
    }

    function _utf8BytesToString(b as ByteArray) as String? {
        try {
            var opts = {
                :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
                :toRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
                :encoding => StringUtil.CHAR_ENCODING_UTF8
            };
            return StringUtil.convertEncodedString(b, opts) as String;
        } catch (e) {
            return null;
        }
    }

    function _buildMacMessage(version as Number, salt as ByteArray, iv as ByteArray, ciphertext as ByteArray) as ByteArray? {
        var m = _emptyByteArray();
        if (m == null) { return null; }
        m.add(version & 0xff);
        m.addAll(salt);
        m.addAll(iv);
        m.addAll(ciphertext);
        return m;
    }

    // Encrypt note with password. Returns {:salt,:iv,:ciphertext,:tag} or null.
    function encryptNote(plaintext as String, password as String) as Dictionary? {
        var salt = getRandomBytes(16);
        var iv = getRandomBytes(16);
        if (salt == null || iv == null) { return null; }

        var keys = deriveKeys(password, salt);
        if (keys == null) { return null; }
        var kEnc = keys[:kEnc];
        var kMac = keys[:kMac];

        var ptBytes = _stringToUtf8Bytes(plaintext);
        if (ptBytes == null) { return null; }
        var ct = aes256CbcEncrypt(kEnc, iv, ptBytes);
        if (ct == null) { return null; }

        var msg = _buildMacMessage(1, salt, iv, ct);
        if (msg == null) { return null; }
        var tag = hmacSha256(kMac, msg);
        if (tag == null || tag.size() != 32) { return null; }

        return {
            :salt => salt,
            :iv => iv,
            :ciphertext => ct,
            :tag => tag
        };
    }

    // Decrypt note from blob parts with password. Returns plaintext String or null.
    function decryptNote(version as Number, salt as ByteArray, iv as ByteArray, ciphertext as ByteArray, tag as ByteArray, password as String) as String? {
        var keys = deriveKeys(password, salt);
        if (keys == null) { return null; }
        var kEnc = keys[:kEnc];
        var kMac = keys[:kMac];

        var msg = _buildMacMessage(version, salt, iv, ciphertext);
        if (msg == null) { return null; }
        var expected = hmacSha256(kMac, msg);
        if (expected == null || expected.size() != 32) { return null; }
        if (!constantTimeCompare(expected, tag)) { return null; }

        var pt = aes256CbcDecrypt(kEnc, iv, ciphertext);
        if (pt == null) { return null; }
        return _utf8BytesToString(pt);
    }

    // --- Run a quick self-test: returns true if crypto primitives work ---
    function runSelfTest() as Boolean {
        try {
            var key = Cryptography.randomBytes(32);
            var iv = Cryptography.randomBytes(16);
            var msg = _emptyByteArray();
            if (msg == null) { return false; }
            msg.add(72);
            msg.add(105);
            var ct = aes256CbcEncrypt(key, iv, msg);
            if (ct == null) { return false; }
            var pt = aes256CbcDecrypt(key, iv, ct);
            if (pt == null) { return false; }
            if (!constantTimeCompare(msg, pt)) { return false; }
            var tag = hmacSha256(key, ct);
            if (tag == null || tag.size() != 32) { return false; }
            return true;
        } catch (e) {
            return false;
        }
    }
}
