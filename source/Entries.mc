import Toybox.Lang;

// The entries of an open vault and how they are packed for encryption:
//
//   has decoy(1) | count(1) | { name length(1) | name | text length(1) | text } | zeros
//
// The packed frame always has the same size, so the vault file does not reveal
// how many entries there are or how long they are.
class Entries {

    static const FRAME_BYTES = 2048;
    static const TEXT_MAX = 250;
    static const NAME_MAX = 14;

    // Only true inside a real vault that has a decoy. The decoy itself says
    // false, like a vault without one.
    var hasDecoy as Boolean = false;

    private var _names as Array<ByteArray> = [] as Array<ByteArray>;
    private var _texts as Array<ByteArray> = [] as Array<ByteArray>;

    function initialize() {
    }

    function size() as Number {
        return _names.size();
    }

    function name(index as Number) as ByteArray {
        return _names[index];
    }

    function text(index as Number) as ByteArray {
        return _texts[index];
    }

    private function _usedBytes() as Number {
        var used = 2;
        for (var i = 0; i < size(); i++) {
            used += 2 + _names[i].size() + _texts[i].size();
        }
        return used;
    }

    // These return false if there is not enough room.
    function add(name as ByteArray, text as ByteArray) as Boolean {
        if (_usedBytes() + 2 + name.size() + text.size() > FRAME_BYTES || size() >= 255) {
            return false;
        }
        _names.add(name);
        _texts.add(text);
        return true;
    }

    function setName(index as Number, name as ByteArray) as Boolean {
        if (_usedBytes() - _names[index].size() + name.size() > FRAME_BYTES) {
            return false;
        }
        VaultCrypto.wipe(_names[index]);
        _names[index] = name;
        return true;
    }

    function setText(index as Number, text as ByteArray) as Boolean {
        if (_usedBytes() - _texts[index].size() + text.size() > FRAME_BYTES) {
            return false;
        }
        VaultCrypto.wipe(_texts[index]);
        _texts[index] = text;
        return true;
    }

    function remove(index as Number) as Void {
        var name = _names[index];
        var text = _texts[index];
        VaultCrypto.wipe(name);
        VaultCrypto.wipe(text);
        _names.remove(name);
        _texts.remove(text);
    }

    function wipe() as Void {
        for (var i = 0; i < size(); i++) {
            VaultCrypto.wipe(_names[i]);
            VaultCrypto.wipe(_texts[i]);
        }
        _names = [] as Array<ByteArray>;
        _texts = [] as Array<ByteArray>;
        hasDecoy = false;
    }

    function pack() as ByteArray {
        var frame = [hasDecoy ? 1 : 0, size()]b;
        for (var i = 0; i < size(); i++) {
            frame.add(_names[i].size());
            frame.addAll(_names[i]);
            frame.add(_texts[i].size());
            frame.addAll(_texts[i]);
        }
        frame.addAll(new [FRAME_BYTES - frame.size()]b);
        return frame;
    }

    static function unpack(frame as ByteArray) as Entries {
        var entries = new Entries();
        entries.hasDecoy = frame[0] == 1;
        var at = 2;
        for (var i = 0; i < frame[1]; i++) {
            var nameEnd = at + 1 + frame[at];
            var textEnd = nameEnd + 1 + frame[nameEnd];
            entries.add(frame.slice(at + 1, nameEnd), frame.slice(nameEnd + 1, textEnd));
            at = textEnd;
        }
        return entries;
    }
}
