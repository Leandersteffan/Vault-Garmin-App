import Toybox.Lang;
import Toybox.WatchUi;

// Which screen follows which. All decisions about the order are in this file.
module Flow {

    // What the code that is being entered is for: :create, :change or :decoy.
    var _codePurpose as Symbol = :create;
    var _codeIsRandom as Boolean = false;
    var _vaultIsNew as Boolean = false;

    // The entry that is open, or -1 for a new one that is not saved yet.
    var _entry as Number = -1;
    var _newName as ByteArray = []b;
    var _typingName as Boolean = false;

    function _item(id as Object, label as ResourceId) as Array {
        return [id, Ui.str(label)];
    }

    function _home() as Method() as Void {
        return new Method(Nav, :lockAndGoHome);
    }

    // --- Home ---

    function newVault() as Void {
        _codePurpose = :create;
        codeMenu();
    }

    function homeMenu() as Void {
        var items = [_item(:tips, Rez.Strings.Tips), _item(:about, Rez.Strings.About)];
        if (VaultFile.exists()) {
            items.add(_item(:erase, Rez.Strings.Erase));
        }
        Ui.menu(Ui.str(Rez.Strings.AppName), items, 0, new Method(Flow, :pickedHome), _home());
    }

    function pickedHome(id as Object) as Void {
        if (id == :tips) {
            _tips(_home());
        } else if (id == :about) {
            Nav.go(new AboutView(), new MessageDelegate(_home()));
        } else {
            askErase();
        }
    }

    function askErase() as Void {
        Ui.menu(Ui.str(Rez.Strings.EraseQuestion),
            [_item(:no, Rez.Strings.No), _item(:yes, Rez.Strings.YesErase)], 0, new Method(Flow, :pickedErase), _home());
    }

    function pickedErase(id as Object) as Void {
        if (id == :yes) {
            VaultFile.erase();
            Ui.message(Ui.str(Rez.Strings.AppName), Ui.str(Rez.Strings.Erased), _home());
        } else {
            Nav.lockAndGoHome();
        }
    }

    // --- Entries ---

    function entryName(index as Number) as String {
        var name = Session.entries.name(index);
        var result = "";
        for (var i = 0; i < name.size(); i++) {
            result += name[i].toChar().toString();
        }
        return result;
    }

    function entryList() as Void {
        Session.typing = false;
        var items = [];
        for (var i = 0; i < Session.entries.size(); i++) {
            items.add([i, entryName(i)]);
        }
        items.add(_item(:add, Rez.Strings.NewEntry));
        items.add(_item(:settings, Rez.Strings.Settings));
        items.add(_item(:lock, Rez.Strings.Lock));
        Ui.menu(Ui.str(Rez.Strings.AppName), items, _entry > 0 ? _entry : 0, new Method(Flow, :pickedEntry), _home());
    }

    function pickedEntry(id as Object) as Void {
        if (id instanceof Number) {
            _entry = id;
            showEntry();
        } else if (id == :add) {
            nameMenu();
        } else if (id == :settings) {
            settings();
        } else {
            Nav.lockAndGoHome();
        }
    }

    function showEntry() as Void {
        Session.typing = false;
        var view = new SecretView(_entry);
        Nav.go(view, new SecretDelegate(view));
    }

    function entryMenu() as Void {
        Ui.menu(entryName(_entry), [
            _item(:edit, Rez.Strings.EditText),
            _item(:rename, Rez.Strings.Rename),
            _item(:delete, Rez.Strings.Delete)
        ], 0, new Method(Flow, :pickedEntryMenu), new Method(Flow, :showEntry));
    }

    function pickedEntryMenu(id as Object) as Void {
        if (id == :edit) {
            _startTyping(false, Session.entries.text(_entry));
        } else if (id == :rename) {
            _startTyping(true, Session.entries.name(_entry));
        } else {
            Ui.menu(Ui.str(Rez.Strings.DeleteQuestion),
                [_item(:no, Rez.Strings.No), _item(:yes, Rez.Strings.YesDelete)], 0,
                new Method(Flow, :pickedDelete), new Method(Flow, :showEntry));
        }
    }

    function pickedDelete(id as Object) as Void {
        if (id == :yes) {
            Session.entries.remove(_entry);
            _entry = 0;
            _saved(new Method(Flow, :entryList));
        } else {
            showEntry();
        }
    }

    // Ready-made names save a lot of typing.
    function nameMenu() as Void {
        _entry = -1;
        var items = [];
        var names = [Rez.Strings.NamePasswords, Rez.Strings.NameWallet, Rez.Strings.NameBank,
            Rez.Strings.NameCard, Rez.Strings.NameNote];
        for (var i = 0; i < names.size(); i++) {
            var name = Ui.str(names[i]);
            items.add([name, name]);
        }
        items.add(_item(:own, Rez.Strings.OwnName));
        Ui.menu(Ui.str(Rez.Strings.NewEntry), items, 0, new Method(Flow, :pickedName), new Method(Flow, :entryList));
    }

    function pickedName(id as Object) as Void {
        _newName = []b;
        if (id instanceof String) {
            var chars = id.toCharArray();
            for (var i = 0; i < chars.size(); i++) {
                _newName.add(chars[i].toNumber());
            }
            _startTyping(false, []b);
        } else {
            _startTyping(true, []b);
        }
    }

    // --- Typing ---

    function _startTyping(forName as Boolean, text as ByteArray) as Void {
        _typingName = forName;
        Session.draft.load(text, forName ? Entries.NAME_MAX : Entries.TEXT_MAX);
        backToTyping();
    }

    // Returns to the editor without losing the draft.
    function backToTyping() as Void {
        Session.typing = true;
        var view = new TextEditView(_typingName);
        Nav.go(view, new TextEditDelegate(view));
    }

    function typingMenu() as Void {
        Ui.menu(Ui.str(Rez.Strings.Text), [
            _item(:done, Rez.Strings.Done),
            _item(:clear, Rez.Strings.ClearText),
            _item(:discard, Rez.Strings.Discard)
        ], 0, new Method(Flow, :pickedTyping), new Method(Flow, :backToTyping));
    }

    function pickedTyping(id as Object) as Void {
        if (id == :done) {
            textDone();
        } else if (id == :clear) {
            Session.draft.clear();
            backToTyping();
        } else {
            textDiscarded();
        }
    }

    function textDone() as Void {
        if (Session.draft.length == 0) {
            Ui.buzz();
            backToTyping();
            return;
        }
        var text = Session.draft.copy();
        if (_typingName && _entry < 0) {
            // The name of a new entry; its text comes next.
            _newName = text;
            _startTyping(false, []b);
            return;
        }
        var fits = false;
        if (_typingName) {
            fits = Session.entries.setName(_entry, text);
        } else if (_entry >= 0) {
            fits = Session.entries.setText(_entry, text);
        } else {
            fits = Session.entries.add(_newName, text);
        }
        if (!fits) {
            VaultCrypto.wipe(text);
            Ui.message(Ui.str(Rez.Strings.VaultFull), Ui.str(Rez.Strings.VaultFullBody), new Method(Flow, :typingMenu));
            return;
        }
        if (_entry < 0) {
            _entry = Session.entries.size() - 1;
        }
        Session.draft.clear();
        _saved(new Method(Flow, :showEntry));
    }

    function textDiscarded() as Void {
        Session.draft.clear();
        if (_entry < 0) {
            entryList();
        } else {
            showEntry();
        }
    }

    function explainSplit() as Void {
        Ui.info(Rez.Strings.SplitTitle, _splitPages(), new Method(Flow, :backToTyping));
    }

    // --- Codes ---

    function codeMenu() as Void {
        Session.setFirstCode(null);
        Session.code.clear();
        _codeIsRandom = false;
        Ui.menu(Ui.str(_codeTitle()), [
            _item(:own, Rez.Strings.OwnCode),
            _item(:random, Rez.Strings.RandomCode),
            _item(:info, Rez.Strings.HowStrong)
        ], 0, new Method(Flow, :pickedCodeMenu), new Method(Flow, :leaveCodes));
    }

    function _codeTitle() as ResourceId {
        return _codePurpose == :decoy ? Rez.Strings.DecoyCode : Rez.Strings.NewCode;
    }

    function pickedCodeMenu(id as Object) as Void {
        if (id == :own) {
            enterCode(:first);
        } else if (id == :random) {
            showRandomCode();
        } else {
            Ui.info(Rez.Strings.StrengthTitle, _strengthPages(), new Method(Flow, :codeMenu));
        }
    }

    function leaveCodes() as Void {
        if (_codePurpose == :decoy) {
            backToDecoy();
        } else if (Session.isOpen()) {
            settings();
        } else {
            Nav.lockAndGoHome();
        }
    }

    function showRandomCode() as Void {
        _codeIsRandom = true;
        var view = new RandomCodeView();
        Nav.go(view, new RandomCodeDelegate(view));
    }

    function enterCode(stage as Symbol) as Void {
        var title = stage == :unlock ? Rez.Strings.EnterCode : (stage == :first ? _codeTitle() : Rez.Strings.RepeatCode);
        var view = new CodeView(stage, Ui.str(title));
        Nav.go(view, new CodeDelegate(view));
    }

    function explainStrength() as Void {
        Ui.info(Rez.Strings.StrengthTitle, _strengthPages(), new Method(Flow, :backToNewCode));
    }

    // Keeps what was typed so far.
    function backToNewCode() as Void {
        enterCode(:first);
    }

    function codeCancelled(stage as Symbol) as Void {
        if (stage == :unlock) {
            Nav.lockAndGoHome();
        } else if (stage == :repeat && _codeIsRandom) {
            showRandomCode();
        } else {
            codeMenu();
        }
    }

    function codeEntered(stage as Symbol, code as ByteArray) as Void {
        if (stage == :unlock) {
            Nav.go(new WorkView(code, :unlock), new WorkDelegate());
        } else if (stage == :first) {
            Session.setFirstCode(code);
            if (CodeRules.isTooSimple(code)) {
                Ui.menu(Ui.str(Rez.Strings.EasyToGuess),
                    [_item(:other, Rez.Strings.OtherCode), _item(:use, Rez.Strings.UseAnyway)], 0,
                    new Method(Flow, :pickedSimple), new Method(Flow, :codeMenu));
            } else {
                enterCode(:repeat);
            }
        } else {
            var first = Session.firstCode;
            if (first != null && VaultCrypto.equal(first, code)) {
                Session.setFirstCode(null);
                Nav.go(new WorkView(code, _codePurpose), new WorkDelegate());
            } else {
                VaultCrypto.wipe(code);
                Ui.message(Ui.str(Rez.Strings.CodesDiffer), Ui.str(Rez.Strings.TryAgain), new Method(Flow, :codesDiffer));
            }
        }
    }

    function codesDiffer() as Void {
        codeCancelled(:repeat);
    }

    function pickedSimple(id as Object) as Void {
        if (id == :use) {
            enterCode(:repeat);
        } else {
            codeMenu();
        }
    }

    function codeSaved(ok as Boolean) as Void {
        if (!ok) {
            _saveFailed();
        } else if (_codePurpose == :create) {
            askDecoy();
        } else if (_codePurpose == :decoy) {
            Ui.message(Ui.str(Rez.Strings.DecoyReady), Ui.str(Rez.Strings.DecoyReadyBody), new Method(Flow, :decoyAdded));
        } else {
            Ui.message(Ui.str(Rez.Strings.AppName), Ui.str(Rez.Strings.CodeChanged), new Method(Flow, :settings));
        }
    }

    function vaultReady() as Void {
        _vaultIsNew = false;
        _entry = 0;
        Ui.message(Ui.str(Rez.Strings.VaultReady), Ui.str(Rez.Strings.VaultReadyBody), new Method(Flow, :entryList));
    }

    function codeTaken() as Void {
        Ui.message(Ui.str(Rez.Strings.OtherCode), Ui.str(Rez.Strings.CodeTakenBody), new Method(Flow, :codeMenu));
    }

    // --- Results ---

    function unlockFailed() as Void {
        Ui.buzz();
        var body = Ui.str(Rez.Strings.NotOpenedBody);
        if (Settings.selfErase() && VaultFile.exists()) {
            var left = Guard.triesLeft();
            if (left == 0) {
                VaultFile.erase();
                Ui.message(Ui.str(Rez.Strings.Erased), Ui.str(Rez.Strings.TooManyTries), _home());
                return;
            }
            body = Ui.str(Rez.Strings.TriesLeft) + ": " + left;
        }
        Ui.message(Ui.str(Rez.Strings.NotOpened), body, _home());
    }

    function _saved(next as Method() as Void) as Void {
        Session.typing = false;
        if (Session.save()) {
            next.invoke();
        } else {
            _saveFailed();
        }
    }

    function _saveFailed() as Void {
        Ui.buzz();
        Ui.message(Ui.str(Rez.Strings.SaveFailed), Ui.str(Rez.Strings.SaveFailedBody), _home());
    }

    // --- Settings ---

    function settings() as Void {
        _vaultIsNew = false;
        _settingsAt(0);
    }

    function _settingsAt(selected as Number) as Void {
        Ui.menu(Ui.str(Rez.Strings.Settings), settingsItems(), selected,
            new Method(Flow, :pickedSetting), new Method(Flow, :entryList));
    }

    // The decoy is only listed in a real vault that has one. The decoy itself
    // and a vault without a decoy show the same items, so a missing item does
    // not give the decoy away.
    function settingsItems() as Array {
        var seconds = Settings.autoLockSeconds();
        var time = seconds < 60 ? seconds + " s" : (seconds / 60) + " min";
        var items = [
            [:autoLock, Ui.str(Rez.Strings.AutoLock) + ": " + time],
            _item(:code, Rez.Strings.ChangeCode),
            [:selfErase, Ui.str(Rez.Strings.SelfErase) + ": " + Ui.str(Settings.selfErase() ? Rez.Strings.On : Rez.Strings.Off)]
        ];
        if (Session.entries.hasDecoy) {
            items.add(_item(:decoy, Rez.Strings.Decoy));
        }
        items.add(_item(:tips, Rez.Strings.Tips));
        items.add(_item(:erase, Rez.Strings.Erase));
        return items;
    }

    function pickedSetting(id as Object) as Void {
        if (id == :autoLock) {
            var choices = Settings.AUTO_LOCK_CHOICES;
            var next = (choices.indexOf(Settings.autoLockSeconds()) + 1) % choices.size();
            Settings.setAutoLockSeconds(choices[next]);
            _settingsAt(0);
        } else if (id == :code) {
            _codePurpose = :change;
            codeMenu();
        } else if (id == :selfErase) {
            selfEraseMenu();
        } else if (id == :decoy) {
            decoyMenu();
        } else if (id == :tips) {
            _tips(new Method(Flow, :settings));
        } else {
            askErase();
        }
    }

    function selfEraseMenu() as Void {
        Ui.menu(Ui.str(Rez.Strings.SelfErase), [
            _item(:info, Rez.Strings.WhatIsThis),
            _item(:toggle, Settings.selfErase() ? Rez.Strings.TurnOff : Rez.Strings.TurnOn)
        ], 0, new Method(Flow, :pickedSelfErase), new Method(Flow, :settings));
    }

    function pickedSelfErase(id as Object) as Void {
        if (id == :info) {
            Ui.info(Rez.Strings.SelfErase, [Rez.Strings.Erase1, Rez.Strings.Erase2, Rez.Strings.Erase3] as Array<ResourceId>,
                new Method(Flow, :selfEraseMenu));
        } else {
            Settings.setSelfErase(!Settings.selfErase());
            _settingsAt(2);
        }
    }

    // --- Decoy ---

    // Asked once for every new vault. Offering it later would mean offering it
    // inside the decoy too, where it would overwrite the real vault.
    function askDecoy() as Void {
        _vaultIsNew = true;
        Ui.menu(Ui.str(Rez.Strings.DecoyQuestion), [
            _item(:no, Rez.Strings.No),
            _item(:setUp, Rez.Strings.YesSetUp),
            _item(:info, Rez.Strings.WhatIsThis)
        ], 0, new Method(Flow, :pickedDecoy), new Method(Flow, :askDecoy));
    }

    // Only reachable in a real vault that has a decoy.
    function decoyMenu() as Void {
        Ui.menu(Ui.str(Rez.Strings.Decoy), [
            _item(:info, Rez.Strings.WhatIsThis),
            _item(:setUp, Rez.Strings.NewDecoy),
            _item(:remove, Rez.Strings.Remove)
        ], 0, new Method(Flow, :pickedDecoy), new Method(Flow, :settings));
    }

    function pickedDecoy(id as Object) as Void {
        if (id == :info) {
            Ui.info(Rez.Strings.Decoy, [Rez.Strings.Decoy1, Rez.Strings.Decoy2, Rez.Strings.Decoy3, Rez.Strings.Decoy4,
                Rez.Strings.Decoy5] as Array<ResourceId>, new Method(Flow, :backToDecoy));
        } else if (id == :setUp) {
            _codePurpose = :decoy;
            codeMenu();
        } else if (id == :remove) {
            Ui.menu(Ui.str(Rez.Strings.RemoveQuestion),
                [_item(:no, Rez.Strings.No), _item(:yes, Rez.Strings.YesRemove)], 0,
                new Method(Flow, :pickedRemove), new Method(Flow, :decoyMenu));
        } else {
            vaultReady();
        }
    }

    function backToDecoy() as Void {
        if (_vaultIsNew) {
            askDecoy();
        } else {
            decoyMenu();
        }
    }

    function decoyAdded() as Void {
        if (_vaultIsNew) {
            vaultReady();
        } else {
            settings();
        }
    }

    function pickedRemove(id as Object) as Void {
        if (id != :yes) {
            decoyMenu();
        } else if (Session.removeDecoy()) {
            settings();
        } else {
            _saveFailed();
        }
    }

    // --- Explanations ---

    function _strengthPages() as Array<ResourceId> {
        return [Rez.Strings.Strength1, Rez.Strings.Strength2, Rez.Strings.Strength3, Rez.Strings.Strength4] as Array<ResourceId>;
    }

    function _splitPages() as Array<ResourceId> {
        return [Rez.Strings.Split1, Rez.Strings.Split2, Rez.Strings.Split3, Rez.Strings.Split4, Rez.Strings.Split5] as Array<ResourceId>;
    }

    function _tips(next as Method() as Void) as Void {
        var pages = [Rez.Strings.Tip1, Rez.Strings.Tip2] as Array<ResourceId>;
        pages.addAll(_splitPages());
        pages.addAll(_strengthPages());
        Ui.info(Rez.Strings.Tips, pages, next);
    }
}
