import Toybox.WatchUi;

class SetPasswordDelegate extends WatchUi.BehaviorDelegate {

    var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() {
        _view.incDigit();
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() {
        _view.decDigit();
        WatchUi.requestUpdate();
        return true;
    }

    function onSelect() {
        if (_view.isLastPos()) {
            var plaintext = _view.getPlaintext();
            var pin = _view.getPinString();
            var demo = Crypto.encryptNote(plaintext, pin);
            if (demo == null) {
                WatchUi.pushView(
                    new MessageView("Vault", "Encrypt fail"),
                    new MessageDelegate(),
                    WatchUi.SLIDE_LEFT
                );
                return true;
            }
            if (demo[:salt] != null && demo[:iv] != null && demo[:ciphertext] != null && demo[:tag] != null) {
                VaultStorage.saveBlob(
                    VaultStorage.VAULT_VERSION,
                    demo[:salt],
                    demo[:iv],
                    demo[:ciphertext],
                    demo[:tag]
                );
            }
            // Nur einmal poppen (SetPasswordView); Menü bleibt darunter
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            WatchUi.pushView(new MessageView("Vault", "Saved"), new MessageDelegate(), WatchUi.SLIDE_LEFT);
            return true;
        }

        _view.nextPos();
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() {
        if (_view.getPos() > 0) {
            _view.prevPos();
            WatchUi.requestUpdate();
        } else {
            // Zurück zur Notiz-Eingabe (Text bleibt erhalten), nicht ins Hauptmenü
            var plaintext = _view.getPlaintext();
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            WatchUi.pushView(new WatchUi.TextPicker(plaintext), new EditTextDelegate(), WatchUi.SLIDE_LEFT);
        }
        return true;
    }
}
