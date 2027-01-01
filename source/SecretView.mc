import Toybox.Graphics;
import Toybox.WatchUi;

// Secret viewer – simple and deterministic:
// - Take the full plaintext String
// - Break into 8-character chunks (including spaces)
// - Show 7 lines per page
// - UP/DOWN moves between pages
class SecretView extends WatchUi.View {

    const MAX_CHARS_PER_LINE = 8;
    const LINES_PER_PAGE = 7;

    var _chunks; // Array of Strings, each length 1..8
    var _page;

    function initialize(text) {
        View.initialize();
        _chunks = _chunkText(text);
        _page = 0;
    }

    function nextPage() {
        var total = (_chunks != null) ? _chunks.size() : 0;
        var maxPage = (total <= 1) ? 0 : ((total - 1) / LINES_PER_PAGE);
        if (_page < maxPage) { _page++; }
    }

    function prevPage() {
        if (_page > 0) { _page--; }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        var centerX = w / 2;

        var font = Graphics.FONT_SMALL;
        var fontH = dc.getFontHeight(font);
        if (fontH < 1) { fontH = 16; }
        var lineH = fontH + 2;

        // Vertically center the 7 lines block
        var totalHeight = (LINES_PER_PAGE - 1) * lineH;
        var firstY = (h / 2) - (totalHeight / 2);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        var start = _page * LINES_PER_PAGE;
        for (var i = 0; i < LINES_PER_PAGE; i++) {
            var idx = start + i;
            if (_chunks == null || idx >= _chunks.size()) { break; }
            var lineText = _chunks[idx];
            var y = firstY + i * lineH;
            dc.drawText(centerX, y, font, lineText, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Break the whole text into fixed 8-character chunks.
    function _chunkText(text) {
        // Treat newlines and carriage returns as spaces so the text is continuous
        // and no control character causes drawing on the same line.
        var flat = "";
        for (var i = 0; i < text.length(); i++) {
            var ch = text.substring(i, i + 1);
            if (ch == "\n" || ch == "\r") {
                flat += " ";
            } else {
                flat += ch;
            }
        }

        var out = [];
        var idx = 0;
        while (idx < flat.length()) {
            var remaining = flat.length() - idx;
            var len = (remaining > MAX_CHARS_PER_LINE) ? MAX_CHARS_PER_LINE : remaining;
            out.add(flat.substring(idx, idx + len));
            idx += len;
        }
        return out;
    }
}

