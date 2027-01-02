import Toybox.Lang;

// The wheel for the code starts at a random character every time. Somebody who
// counts your button presses learns nothing about the code.
module WheelStart {

    function next(count as Number) as Number {
        return VaultCrypto.random(count);
    }
}
