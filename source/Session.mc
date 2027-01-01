import Toybox.Lang;
import Toybox.System;

// Everything secret that is in memory while the vault is open. It is kept in
// byte arrays because those can be overwritten; Strings cannot.
module Session {

    const IDLE_READING_MS = 45000;
    const IDLE_TYPING_MS = 180000;

    var text as TextBuffer = new TextBuffer(VaultCrypto.TEXT_MAX);
    var draft as TextBuffer = new TextBuffer(VaultCrypto.TEXT_MAX);
    var firstCode as ByteArray?;

    // Set while the vault is unlocked, so an edited text can be saved without
    // entering the code again.
    var keys as Array<ByteArray>?;
    var file as VaultFile?;

    var typing as Boolean = false;
    var busy as Boolean = false;
    var _lastInput as Number = 0;

    function unlocked(newKeys as Array<ByteArray>, newFile as VaultFile) as Void {
        keys = newKeys;
        file = newFile;
    }

    function setFirstCode(code as ByteArray?) as Void {
        VaultCrypto.wipe(firstCode);
        firstCode = code;
    }

    function touch() as Void {
        _lastInput = System.getTimer();
    }

    function lock() as Void {
        text.clear();
        draft.clear();
        setFirstCode(null);
        var oldKeys = keys;
        if (oldKeys != null) {
            VaultCrypto.wipe(oldKeys[0]);
            VaultCrypto.wipe(oldKeys[1]);
        }
        keys = null;
        file = null;
        typing = false;
        busy = false;
    }

    function lockIfIdle() as Void {
        var limit = typing ? IDLE_TYPING_MS : IDLE_READING_MS;
        if (Nav.isOpen() && !busy && System.getTimer() - _lastInput > limit) {
            Nav.lockAndGoHome();
        }
    }

    // Saves the current text with the key that is already unlocked.
    function saveText() as Boolean {
        var currentKeys = keys;
        var current = file;
        if (currentKeys == null || current == null) {
            return false;
        }
        var updated = VaultFile.seal(current.flags, current.units, current.salt, currentKeys, text.bytes, text.length, null);
        if (!updated.save()) {
            return false;
        }
        file = updated;
        return true;
    }
}
