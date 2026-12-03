package characterplus;

import characterplus.SnapshotText;
import characterplus.Game as G;

// A list row, its status text and the dot and color that text shows when the row isn't marked as copied.
private typedef CopiedRow = {row:Dynamic, mark:Dynamic, dot:String, color:Int};

/// The saved stats of the selected character, as a card on the right of the character selection: the play
/// time, then sections for currencies (icons), progress bars, account-wide progress and a few counters. It mirrors the game's character list:
/// class `mainPanel` gives it the window background, padding and header; inline styles move it to the right
/// edge, centered in the screen's height. Its rows are plain flows without CSS classes, so the game's CSS leaves them alone.
class StatsPanel {
    // The character list's distance from the screen edge (`character-select-screen .mainPanel`).
    static inline var MARGIN_RIGHT = 50;
    static inline var WIDTH = 340;
    // Inside the window background's padding.
    static inline var CONTENT_WIDTH = 304;
    static inline var LABEL_WIDTH = 124;
    static inline var BAR_WIDTH = 164;
    static inline var BAR_HEIGHT = 16;
    static inline var CURRENCY_WIDTH = 76;
    static inline var TOP_PADDING = 8;
    static inline var SECTION_GAP = 12;
    static inline var LINE_GAP = 8;
    // `@color-ui-dark-2` and `@color-ui-dark-4`, the game's text colors on its light window background.
    static inline var TEXT_COLOR = 0x4B433E;
    static inline var MUTED_COLOR = 0x7D6B5E;
    static inline var BAR_COLOR = 0xB5893E;
    // Missing list entries: lighter than the muted color and in the game's italic (`.flavor-font`).
    static inline var MISSING_COLOR = 0xA39185;
    static inline var MISSING_FONT = "flavor-font";
    static inline var LIST_HINT = "Click to see the list.";
    // The "›" after a bar and the back button of a list, sized like the sort button.
    static inline var MORE_GAP = 8;
    static inline var BACK_SIZE = 18;
    static inline var BACK_GAP = 8;
    static inline var NO_LIST = "Log out once with this character to see the list.";
    static inline var NOTHING_MISSING = "Nothing missing.";
    static inline var NOTHING_FOUND = "Nothing found.";
    // The game's search field (`search-input`, 230 x 30 by default) between a list's filter and its count: as wide
    // as the room between them allows, within these widths; its icon smaller, the text right of it.
    static inline var SEARCH_HINT = "Search";
    static inline var SEARCH_WIDTH = 115;
    static inline var MIN_SEARCH_WIDTH = 70;
    // Until the chips are measured; then as high as they are.
    static inline var SEARCH_HEIGHT = 18;
    static inline var SEARCH_GAP = 8;
    static inline var SEARCH_ICON_SIZE = 12;
    static inline var SEARCH_ICON_X = 4;
    static inline var SEARCH_TEXT_X = 20;
    static inline var SEARCH_TEXT_RIGHT = 4;
    // The typed text in the game's 13 px class; the hint, in its 15 px italic, scaled to the same size.
    static inline var SEARCH_FONT = "regular-13";
    static inline var SEARCH_HINT_SCALE = 13 / 15;
    static inline var NOT_LEARNT = "Not learnt";
    static inline var UNDISCOVERED = "Undiscovered";
    // A copied list row: a band in the bar color and "Copied" instead of its dot, shown for `COPIED_SECONDS`,
    // then faded out.
    static inline var COPIED_MARK = "Copied";
    static inline var COPIED_ALPHA = 0.3;
    static inline var COPIED_SECONDS = 0.5;
    static inline var COPIED_FADE_OUT = 0.4;
    // The filter switch of a list: two chips in the band color, the active one darker.
    static inline var CHIP_GAP = 2;
    static inline var CHIP_PADDING_X = 8;
    static inline var CHIP_PADDING_Y = 2;
    static inline var CHIP_ACTIVE_ALPHA = 0.45;
    // The full list scrolls inside this height, as the character list does in its 400 px, until the list is
    // fitted to the height of the card it replaces; never lower than the minimum.
    static inline var LIST_HEIGHT = 420;
    static inline var MIN_LIST_HEIGHT = 200;
    // Room for the list's scrollbar; the title row and the list's rows are this much narrower.
    static inline var SCROLLBAR_WIDTH = 16;
    static inline var LIST_ROW_WIDTH = CONTENT_WIDTH - SCROLLBAR_WIDTH;
    static inline var GROUP_GAP = 14;
    static inline var ENTRY_GAP = 4;
    static inline var ENTRY_INDENT = 14;
    // Room on the right of a list row for its dot and a missing entry's icon; longer names wrap before it.
    static inline var ENTRY_MARK_WIDTH = 44;
    // The light band behind a list heading.
    static inline var BAND_ALPHA = 0.18;
    static inline var BAND_PADDING_X = 6;
    static inline var BAND_PADDING_Y = 3;
    static inline var DIVIDER_ALPHA = 0.35;
    // The game's font classes (`UI/Style/font.less`): the serif of window titles, its sans-serif sizes.
    static inline var HEADING_FONT = "subtitle-font";
    static inline var LARGE_FONT = "sans-semibold-16";
    static inline var SMALL_FONT = "sans-14";

    final panel:Dynamic;
    final content:Dynamic;
    final escape:String->String;
    var copied:Null<CopiedRow> = null;
    // Numbers the copies, so the fade of an earlier copy stops when the row is copied again.
    var copies = 0;
    // Whether the content is a card, and whether it is a character's stats; the height of the last card and of
    // the last character card laid out, and the height lists get.
    var showingCard = false;
    var showingCharacter = false;
    var lastCardHeight:Null<Float> = null;
    var characterHeight:Null<Float> = null;
    var cardHeight:Null<Float> = null;
    // The search of the list on screen, kept while All/Missing is switched; the names the game shows, by game name.
    var query = "";
    final plainNames = new Map<String, String>();

    function new(panel:Dynamic, content:Dynamic, escape:String->String) {
        this.panel = panel;
        this.content = content;
        this.escape = escape;
    }

    /// Adds the card to `screen`, empty. Each rebuild of the screen needs a new one. `escape` makes plain text
    /// safe for `ui.comp.FmtText` markup.
    public static function attach(screen:Dynamic, escape:String->String):StatsPanel {
        var panel = G.component("flow", screen, [], "mainPanel", "characterPlusStats");
        // Inline styles win over the class's `align: top left`, `margin-left: 50` and `width: 420` whenever
        // the game re-applies its CSS (hover, focus), so the screen's stack layout keeps the card on the right,
        // centered in the screen's height: without the class's top margin, the middle is the screen's middle.
        var dom = G.field(panel, "dom");
        var align:Dynamic = {h: G.enumValue("h2d.FlowAlign", "Right"), v: G.enumValue("h2d.FlowAlign", "Middle")};
        G.call("domkit.Properties", "initStyle", dom, ["align", align]);
        G.call("domkit.Properties", "initStyle", dom, ["margin-left", 0]);
        G.call("domkit.Properties", "initStyle", dom, ["margin-top", 0]);
        G.call("domkit.Properties", "initStyle", dom, ["margin-bottom", 0]);
        G.call("domkit.Properties", "initStyle", dom, ["margin-right", MARGIN_RIGHT]);
        G.call("domkit.Properties", "initStyle", dom, ["width", WIDTH]);
        G.component("window-header", panel, ["Stats"]);

        var content = flow(panel, "Vertical", SECTION_GAP);
        // The header hangs into the panel's top padding; the first heading needs room below it.
        G.call("h2d.Flow", "set_paddingTop", content, [TOP_PADDING]);

        return new StatsPanel(panel, content, escape);
    }

    /// Shows the Account/Character tabs and the chosen part; `character` is null without stats. The inactive
    /// tab calls `onToggle`, a progress bar calls `onOpen`.
    public function showCard(account:StatsCard, character:Null<StatsCard>, showAccount:Bool, onOpen:StatsBar->Void, onToggle:Void->Void):Void {
        rememberCard();
        clear();
        query = "";
        showingCard = true;
        showingCharacter = !showAccount && character != null;

        var tabs = flow(content, "Horizontal", CHIP_GAP);
        chip(tabs, "Account", showAccount, onToggle);
        chip(tabs, "Character", !showAccount, onToggle);

        if (showAccount) {
            fill(account, onOpen);
        } else if (character == null) {
            text(content, escape(SnapshotText.NO_STATS), TEXT_COLOR, SMALL_FONT);
        } else {
            fill(character, onOpen);
        }
    }

    // Time, currencies, progress bars and activity rows, each section with its heading.
    function fill(card:StatsCard, onOpen:StatsBar->Void):Void {
        var time = section("Time", false);

        if (card.characters != null) {
            row(time, "Characters with stats", card.characters);
        }

        if (card.played != null) {
            row(time, "Play time", card.played);
        }

        if (card.onLevel != null) {
            row(time, "On this level", card.onLevel);
        }

        if (card.lastPlayed != null) {
            row(time, "Last played", card.lastPlayed);
        }

        if (card.currencies.length > 0) {
            currencies(section("Currencies"), card.currencies);
        }

        if (card.bars.length > 0) {
            bars(section("Progress"), card.bars, onOpen);
        }

        // A job not learnt yet looks like a missing list entry.
        if (card.jobsLearnt != null) {
            var jobs = section("Jobs");
            row(jobs, "Learnt", card.jobsLearnt);

            for (j in card.jobs) {
                if (j.level == null) {
                    row(jobs, j.name, NOT_LEARNT, MISSING_COLOR, MISSING_FONT);
                } else {
                    row(jobs, j.name, j.level);
                }
            }
        }

        // A faction not discovered yet looks like a missing list entry.
        if (card.reputation.length > 0) {
            var reputation = section("Reputation");

            for (f in card.reputation) {
                var line = f.level == null ? row(reputation, f.name, UNDISCOVERED, MISSING_COLOR, MISSING_FONT,
                    true) : row(reputation, f.name, f.level, TEXT_COLOR, SMALL_FONT, true);
                // The reward is game markup; the game resolves its `[ref]`s.
                var lines = [
                    for (l in [f.next == null ? null : escape(f.next), f.reward, f.xp == null ? null : escape(f.xp)])
                        if (l != null && l != "") l
                ];

                if (lines.length > 0) {
                    // A blank line between the parts, so the next level, the reward and the XP read as three.
                    G.call("ui.UIElement", "setDefaultTip", line, [escape(f.name), lines.join("<br/><br/>")]);
                }
            }
        }

        if (card.rows.length > 0) {
            var rows = section("Activity");

            for (r in card.rows) {
                row(rows, r.label, r.value);
            }
        }
    }

    /// Shows a full progress list instead of the card: the back button, the bar's title with its count and a
    /// button that switches between all entries and the missing ones (`missingOnly`, flipped by `onToggle`),
    /// then the entries under their headings in a scrolling list. `groups` is null when the snapshot was saved
    /// before the mod kept what is done.
    public function showList(bar:StatsBar, groups:Null<Array<ProgressGroup>>, missingOnly:Bool, onBack:Void->Void, onToggle:Void->Void):Void {
        // Every list is as high as a character card, so lists from the shorter Account tab have the same room;
        // the card it replaces when that is higher, or before any character card was shown. Switching
        // All/Missing keeps the height.
        if (showingCard) {
            rememberCard();
            cardHeight = lastCardHeight == null ? characterHeight : characterHeight == null ? lastCardHeight : Math.max(lastCardHeight, characterHeight);
        }

        clear();
        showingCard = false;
        showingCharacter = false;

        // The game's back button (`WindowHeaderBanner.setBackButton`: a `button-icon` with the `Back` icon) and
        // the bar's title.
        var title = flow(content, "Horizontal", BACK_GAP);
        G.call("h2d.Flow", "set_verticalAlign", title, [G.enumValue("h2d.FlowAlign", "Middle")]);
        var back = G.component("button-icon", title, ["Back"]);
        var backDom = G.field(back, "dom");

        for (property in ["width", "min-width", "max-width", "height", "min-height", "max-height"]) {
            G.call("domkit.Properties", "initStyle", backDom, [property, BACK_SIZE]);
        }

        G.call("ui.UIElement", "set_onClick", back, [onBack]);
        text(title, escape(bar.label), MUTED_COLOR, HEADING_FONT);

        // Below the title, so a long title never runs into them: the filter on the left, the count on the right,
        // in the column of the group counts below (the row is as wide as the list's rows, left of the
        // scrollbar). In "Missing" mode the count reads like theirs, "N missing".
        var status = flow(content, "Stack");
        G.call("h2d.Flow", "set_minWidth", status, [LIST_ROW_WIDTH]);
        // The group counts and dots sit inside the band's padding; so does this count.
        G.call("h2d.Flow", "set_paddingRight", status, [BAND_PADDING_X]);
        var countText = missingOnly ? SnapshotText.number(bar.total - bar.value) + " missing" : SnapshotText.number(bar.value)
            + "/"
            + SnapshotText.number(bar.total);
        // The count and the search field left of it, right-aligned together, so the field never runs into it.
        var right = flow(status, "Horizontal", SEARCH_GAP);
        G.call("h2d.Flow", "set_verticalAlign", right, [G.enumValue("h2d.FlowAlign", "Middle")]);
        var rightProps = G.call("h2d.Flow", "getProperties", status, [right]);
        G.set(rightProps, "horizontalAlign", G.enumValue("h2d.FlowAlign", "Right"));
        G.set(rightProps, "verticalAlign", G.enumValue("h2d.FlowAlign", "Middle"));
        var count = text(right, escape(countText), TEXT_COLOR, SMALL_FONT);

        if (groups == null) {
            text(content, escape(NO_LIST), TEXT_COLOR, SMALL_FONT);
            return;
        }

        // A switch of two chips, "All" and "Missing", in the light band of the list headings; the active one
        // darker with dark text. Clicking the other one switches.
        var filter = flow(status, "Horizontal", CHIP_GAP);
        chip(filter, "All", !missingOnly, onToggle);
        chip(filter, "Missing", missingOnly, onToggle);
        G.set(G.call("h2d.Flow", "getProperties", status, [filter]), "verticalAlign", G.enumValue("h2d.FlowAlign", "Middle"));
        var search = G.component("search-input", right, [SEARCH_HINT]);
        // Adding the count again moves it after the field.
        G.call("h2d.Object", "addChild", right, [count]);
        var box = G.field(search, "input");
        styleSearch(box);
        // Fixed in both directions: the inner `input-box` has `fill-width` and `fill-height` and would take all the
        // room it gets.
        var searchDoms = [G.field(search, "dom"), G.field(box, "dom")];
        G.call("domkit.Properties", "initStyle", searchDoms[1], ["fill-width", false]);
        G.call("domkit.Properties", "initStyle", searchDoms[1], ["fill-height", false]);
        sizeSearch(searchDoms, G.field(box, "input"), SEARCH_WIDTH, SEARCH_HEIGHT);
        fitSearch(back, searchDoms, G.field(box, "input"), filter, count);

        if (query != "") {
            G.call("ui.comp.SearchInput", "set_text", search, [query]);
        }

        var shown = missingOnly ? SnapshotText.missing(groups) : groups;

        // The character list's scrolling (`character-select-screen .characters`, with the game's scrollbar);
        // inline styles replace its width, height and margins. Its spacing doesn't matter with one child.
        var scroll = G.component("flow", content, [], "characters window-scrollable");
        var dom = G.field(scroll, "dom");
        G.call("domkit.Properties", "initStyle", dom, ["min-width", CONTENT_WIDTH]);
        G.call("domkit.Properties", "initStyle", dom, ["height", LIST_HEIGHT]);

        for (side in ["margin-left", "margin-right", "margin-top", "margin-bottom"]) {
            G.call("domkit.Properties", "initStyle", dom, [side, 0]);
        }

        fitList(back, dom, [title, status]);
        var list = flow(scroll, "Vertical", GROUP_GAP);
        G.call("h2d.Flow", "set_minWidth", list, [LIST_ROW_WIDTH]);
        fillList(list, shown, missingOnly);
        // Only the rows are rebuilt while typing, so the search field keeps its focus.
        G.set(G.field(search, "input"), "onChange", () -> {
            query = G.text(G.call("ui.comp.SearchInput", "get_text", search));
            unmark();
            G.call("h2d.Flow", "removeChildren", list);
            fillList(list, shown, missingOnly);
        });
    }

    // The groups of a list and their entries that match the search; a group's count is that of all its entries.
    function fillList(list:Dynamic, shown:Array<ProgressGroup>, missingOnly:Bool):Void {
        if (shown.length == 0) {
            text(list, escape(NOTHING_MISSING), TEXT_COLOR, SMALL_FONT);

            return;
        }

        var found = false;

        for (group in shown) {
            var entries = SnapshotText.searchEntries(group, query, plainName);

            if (entries.length == 0) {
                continue;
            }

            found = true;
            var block = flow(list, "Vertical", ENTRY_GAP);

            if (group.title != "") {
                // A heading on a light band, so it stands apart from its entries. Game names keep their
                // `[ref]`s, which the game resolves (e.g. a region's name).
                // A skill's heading is a UI element, which can hold the skill's tooltip.
                var heading = group.skill != null ? element(block, "Stack", 0) : flow(block, "Stack");
                G.call("h2d.Flow", "set_minWidth", heading, [LIST_ROW_WIDTH]);
                G.call("h2d.Flow", "set_backgroundTile", heading, [G.staticCall("h2d.Tile", "fromColor", [MUTED_COLOR, 1, 1, BAND_ALPHA])]);
                pad(heading, BAND_PADDING_X, BAND_PADDING_Y);
                text(heading, gameText(group.title), TEXT_COLOR, HEADING_FONT);

                if (group.skill != null) {
                    skillTip(heading, group.skill, []);
                }

                var got = Lambda.count(group.entries, e -> e.done);
                var count = missingOnly ? group.entries.length + " missing" : got + "/" + group.entries.length;
                right(heading, text(heading, escape(count), TEXT_COLOR, SMALL_FONT));
            }

            // The name indented under its heading, the status on the right: a dot in the bar color when done;
            // when missing a hollow dot, the name lighter and in the game's italic. A click copies the name.
            for (e in entries) {
                var row = element(block, "Stack", 0);
                G.call("h2d.Flow", "set_minWidth", row, [LIST_ROW_WIDTH]);
                pad(row, BAND_PADDING_X, 0);
                G.call("h2d.Flow", "set_paddingLeft", row, [ENTRY_INDENT]);
                var name = text(row, gameText(e.name), e.done ? TEXT_COLOR : MISSING_COLOR, e.done ? SMALL_FONT : MISSING_FONT);
                G.call("h2d.Text", "set_maxWidth", name, [LIST_ROW_WIDTH - ENTRY_INDENT - 2 * BAND_PADDING_X - ENTRY_MARK_WIDTH]);
                // A missing entry's icon (the recipe item that teaches it) sits left of its dot.
                var dot = e.done ? "●" : e.mark != null ? escape(e.mark) : e.icon == null ? "○" : '<img src="/item/' + escape(e.icon) + '"/> ○';

                if (e.mastery != null) {
                    masteryTip(row, group.skill, e.mastery);
                } else if (e.pet != null) {
                    petTip(row, e.pet);
                } else if (e.tipSkill != null) {
                    skillTip(row, e.tipSkill, e.tip == null ? [] : e.tip);
                } else if (e.item != null) {
                    itemTip(row, e.item, e.tip == null ? [] : e.tip);
                } else if (!e.done && e.tip != null) {
                    tip(row, e.name, e.tip);
                }

                var color = e.done ? BAR_COLOR : MISSING_COLOR;
                var mark = text(row, dot, color, SMALL_FONT);
                right(row, mark);
                var state = {row: row, mark: mark, dot: dot, color: color};
                G.call("ui.UIElement", "set_onClick", row, [() -> copyName(state, e.name)]);
            }
        }

        if (!found) {
            text(list, escape(NOTHING_FOUND), TEXT_COLOR, SMALL_FONT);
        }
    }

    // The text the game shows for a game name (`formatTextToFmt` resolves `[ref]`s), as plain text.
    function plainName(name:String):String {
        var plain = plainNames.get(name);

        if (plain == null) {
            try {
                plain = SnapshotText.plain(G.text(G.staticCall("ui.BaseUI", "formatTextToFmt", [name, null])));
            } catch (e:Dynamic) {
                Log.once("plain name", "stats panel plain name: " + Std.string(e));
                plain = SnapshotText.plain(name);
            }

            plainNames.set(name, plain);
        }

        return plain;
    }

    // Copies the entry's name as the game shows it (`formatTextToFmt` resolves `[ref]`s) and marks the row.
    function copyName(state:CopiedRow, name:String):Void {
        var row = state.row;

        try {
            G.staticCall("hxd.System", "setClipboardText", [plainName(name)]);

            unmark();
            copied = state;
            G.call("h2d.Flow", "set_backgroundTile", row, [G.staticCall("h2d.Tile", "fromColor", [BAR_COLOR, 1, 1, COPIED_ALPHA])]);
            setText(state.mark, COPIED_MARK, TEXT_COLOR);
            // `set_backgroundTile` creates the band as the flow's `background` object.
            var band = G.field(row, "background");
            // `waitUntil` runs the function every frame until it returns true.
            copies++;
            var copy = copies;
            var start = haxe.Timer.stamp();
            G.call("ui.UIElement", "waitUntil", row, [
                (_:Float) -> {
                    if (copy != copies) {
                        return true;
                    }

                    var t = haxe.Timer.stamp() - start;

                    if (t >= COPIED_SECONDS + COPIED_FADE_OUT) {
                        unmark();

                        return true;
                    }

                    var alpha = SnapshotText.fade(t, COPIED_SECONDS, COPIED_FADE_OUT);
                    G.set(band, "alpha", alpha);
                    G.set(state.mark, "alpha", alpha);

                    return false;
                }
            ]);
        } catch (e:Dynamic) {
            Log.once("copy name", "stats panel copy name: " + Std.string(e));
        }
    }

    // Removes the band and puts the dot back.
    function unmark():Void {
        if (copied != null) {
            G.call("h2d.Flow", "set_backgroundTile", copied.row, [null]);
            setText(copied.mark, copied.dot, copied.color);
            G.set(copied.mark, "alpha", 1.0);
            copied = null;
        }
    }

    // One chip of the list's filter switch; clicking an inactive one calls `onSwitch`.
    function chip(parent:Dynamic, label:String, active:Bool, onSwitch:Void->Void):Void {
        var c = element(parent, "Horizontal", 0);
        G.call("h2d.Flow", "set_backgroundTile", c, [G.staticCall("h2d.Tile", "fromColor", [MUTED_COLOR, 1, 1, active ? CHIP_ACTIVE_ALPHA : BAND_ALPHA])]);
        pad(c, CHIP_PADDING_X, CHIP_PADDING_Y);
        text(c, escape(label), active ? TEXT_COLOR : MUTED_COLOR, SMALL_FONT);

        if (!active) {
            G.call("ui.UIElement", "set_onClick", c, [onSwitch]);
        }
    }

    // Left and right padding `x`, top and bottom padding `y`.
    static function pad(f:Dynamic, x:Int, y:Int):Void {
        G.call("h2d.Flow", "set_paddingLeft", f, [x]);
        G.call("h2d.Flow", "set_paddingRight", f, [x]);
        G.call("h2d.Flow", "set_paddingTop", f, [y]);
        G.call("h2d.Flow", "set_paddingBottom", f, [y]);
    }

    // The search field's icon and texts (`search-input input-box` in `components.less`), sized for its height.
    function styleSearch(box:Dynamic):Void {
        for (i in 0...G.integer(G.call("h2d.Object", "get_numChildren", box))) {
            var dom = G.field(G.call("h2d.Object", "getChildAt", box, [i]), "dom");

            if (dom != null && G.call("domkit.Properties", "hasClass", dom, ["icon"]) == true) {
                for (property in ["width", "height"]) {
                    G.call("domkit.Properties", "initStyle", dom, [property, SEARCH_ICON_SIZE]);
                }

                G.call("domkit.Properties", "initStyle", dom, ["offset-x", SEARCH_ICON_X]);
            }
        }

        var inputDom = G.field(G.field(box, "input"), "dom");
        G.call("domkit.Properties", "initStyle", inputDom, ["offset-x", SEARCH_TEXT_X]);
        G.call("domkit.Properties", "addClass", inputDom, [SEARCH_FONT]);
        var hint = G.field(box, "inputHint");
        G.call("domkit.Properties", "initStyle", G.field(hint, "dom"), ["x", SEARCH_TEXT_X]);
        G.call("h2d.Object", "setScale", hint, [SEARCH_HINT_SCALE]);
    }

    // The search field `width` wide and `height` high: the `search-input` and its `input-box`. The typed text
    // scrolls inside it (`h2d.TextInput.inputWidth`) instead of running out of it.
    static function sizeSearch(doms:Array<Dynamic>, textInput:Dynamic, width:Int, height:Int):Void {
        G.set(textInput, "inputWidth", width - SEARCH_TEXT_X - SEARCH_TEXT_RIGHT);

        for (dom in doms) {
            for (property in ["width", "min-width", "max-width"]) {
                G.call("domkit.Properties", "initStyle", dom, [property, width]);
            }

            for (property in ["height", "min-height", "max-height"]) {
                G.call("domkit.Properties", "initStyle", dom, [property, height]);
            }
        }
    }

    // Makes the search field as high as the `filter` chips and narrows it to the room between them and the `count`.
    // Done at once, and again in the next frame, when the game's CSS has sized both; `ticker` runs that.
    function fitSearch(ticker:Dynamic, doms:Array<Dynamic>, textInput:Dynamic, filter:Dynamic, count:Dynamic):Void {
        var fit = () -> {
            var filterWidth = G.integer(G.call("h2d.Flow", "get_outerWidth", filter), -1);
            var filterHeight = G.integer(G.call("h2d.Flow", "get_outerHeight", filter), -1);
            var countWidth = G.integer(G.call("h2d.Text", "get_textWidth", count), -1);

            if (filterWidth <= 0 || filterHeight <= 0 || countWidth <= 0) {
                return;
            }

            var room = LIST_ROW_WIDTH - BAND_PADDING_X - filterWidth - countWidth - 2 * SEARCH_GAP;
            sizeSearch(doms, textInput, Std.int(Math.max(MIN_SEARCH_WIDTH, Math.min(SEARCH_WIDTH, room))), filterHeight);
        };

        try {
            fit();
            G.call("ui.UIElement", "waitUntil", ticker, [
                (_:Float) -> {
                    fit();

                    return true;
                }
            ]);
        } catch (e:Dynamic) {
            Log.once("search fit", "stats panel search fit: " + Std.string(e));
        }
    }

    // Sets the list's height so the list view is as high as the card it replaced: the card's height less the
    // content's top padding, the rows `above` the list and the gaps between the three. Only those rows are
    // measured, never the scrolling list. Done at once, and again in the next frame, when the game's CSS has sized
    // the title and the chips; `ticker` (a `ui.UIElement`, which `waitUntil` needs) runs that.
    function fitList(ticker:Dynamic, dom:Dynamic, above:Array<Dynamic>):Void {
        if (cardHeight == null) {
            return;
        }

        var target:Float = cardHeight;
        var fit = () -> {
            var rows = 0.0;

            for (row in above) {
                var h = outerHeight(row);

                if (h == null) {
                    return;
                }

                rows += h;
            }

            var height = Math.max(MIN_LIST_HEIGHT, Math.round(target - TOP_PADDING - rows - above.length * SECTION_GAP));
            G.call("domkit.Properties", "initStyle", dom, ["height", height]);
        };
        fit();
        // `waitUntil` runs the function every frame until it returns true. Without it the list keeps the first
        // height.
        try {
            G.call("ui.UIElement", "waitUntil", ticker, [
                (_:Float) -> {
                    fit();

                    return true;
                }
            ]);
        } catch (e:Dynamic) {
            Log.once("list fit", "stats panel list fit: " + Std.string(e));
        }
    }

    // Keeps the height of the card on screen, which the game has laid out.
    function rememberCard():Void {
        if (!showingCard) {
            return;
        }

        lastCardHeight = outerHeight(content);

        if (showingCharacter && lastCardHeight != null) {
            characterHeight = lastCardHeight;
        }
    }

    // A flow's laid-out height (`h2d.Flow.outerHeight`, which reflows first), null when it can't be read.
    static function outerHeight(flow:Dynamic):Null<Float> {
        try {
            var h = G.integer(G.call("h2d.Flow", "get_outerHeight", flow), -1);

            return h < 0 ? null : h;
        } catch (e:Dynamic) {
            Log.once("list height", "stats panel list height: " + Std.string(e));

            return null;
        }
    }

    /// Hides the card, e.g. while no character is selected.
    public function hide():Void {
        G.call("h2d.Object", "set_visible", panel, [false]);
    }

    function clear():Void {
        copied = null;
        G.call("h2d.Flow", "removeChildren", content);
        G.call("h2d.Object", "set_visible", panel, [true]);
    }

    // A label with its value on the right. `interactive` makes it a UI element, which can hold a tooltip.
    function row(parent:Dynamic, label:String, value:String, valueColor = TEXT_COLOR, valueFont = SMALL_FONT, interactive = false):Dynamic {
        var line = interactive ? element(parent, "Stack", 0) : flow(parent, "Stack");
        G.call("h2d.Flow", "set_minWidth", line, [CONTENT_WIDTH]);
        text(line, escape(label), TEXT_COLOR, SMALL_FONT);
        var right = text(line, escape(value), valueColor, valueFont);
        G.set(G.call("h2d.Flow", "getProperties", line, [right]), "horizontalAlign", G.enumValue("h2d.FlowAlign", "Right"));

        return line;
    }

    // A thin line (unless it is the first section), a heading in the serif of window titles and the flow
    // for the section's lines.
    function section(title:String, divided = true):Dynamic {
        if (divided) {
            divider();
        }

        var lines = flow(content, "Vertical", LINE_GAP);
        text(lines, escape(title), MUTED_COLOR, HEADING_FONT);

        return lines;
    }

    function divider():Void {
        var divider = flow(content, "Horizontal");
        G.call("h2d.Flow", "set_minWidth", divider, [CONTENT_WIDTH]);
        G.call("h2d.Flow", "set_minHeight", divider, [1]);
        G.call("h2d.Flow", "set_maxWidth", divider, [CONTENT_WIDTH]);
        G.call("h2d.Flow", "set_backgroundTile", divider, [G.staticCall("h2d.Tile", "fromColor", [MUTED_COLOR, 1, 1, DIVIDER_ALPHA])]);
    }

    // One wrapping row of currencies, as the game's currency bar: the item's icon (`BaseUI.loadTextIcon`,
    // `/item/<id>`) with its amount; hovering shows the game's tooltip of the item with earned and spent.
    function currencies(parent:Dynamic, list:Array<StatsCurrency>):Void {
        var row = flow(parent, "Horizontal", 0);
        G.call("h2d.Flow", "set_multiline", row, [true]);
        G.call("h2d.Flow", "set_maxWidth", row, [CONTENT_WIDTH]);
        G.call("h2d.Flow", "set_verticalSpacing", row, [LINE_GAP]);

        for (c in list) {
            var cell = element(row, "Horizontal", 0);
            G.call("h2d.Flow", "set_minWidth", cell, [CURRENCY_WIDTH]);
            text(cell, '<img src="/item/' + escape(c.id) + '"/> ' + escape(c.amount), TEXT_COLOR, LARGE_FONT);

            itemTip(cell, c.id, c.tip);
        }
    }

    // A label and the game's progress bar (`base-gauge`), which writes "value/total" into the bar.
    function bars(parent:Dynamic, list:Array<StatsBar>, onOpen:StatsBar->Void):Void {
        var group = flow(parent, "Vertical", LINE_GAP);

        for (b in list) {
            // The whole row opens the list, and "›" at its end shows it leads somewhere; hovering explains
            // what the bar counts.
            var line = element(group, "Horizontal", 0);
            G.call("h2d.Flow", "set_verticalAlign", line, [G.enumValue("h2d.FlowAlign", "Middle")]);
            tip(line, b.label, [b.help, LIST_HINT]);
            G.call("ui.UIElement", "set_onClick", line, [() -> onOpen(b)]);
            var label = flow(line, "Horizontal", 0);
            G.call("h2d.Flow", "set_minWidth", label, [LABEL_WIDTH]);
            text(label, escape(b.label), TEXT_COLOR, SMALL_FONT);
            var gauge = G.component("base-gauge", line, []);
            var dom = G.field(gauge, "dom");
            G.call("domkit.Properties", "initStyle", dom, ["bar-width", BAR_WIDTH]);
            G.call("domkit.Properties", "initStyle", dom, ["bar-height", BAR_HEIGHT]);
            G.call("domkit.Properties", "initStyle", dom, ["color", BAR_COLOR]);
            G.call("ui.comp.BaseGauge", "set_max", gauge, [(b.total : Float)]);
            G.call("ui.comp.BaseGauge", "set_value", gauge, [(b.value : Float)]);
            var more = flow(line, "Horizontal", 0);
            G.call("h2d.Flow", "set_paddingLeft", more, [MORE_GAP]);
            text(more, "›", MUTED_COLOR, LARGE_FONT);
        }
    }

    // Puts `child` at the right edge of the stack flow `row`.
    static function right(row:Dynamic, child:Dynamic):Void {
        G.set(G.call("h2d.Flow", "getProperties", row, [child]), "horizontalAlign", G.enumValue("h2d.FlowAlign", "Right"));
    }

    // Game data text for `ui.comp.FmtText` as the game passes it: its tags (`<activity>…</activity>`) and
    // `[ref]`s are markup the text resolves, as in the game's own windows.
    static function gameText(s:String):String {
        return s;
    }

    // A game `text` with one of the game's font classes.
    function text(parent:Dynamic, markup:String, color:Int, font:String):Dynamic {
        var t = G.component("text", parent, [""], font);
        setText(t, markup, color);

        return t;
    }

    function setText(t:Dynamic, markup:String, color:Int):Void {
        G.call("h2d.Text", "set_textColor", t, [color]);
        G.call(G.typeName(t), "set_text", t, [markup]);
    }

    function tip(element:Dynamic, title:String, lines:Array<String>):Void {
        G.call("ui.UIElement", "setDefaultTip", element, [escape(title), [for (l in lines) escape(l)].join("<br/>")]);
    }

    // The game's item tooltip, as the inventory's currency tab shows it (`CurrencyListItem`: `new TipItem(item,
    // null, null, null)`), with `extra` at the end of its body (`tip-body`, whose CSS colors the text). The
    // tooltip is built when the mouse comes over the element; its content exists once it is constructed. When
    // the game can't build it, a plain tooltip with the item's name and `extra` takes its place.
    function itemTip(cell:Dynamic, id:String, extra:Array<String>):Void {
        var item = G.call("haxe.ds.StringMap", "get", G.field(G.staticField("Data", "item"), "byId"), [id]);

        if (item == null) {
            return;
        }

        var markup = [for (l in extra) escape(l)].join("<br/>");
        G.call("ui.UIElement", "set_getTip", cell, [
            () -> {
                // This runs in the game's tooltip code; `showTipInternal` shows nothing for null.
                try {
                    var tip = withoutHeroParts(item, () -> G.create("ui.TipItem", [item, null, null, null]));

                    if (markup != "") {
                        var body = findByClass(tip, "tip-body");
                        G.component("text", body != null ? body : tip, [markup]);
                    }

                    return tip;
                } catch (e:Dynamic) {
                    Log.once("item tip", "stats panel item tooltip: " + Std.string(e));

                    return simpleTip(G.field(G.field(item, "texts"), "name"), id, markup);
                }
            }
        ]);
    }

    // The game's skill tooltip at rank 1, as the character window's skill descriptor shows it (a `TipSkill`),
    // built by `Tooltip.fromSkill` without a unit or skill instance, with `extra` at the end of its body. A plain
    // tooltip with the skill's name and `extra` takes its place when the game can't build it.
    function skillTip(element:Dynamic, id:String, extra:Array<String>):Void {
        var skill = gameSkill(id);

        if (skill == null) {
            return;
        }

        var markup = [for (l in extra) escape(l)].join("<br/>");
        G.call("ui.UIElement", "set_getTip", element, [
            () -> {
                try {
                    var tip = G.staticCall("ui.Tooltip", "fromSkill", [{inf: skill, rank: 1}, null, null]);

                    if (markup != "") {
                        var body = findByClass(tip, "tip-body");
                        G.component("text", body != null ? body : tip, [markup]);
                    }

                    return tip;
                } catch (e:Dynamic) {
                    Log.once("skill tip", "stats panel skill tooltip: " + Std.string(e));

                    return simpleTip(G.field(G.field(skill, "texts"), "name"), id, markup);
                }
            }
        ]);
    }

    // The game's mastery tooltip, as the character window's mastery icons build it (`HeroSkillDescriptor`): its
    // name, the text of `HText.skillMastery` for the skill without an instance, its icon and the "Mastery" type
    // line. The toggle key the game adds there is left out.
    function masteryTip(element:Dynamic, skillId:String, id:String):Void {
        var skill = gameSkill(skillId);
        var mastery = Lambda.find(G.elements(G.field(skill, "mastery")), m -> G.text(G.field(m, "id")) == id);

        if (mastery == null) {
            return;
        }

        var name = G.field(G.field(mastery, "text"), "name");
        G.call("ui.UIElement", "set_getTip", element, [
            () -> {
                try {
                    var desc = G.staticCall("HText", "skillMastery", [{inf: skill}, id, null, null]);
                    var tip = G.create("ui.SimpleTip", [name, desc, null]);
                    G.call("ui.SimpleTip", "setIcon", tip, [G.staticCall("lib.ExtensionsUI", "toTile", [G.field(mastery, "gfx")])]);
                    G.call("ui.SimpleTip", "setType", tip, [G.staticCall("HText", "itemTypeById", ["Mastery", null, null])]);

                    return tip;
                } catch (e:Dynamic) {
                    Log.once("mastery tip", "stats panel mastery tooltip: " + Std.string(e));

                    return simpleTip(name, id, "");
                }
            }
        ]);
    }

    // A pet's tooltip with what the collection window's preview shows for an owned pet
    // (`CollectionUI`): its portrait, its name (`HText.unit` without a kind) and its description
    // (`HText.unit` with `Desc`). The game has no tooltip of its own for pets.
    function petTip(element:Dynamic, id:String):Void {
        var unit = G.call("haxe.ds.StringMap", "get", G.field(G.staticField("Data", "unit"), "byId"), [id]);

        if (unit == null) {
            return;
        }

        G.call("ui.UIElement", "set_getTip", element, [
            () -> {
                try {
                    var name = G.staticCall("HText", "unit", [unit, null]);
                    var desc = G.staticCall("HText", "unit", [unit, G.enumValue("ETextKind", "Desc")]);
                    var tip = G.create("ui.SimpleTip", [name, desc == null ? "" : desc, null]);
                    G.call("ui.SimpleTip", "setIcon", tip, [G.staticCall("lib.ExtensionsUI", "toTile", [G.field(unit, "gfx")])]);

                    return tip;
                } catch (e:Dynamic) {
                    Log.once("pet tip", "stats panel pet tooltip: " + Std.string(e));

                    return simpleTip(G.field(G.field(unit, "texts"), "name"), id, "");
                }
            }
        ]);
    }

    static function gameSkill(id:String):Dynamic {
        return G.call("haxe.ds.StringMap", "get", G.field(G.staticField("Data", "skill"), "byId"), [id]);
    }

    // A plain game tooltip titled with the game name `name` (its id when it has none), null when even that fails.
    function simpleTip(name:Dynamic, id:String, markup:String):Dynamic {
        try {
            return G.create("ui.SimpleTip", [Std.isOfType(name, String) ? name : escape(id), markup, null]);
        } catch (e:Dynamic) {
            return null;
        }
    }

    // `TipItem.init` reads the hero without a null check for each of the item's `aptitudes`
    // (`myHero.inf.props.aptitudes`) and for the item counts of `props.completable` (e.g. 5 Motes make a
    // Fragment). The character screen has no hero, so both are emptied while `build` runs and put back after.
    static function withoutHeroParts(item:Dynamic, build:() -> Dynamic):Dynamic {
        var aptitudes = G.field(item, "aptitudes");
        var props = G.field(item, "props");
        var completable = G.field(props, "completable");
        G.set(item, "aptitudes", G.gameArray([]));
        G.set(props, "completable", null);
        var result:Dynamic = null;

        try {
            result = build();
        } catch (e:Dynamic) {
            G.set(item, "aptitudes", aptitudes);
            G.set(props, "completable", completable);
            throw e;
        }

        G.set(item, "aptitudes", aptitudes);
        G.set(props, "completable", completable);

        return result;
    }

    // The first object below `root` whose domkit node has `className`.
    static function findByClass(root:Dynamic, className:String):Dynamic {
        for (child in G.elements(G.field(root, "children"))) {
            var dom = G.field(child, "dom");

            if (dom != null && G.call("domkit.Properties", "hasClass", dom, [className]) == true) {
                return child;
            }

            var found = findByClass(child, className);

            if (found != null) {
                return found;
            }
        }

        return null;
    }

    // A `ui.UIElement`, a flow that can have a tooltip.
    static function element(parent:Dynamic, layout:String, spacing:Int):Dynamic {
        return arrange(G.component("element", parent, []), layout, spacing);
    }

    static function flow(parent:Dynamic, layout:String, spacing:Int = 0):Dynamic {
        return arrange(G.component("flow", parent, []), layout, spacing);
    }

    static function arrange(f:Dynamic, layout:String, spacing:Int):Dynamic {
        G.call("h2d.Flow", "set_layout", f, [G.enumValue("h2d.FlowLayout", layout)]);

        if (layout == "Vertical") {
            G.call("h2d.Flow", "set_verticalSpacing", f, [spacing]);
        } else if (layout == "Horizontal") {
            G.call("h2d.Flow", "set_horizontalSpacing", f, [spacing]);
        }

        return f;
    }
}
