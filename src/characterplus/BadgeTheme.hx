package characterplus;

/// How a tag badge is drawn. Colors are RGB; `null` means "the tag's color".
typedef BadgeTheme = {
    name:String,
    fill:Null<Int>,
    fillAlpha:Float,
    // Outline width in px, 0 for none.
    line:Int,
    // Corner radius in px; -1 for a full pill.
    radius:Float,
    text:Null<Int>,
    // Width of a stripe in the tag color on the left, 0 for none.
    stripe:Int,
}

/// The badge themes offered in the settings. The first is the default, as Better Mod Settings shows the
/// first option for a missing value.
class BadgeThemes {
    public static final ALL:Array<BadgeTheme> = [
        // The colors of the game's right-click menu lines (`context-menu.game-context-menu` in the game's CSS).
        {name: "Game", fill: 0xD0BBB2, fillAlpha: 1.0, line: 0, radius: 3, text: 0x4A413C, stripe: 3},
        // Dark box, outline and text in the tag color.
        {name: "Outline", fill: 0x1E1A18, fillAlpha: 0.8, line: 1, radius: 4, text: null, stripe: 0},
        // A pill filled with the tag color at low opacity, text in the tag color.
        {name: "Soft", fill: null, fillAlpha: 0.22, line: 0, radius: -1, text: null, stripe: 0},
    ];

    public static function names():Array<String> {
        return [for (t in ALL) t.name];
    }

    /// The theme called `name`, the default when there is none.
    public static function get(name:String):BadgeTheme {
        for (t in ALL) {
            if (t.name == name) {
                return t;
            }
        }

        return ALL[0];
    }
}
