import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Shared drawing helpers.
module Ui {

    const ACCENT = 0x55AAFF;
    const WARNING = 0xFFAA00;
    const DIM = 0xAAAAAA;
    const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function str(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }

    function clear(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
    }

    // Draws centered text at a height given in percent of the screen.
    function text(dc as Graphics.Dc, percent as Number, font as Graphics.FontDefinition, color as Number, value as String) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * percent / 100, font, value, CENTER);
    }

    // A wheel of three entries with the chosen one in the middle.
    function wheel(dc as Graphics.Dc, centerPercent as Number, previous as String, current as String, next as String) as Void {
        text(dc, centerPercent - 15, Graphics.FONT_SMALL, DIM, previous);
        text(dc, centerPercent, Graphics.FONT_LARGE, ACCENT, current);
        text(dc, centerPercent + 15, Graphics.FONT_SMALL, DIM, next);
    }

    function buzz() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(50, 200)] as Array<Attention.VibeProfile>);
        }
    }

    function message(title as ResourceId, body as ResourceId, next as Method() as Void) as Void {
        Nav.go(new MessageView(str(title), str(body)), new MessageDelegate(next));
    }
}
