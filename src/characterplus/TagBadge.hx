package characterplus;

import characterplus.Game as G;

/// A tag on a character slot: colored text in a dark rounded box, right of the class and level line.
class TagBadge {
    static inline var GAP = 10;
    static inline var PAD_X = 6;
    static inline var PAD_Y = 0;
    // Cut from the line height, so the box stays clear of the name line.
    static inline var TRIM_TOP = 3;
    static inline var TRIM_BOTTOM = 2;
    // The slot font is 16 in the game's CSS (`character-slot text`); the tag shows it at 15.
    static inline var TEXT_SCALE = 15 / 16;
    static inline var RADIUS = 4;
    static inline var FILL = 0x1E1A18;
    static inline var FILL_ALPHA = 0.8;

    var subname:Dynamic;
    var box:Dynamic;
    var label:Dynamic;
    var rgb:Int;
    var drawnW = -1.0;
    var drawnH = -1.0;
    var removed = false;

    /// Adds the badge next to the line below `nameLabel`. `tag` must be escaped. Null without such a line.
    public static function attach(slot:Dynamic, nameLabel:Dynamic, tag:String, rgb:Int):Null<TagBadge> {
        var row = G.field(nameLabel, "parent");
        var lines = G.elements(G.field(row, "children"));
        var index = lines.indexOf(nameLabel);

        if (index < 0 || index + 1 >= lines.length) {
            return null;
        }

        return new TagBadge(slot, row, lines[index + 1], tag, rgb);
    }

    function new(slot:Dynamic, row:Dynamic, subname:Dynamic, tag:String, rgb:Int) {
        this.subname = subname;
        this.rgb = rgb;
        // Added first, so it is drawn behind the text.
        box = G.create("h2d.Graphics", [row]);
        absolute(row, box);
        var attributes:Dynamic = {};
        // `class` is a Haxe keyword, so the attribute is set by name.
        Reflect.setField(attributes, "class", "characterPlusTag");
        // A game `text` component gets the slot's CSS font. createNew takes the parent's `dom`.
        var created = G.staticCall("domkit.Properties", "createNew", ["text", G.field(row, "dom"), [tag], attributes]);
        label = G.field(created, "obj");
        absolute(row, label);
        applyColor();
        // Hidden until the layout has placed the class line.
        show(false);
        G.call("ui.UIElement", "bindUpdate", slot, [(_:Float) -> place()]);
    }

    /// Changes text and color in place. `tag` is already escaped.
    public function set(tag:String, rgb:Int):Void {
        G.call(G.typeName(label), "set_text", label, [tag]);
        this.rgb = rgb;
        applyColor();
        drawnW = -1;
    }

    public function remove():Void {
        removed = true;
        G.call("h2d.Object", "remove", box);
        G.call("h2d.Object", "remove", label);
    }

    function applyColor():Void {
        // Inline style, so the game's CSS keeps the color.
        G.call("domkit.Properties", "initStyle", G.field(label, "dom"), ["color", rgb]);
        G.call("h2d.Text", "set_textColor", label, [rgb]);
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
        var x:Float = G.field(subname, "x") + G.call("h2d.Text", "get_textWidth", subname) * lineScale + GAP + PAD_X;

        // Same y and font as the class line: shared baseline.
        if (G.field(label, "x") != x || G.field(label, "y") != y) {
            G.call("h2d.Object", "setPosition", label, [x, y]);
            G.call("h2d.Object", "setPosition", box, [x - PAD_X, y + TRIM_TOP - PAD_Y]);
        }

        if (G.field(label, "scaleX") != sx) {
            G.call("h2d.Object", "setScale", label, [sx]);
        }

        if (w != drawnW || h != drawnH) {
            drawnW = w;
            drawnH = h;
            G.call("h2d.Graphics", "clear", box);
            G.call("h2d.Graphics", "lineStyle", box, [1, rgb, 0.9]);
            G.call("h2d.Graphics", "beginFill", box, [FILL, FILL_ALPHA]);
            G.call("h2d.Graphics", "drawRoundedRect", box, [0, 0, w + 2 * PAD_X, h - TRIM_TOP - TRIM_BOTTOM + 2 * PAD_Y, RADIUS, 8]);
            G.call("h2d.Graphics", "endFill", box);
        }

        if (G.field(label, "visible") != true) {
            show(true);
        }
    }

    // Takes `child` out of the flow layout.
    static function absolute(flow:Dynamic, child:Dynamic):Void {
        var props = G.call("h2d.Flow", "getProperties", flow, [child]);
        G.call("h2d.FlowProperties", "set_isAbsolute", props, [true]);
        var dom = G.field(child, "dom");

        if (dom != null) {
            G.call("domkit.Properties", "initStyle", dom, ["position", true]);
        }
    }
}
