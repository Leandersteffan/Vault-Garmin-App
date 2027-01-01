import Toybox.Cryptography;
import Toybox.Lang;

// The digit wheel starts at a random digit every time. Somebody who counts
// your button presses learns nothing about the code.
module WheelStart {

    function next() as Number {
        return Cryptography.randomBytes(1)[0] % 10;
    }
}
