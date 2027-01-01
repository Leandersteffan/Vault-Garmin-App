import Toybox.WatchUi;

class ReadPasswordDelegate extends WatchUi.TextPickerDelegate {

    function initialize() {
        TextPickerDelegate.initialize();
    }

    function onCancel() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    function onTextEntered(text, changed) {
        // Let the picker dismiss normally, then handle navigation from MainMenuView.
        var blob = VaultStorage.loadBlob();
        if (blob == null) {
            NavQueue.setPending("message", "Unable to open");
            return true;
        }

        var pt = Crypto.decryptNote(
            blob[:version],
            blob[:salt],
            blob[:iv],
            blob[:ciphertext],
            blob[:tag],
            text
        );

        if (pt == null) {
            NavQueue.setPending("message", "Unable to open");
            return true;
        }

        NavQueue.setPending("secret", pt);
        return true;
    }
}

