import Toybox.Lang;
import Toybox.WatchUi;

// Which screen follows which. All decisions about the order are in this file.
module Flow {

    // --- Home ---

    function homeMenu() as Void {
        var items = [[:about, Rez.Strings.About]];
        if (VaultFile.exists()) {
            items.add([:erase, Rez.Strings.Erase]);
        }
        showMenu(Rez.Strings.AppName, items, new Method(Nav, :lockAndGoHome));
    }

    // --- Create, edit and read ---

    function editText() as Void {
        Session.draft.copyFrom(Session.text);
        var view = new TextEditView();
        Session.typing = true;
        Nav.go(view, new TextEditDelegate(view));
    }

    function textDone() as Void {
        Session.typing = false;
        Session.text.copyFrom(Session.draft);
        Session.draft.clear();
        if (Session.keys == null) {
            enterCode(:create);
        } else if (Session.saveText()) {
            Ui.message(Rez.Strings.AppName, Rez.Strings.Saved, new Method(Flow, :showSecret));
        } else {
            saveFailed();
        }
    }

    function textDiscarded() as Void {
        Session.typing = false;
        Session.draft.clear();
        if (Session.keys == null) {
            Nav.lockAndGoHome();
        } else {
            showSecret();
        }
    }

    function showSecret() as Void {
        var view = new SecretView();
        Nav.go(view, new SecretDelegate(view));
    }

    function secretMenu() as Void {
        showMenu(Rez.Strings.AppName, [
            [:edit, Rez.Strings.EditText],
            [:code, Rez.Strings.ChangeCode],
            [:lock, Rez.Strings.Lock],
            [:erase, Rez.Strings.Erase]
        ], new Method(Flow, :showSecret));
    }

    // --- Code: :unlock, :create (first entry), :repeat (second entry) ---

    function enterCode(purpose as Symbol) as Void {
        var view = new CodeView(purpose);
        Nav.go(view, new CodeDelegate(view));
    }

    function codeEntered(purpose as Symbol, code as ByteArray) as Void {
        if (purpose == :unlock) {
            Nav.go(new WorkView(code, false), new WorkDelegate());
        } else if (purpose == :create) {
            if (CodeRules.isTooSimple(code)) {
                VaultCrypto.wipe(code);
                Ui.message(Rez.Strings.TooSimple, Rez.Strings.TooSimpleBody, new Method(Flow, :newCode));
            } else {
                Session.setFirstCode(code);
                enterCode(:repeat);
            }
        } else {
            var first = Session.firstCode;
            if (first != null && VaultCrypto.equal(first, code)) {
                Session.setFirstCode(null);
                Nav.go(new WorkView(code, true), new WorkDelegate());
            } else {
                VaultCrypto.wipe(code);
                Session.setFirstCode(null);
                Ui.message(Rez.Strings.CodesDiffer, Rez.Strings.TryAgain, new Method(Flow, :newCode));
            }
        }
    }

    function newCode() as Void {
        enterCode(:create);
    }

    function codeCancelled() as Void {
        Session.setFirstCode(null);
        if (Session.keys == null) {
            Nav.lockAndGoHome();
        } else {
            showSecret();
        }
    }

    // --- Results ---

    function unlockFailed() as Void {
        Ui.buzz();
        Ui.message(Rez.Strings.NotOpened, Rez.Strings.NotOpenedBody, new Method(Nav, :lockAndGoHome));
    }

    function created() as Void {
        Ui.message(Rez.Strings.Saved, Rez.Strings.SavedBody, new Method(Nav, :lockAndGoHome));
    }

    function saveFailed() as Void {
        Ui.buzz();
        Ui.message(Rez.Strings.SaveFailed, Rez.Strings.SaveFailedBody, new Method(Nav, :lockAndGoHome));
    }

    // --- Menus ---

    function showMenu(title as ResourceId, items as Array, back as Method() as Void) as Void {
        var view = new ListView(title, items);
        Nav.go(view, new ListDelegate(view, back));
    }

    function picked(id as Symbol) as Void {
        if (id == :about) {
            Nav.go(new AboutView(), new MessageDelegate(new Method(Nav, :lockAndGoHome)));
        } else if (id == :edit) {
            editText();
        } else if (id == :code) {
            enterCode(:create);
        } else if (id == :lock || id == :keep) {
            Nav.lockAndGoHome();
        } else if (id == :erase) {
            showMenu(Rez.Strings.EraseQuestion, [[:keep, Rez.Strings.No], [:eraseNow, Rez.Strings.YesErase]],
                new Method(Nav, :lockAndGoHome));
        } else if (id == :eraseNow) {
            VaultFile.erase();
            Guard.reset();
            Ui.message(Rez.Strings.AppName, Rez.Strings.Erased, new Method(Nav, :lockAndGoHome));
        } else if (id == :done) {
            textDone();
        } else if (id == :clear) {
            Session.draft.clear();
            backToTyping();
        } else if (id == :discard) {
            textDiscarded();
        }
    }

    function typingMenu() as Void {
        showMenu(Rez.Strings.Text, [
            [:done, Rez.Strings.Done],
            [:clear, Rez.Strings.ClearText],
            [:discard, Rez.Strings.Discard]
        ], new Method(Flow, :backToTyping));
    }

    // Returns to the editor without losing the draft.
    function backToTyping() as Void {
        var view = new TextEditView();
        Nav.go(view, new TextEditDelegate(view));
    }
}
