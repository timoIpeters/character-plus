package characterplus;

import characterplus.Game as G;

/// The sort and filter button in the character list's header: the game's `button-icon` with its
/// `Sort` icon, as in the inventory.
class SortButton {
    static inline var SIZE = 18;
    static inline var ICON = 11;
    // Distance of the button's left edge from the header's right edge. More Settings' lock button
    // takes the 44 px at the right end.
    static inline var FROM_RIGHT = 84;

    /// Adds the button to the header of `screen`; `onClick` gets the button.
    public static function attach(screen:Dynamic, onClick:Dynamic->Void):Void {
        var header = G.field(screen, "windowHeader");

        if (header == null) {
            return;
        }

        var attributes:Dynamic = {id: "characterPlusSort"};
        var button = G.field(G.staticCall("domkit.Properties", "createNew", ["button-icon", G.field(header, "dom"), ["Sort"], attributes]), "obj");
        var props = G.call("h2d.Flow", "getProperties", header, [button]);
        G.call("h2d.FlowProperties", "set_isAbsolute", props, [true]);
        var dom = G.field(button, "dom");

        for (property in ["width", "min-width", "max-width", "height", "min-height", "max-height"]) {
            G.call("domkit.Properties", "initStyle", dom, [property, SIZE]);
        }

        G.call("domkit.Properties", "initStyle", dom, ["position", true]);
        var icon = G.field(button, "iconBmp");

        if (icon != null) {
            for (property in ["width", "height"]) {
                G.call("domkit.Properties", "initStyle", G.field(icon, "dom"), [property, ICON]);
            }
        }

        G.call("ui.UIElement", "set_onClick", button, [() -> onClick(button)]);
        G.call("ui.UIElement", "bindUpdate", screen, [(_:Float) -> place(header, button)]);
    }

    static function place(header:Dynamic, button:Dynamic):Void {
        var w = G.integer(G.field(header, "calculatedWidth"));
        var h = G.integer(G.field(header, "calculatedHeight"));

        if (w <= 0 || h <= 0) {
            return;
        }

        var x = w - FROM_RIGHT;
        var y = (h - SIZE) / 2;

        if (G.field(button, "x") != x || G.field(button, "y") != y) {
            G.call("h2d.Object", "setPosition", button, [x, y]);
        }
    }
}
