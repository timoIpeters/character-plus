package characterplus;

import haxe.Json;
import characterplus.BadgeTheme;

/// The mod's options, stored as JSON by Better Mod Settings. Keys missing from the file keep their default.
class Settings {
    static final KEYS = [
        "numberKeys", "numberKeysConnect", "resetSortAndFilter", "badgeTheme", "statsPanel", "characterSelectKey", "characterSelectConfirm"
    ];
    // `hxd.Key.HOME`. No game action uses Home in the game's default bindings.
    static inline var HOME = 36;

    /// Number keys select the character in that place of the list.
    public var numberKeys = true;

    /// A number key also logs in with the character.
    public var numberKeysConnect = false;

    /// Each time the character selection opens, sorting goes back to the manual order and the tag filter is cleared.
    public var resetSortAndFilter = true;

    /// Name of the `BadgeThemes` entry the tags are drawn in.
    public var badgeTheme = BadgeThemes.ALL[0].name;

    /// A panel on the right of the character selection shows the selected character's saved stats.
    public var statsPanel = true;

    /// `hxd.Key` code of the hotkey that leaves the game for the character selection, 0 for none.
    public var characterSelectKey = HOME;

    /// The character selection hotkey asks yes/no first, like Esc → Main menu.
    public var characterSelectConfirm = true;

    public function new() {}

    /// Settings from JSON text. Throws on invalid JSON.
    public static function parse(json:String):Settings {
        var s = new Settings();
        var data:Dynamic = Json.parse(json);

        for (key in KEYS) {
            var value = Reflect.field(data, key);

            if (Std.isOfType(value, Bool) && Std.isOfType(Reflect.field(s, key), Bool)) {
                Reflect.setField(s, key, value);
            }
        }

        if (BadgeThemes.names().indexOf(data.badgeTheme) >= 0) {
            s.badgeTheme = data.badgeTheme;
        }

        // Better Mod Settings stores a key without modifier as its code.
        var key:Dynamic = data.characterSelectKey;

        if (Std.isOfType(key, Int) && key >= 0) {
            s.characterSelectKey = key;
        }

        return s;
    }

    public function toJson():String {
        var data:Dynamic = {};

        for (key in KEYS) {
            Reflect.setField(data, key, Reflect.field(this, key));
        }

        return Json.stringify(data, null, "  ");
    }

    /// Whether `json` lacks a key. Better Mod Settings shows a missing key as off while the mod uses its
    /// default, so such a file is written back complete.
    public static function incomplete(json:String):Bool {
        var data:Dynamic = Json.parse(json);

        for (key in KEYS) {
            if (!Reflect.hasField(data, key)) {
                return true;
            }
        }

        return false;
    }

    /// The settings page for Better Mod Settings (`configFormats.json` in the mod folder).
    public static function formatsJson():String {
        var configs:Array<Dynamic> = [
            {type: "title", label: "Number keys"},
            checkbox("numberKeys", "Select with number keys", "Keys 1-8 select the character in that place of the list."),
            checkbox("numberKeysConnect", "Log in right away", "A number key also logs in with the character. Off: it only selects it."),
            {type: "title", label: "Character list"},
            checkbox("resetSortAndFilter", "Reset sorting and filter",
                "Each time the character selection opens (game start, character switch), the list goes back to your manual order without a tag filter. Off: sorting and filter stay as you left them."),
            {type: "title", label: "Tags"},
            {
                key: "badgeTheme",
                label: "Badge theme",
                type: "dropdown",
                options: BadgeThemes.names(),
                tooltip: {enabled: true, tooltipText: "How tags look: Game (the game's menu colors with a color stripe), Outline (dark box, colored outline), Soft (a light pill in the tag color)."},
            },
            {type: "title", label: "Saved stats"},
            checkbox("statsPanel", "Show stats panel",
                "A panel on the right shows the selected character's play time, currencies and stats, saved the last time you logged out with it. Off: the character in the middle stays free."),
            {type: "title", label: "Hotkeys"},
            {
                key: "characterSelectKey",
                label: "Back to character selection",
                type: "keybinding",
                tooltip: {
                    enabled: true,
                    tooltipText: "Leaves the game for the character selection, like Esc → Main menu."
                },
            },
            checkbox("characterSelectConfirm", "Ask before leaving",
                "The hotkey asks \"Return to the main menu?\" first, like Esc → Main menu. Off: it leaves right away."),
        ];

        return Json.stringify({configs: configs, displayName: "Character Plus", schemaVersion: 1}, null, "  ");
    }

    static function checkbox(key:String, label:String, tip:String):Dynamic {
        return {key: key, label: label, type: "checkbox", tooltip: {enabled: true, tooltipText: tip}};
    }
}
