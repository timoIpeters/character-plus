package characterplus;

import hlx.runtime.HlxPrefixControl;
import characterplus.CharacterData;
import characterplus.Game as G;

/// Character selection improvements: an alias after each character's name and a sortable list.
/// Right-click a character for its menu. Data: `hlx/config/character-plus/characters.json`.
@:build(hlx.runtime.Mod.build())
class CharacterPlus {
    static inline var DATA_FILE = "hlx/config/character-plus/characters.json";
    static inline var ALIAS_MAX = 16;

    static var file:CharacterFile;
    static var data:CharacterData;
    // The open character selection and the list the game gave it, unsorted and unfiltered.
    static var screen:Dynamic;
    static var allCharacters:Dynamic;
    // True while the mod hands its arranged list to the game's setCharacterList.
    static var arranging = false;

    static function main():Void {
        log("version " + Version.VERSION);
        file = new CharacterFile(DATA_FILE);
        data = file.load(e -> log("can't read " + e + ". The file is kept unchanged, changes are not saved."));
    }

    @:hlx.prefix(ui.win.CharacterSelectScreen.setCharacterList)
    static function beforeSetCharacterList(instance:Dynamic, characters:Dynamic):HlxPrefixControl {
        if (arranging || characters == null) {
            return Continue;
        }

        try {
            screen = instance;
            allCharacters = characters;
            show();

            return Skip;
        } catch (e:Dynamic) {
            log("sorting failed: " + Std.string(e));

            return Continue;
        }
    }

    @:hlx.postfix(ui.win.CharacterSlot.init)
    static function afterSlotInit(slot:Dynamic, result:Void):Void {
        try {
            var info = G.field(slot, "heroInfo");
            var id = G.text(G.field(info, "heroID"));
            var name = G.text(G.field(G.field(info, "header"), "name"));
            var alias = data.get(id).alias;

            if (alias != null) {
                var label = findText(slot, name);

                if (label != null) {
                    // The game's text component reads `[Word]` as a reference tag and drops it,
                    // so the brackets go in as XML character references.
                    var shown = name + " &#91;" + StringTools.htmlEscape(alias) + "&#93;";
                    G.call(G.typeName(label), "set_text", label, [shown]);
                }
            }

            G.call("ui.UIElement", "set_onRightClick", slot, [() -> openMenu(slot, id, name)]);
        } catch (e:Dynamic) {
            log("character slot: " + Std.string(e));
        }
    }

    // Arranges the game's full list and hands it to the game.
    static function show():Void {
        var byId = new Map<String, Dynamic>();
        var entries:Array<ListEntry> = [];

        for (c in G.elements(allCharacters)) {
            var header = G.field(c, "header");
            var e:ListEntry = {
                id: G.text(G.field(c, "heroID")),
                name: G.text(G.field(header, "name")),
                kind: G.text(G.field(header, "kind")),
                level: G.integer(G.field(header, "level")),
            };
            byId.set(e.id, c);
            entries.push(e);
        }

        var arranged = G.gameArray([for (e in data.arrange(entries)) byId.get(e.id)]);
        arranging = true;

        try {
            G.call("ui.win.CharacterSelectScreen", "setCharacterList", screen, [arranged]);
        } catch (e:Dynamic) {
            arranging = false;
            throw e;
        }

        arranging = false;
    }

    // Opens the right-click menu at the mouse. The menu's look comes from the CSS class the game's
    // in-game UI adds (`GameUI.displayContextMenu`); the main menu doesn't add it.
    static function openMenu(slot:Dynamic, id:String, name:String):Void {
        var items = G.gameArray([
            {label: "Alias…", onClick: () -> editAlias(slot, id, name)},
            {label: "Move up", onClick: () -> move(id, -1)},
            {label: "Move down", onClick: () -> move(id, 1)},
        ]);
        var ui = G.call("ui.BaseElement", "get_baseUI", slot);
        var menu = G.call("ui.BaseUI", "displayContextMenu", ui, [items, null]);

        if (menu != null) {
            G.call("ui.comp.ContextMenu", "set_treeClass", menu, ["game-context-menu"]);
        }
    }

    static function editAlias(slot:Dynamic, id:String, name:String):Void {
        var ui = G.call("ui.BaseElement", "get_baseUI", slot);
        var current = data.get(id).alias;
        var dialog = G.call("ui.BaseUI", "displayTextInputDialog", ui, [
            "Alias for " + name,
            "Only visible to you. Leave empty to remove.",
            current == null ? "" : current,
            (value:Dynamic) -> change(() -> data.setAlias(id, G.text(value))),
            () -> {}
        ]);
        var input = G.field(G.field(dialog, "input"), "input");
        G.set(input, "maxCharacters", ALIAS_MAX);
        // Typing continues after the current alias, not in front of it.
        G.set(input, "cursorIndex", current == null ? 0 : current.length);
    }

    // Moving starts a manual order from the list as currently shown.
    static function move(id:String, delta:Int):Void {
        change(() -> {
            var shown = [for (c in G.elements(G.field(screen, "characters")))
                ({
                    id:G.text(G.field(c, "heroID")), name:"", kind:"", level:0
                } : ListEntry)];
            data.sort = Manual;
            data.move(shown, id, delta);
        });
    }

    // Applies a change, saves it and rebuilds the list.
    static function change(apply:Void->Void):Void {
        try {
            apply();
            file.save(data);
        } catch (e:Dynamic) {
            log("not saved: " + Std.string(e));
        }

        try {
            if (screen != null && allCharacters != null) {
                show();
            }
        } catch (e:Dynamic) {
            log("refresh failed: " + Std.string(e));
        }
    }

    // The h2d text object below `root` that shows exactly `value`.
    static function findText(root:Dynamic, value:String):Dynamic {
        for (child in G.elements(G.field(root, "children"))) {
            var t = G.field(child, "text");

            if (Std.isOfType(t, String) && t == value) {
                return child;
            }

            var found = findText(child, value);

            if (found != null) {
                return found;
            }
        }

        return null;
    }

    static function log(message:String):Void {
        trace("[CharacterPlus] " + message);
    }
}
