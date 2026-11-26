package characterplus;

import characterplus.BadgeTheme;
import characterplus.Game as G;

/// A tag on a character slot, right of the class and level line, drawn in a `BadgeTheme`.
class TagBadge {
    static inline var GAP = 10;
    static inline var PAD_X = 6;
    // Cut from the line height, so the box stays clear of the name line.
    static inline var TRIM_TOP = 3;
    static inline var TRIM_BOTTOM = 2;
    // The slot font is 16 in the game's CSS (`character-slot text`); the tag shows it at 15.
    static inline var TEXT_SCALE = 15 / 16;

    var subname:Dynamic;
    var box:Dynamic;
    var label:Dynamic;
    var rgb:Int;
    var theme:BadgeTheme;
    var drawnW = -1.0;
    var drawnH = -1.0;
    var removed = false;

    /// Adds the badge next to the line below `nameLabel`. `tag` must be escaped. Null without such a line.
    public static function attach(slot:Dynamic, nameLabel:Dynamic, tag:String, rgb:Int, theme:BadgeTheme):Null<TagBadge> {
        var row = G.field(nameLabel, "parent");
        var lines = G.elements(G.field(row, "children"));
        var index = lines.indexOf(nameLabel);

        if (index < 0 || index + 1 >= lines.length) {
            return null;
        }

        return new TagBadge(slot, row, lines[index + 1], tag, rgb, theme);
    }

    function new(slot:Dynamic, row:Dynamic, subname:Dynamic, tag:String, rgb:Int, theme:BadgeTheme) {
        this.subname = subname;
        this.rgb = rgb;
        this.theme = theme;
        // Added first, so it is drawn behind the text.
        box = G.create("h2d.Graphics", [row]);
        G.absolute(row, box);
        // A game `text` component gets the slot's CSS font.
        label = G.component("text", row, [tag], "characterPlusTag");
        G.absolute(row, label);
        applyColor();
        // Hidden until the layout has placed the class line.
        show(false);
        // `waitUntil`, not `bindUpdate`: a tag set later is added to a slot that already updated, and
        // `bindUpdate` throws then. It runs every frame until the badge is removed.
        G.call("ui.UIElement", "waitUntil", slot, [
            (_:Float) -> {
                place();

                return removed;
            }
        ]);
    }

    /// Changes text and color in place. `tag` is already escaped.
    public function set(tag:String, rgb:Int, theme:BadgeTheme):Void {
        G.call(G.typeName(label), "set_text", label, [tag]);
        this.rgb = rgb;
        this.theme = theme;
        applyColor();
        drawnW = -1;
    }

    public function remove():Void {
        removed = true;
        G.call("h2d.Object", "remove", box);
        G.call("h2d.Object", "remove", label);
    }

    function applyColor():Void {
        var color = theme.text == null ? rgb : theme.text;
        // Inline style, so the game's CSS keeps the color.
        G.call("domkit.Properties", "initStyle", G.field(label, "dom"), ["color", color]);
        G.call("h2d.Text", "set_textColor", label, [color]);
    }

    function draw(width:Float, height:Float):Void {
        var radius = theme.radius < 0 ? height / 2 : theme.radius;
        G.call("h2d.Graphics", "clear", box);

        if (theme.line > 0) {
            G.call("h2d.Graphics", "lineStyle", box, [theme.line, rgb, 0.9]);
        } else {
            // All three arguments: the reflection call passes no defaults for optional ones.
            G.call("h2d.Graphics", "lineStyle", box, [0, 0, 0.0]);
        }

        G.call("h2d.Graphics", "beginFill", box, [theme.fill == null ? rgb : theme.fill, theme.fillAlpha]);
        G.call("h2d.Graphics", "drawRoundedRect", box, [0, 0, width, height, radius, 8]);
        G.call("h2d.Graphics", "endFill", box);

        if (theme.stripe > 0) {
            G.call("h2d.Graphics", "beginFill", box, [rgb, 1.0]);
            G.call("h2d.Graphics", "drawRect", box, [0, 0, theme.stripe, height]);
            G.call("h2d.Graphics", "endFill", box);
        }
    }

    function show(visible:Bool):Void {
        G.call("h2d.Object", "set_visible", box, [visible]);
        G.call("h2d.Object", "set_visible", label, [visible]);
    }

    function place():Void {
        if (removed) {
            return;
        }

        var y:Float = G.field(subname, "y");

        // y 0: the layout hasn't placed the class line yet.
        if (y <= 0) {
            return;
        }

        var lineScale:Float = G.field(subname, "scaleX");
        var sx = lineScale * TEXT_SCALE;
        var w = G.call("h2d.Text", "get_textWidth", label) * sx;
        var h = G.call("h2d.Text", "get_textHeight", label) * sx;
        var x:Float = G.field(subname, "x") + G.call("h2d.Text", "get_textWidth", subname) * lineScale + GAP + PAD_X + theme.stripe;
        // The smaller text moves down so both texts share a baseline.
        var baseLine:Float = G.field(G.field(label, "font"), "baseLine");

        if (baseLine > 0) {
            y += baseLine * lineScale * (1 - TEXT_SCALE);
        }

        if (G.field(label, "x") != x || G.field(label, "y") != y) {
            G.call("h2d.Object", "setPosition", label, [x, y]);
            G.call("h2d.Object", "setPosition", box, [x - PAD_X - theme.stripe, y + TRIM_TOP]);
        }

        if (G.field(label, "scaleX") != sx) {
            G.call("h2d.Object", "setScale", label, [sx]);
        }

        if (w != drawnW || h != drawnH) {
            drawnW = w;
            drawnH = h;

            try {
                draw(w + 2 * PAD_X + theme.stripe, h - TRIM_TOP - TRIM_BOTTOM);
            } catch (e:Dynamic) {
                Log.once("error-" + theme.name, "tag badge " + theme.name + " draw failed: " + Std.string(e));
            }
        }

        if (G.field(label, "visible") != true) {
            show(true);
        }
    }
}
