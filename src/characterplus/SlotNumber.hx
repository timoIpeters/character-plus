package characterplus;

import characterplus.Game as G;

/// The number key of a character slot, small and muted in its bottom-right corner.
class SlotNumber {
    static inline var MARGIN_RIGHT = 8;
    static inline var MARGIN_BOTTOM = 4;
    static inline var SCALE = 0.8;
    static inline var ALPHA = 0.5;

    /// Adds `number` to `slot` and keeps it in the corner every frame.
    public static function attach(slot:Dynamic, number:Int):Void {
        // A game `text` component gets the slot's CSS font.
        var label = G.component("text", slot, [Std.string(number)], "characterPlusNumber");
        G.absolute(slot, label);
        G.call("ui.UIElement", "bindUpdate", slot, [(_:Float) -> place(slot, label)]);
        // A plain field: h2d.Object has no alpha setter.
        G.set(label, "alpha", ALPHA);
    }

    static function place(slot:Dynamic, label:Dynamic):Void {
        var w = G.integer(G.field(slot, "calculatedWidth"));
        var h = G.integer(G.field(slot, "calculatedHeight"));

        if (w <= 0 || h <= 0) {
            return;
        }

        if (G.field(label, "scaleX") != SCALE) {
            G.call("h2d.Object", "setScale", label, [SCALE]);
        }

        var x = w - MARGIN_RIGHT - G.call("h2d.Text", "get_textWidth", label) * SCALE;
        var y = h - MARGIN_BOTTOM - G.call("h2d.Text", "get_textHeight", label) * SCALE;

        if (G.field(label, "x") != x || G.field(label, "y") != y) {
            G.call("h2d.Object", "setPosition", label, [x, y]);
        }
    }
}
