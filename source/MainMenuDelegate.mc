import Toybox.StringUtil;
import Toybox.WatchUi;

// Delegate that handles button presses for MainMenuView.
class MainMenuDelegate extends WatchUi.BehaviorDelegate {

    var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function _runStorageTest() {
        if (VaultStorage.hasVault()) {
            // Vault already in storage: only read (no write)
            var blob = VaultStorage.loadBlob();
            return (blob != null) ? "Read existing OK" : "Load fail";
        }
        // No vault yet: write a dummy blob, then read it back
        var salt = Crypto.getRandomBytes(VaultStorage.SALT_BYTES);
        var iv = Crypto.getRandomBytes(VaultStorage.IV_BYTES);
        var tag = Crypto.getRandomBytes(VaultStorage.TAG_BYTES);
        var opts = {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
            :encoding => StringUtil.CHAR_ENCODING_UTF8
        };
        var ciphertext = StringUtil.convertEncodedString("", opts);
        if (salt == null || iv == null || tag == null || ciphertext == null) {
            return "Rand fail";
        }
        VaultStorage.saveBlob(VaultStorage.VAULT_VERSION, salt, iv, ciphertext, tag);
        var loaded = VaultStorage.loadBlob();
        return (loaded != null) ? "Saved then read OK" : "Save fail";
    }

    function _writeDemoVault() {
        try {
            // Demo data so Read flow can be tested immediately.
            // Password to read: 1234
            var demo = Crypto.encryptNote("Hello from Vault. Password is 1234. If you can read this, decrypt+MAC verify works.", "1234");
            if (demo == null) { return "Demo encrypt fail"; }
            if (demo[:salt] == null || demo[:iv] == null || demo[:ciphertext] == null || demo[:tag] == null) {
                return "Demo fields fail";
            }
            VaultStorage.saveBlob(
                VaultStorage.VAULT_VERSION,
                demo[:salt],
                demo[:iv],
                demo[:ciphertext],
                demo[:tag]
            );
            return VaultStorage.hasVault() ? "Demo saved" : "Demo save fail";
        } catch (e) {
            return "Demo crash";
        }
    }

    // Selection behavior (e.g. START button).
    function onSelect() {
        var sel = _view.getSelected();
        if (sel == 0) {
            var v = new PinEntryView();
            WatchUi.pushView(v, new PinEntryDelegate(v), WatchUi.SLIDE_LEFT);
        } else if (sel == 1) {
            if (VaultStorage.hasVault()) {
                var cov = new ConfirmOverwriteView();
                WatchUi.pushView(cov, new ConfirmOverwriteDelegate(cov), WatchUi.SLIDE_LEFT);
            } else {
                WatchUi.pushView(new WatchUi.TextPicker(""), new EditTextDelegate(), WatchUi.SLIDE_LEFT);
            }
        } else if (sel == 2) {
            var passed = Crypto.runSelfTest();
            WatchUi.pushView(new CryptoTestView(passed), new CryptoTestDelegate(), WatchUi.SLIDE_LEFT);
        } else if (sel == 3) {
            var msg = _runStorageTest();
            WatchUi.pushView(new StorageTestView(msg), new StorageTestDelegate(), WatchUi.SLIDE_LEFT);
        } else if (sel == 4) {
            VaultStorage.clearVault();
            WatchUi.pushView(new StorageTestView("Vault cleared"), new StorageTestDelegate(), WatchUi.SLIDE_LEFT);
        } else if (sel == 5) {
            var msg = _writeDemoVault();
            WatchUi.pushView(new StorageTestView(msg), new StorageTestDelegate(), WatchUi.SLIDE_LEFT);
        }
        return true;
    }

    // Next/previous page: wrap 0..5.
    function onNextPage() {
        _view.setSelected((_view.getSelected() + 1) % 6);
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() {
        _view.setSelected((_view.getSelected() + 5) % 6);
        WatchUi.requestUpdate();
        return true;
    }
}

