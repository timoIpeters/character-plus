package characterplus;

import haxe.ds.ObjectMap;
import sys.FileSystem;
import sys.io.File;
import hlx.runtime.HlxPrefixControl;
import hlx.runtime.HlxPrefixResult;
import characterplus.BadgeTheme;
import characterplus.CharacterData;
import characterplus.Snapshots;
import characterplus.SnapshotText;
import characterplus.Game as G;

/// What the mod changed on one character slot of the open list.
private typedef SlotView = {
    slot:Dynamic,
    name:String,
    label:Dynamic,
    badge:Null<TagBadge>,
}

/// Where the rebuilt list is scrolled to.
private enum ScrollTarget {
    /// The start of the list: a new order or other characters.
    Top;
    /// Where it was: the same characters, drawn anew.
    Keep;
    /// Just far enough to show the character with this `heroID`, e.g. after moving it.
    Reveal(id:String);
}

/// Character selection improvements: aliases, colored tags, a sortable and filterable list, number keys, and
/// stats saved while a character is played. Right-click a character for its menu; the header's button sorts
/// and filters. Data: `hlx/config/character-plus/characters.json` and `snapshots.json`, settings: Esc → Mod
/// Settings (Better Mod Settings).

@:build(hlx.runtime.Mod.build())
class CharacterPlus {
    static inline var MOD_NAME = "character-plus";
    static inline var DATA_FILE = "hlx/config/character-plus/characters.json";
    static inline var SNAPSHOT_FILE = "hlx/config/character-plus/snapshots.json";
    // HLX ModConfig location, read and written by Better Mod Settings.
    static inline var SETTINGS_FILE = "hlx/config/character-plus/config.json";
    // The settings page Better Mod Settings shows for this mod.
    static inline var FORMATS_FILE = "hlx/mods/character-plus/configFormats.json";
    // Published by Better Mod Settings after it saved a mod's config.json.
    static inline var CONFIG_CHANGED = "better-mod-settings/config-changed/";
    static inline var ALIAS_MAX = 16;
    static inline var TAG_MAX = 10;
    // How long the play button stays disabled after a text dialog closes.
    static inline var PLAY_BLOCK_SECONDS = 0.3;
    // Text color of `context-menu.game-context-menu text` in the game's CSS.
    static inline var MENU_TEXT = 0x4A413C;

    static var settings:Settings;
    static var file:DataFile<CharacterData>;
    static var data:CharacterData;
    static var snapshotFile:DataFile<Snapshots>;
    static var snapshots:Snapshots;
    // `heroID` of the character logged in last, null before the first log-in.
    static var playing:Null<String>;
    static var reader:SnapshotReader;
    // Whether progress lists show only the missing entries; kept while the game runs.
    static var listMissingOnly = false;
    // Whether the stats card shows the Account tab; kept while the game runs.
    static var statsShowAccount = false;
    // The stats panel of the open character selection, null while it is off or closed.
    static var statsPanel:Null<StatsPanel>;
    // True once a game error saved a snapshot this session; an error that repeats every frame writes once.
    static var errorSaved = false;
    // The world (`GameApp.layer`) a snapshot was taken in when leaving began (`leaveGame`, `connectTo`).
    // The server may already have removed the character when `disconnect` disposes that world, so that
    // disconnect doesn't save again. A later connection has a new world.
    static var leftLayer:Dynamic;
    // The open character selection and the game's full, unsorted list.
    static var screen:Dynamic;
    static var allCharacters:Dynamic;
    // True while the mod's own setCharacterList call runs.
    static var arranging = false;
    // The open screen's "Create character" button and the number of characters before filtering.
    static var createButton:Dynamic;
    static var characterTotal = 0;
    // A failed save is shown once per session in a dialog; later ones only go to hlx.log.
    static var saveErrorShown = false;
    // Slots of the open list by `heroID`, to redraw a single slot.
    static var views:Map<String, SlotView> = [];
    // Sub menu lines of the mod's open menu. Only one menu is open at a time.
    static var subMenuLines = new ObjectMap<Dynamic, Bool>();

    static function main():Void {
        log("version " + Version.VERSION);
        file = new DataFile(DATA_FILE, CharacterData.fromJson, d -> d.toJson(), () -> new CharacterData());
        data = file.load(e -> log("can't read " + e + ". The file is kept unchanged, changes are not saved."));
        snapshotFile = new DataFile(SNAPSHOT_FILE, Snapshots.fromJson, d -> d.toJson(), () -> new Snapshots());
        snapshots = snapshotFile.load(e -> log("can't read " + e + ". The file is kept unchanged, stats are not saved."));
        settings = loadSettings();
        writeFormats();
        hlx.runtime.Bus.subscribe(CONFIG_CHANGED + MOD_NAME, _ -> {
            settings = loadSettings();
            refreshList();
        });
    }

    static function loadSettings():Settings {
        try {
            if (FileSystem.exists(SETTINGS_FILE)) {
                var json = File.getContent(SETTINGS_FILE);
                var loaded = Settings.parse(json);

                // Options added by a newer version get their default written into the file.
                if (Settings.incomplete(json)) {
                    File.saveContent(SETTINGS_FILE, loaded.toJson());
                }

                return loaded;
            }

            // Written once, so Better Mod Settings shows the defaults as they are.
            var initial = new Settings();
            FileSystem.createDirectory(haxe.io.Path.directory(SETTINGS_FILE));
            File.saveContent(SETTINGS_FILE, initial.toJson());

            return initial;
        } catch (e:Dynamic) {
            log("reading " + SETTINGS_FILE + ", using the defaults: " + Std.string(e));

            return new Settings();
        }
    }

    // Writes the settings page into the mod folder when it differs, so `push-mod` only needs the `.hl`.
    static function writeFormats():Void {
        try {
            var json = Settings.formatsJson();

            if (!FileSystem.exists(FORMATS_FILE) || File.getContent(FORMATS_FILE) != json) {
                File.saveContent(FORMATS_FILE, json);
            }
        } catch (e:Dynamic) {
            log("writing " + FORMATS_FILE + ": " + Std.string(e));
        }
    }

    @:hlx.prefix(ui.win.CharacterSelectScreen.setCharacterList)
    static function beforeSetCharacterList(instance:Dynamic, characters:Dynamic):HlxPrefixControl {
        if (arranging || characters == null) {
            return Continue;
        }

        try {
            if (instance != screen) {
                opened();
            }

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
            var hero = G.field(slot, "heroInfo");
            var id = G.text(G.field(hero, "heroID"));
            var name = G.text(G.field(G.field(hero, "header"), "name"));
            // Set first, so the menu works even if alias or tag fail.
            G.call("ui.UIElement", "set_onRightClick", slot, [() -> openMenu(slot, id, name)]);

            var view:SlotView = {slot: slot, name: name, label: findText(slot, name), badge: null};
            views.set(id, view);
            render(id);
            showNumber(slot, id);
        } catch (e:Dynamic) {
            log("character slot: " + Std.string(e));
        }
    }

    // The slot's number key in its corner, while number keys are on and the place has a key.
    static function showNumber(slot:Dynamic, id:String):Void {
        if (!settings.numberKeys || screen == null) {
            return;
        }

        var index = shownIds().indexOf(id);

        if (index >= 0 && index < NumberKeys.count()) {
            SlotNumber.attach(slot, index + 1);
        }
    }

    // Shows alias and tag of one slot as stored.
    static function render(id:String):Void {
        var view = views.get(id);

        if (view == null || view.label == null) {
            return;
        }

        var info = data.get(id);
        var shown = info.alias == null ? view.name : view.name + " " + escape("[" + info.alias + "]");
        G.call(G.typeName(view.label), "set_text", view.label, [shown]);

        if (info.tag == null) {
            if (view.badge != null) {
                view.badge.remove();
                view.badge = null;
            }
        } else if (view.badge == null) {
            view.badge = TagBadge.attach(view.slot, view.label, escape(info.tag), tagColor(info), BadgeThemes.get(settings.badgeTheme));
        } else {
            view.badge.set(escape(info.tag), tagColor(info), BadgeThemes.get(settings.badgeTheme));
        }
    }

    static function tagColor(info:CharacterInfo):Int {
        return info.tagColor == null ? TagColors.DEFAULT : info.tagColor;
    }

    // Manual order, no tag filter.
    static function resetSortAndFilter():Void {
        data.sort = Manual;
        data.filterTag = null;
    }

    // A new character selection: game start, back from a character, or back from character creation.
    static function opened():Void {
        if (settings.resetSortAndFilter && (data.sort != Manual || data.filterTag != null)) {
            resetSortAndFilter();

            try {
                file.save(data);
            } catch (e:Dynamic) {
                log("not saved: " + Std.string(e));
            }
        }
    }

    // Rebuilds the open list; a settings change keeps its scroll position.
    static function refreshList(scroll:ScrollTarget = Keep):Void {
        try {
            if (screen != null && allCharacters != null) {
                show(scroll);
            }
        } catch (e:Dynamic) {
            log("refresh failed: " + Std.string(e));
        }
    }

    // Arranges the game's full list and hands it to the game. The game's rebuild starts at the top of the list.
    static function show(scroll:ScrollTarget = Top):Void {
        // Null before the screen's first init.
        var position:Null<Float> = G.field(G.field(screen, "characterButtons"), "scrollPosY");
        var scrolled = position == null ? 0.0 : position;
        var byId = new Map<String, Dynamic>();
        var entries:Array<ListEntry> = [];
        var all = G.elements(allCharacters);
        characterTotal = all.length;

        for (c in all) {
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

        if (scroll != Top) {
            // Now and once more next frame: the new list may only get its final size from the game's
            // CSS then. `set_scrollPosY` limits the position to the new list's length.
            applyScroll(scroll, scrolled);
            G.call("ui.UIElement", "waitNextFrame", screen, [() -> applyScroll(scroll, scrolled)]);
        }
    }

    static function applyScroll(scroll:ScrollTarget, scrolled:Float):Void {
        var list = screen == null ? null : G.field(screen, "characterButtons");

        if (list == null) {
            return;
        }

        switch (scroll) {
            case Keep:
                G.call("h2d.Flow", "set_scrollPosY", list, [scrolled]);
            case Reveal(id):
                var view = views.get(id);

                if (view != null) {
                    G.call("h2d.Flow", "set_scrollPosY", list, [scrolled]);
                    G.call("h2d.Flow", "scrollIntoView", list, [view.slot]);
                }
            case Top:
        }
    }

    // Every game update: checks the character selection hotkey and, while a character is played, follows
    // its play time in memory. Nothing is written here.
    @:hlx.postfix(GameApp.update)
    static function afterGameUpdate(app:Dynamic, dt:Float, result:Void):Void {
        try {
            CharacterSelectKey.update(app, () -> settings);
        } catch (e:Dynamic) {
            Log.once("characterSelectKey", "character selection key: " + Std.string(e));
        }

        if (playing == null) {
            return;
        }

        try {
            reader.track(app);
        } catch (e:Dynamic) {
            Log.once("snapshot-update", "snapshot: " + Std.string(e));
        }
    }

    // Enter opens the chat on press (`OpenChat`) and confirms a dialog on release (`DialogConfirm`). While
    // the hotkey's dialog is open the chat stays closed, so one Enter answers Yes.
    @:hlx.prefix(ui.hud.ChatBox.focus)
    static function beforeChatFocus(chat:Dynamic):HlxPrefixControl {
        try {
            return CharacterSelectKey.asking() ? Skip : Continue;
        } catch (e:Dynamic) {
            Log.once("characterSelectKeyChat", "character selection key chat: " + Std.string(e));

            return Continue;
        }
    }

    // The character selection closed (logged in, or opened character creation). Settings changes then
    // don't rebuild a list nobody sees.
    @:hlx.postfix(ui.win.BaseWindow.onRemove)
    static function afterWindowRemove(window:Dynamic, result:Void):Void {
        if (window == screen) {
            screen = null;
            allCharacters = null;
            createButton = null;
            statsPanel = null;
            views = [];
        }
    }

    // The game enables "Create character" while its list is shorter than the character limit. With a
    // filter its list is the filtered one, so the full count decides here.
    @:hlx.prefix(ui.UIElement.set_enable)
    static function beforeSetEnable(element:Dynamic, value:Bool):HlxPrefixResult<Bool> {
        if (!value || element != createButton || characterTotal < NumberKeys.limitOfGame()) {
            return Continue;
        }

        G.call("ui.UIElement", "set_enable", element, [false]);

        return SkipWith(false);
    }

    // A sub menu stays open 0.3 s after the mouse leaves its line (`visible-delay` in the game's CSS),
    // so the mouse can reach it. When another sub menu of the mod's menu opens, the previous one
    // closes at once instead, so they never overlap.
    @:hlx.postfix(ui.comp.ContextMenuLine.updateMenu)
    static function afterUpdateMenu(line:Dynamic, result:Void):Void {
        if (!subMenuLines.exists(line) || G.field(line, "isOpen") != true) {
            return;
        }

        try {
            for (other in subMenuLines.keys()) {
                if (other != line && G.field(other, "isOpen") == true) {
                    G.set(other, "isOpen", false);
                    G.set(other, "visibleTimer", 0.0);
                    G.call("domkit.Properties", "toggleClass", G.field(G.field(other, "subContextMenu"), "dom"), ["hidden", true]);
                }
            }
        } catch (e:Dynamic) {
            log("sub menu: " + Std.string(e));
        }
    }

    @:hlx.postfix(ui.win.CharacterSelectScreen.init)
    static function afterScreenInit(instance:Dynamic, result:Void):Void {
        createButton = G.field(instance, "createCharacterButton");

        try {
            SortButton.attach(instance, button -> openSortMenu(button));
        } catch (e:Dynamic) {
            log("sort button: " + Std.string(e));
        }

        try {
            NumberKeys.attach(instance, () -> settings);
        } catch (e:Dynamic) {
            log("number keys: " + Std.string(e));
        }

        // Each rebuild removes the previous panel with the rest of the screen.
        statsPanel = null;

        if (settings.statsPanel) {
            try {
                statsPanel = StatsPanel.attach(instance, escape);
                showStats(G.field(instance, "currentSelected"));
            } catch (e:Dynamic) {
                log("stats panel: " + Std.string(e));
            }
        }
    }

    // The right-click menu of a character.
    static function openMenu(slot:Dynamic, id:String, name:String):Void {
        var info = data.get(id);
        var current = tagColor(info);
        var colors = info.tag == null ? [] : [
            for (c in TagColors.PALETTE)
                choice(c.name, c.rgb == current, () -> change(id, () -> data.setTag(id, info.tag, c.rgb)))
        ];
        var shown = shownIds();
        var place = shown.indexOf(id);
        var places = [
            for (i in 0...shown.length)
                choice(Std.string(i + 1), i == place, () -> move(id, i - place))
        ];
        displayMenu(slot, [
            {label: "Alias…", onClick: () -> editAlias(slot, id, name)},
            {label: "Tag…", onClick: () -> editTag(slot, id, name)},
            subMenu("Tag color", colors),
            {label: "Move up", onClick: () -> move(id, -1)},
            {label: "Move down", onClick: () -> move(id, 1)},
            subMenu("Move to", places),
        ]);
    }

    // Shows the saved stats of the account and the selected character in the panel.
    static function showStats(heroInfo:Dynamic):Void {
        if (statsPanel == null) {
            return;
        }

        if (heroInfo == null) {
            statsPanel.hide();
            return;
        }

        var snapshot = snapshots.get(G.text(G.field(heroInfo, "heroID")));
        // Only the characters still on the list count for the account.
        var all = [for (id in allIds()) snapshots.get(id)];
        var character = snapshot == null ? null : SnapshotText.card(snapshot, Sys.time(), craftJobs(), factions());
        statsPanel.showCard(SnapshotText.account(all), character, statsShowAccount, bar -> {
            var source = switch (bar.kind) {
                case Achievements | Pets | Mounts | Gliders: SnapshotText.newest(all, bar.kind);
                case _: snapshot;
            }
            showList(heroInfo, source, bar);
        }, () -> {
            statsShowAccount = !statsShowAccount;
            showStats(heroInfo);
        });
    }

    // The crafting jobs from the game data; none when it can't be read, then the card shows only the count.
    static function craftJobs():Array<CraftJob> {
        try {
            return ProgressList.craftJobs();
        } catch (e:Dynamic) {
            Log.once("craft jobs", "stats panel jobs: " + Std.string(e));

            return [];
        }
    }

    // The factions with reputation from the game data; none when they can't be read, then the card has no
    // reputation section.
    static function factions():Array<Faction> {
        try {
            return ProgressList.factions();
        } catch (e:Dynamic) {
            Log.once("factions", "stats panel reputation: " + Std.string(e));

            return [];
        }
    }

    // The full list of a progress bar, built from the game data with what `snapshot` marks done.
    static function showList(heroInfo:Dynamic, snapshot:Null<Snapshot>, bar:StatsBar):Void {
        try {
            var done = snapshot == null ? null : SnapshotText.done(snapshot, bar.kind);
            var groups = null;

            if (done != null) {
                var entries = switch (bar.kind) {
                    case Zones: ProgressList.zones();
                    case Masteries: ProgressList.masteries(ProgressList.classUnit(G.text(G.field(G.field(heroInfo, "header"), "kind"))));
                    case Achievements | CharacterAchievements: ProgressList.achievements();
                    case Pets: ProgressList.pets();
                    case Mounts: ProgressList.mounts();
                    case Gliders: ProgressList.gliders();
                    case Recipes: ProgressList.recipes();
                    case Infusions: ProgressList.infusions();
                }
                groups = SnapshotText.groups(entries, done);
            }

            statsPanel.showList(bar, groups, listMissingOnly, () -> showStats(heroInfo), () -> {
                listMissingOnly = !listMissingOnly;
                showList(heroInfo, snapshot, bar);
            });
        } catch (e:Dynamic) {
            log("progress list: " + Std.string(e));
        }
    }

    @:hlx.postfix(ui.win.CharacterSelectScreen.setCurrentCharacter)
    static function afterSetCurrentCharacter(instance:Dynamic, heroInfo:Dynamic, result:Void):Void {
        if (instance != screen) {
            return;
        }

        try {
            showStats(heroInfo);
        } catch (e:Dynamic) {
            log("stats panel: " + Std.string(e));
        }
    }

    // The character the player logs in with. Snapshots are saved for it while it is played.
    @:hlx.prefix(MenuApp.connectWithCharacter)
    static function beforeConnect(instance:Dynamic, heroInfo:Dynamic):HlxPrefixControl {
        try {
            playing = G.text(G.field(heroInfo, "heroID"));
            reader = new SnapshotReader();
            errorSaved = false;
            leftLayer = null;
        } catch (e:Dynamic) {
            playing = null;
            log("character to snapshot: " + Std.string(e));
        }

        return Continue;
    }

    // A script error opens the game's error window, whose Exit button ends the game without a disconnect.
    // The snapshot is saved before that window opens.
    @:hlx.prefix(hxd.System.reportError)
    static function beforeReportError(error:Dynamic):HlxPrefixControl {
        if (playing == null || errorSaved) {
            return Continue;
        }

        errorSaved = true;

        try {
            snapshot(G.staticCall("GameApp", "get", []), "game error");
        } catch (e:Dynamic) {
            log("snapshot on game error: " + Std.string(e));
        }

        return Continue;
    }

    // Log out, character switch, the Escape menu's Quit and a lost connection. The game asks the server to
    // disconnect (`Player.askDisconnect`) before its own `disconnect`, so the snapshot is taken here.
    @:hlx.prefix(GameApp.leaveGame)
    static function beforeLeaveGame(app:Dynamic, errorMessage:Dynamic):HlxPrefixControl {
        snapshotBeforeLeaving(app, "leaving");

        return Continue;
    }

    // A server switch (zone change, rift): the server sent the new server (`Player.sendConnectInfo`) and
    // the game connects there; the character plays on. The first connection has no character yet.
    @:hlx.prefix(GameApp.connectTo)
    static function beforeConnectTo(app:Dynamic, connectionInfo:Dynamic):HlxPrefixControl {
        snapshotBeforeLeaving(app, "server switch");

        return Continue;
    }

    // Every other end of a connection: closing the window (`onQuit`), a kick, a lobby invite. It runs before
    // the world is disposed. `playing` stays set: after a server switch the character plays on.
    @:hlx.prefix(GameApp.disconnect)
    static function beforeDisconnect(app:Dynamic):HlxPrefixControl {
        if (leftLayer != null && G.field(app, "layer") == leftLayer) {
            leftLayer = null;

            return Continue;
        }

        snapshot(app, "disconnect");

        return Continue;
    }

    static function snapshotBeforeLeaving(app:Dynamic, reason:String):Void {
        if (snapshot(app, reason)) {
            leftLayer = G.field(app, "layer");
        }
    }

    // Saves a snapshot of the played character if the game has one loaded. True when it was taken.
    static function snapshot(app:Dynamic, reason:String):Bool {
        if (playing == null) {
            return false;
        }

        try {
            var skip = SnapshotReader.notReady(app);

            if (skip != null) {
                log("snapshot on " + reason + " skipped: " + skip);

                return false;
            }

            saveSnapshot(app);
            log("snapshot on " + reason + " saved");

            return true;
        } catch (e:Dynamic) {
            log("snapshot on " + reason + ": " + Std.string(e));
        }

        return false;
    }

    static function saveSnapshot(app:Dynamic):Void {
        var errors = [];
        snapshots.set(playing, reader.read(app, errors));

        for (e in errors) {
            Log.once("snapshot " + e.split(":")[0], "snapshot " + e);
        }

        try {
            snapshotFile.save(snapshots);
        } catch (e:Dynamic) {
            Log.once("snapshot-save", "snapshot not saved: " + Std.string(e));
        }
    }

    // The menu of the header's sort button.
    static function openSortMenu(button:Dynamic):Void {
        var sorts = [
            {mode: Manual, label: "Manual order"},
            {mode: Name, label: "Name"},
            {mode: Alias, label: "Alias"},
            {mode: Kind, label: "Class"},
            {mode: Level, label: "Level"},
            {mode: Tag, label: "Tag"},
        ];
        // Only tags of characters in the game's list: deleted characters and other accounts keep theirs in the file.
        var tags = data.tags(allIds());
        var filters = tags.length == 0 ? [] : [choice("All", data.filterTag == null, () -> change(null, () -> data.filterTag = null))];

        for (tag in tags) {
            var active = data.filterTag != null && data.filterTag.toLowerCase() == tag.toLowerCase();
            filters.push(choice(escape(tag), active, () -> change(null, () -> data.filterTag = tag)));
        }

        var isDefault = data.sort == Manual && data.filterTag == null;
        displayMenu(button, [
            subMenu("Sort by", [for (s in sorts) choice(s.label, data.sort == s.mode, () -> change(null, () -> data.sort = s.mode))]),
            subMenu("Filter by tag", filters),
            {label: "Reset sort and filter", enabled: !isDefault, onClick: () -> change(null, resetSortAndFilter)},
            {label: "Reset manual order…", enabled: data.hasManualOrder(), onClick: () -> confirmResetOrder(button)},
        ]);
    }

    // The manual order took work to build and can't be restored, so the game's yes/no dialog asks first.
    static function confirmResetOrder(owner:Dynamic):Void {
        var ui = G.call("ui.BaseElement", "get_baseUI", owner);
        G.call("ui.BaseUI", "displayYesNoDialog", ui, [
            "Reset manual order",
            "Reset the manual order to the game's order? This can't be undone.",
            () -> change(null, () -> data.resetOrder()),
            (_:Bool) -> {}
        ]);
    }

    // A menu line; the current choice is marked "(current)". No `checked`: its check box texture is
    // missing in the main menu.
    static function choice(label:String, current:Bool, onClick:Void->Void):Dynamic {
        return {label: current ? label + " (current)" : label, onClick: onClick};
    }

    // A line with a sub menu, or a disabled line without one when there are no items: the game opens
    // a sub menu on hover even when its line is disabled.
    static function subMenu(label:String, items:Array<Dynamic>):Dynamic {
        if (items.length == 0) {
            return {label: label, enabled: false};
        }

        return {
            label: label,
            subMenuType: G.enumValue("ui.comp.SubMenuType", "Separate"),
            subMenu: G.gameArray(items),
        };
    }

    // Opens a menu at the mouse, in the game's in-game menu style (`game-context-menu`).
    static function displayMenu(owner:Dynamic, items:Array<Dynamic>):Void {
        var ui = G.call("ui.BaseElement", "get_baseUI", owner);
        var menu = G.call("ui.BaseUI", "displayContextMenu", ui, [G.gameArray(items), null]);

        if (menu != null) {
            G.call("ui.comp.ContextMenu", "set_treeClass", menu, ["game-context-menu"]);
            subMenuLines = new ObjectMap();
            adjustLines(menu);
        }
    }

    // Remembers the sub menu lines and gives their white arrow the menu's text color.
    static function adjustLines(root:Dynamic):Void {
        for (child in G.elements(G.field(root, "children"))) {
            var icon = G.field(child, "rightIcon");

            if (icon != null) {
                subMenuLines.set(child, true);

                for (bitmap in G.elements(G.field(icon, "children"))) {
                    var color = G.field(bitmap, "color");

                    if (color != null) {
                        G.call("h3d.Vector4Impl", "setColor", color, [MENU_TEXT | 0xFF000000]);
                    }
                }
            }

            adjustLines(child);
        }
    }

    static function editAlias(slot:Dynamic, id:String, name:String):Void {
        var current = data.get(id).alias;
        editText(slot, "Alias for " + name, "Only visible to you. Leave empty to remove.", current, ALIAS_MAX, id, value -> data.setAlias(id, value));
    }

    static function editTag(slot:Dynamic, id:String, name:String):Void {
        var info = data.get(id);
        editText(slot, "Tag for " + name, "A short label like TANK or HEAL. Leave empty to remove.", info.tag, TAG_MAX, id,
            value -> data.setTag(id, value, tagColor(info)));
    }

    // Opens the game's text dialog and stores the confirmed text with `save`.
    static function editText(slot:Dynamic, title:String, description:String, current:Null<String>, max:Int, id:String, save:String->Void):Void {
        var ui = G.call("ui.BaseElement", "get_baseUI", slot);
        var unblock = blockPlay();
        var dialog = G.call("ui.BaseUI", "displayTextInputDialog", ui, [
            title,
            description,
            current == null ? "" : current,
            (value:Dynamic) -> {
                unblock();
                change(id, () -> save(G.text(value)));
            },
            unblock
        ]);
        var input = G.field(G.field(dialog, "input"), "input");
        G.set(input, "maxCharacters", max);
        // Cursor after the current text.
        G.set(input, "cursorIndex", current == null ? 0 : current.length);
    }

    // Disables the play button until the returned function is called and `PLAY_BLOCK_SECONDS` have passed: Enter
    // confirms a text dialog, and the same key press would otherwise press the play button and log in. The game
    // sets the button's `enable` from its `checkEnable` every frame, so that function is replaced meanwhile.
    static function blockPlay():Void->Void {
        var play = screen == null ? null : G.field(screen, "playButton");

        if (play == null) {
            return () -> {};
        }

        var check = G.field(play, "checkEnable");
        G.call("ui.UIElement", "set_checkEnable", play, [() -> false]);

        return () -> {
            var start = haxe.Timer.stamp();
            G.call("ui.UIElement", "waitUntil", play, [
                (_:Float) -> {
                    if (haxe.Timer.stamp() - start < PLAY_BLOCK_SECONDS) {
                        return false;
                    }

                    G.call("ui.UIElement", "set_checkEnable", play, [check]);

                    return true;
                }
            ]);
        };
    }

    // Escapes text for `ui.comp.FmtText` so it shows as typed: XML, `[` `]` (reference tags), `$` (`$icon(…)`).
    static function escape(s:String):String {
        s = StringTools.htmlEscape(s);
        s = StringTools.replace(s, "[", "&#91;");
        s = StringTools.replace(s, "]", "&#93;");

        return StringTools.replace(s, "$", "&#36;");
    }

    // `heroID`s of the list as shown.
    static function shownIds():Array<String> {
        return screen == null ? [] : [for (c in G.elements(G.field(screen, "characters"))) G.text(G.field(c, "heroID"))];
    }

    // `heroID`s of the game's full, unfiltered list.
    static function allIds():Array<String> {
        return [for (c in G.elements(allCharacters)) G.text(G.field(c, "heroID"))];
    }

    // Moving switches to the manual order, starting from the shown list.
    static function move(id:String, delta:Int):Void {
        change(null, Reveal(id), () -> {
            var shown = [for (s in shownIds())
                ({
                    id:s, name:"", kind:"", level:0
                } : ListEntry)];
            data.sort = Manual;
            data.move(shown, id, delta);
        });
    }

    // Saves a change and redraws the slot of `id`. The whole list is rebuilt when `id` is null (sort, filter,
    // moves) or the order or filter depends on alias or tag; `scroll` says where it is scrolled to then.
    static function change(id:Null<String>, ?scroll:ScrollTarget, apply:Void->Void):Void {
        try {
            apply();
            file.save(data);
        } catch (e:Dynamic) {
            log("not saved: " + Std.string(e));
            showSaveError();
        }

        if (id == null || data.sort == Tag || data.sort == Alias || data.filterTag != null) {
            refreshList(scroll != null ? scroll : (id == null ? Top : Keep));
            return;
        }

        try {
            render(id);
        } catch (e:Dynamic) {
            log("refresh failed: " + Std.string(e));
        }
    }

    // Tells the player once per session that changes aren't saved, e.g. because `characters.json` couldn't
    // be read at start and is kept unchanged.
    static function showSaveError():Void {
        if (saveErrorShown || screen == null) {
            return;
        }

        saveErrorShown = true;

        try {
            var ui = G.call("ui.BaseElement", "get_baseUI", screen);
            G.call("ui.BaseUI", "displayInfoDialog", ui, [
                "Character Plus",
                escape("Your changes can't be saved, they last until the game closes. Details in hlx/logs/hlx.log."),
                () -> {}
            ]);
        } catch (e:Dynamic) {
            log("save error dialog: " + Std.string(e));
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
        Log.info(message);
    }
}
