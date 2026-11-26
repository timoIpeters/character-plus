package characterplus;

import characterplus.Game as G;

/// The sort and filter button in the character list's header: the game's `button-icon` with its
/// `Sort` icon, as in the inventory.
class SortButton {
    static inline var SIZE = 18;
    static inline var ICON = 11;
    // Space between the button and the header's right edge. The header reaches 6 px past its visible
    // edge (`window-header { margin: -6; }`) and its background has a border.
    static inline var MARGIN_RIGHT = 20;
    // Space to More Settings' lock button when it is there.
    static inline var GAP = 18;
    // `id` of More Settings' character lock button (xWink, `CharacterLocks.hx`).
    static inline var LOCK_ID = "moreSettingsCharacterLocks";
    // Where More Settings places its lock button, from the header's right edge.
    static inline var LOCK_FROM_RIGHT = 44;
    // domkit keeps `Properties.id` as an interned `Identifier` (Int), not as the id string.
    // -1: the game has no `Identifier` type, so no child matches.
    static var lockIdentifier:Null<Int>;

    /// Adds the button to the header of `screen`; `onClick` gets the button.
    public static function attach(screen:Dynamic, onClick:Dynamic->Void):Void {
        var header = G.field(screen, "windowHeader");

        if (header == null) {
            return;
        }

        var button = G.component("button-icon", header, ["Sort"], null, "characterPlusSort");
        G.absolute(header, button);
        var dom = G.field(button, "dom");

        for (property in ["width", "min-width", "max-width", "height", "min-height", "max-height"]) {
            G.call("domkit.Properties", "initStyle", dom, [property, SIZE]);
        }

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

        // Left of More Settings' lock button when it is in the header, at the right edge otherwise.
        var lock = findLock(header);
        var x:Float = w - MARGIN_RIGHT - SIZE;

        if (lock != null) {
            var lockX:Float = G.field(lock, "x");
            // 0: More Settings hasn't placed its button yet.
            x = (lockX > 0 ? lockX : w - LOCK_FROM_RIGHT) - GAP - SIZE;
        }

        var y = (h - SIZE) / 2;

        if (G.field(button, "x") != x || G.field(button, "y") != y) {
            G.call("h2d.Object", "setPosition", button, [x, y]);
        }
    }

    static function findLock(header:Dynamic):Dynamic {
        if (lockIdentifier == null) {
            try {
                lockIdentifier = G.integer(G.staticCall("domkit._Identifier.Identifier_Impl_", "_hx_new", [LOCK_ID]), -1);
            } catch (_:Dynamic) {
                lockIdentifier = -1;
            }
        }

        for (child in G.elements(G.field(header, "children"))) {
            if (G.integer(G.field(G.field(child, "dom"), "id"), -2) == lockIdentifier) {
                return child;
            }
        }

        return null;
    }
}
