import Toybox.WatchUi;

class PinEntryDelegate extends WatchUi.BehaviorDelegate {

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
            var pin = _view.getPinString();
            var failView = new MessageView("Vault", "Unable to open");

            var blob = VaultStorage.loadBlob();
            if (blob == null) {
                WatchUi.switchToView(failView, new MessageDelegate(), WatchUi.SLIDE_LEFT);
                return true;
            }

            var pt = Crypto.decryptNote(
                blob[:version],
                blob[:salt],
                blob[:iv],
                blob[:ciphertext],
                blob[:tag],
                pin
            );

            if (pt == null) {
                WatchUi.switchToView(failView, new MessageDelegate(), WatchUi.SLIDE_LEFT);
                return true;
            }

            var v = new SecretView(pt);
            WatchUi.switchToView(v, new SecretDelegate(v), WatchUi.SLIDE_LEFT);
            return true;
        }

        _view.nextPos();
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() {
        // Back moves cursor left; at pos 0 it exits.
        if (_view.getPos() > 0) {
            _view.prevPos();
            WatchUi.requestUpdate();
        } else {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }
}

