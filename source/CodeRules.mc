import Toybox.Lang;

module CodeRules {

    const MIN_DIGITS = 8;
    const MAX_DIGITS = 24;

    // Rejects codes that are guessed first: few different digits (11111111,
    // 12121212) and counting up or down (12345678, 98765432).
    function isTooSimple(code as ByteArray) as Boolean {
        var seen = new [10]b;
        var different = 0;
        var up = true;
        var down = true;
        for (var i = 0; i < code.size(); i++) {
            var digit = code[i] - 0x30;
            if (seen[digit] == 0) {
                seen[digit] = 1;
                different++;
            }
            if (i > 0) {
                var step = (code[i] - code[i - 1] + 10) % 10;
                up = up && step == 1;
                down = down && step == 9;
            }
        }
        return different < 4 || up || down;
    }
}
