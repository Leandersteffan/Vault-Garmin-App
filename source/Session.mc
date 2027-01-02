import Toybox.Lang;
import Toybox.System;

// Everything secret that is in memory while the vault is open. It is kept in
// byte arrays because those can be overwritten; Strings cannot.
module Session {

    const IDLE_TYPING_MS = 180000;

    // The open vault.
    var entries as Entries = new Entries();
    var keys as Array<ByteArray>?;
    var file as VaultFile?;
    var slot as Number = 0;

    // What is being typed right now.
    var draft as TextBuffer = new TextBuffer(Entries.TEXT_MAX);
    var code as TextBuffer = new TextBuffer(CodeRules.MAX_LENGTH);
    var firstCode as ByteArray?;

    var typing as Boolean = false;
    var busy as Boolean = false;
    var _lastInput as Number = 0;

    function isOpen() as Boolean {
        return keys != null;
    }

    function open(newKeys as Array<ByteArray>, newFile as VaultFile, newSlot as Number, newEntries as Entries) as Void {
        keys = newKeys;
        file = newFile;
        slot = newSlot;
        entries = newEntries;
    }

    function setFirstCode(value as ByteArray?) as Void {
        VaultCrypto.wipe(firstCode);
        firstCode = value;
    }

    function touch() as Void {
        _lastInput = System.getTimer();
    }

    function lock() as Void {
        entries.wipe();
        draft.clear();
        code.clear();
        setFirstCode(null);
        _wipeKeys();
        file = null;
        typing = false;
        busy = false;
    }

    function _wipeKeys() as Void {
        var old = keys;
        if (old != null) {
            VaultCrypto.wipe(old[0]);
            VaultCrypto.wipe(old[1]);
        }
        keys = null;
    }

    function lockIfIdle() as Void {
        var limit = Settings.autoLockSeconds() * 1000;
        if (typing && limit < IDLE_TYPING_MS) {
            limit = IDLE_TYPING_MS;
        }
        if (Nav.isOpen() && !busy && System.getTimer() - _lastInput > limit) {
            Nav.lockAndGoHome();
        }
    }

    // Encrypts and stores the entries.
    function save() as Boolean {
        var currentKeys = keys;
        var current = file;
        if (currentKeys == null || current == null) {
            return false;
        }
        var frame = entries.pack();
        current.seal(slot, currentKeys, frame, null);
        VaultCrypto.wipe(frame);
        return current.save();
    }

    // True if this key already opens the other slot. A code can only be used
    // for one of the two.
    function isUsedByOther(newKeys as Array<ByteArray>) as Boolean {
        var current = file;
        if (current == null) {
            return false;
        }
        var frame = current.open(1 - slot, newKeys);
        VaultCrypto.wipe(frame);
        return frame != null;
    }

    function changeKeys(newKeys as Array<ByteArray>) as Boolean {
        _wipeKeys();
        keys = newKeys;
        return save();
    }

    // Puts an empty vault for the decoy code into the other slot.
    function addDecoy(decoyKeys as Array<ByteArray>) as Boolean {
        var current = file;
        if (current == null) {
            return false;
        }
        current.seal(1 - slot, decoyKeys, new Entries().pack(), null);
        entries.hasDecoy = true;
        return save();
    }

    function removeDecoy() as Boolean {
        var current = file;
        if (current == null) {
            return false;
        }
        current.clearSlot(1 - slot);
        entries.hasDecoy = false;
        return save();
    }
}
