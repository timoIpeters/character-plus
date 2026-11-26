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

    static var limit = -1;

    static var boundScreen:Dynamic;
    static var listening = false;
    // Place (0-7) of a number key pressed since the last update, or -1.
    static var pending = -1;
    // Time of the screen's last update. Keys count only while it updates, i.e. while it is open.
    static var lastUpdate = 0.0;
    static inline var OPEN_WINDOW = 0.5;
    // Diagnostics for the first in-game tests: each kind is logged once per session.
    static var logged:Map<String, Bool> = [];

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
                    once("error", "number keys: " + Std.string(e));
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
                    once("eventError", "number keys: " + Std.string(error));
                }
            }
        ]);
        once("listening", "number keys: listening");
    }

    static function onEvent(e:Dynamic):Void {
        var kind = G.text(G.field(e, "kind"));

        if (kind.indexOf("Key") >= 0) {
            once("event", "number keys: first key event " + kind + ", code " + G.text(G.field(e, "keyCode")));
        }

        if (kind != "EKeyDown") {
            return;
        }

        if (haxe.Timer.stamp() - lastUpdate > OPEN_WINDOW) {
            once("closed", "number keys: key ignored, the character selection isn't open");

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
        once("running", "number keys: watching");
        lastUpdate = haxe.Timer.stamp();
        var index = pending;
        pending = -1;

        if (index < 0 || !settings.numberKeys) {
            return;
        }

        once("pressed", "number keys: key " + (index + 1) + " pressed");

        if (blocked(screen)) {
            once("blocked", "number keys: ignored, a text input or menu is open");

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

    /// How many places have a number key: the game's character limit (`Const.ServerSettings.Account_MaxCharacters`),
    /// at most 9.
    public static function count():Int {
        if (limit < 0) {
            var max = G.integer(G.field(G.staticField("Const", "ServerSettings"), "Account_MaxCharacters"), DEFAULT_LIMIT);
            limit = max < 1 ? DEFAULT_LIMIT : (max > MAX_KEYS ? MAX_KEYS : max);
        }

        return limit;
    }

    static function blocked(screen:Dynamic):Bool {
        var ui = G.call("ui.BaseElement", "get_baseUI", screen);

        return G.call("ui.BaseUI", "getFocusedTextInput", ui) != null || G.call("ui.BaseUI", "hasContextMenu", ui) == true;
    }

    static function once(kind:String, message:String):Void {
        if (!logged.exists(kind)) {
            logged.set(kind, true);
            trace("[CharacterPlus] " + message);
        }
    }
}
