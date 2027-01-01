import Toybox.Lang;

// Fixed-size text in a byte array, so it can be wiped completely.
class TextBuffer {

    var bytes as ByteArray;
    var length as Number = 0;

    function initialize(capacity as Number) {
        bytes = new [capacity]b;
    }

    function add(code as Number) as Boolean {
        if (length >= bytes.size()) {
            return false;
        }
        bytes[length] = code;
        length++;
        return true;
    }

    function removeLast() as Void {
        if (length > 0) {
            length--;
            bytes[length] = 0;
        }
    }

    function clear() as Void {
        VaultCrypto.wipe(bytes);
        length = 0;
    }

    function copyFrom(other as TextBuffer) as Void {
        clear();
        for (var i = 0; i < other.length; i++) {
            add(other.bytes[i]);
        }
    }
}
