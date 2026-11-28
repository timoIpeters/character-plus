package characterplus;

import characterplus.Game as G;

/// A hotkey that leaves the game for the character selection like Esc → Main menu, optionally after its
/// yes/no dialog. Ignored while text is typed or a context menu is open.
class CharacterSelectKey {
    // Fallback for the game's own dialog texts (`Texts.menus_escape_menu`).
    static inline var TITLE = "Exit";
    static inline var QUESTION = "Return to the main menu?";

    static var listening = false;
    // The open yes/no dialog. A second press doesn't open another.
    static var dialog:Dynamic;
    // Key code held down, -1 for none. A held key repeats `EKeyDown`.
    static var held = -1;
    // The hotkey was pressed in the game since the last game update.
    static var pending = false;
    // The game being left. Leaving waits for the server, a second press meanwhile does nothing.
    static var leftApp:Dynamic;

    // The game never initializes `hxd.Key`, so the mod listens to the window's key events. The window
    // doesn't exist yet when the mod's `main` runs.
    static function listen(settings:Void->Settings):Void {
        if (listening) {
            return;
        }

        var window = G.staticCall("hxd.Window", "getInstance", []);

        if (window == null) {
            return;
        }

        listening = true;
        G.call("hxd.Window", "addEventTarget", window, [
            (e:Dynamic) -> {
                try {
                    onEvent(e, settings().characterSelectKey);
                } catch (error:Dynamic) {
                    Log.once("characterSelectKeyEvents", "character selection key: " + Std.string(error));
                }
            }
        ]);
    }

    static function onEvent(e:Dynamic, key:Int):Void {
        var kind = G.text(G.field(e, "kind"));
        var code = G.integer(G.field(e, "keyCode"), -1);

        if (kind == "EKeyUp" && code == held) {
            held = -1;
            return;
        }

        if (kind != "EKeyDown" || key <= 0 || code != key || code == held) {
            return;
        }

        held = code;

        // Only in the game: `GameApp.get` is null on the character selection.
        if (G.staticCall("GameApp", "get", []) != null) {
            pending = true;
        }
    }

    /// Call on every game update: leaves `app`, or asks first with `characterSelectConfirm`, when the
    /// hotkey was pressed.
    public static function update(app:Dynamic, settings:Void->Settings):Void {
        listen(settings);

        if (!pending) {
            return;
        }

        pending = false;

        if (app == leftApp || asking() || blocked(app)) {
            return;
        }

        if (!settings().characterSelectConfirm) {
            leave(app);
            return;
        }

        var texts = G.staticField("Texts", "menus_escape_menu");
        var title:Dynamic = G.field(texts, "leave_prompt_title");
        var question:Dynamic = G.field(texts, "leave_prompt_desc");
        dialog = G.call("ui.BaseUI", "displayYesNoDialog", G.field(app, "baseUI"), [
            title == null ? TITLE : title,
            question == null ? QUESTION : question,
            () -> leave(app),
            (_:Bool) -> {}
        ]);
    }

    static function leave(app:Dynamic):Void {
        // The dialog can be answered after the game was left another way.
        if (app == leftApp || G.staticCall("GameApp", "get", []) != app) {
            return;
        }

        leftApp = app;
        G.call("GameApp", "leaveGame", app, [null]);
    }

    /// Whether the yes/no dialog is shown. It leaves the scene when answered or closed.
    public static function asking():Bool {
        return dialog != null && G.field(dialog, "allocated") == true;
    }

    // While text is typed (chat, a text dialog) or a context menu is open.
    static function blocked(app:Dynamic):Bool {
        var ui = G.field(app, "baseUI");

        return ui == null || G.call("ui.BaseUI", "getFocusedTextInput", ui) != null || G.call("ui.BaseUI", "hasContextMenu", ui) == true;
    }
}
