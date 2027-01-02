import Toybox.Lang;

// The wheel used for typing: first a few special items, then the characters of
// the current set. UP and DOWN turn it, and it wraps around at the ends.
class CharWheel {

    static const DIGITS = 0;
    static const LETTERS = 1;

    private const SETS = [
        "0123456789",
        "abcdefghijklmnopqrstuvwxyz",
        "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
        ".,-_!?@#$%&*+=/\\:;'\"()[]{}<>|^~`"
    ] as Array<String>;
    private const SET_NAMES = ["123", "abc", "ABC", "#$&"] as Array<String>;

    private var _specials as Array<Symbol>;
    private var _labels as Array<String>;
    private var _set as Number;
    private var _position as Number;

    // The special :set switches to the next set; its label is not used.
    function initialize(specials as Array<Symbol>, labels as Array<String>, firstSet as Number) {
        _specials = specials;
        _labels = labels;
        _set = firstSet;
        _position = specials.size();
    }

    function setSize() as Number {
        return SETS[_set].length();
    }

    private function _wrap(position as Number) as Number {
        var count = _specials.size() + setSize();
        return (position + count) % count;
    }

    function turn(step as Number) as Void {
        _position = _wrap(_position + step);
    }

    function goToCharacter(index as Number) as Void {
        _position = _specials.size() + index;
    }

    function nextSet() as Void {
        _set = (_set + 1) % SETS.size();
    }

    // The chosen special item, or null if a character is chosen.
    function special() as Symbol? {
        return _position < _specials.size() ? _specials[_position] : null;
    }

    function character() as Number {
        return SETS[_set].toCharArray()[_position - _specials.size()].toNumber();
    }

    function label(offset as Number) as String {
        var position = _wrap(_position + offset);
        if (position < _specials.size()) {
            return _specials[position] == :set ? SET_NAMES[(_set + 1) % SETS.size()] : _labels[position];
        }
        position -= _specials.size();
        return SETS[_set].substring(position, position + 1) as String;
    }
}
