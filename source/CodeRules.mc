import Toybox.Lang;
import Toybox.Math;

// What makes a good code. Any code of 4 or more characters is allowed; the app
// only tells how long it would hold.
module CodeRules {

    const MIN_LENGTH = 4;
    const MAX_LENGTH = 24;

    // How many codes per second one fast graphics card can try. See SECURITY.md.
    const GUESSES_PER_SECOND = 100000.0d;

    // Codes that are tried first: few different characters (1111, 12121212) and
    // counting up or down (1234, 98765432).
    function isTooSimple(code as ByteArray) as Boolean {
        var seen = new [256]b;
        var different = 0;
        var up = true;
        var down = true;
        for (var i = 0; i < code.size(); i++) {
            if (seen[code[i]] == 0) {
                seen[code[i]] = 1;
                different++;
            }
            if (i > 0) {
                up = up && _follows(code[i - 1], code[i]);
                down = down && _follows(code[i], code[i - 1]);
            }
        }
        return different < (code.size() < 6 ? 3 : 4) || up || down;
    }

    function _follows(a as Number, b as Number) as Boolean {
        return b == a + 1 || (a == 0x39 && b == 0x30);
    }

    // Time to try every code of this length that uses the same kinds of
    // characters. Only correct for random codes.
    function secondsToCrack(code as ByteArray, length as Number) as Double {
        var digits = 0;
        var lower = 0;
        var upper = 0;
        var symbols = 0;
        for (var i = 0; i < length; i++) {
            var c = code[i];
            if (c >= 0x30 && c <= 0x39) {
                digits = 10;
            } else if (c >= 0x61 && c <= 0x7a) {
                lower = 26;
            } else if (c >= 0x41 && c <= 0x5a) {
                upper = 26;
            } else {
                symbols = 32;
            }
        }
        var kinds = (digits + lower + upper + symbols).toDouble();
        var codes = 1.0d;
        for (var i = 0; i < length; i++) {
            codes *= kinds;
        }
        return codes / GUESSES_PER_SECOND;
    }

    function describe(seconds as Double) as String {
        var minutes = seconds / 60;
        var hours = minutes / 60;
        var days = hours / 24;
        var years = days / 365.25;
        if (seconds < 1) {
            return "under a second";
        } else if (seconds < 120) {
            return _round(seconds) + " seconds";
        } else if (minutes < 120) {
            return _round(minutes) + " minutes";
        } else if (hours < 48) {
            return _round(hours) + " hours";
        } else if (days < 60) {
            return _round(days) + " days";
        } else if (years < 2) {
            return _round(days / 30.44) + " months";
        } else if (years < 1000000) {
            return _round(years) + " years";
        } else if (years < 1000000000) {
            return _round(years / 1000000) + " million years";
        } else if (years < 1000000000000l) {
            return _round(years / 1000000000) + " billion years";
        }
        return "over 1,000 billion years";
    }

    // Two digits are precise enough for an estimate.
    function _round(value as Double) as String {
        var factor = 1;
        while (value / factor >= 100) {
            factor *= 10;
        }
        var number = Math.round(value / factor).toNumber() * factor;
        if (number >= 1000) {
            return (number / 1000) + "," + (number % 1000).format("%03d");
        }
        return number.toString();
    }

    // A random code of digits.
    function randomCode(length as Number) as ByteArray {
        var code = []b;
        for (var i = 0; i < length; i++) {
            code.add(0x30 + VaultCrypto.random(10));
        }
        return code;
    }
}
