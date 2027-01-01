import Toybox.WatchUi;

// Handles text from TextPicker (editor). On confirm: check size, then push SetPasswordView.
class EditTextDelegate extends WatchUi.TextPickerDelegate {

    const MAX_TEXT_SIZE = 2000;

    function initialize() {
        TextPickerDelegate.initialize();
    }

    function onTextEntered(text, changed) {
        if (text != null && text.length() > MAX_TEXT_SIZE) {
            WatchUi.pushView(
                new MessageView("Vault", "Text too long"),
                new MessageDelegate(),
                WatchUi.SLIDE_LEFT
            );
            return true;
        }
        var plaintext = (text != null) ? text : "";
        // TextPicker vom Stack entfernen, damit kein zweiter Picker sichtbar bleibt
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        var v = new SetPasswordView(plaintext);
        WatchUi.pushView(v, new SetPasswordDelegate(v), WatchUi.SLIDE_LEFT);
        return true;
    }

    function onCancel() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
