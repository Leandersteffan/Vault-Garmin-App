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
        text(dc, centerPercent, _fitting(dc, current), ACCENT, current);
        text(dc, centerPercent + 15, Graphics.FONT_SMALL, DIM, next);
    }

    // The largest of three fonts in which the text is not cut off.
    function _fitting(dc as Graphics.Dc, value as String) as Graphics.FontDefinition {
        var limit = dc.getWidth() * 9 / 10;
        if (dc.getTextWidthInPixels(value, Graphics.FONT_LARGE) <= limit) {
            return Graphics.FONT_LARGE;
        }
        return dc.getTextWidthInPixels(value, Graphics.FONT_SMALL) <= limit ? Graphics.FONT_SMALL : Graphics.FONT_XTINY;
    }

    function buzz() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(50, 200)] as Array<Attention.VibeProfile>);
        }
    }

    function message(title as String, body as String, next as Method() as Void) as Void {
        Nav.go(new MessageView(title, body), new MessageDelegate(next));
    }

    // Pages of text about one topic.
    function info(title as ResourceId, pages as Array<ResourceId>, next as Method() as Void) as Void {
        var view = new InfoView(str(title), pages);
        Nav.go(view, new InfoDelegate(view, next));
    }

    // Items are pairs of [id, label]. `pick` is called with the chosen id.
    function menu(title as String, items as Array, selected as Number,
                  pick as Method(id as Object) as Void, back as Method() as Void) as Void {
        var view = new ListView(title, items, selected);
        Nav.go(view, new ListDelegate(view, pick, back));
    }
}
