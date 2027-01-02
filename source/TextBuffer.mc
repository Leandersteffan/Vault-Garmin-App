import Toybox.Lang;

// Fixed-size text in a byte array, so it can be wiped completely.
class TextBuffer {

    var bytes as ByteArray;
    var length as Number = 0;
    var limit as Number;

    function initialize(capacity as Number) {
        bytes = new [capacity]b;
        limit = capacity;
    }

    function add(code as Number) as Boolean {
        if (length >= limit) {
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

    // Starts over with the given text and maximum length.
    function load(text as ByteArray, newLimit as Number) as Void {
        clear();
        limit = newLimit;
        for (var i = 0; i < text.size(); i++) {
            add(text[i]);
        }
    }

    function copy() as ByteArray {
        return bytes.slice(0, length);
    }
}
