//
// Vault blob storage: layout version(1) || salt(16) || iv(16) || ciphertext || tag(32).
// Persist via Application.Storage; overwrite on save.
//

import Toybox.Application;
import Toybox.Lang;
import Toybox.StringUtil;

module VaultStorage {

    const BLOB_KEY = "v";
    const VAULT_VERSION = 1;
    const SALT_BYTES = 16;
    const IV_BYTES = 16;
    const TAG_BYTES = 32;
    const MIN_BLOB_BYTES = 1 + SALT_BYTES + IV_BYTES + 0 + TAG_BYTES;  // 65

    // Save blob to storage. Overwrites any existing value.
    function saveBlob(version as Number, salt as ByteArray, iv as ByteArray, ciphertext as ByteArray, tag as ByteArray) {
        if (salt.size() != SALT_BYTES || iv.size() != IV_BYTES || tag.size() != TAG_BYTES) {
            return;
        }
        try {
            var blob = _serialize(version, salt, iv, ciphertext, tag);
            if (blob != null) {
                Application.Storage.setValue(BLOB_KEY, blob);
            }
        } catch (e) {
            // ignore
        }
    }

    // Load blob from storage. Returns {:version, :salt, :iv, :ciphertext, :tag} or null if none/corrupt.
    function loadBlob() {
        try {
            var raw = Application.Storage.getValue(BLOB_KEY);
            if (raw == null || !(raw instanceof ByteArray)) {
                return null;
            }
            var ba = raw as ByteArray;
            if (ba.size() < MIN_BLOB_BYTES) {
                return null;
            }
            var version = ba[0] & 0xff;
            var salt = ba.slice(1, 1 + SALT_BYTES);
            var iv = ba.slice(1 + SALT_BYTES, 1 + SALT_BYTES + IV_BYTES);
            var tag = ba.slice(ba.size() - TAG_BYTES, ba.size());
            var ciphertext = ba.slice(1 + SALT_BYTES + IV_BYTES, ba.size() - TAG_BYTES);
            return {
                :version => version,
                :salt => salt,
                :iv => iv,
                :ciphertext => ciphertext,
                :tag => tag
            };
        } catch (e) {
            return null;
        }
    }

    // True if a vault blob exists in storage.
    function hasVault() {
        try {
            var raw = Application.Storage.getValue(BLOB_KEY);
            return raw != null && (raw instanceof ByteArray) && (raw as ByteArray).size() >= MIN_BLOB_BYTES;
        } catch (e) {
            return false;
        }
    }

    // Remove vault blob from storage.
    function clearVault() {
        try {
            Application.Storage.deleteValue(BLOB_KEY);
        } catch (e) {
            // ignore
        }
    }

    function _serialize(version as Number, salt as ByteArray, iv as ByteArray, ciphertext as ByteArray, tag as ByteArray) as ByteArray? {
        try {
            var opts = {
                :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
                :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
                :encoding => StringUtil.CHAR_ENCODING_UTF8
            };
            var empty = StringUtil.convertEncodedString("", opts) as ByteArray;
            empty.add(version & 0xff);
            empty.addAll(salt);
            empty.addAll(iv);
            empty.addAll(ciphertext);
            empty.addAll(tag);
            return empty;
        } catch (e) {
            return null;
        }
    }
}
