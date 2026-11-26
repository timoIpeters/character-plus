package characterplus;

import characterplus.Game as G;

/// Number keys select the character in that place of the shown list and, with `numberKeysConnect`,
/// log in with it. Ignored while text is typed or a menu is open.
class NumberKeys {
    // Single number keys: 1-9.
    static inline var MAX_KEYS = 9;
    // The game's limit when it can't be read (`Account_MaxCharacters` is 8 in the current game data).
    static inline var DEFAULT_LIMIT = 8;
    // Key codes of 1 on the main row and on the number pad; 2-9 follow.
    static inline var ROW_1 = 49;
    static inline var PAD_1 = 97;

    // Seconds since the screen's last update in which a key still counts. A closed screen doesn't update.
    static inline var OPEN_WINDOW = 0.5;

    // Cached result of `limitOfGame`, -1 until read.
    static var limit = -1;
    static var boundScreen:Dynamic;
    static var listening = false;
    // Place (0-based) of a number key pressed since the last update, or -1.
    static var pending = -1;
    static var lastUpdate = 0.0;

    /// Watches the keys while `screen` is open. Call it after every init of the screen: each list
    /// rebuild removes the screen's bound updates (`UIElement.rebuild` → `clearBinds`).
    public static function attach(screen:Dynamic, settings:Void->Settings):Void {
        listen();

        if (boundScreen != screen) {
            boundScreen = screen;
            pending = -1;
        }

        G.call("ui.UIElement", "bindUpdate", screen, [
            (_:Float) -> {
                try {
                    check(screen, settings());
                } catch (e:Dynamic) {
                    Log.once("numberKeys", "number keys: " + Std.string(e));
                }
            }
        ]);
    }

    // The game reads keys through its own input bindings and never initializes `hxd.Key`, so the mod
    // listens to the window's key events itself. Added once; it only records keys while the character
    // selection updates.
    static function listen():Void {
        if (listening) {
            return;
        }

        listening = true;
        var window = G.staticCall("hxd.Window", "getInstance", []);
        G.call("hxd.Window", "addEventTarget", window, [
            (e:Dynamic) -> {
                try {
                    onEvent(e);
                } catch (error:Dynamic) {
                    Log.once("numberKeyEvents", "number keys: " + Std.string(error));
                }
            }
        ]);
    }

    static function onEvent(e:Dynamic):Void {
        var kind = G.text(G.field(e, "kind"));

        if (kind != "EKeyDown") {
            return;
        }

        if (haxe.Timer.stamp() - lastUpdate > OPEN_WINDOW) {
            return;
        }

        var code = G.integer(G.field(e, "keyCode"), -1);
        var index = code - ROW_1;

        if (index < 0 || index >= count()) {
            index = code - PAD_1;
        }

        if (index >= 0 && index < count()) {
            pending = index;
        }
    }

    static function check(screen:Dynamic, settings:Settings):Void {
        lastUpdate = haxe.Timer.stamp();
        var index = pending;
        pending = -1;

        if (index < 0 || !settings.numberKeys || blocked(screen)) {
            return;
        }

        var list = G.elements(G.field(screen, "characters"));

        if (index >= list.length) {
            return;
        }

        G.call("ui.win.CharacterSelectScreen", "setCurrentCharacter", screen, [list[index]]);
        var play = G.field(screen, "playButton");

        // The play button is disabled while a request runs or the game version doesn't match.
        if (settings.numberKeysConnect && play != null && G.field(play, "enable") == true) {
            G.call("ui.win.CharacterSelectScreen", "onCharacterSelected", screen);
        }
    }

    /// How many places have a number key: the game's character limit, at most 9.
    public static function count():Int {
        var max = limitOfGame();

        return max > MAX_KEYS ? MAX_KEYS : max;
    }

    /// The game's character limit (`Const.ServerSettings.Account_MaxCharacters`).
    public static function limitOfGame():Int {
        if (limit < 0) {
            var max = G.integer(G.field(G.staticField("Const", "ServerSettings"), "Account_MaxCharacters"), DEFAULT_LIMIT);
            limit = max < 1 ? DEFAULT_LIMIT : max;
        }

        return limit;
    }

    // While text is typed, a menu is open or another window (e.g. the Esc game menu) is shown.
    static function blocked(screen:Dynamic):Bool {
        var ui = G.call("ui.BaseElement", "get_baseUI", screen);

        if (G.call("ui.BaseUI", "getFocusedTextInput", ui) != null || G.call("ui.BaseUI", "hasContextMenu", ui) == true) {
            return true;
        }

        for (window in G.elements(G.field(ui, "windows"))) {
            if (window != screen && G.field(window, "visible") == true) {
                return true;
            }
        }

        return false;
    }
}
