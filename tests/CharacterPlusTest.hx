import characterplus.CharacterData;
import characterplus.BadgeTheme;
import characterplus.DataFile;
import characterplus.Settings;
import characterplus.TagColors;
import characterplus.Version;
import sys.FileSystem;
import sys.io.File;

class CharacterPlusTest {
    static inline var TMP = "build/test-tmp";
    // `Account_MaxCharacters` the number keys were built for.
    static inline var KNOWN_CHARACTER_LIMIT = 8;

    static var failures = 0;

    static function main():Void {
        version();
        info();
        sorting();
        filtering();
        manualOrder();
        json();
        file();
        tagColors();
        settings();
        characterLimit();

        if (failures > 0) {
            Sys.println(failures + " check(s) failed");
            Sys.exit(1);
        }

        Sys.println("All checks passed");
    }

    static function version():Void {
        check(~/^\d+\.\d+\.\d+$/.match(Version.VERSION), "VERSION is x.y.z");
    }

    static function info():Void {
        var d = new CharacterData();
        d.setAlias("1", "  Main tank ");
        d.setTag("1", "TANK", 0x12345678);
        check(d.get("1").alias == "Main tank", "alias trimmed");
        check(d.get("1").tagColor == 0x345678, "tag color is RGB");
        d.setTag("1", " ", 0xFF0000);
        check(d.get("1").tag == null && d.get("1").tagColor == null, "empty tag removes tag and color");
        d.setAlias("1", "");
        check(d.toJson().indexOf("\"1\"") < 0, "character without data is not stored");
        check(d.get("2").alias == null, "unknown character is empty");
        check(throws(() -> d.setAlias("12.5", "x")), "non-integer id refused");
        check(CharacterData.validId("-9223372036854775808"), "negative I64 id accepted");
        d.setTag("1", "dps", 0);
        d.setTag("2", "DPS", 0);
        d.setTag("3", "Heal", 0);
        check(d.tags(["1", "2", "3"]).join(",").toLowerCase() == "dps,heal", "tags distinct and A-Z, case-insensitive");
        d.setTag("10", "Dps", 0);
        check(d.tags(["1", "2", "3", "10"]).indexOf("dps") >= 0, "oldest character's spelling of a shared tag");
        check(d.tags(["1", "2"]).join(",").toLowerCase() == "dps", "tags only of present characters");
        var ordered = new CharacterData();
        ordered.setTag("100", "Alt", 0);
        ordered.setTag("20", "ALT", 0);
        ordered.setTag("3", "alt", 0);
        check(ordered.tags(["100", "20", "3"]).join(",") == "alt", "lowest heroID wins, compared as a number");
    }

    static function sorting():Void {
        var d = new CharacterData();
        d.setTag("2", "heal", 0);
        d.setTag("3", "Dps", 0);
        var list = entries();
        d.sort = Manual;
        check(ids(d.arrange(list)) == "1,2,3,4", "manual without order keeps game order");
        d.sort = Name;
        check(ids(d.arrange(list)) == "3,1,4,2", "name A-Z, case-insensitive");
        d.sort = Kind;
        check(ids(d.arrange(list)) == "2,4,1,3", "class A-Z, ties in game order");
        d.sort = Level;
        check(ids(d.arrange(list)) == "4,1,3,2", "level high to low, ties in game order");
        d.sort = Tag;
        check(ids(d.arrange(list)) == "3,2,1,4", "tagged A-Z first, untagged after in game order");
        d.setAlias("4", "alpha");
        d.setAlias("1", "Beta");
        d.sort = Alias;
        check(ids(d.arrange(list)) == "4,1,2,3", "alias A-Z first, without alias after in game order");
        check(SortMode.parse("alias") == Alias, "alias sort mode parses");
    }

    static function filtering():Void {
        var d = new CharacterData();
        d.setTag("2", "Alt", 0);
        d.setTag("4", "alt", 0);
        d.filterTag = "ALT";
        check(ids(d.arrange(entries())) == "2,4", "filter by tag, case-insensitive");
        d.filterTag = "gone";
        check(ids(d.arrange(entries())) == "1,2,3,4", "filter on a tag nobody has shows all");
    }

    static function manualOrder():Void {
        var d = new CharacterData();
        var list = entries();
        d.move(d.arrange(list), "3", -2);
        check(ids(d.arrange(list)) == "3,1,2,4", "move up two");
        d.move(d.arrange(list), "3", 10);
        check(ids(d.arrange(list)) == "1,2,4,3", "move past the end stops at the end");
        d.setTag("1", "x", 0);
        d.setTag("3", "x", 0);
        d.filterTag = "x";
        d.move(d.arrange(list), "3", -1);
        d.filterTag = null;
        check(ids(d.arrange(list)) == "3,2,4,1", "move in a filtered list keeps hidden characters in place");
        check(d.hasManualOrder(), "manual order stored after a move");
        var added = list.concat([{id: "9", name: "New", kind: "a", level: 1}]);
        check(ids(d.arrange(added)) == "3,2,4,1,9", "new character goes to the end");
        d.resetOrder();
        d.filterTag = null;
        d.sort = Manual;
        check(!d.hasManualOrder() && ids(d.arrange(list)) == "1,2,3,4", "reset manual order gives the game's order");
        check(new CharacterData().hasManualOrder() == false, "no manual order at first");
    }

    static function json():Void {
        var d = new CharacterData();
        d.sort = Level;
        d.filterTag = "alt";
        d.setAlias("123456789012345678", "Main");
        d.setTag("123456789012345678", "TANK", 0xFF8800);
        d.setAlias("5", "second");
        d.move(d.arrange(entries()), "2", 1);
        var back = CharacterData.fromJson(d.toJson());
        check(back.toJson() == d.toJson(), "json round trip");
        check(back.get("123456789012345678").alias == "Main", "long id kept as text");
        check(throws(() -> CharacterData.fromJson('{"version":2,"characters":{}}')), "unknown version refused");
        check(throws(() -> CharacterData.fromJson('{"version":1,"characters":{"abc":{}}}')), "invalid id refused");
        check(throws(() -> CharacterData.fromJson('{"version":1}')), "missing characters refused");
        check(throws(() -> CharacterData.fromJson("{oops")), "broken json refused");
        var loose = CharacterData.fromJson('{"version":1,"sort":"nope","characters":{"1":{"alias":5,"tag":"t","tagColor":"red"}}}');
        check(loose.sort == Manual && loose.get("1").alias == null && loose.get("1").tagColor == null, "wrong field types are dropped");
    }

    static function file():Void {
        if (FileSystem.exists(TMP)) {
            for (f in FileSystem.readDirectory(TMP)) {
                FileSystem.deleteFile(TMP + "/" + f);
            }
        }

        var path = TMP + "/characters.json";
        var errors = [];
        var f = characterFile(path);
        var d = f.load(e -> errors.push(e));
        check(errors.length == 0 && d.get("1").alias == null, "missing file gives empty data");
        d.setAlias("1", "first");
        f.save(d);
        d.setAlias("1", "second");
        f.save(d);
        check(File.getContent(path + ".bak").indexOf("first") > 0, "previous file kept as .bak");
        check(characterFile(path).load(e -> errors.push(e)).get("1").alias == "second", "saved data loads");
        FileSystem.deleteFile(path);
        check(characterFile(path).load(e -> errors.push(e)).get("1").alias == "first", "falls back to .bak");
        File.saveContent(path, "{broken");
        var broken = characterFile(path);
        var shown = broken.load(e -> errors.push(e));
        check(errors.length == 1 && !broken.writable, "unreadable file reported, not writable");
        check(shown.get("1").alias == "first", "unreadable file shown from .bak");
        check(throws(() -> broken.save(new CharacterData())), "unreadable file is not overwritten");
        check(File.getContent(path) == "{broken", "unreadable file unchanged");
        FileSystem.deleteFile(path + ".bak");
        var noBackup = characterFile(path);
        check(noBackup.load(e -> errors.push(e)).get("1").alias == null
            && !noBackup.writable, "unreadable file without .bak gives empty data");
    }

    static function characterFile(path:String):DataFile<CharacterData> {
        return new DataFile(path, CharacterData.fromJson, d -> d.toJson(), () -> new CharacterData());
    }

    static function tagColors():Void {
        check(Lambda.exists(TagColors.PALETTE, c -> c.rgb == TagColors.DEFAULT), "default color is in the palette");
    }

    static function settings():Void {
        var d = new Settings();
        check(d.numberKeys && !d.numberKeysConnect && d.resetSortAndFilter, "defaults: number keys select, no login, sorting reset");
        var s = Settings.parse('{"numberKeysConnect":true,"numberKeys":"yes"}');
        check(s.numberKeysConnect && s.numberKeys, "valid key read, wrong type keeps default");
        check(Settings.incomplete('{"numberKeys":false}'), "missing key detected");
        check(!Settings.incomplete(d.toJson()), "written file is complete");
        check(Settings.parse(s.toJson()).numberKeysConnect, "json round trip");
        var formats:Dynamic = haxe.Json.parse(Settings.formatsJson());
        var keys = [for (c in (formats.configs : Array<Dynamic>)) if (c.key != null) c.key];
        check(keys.join(",") == "numberKeys,numberKeysConnect,resetSortAndFilter,badgeTheme,characterSelectKey,characterSelectConfirm",
            "settings page lists all options");
        check(d.characterSelectKey == 36, "character selection key defaults to Home");
        check(Settings.parse('{"characterSelectKey":116}').characterSelectKey == 116, "character selection key read");
        check(Settings.parse('{"characterSelectKey":0}').characterSelectKey == 0, "character selection key can be unbound");
        check(Settings.parse('{"characterSelectKey":"F5"}').characterSelectKey == 36, "character selection key of wrong type keeps the default");
        check(Settings.parse(d.toJson()).characterSelectKey == 36, "character selection key json round trip");
        check(d.characterSelectConfirm && !Settings.parse('{"characterSelectConfirm":false}').characterSelectConfirm,
            "character selection key asks by default, can leave right away");
        check(d.badgeTheme == "Game", "default badge theme");
        check(Settings.parse('{"badgeTheme":"Soft"}').badgeTheme == "Soft", "known badge theme read");
        check(Settings.parse('{"badgeTheme":"Neon"}').badgeTheme == "Game", "unknown badge theme keeps the default");
        check(Settings.parse('{"badgeTheme":true}').badgeTheme == "Game", "badge theme of wrong type keeps the default");
        check(BadgeThemes.get("Soft").name == "Soft" && BadgeThemes.get("x").name == "Game", "theme lookup with fallback");
    }

    // The game's character limit in the extracted game data (`update_data.py`). Number keys and slot numbers
    // cover the limit up to 9; a change, and above all a limit over 9, needs a look at `NumberKeys`.
    static function characterLimit():Void {
        var path = "../game-files/data/data.cdb";

        if (!FileSystem.exists(path)) {
            Sys.println("SKIP character limit: " + path + " missing");

            return;
        }

        var limit:Null<Int> = null;
        var data:Dynamic = haxe.Json.parse(File.getContent(path));

        for (sheet in (data.sheets : Array<Dynamic>)) {
            if (sheet.name == "constant") {
                for (line in (sheet.lines : Array<Dynamic>)) {
                    if (line.id == "Account_MaxCharacters") {
                        limit = line.v.int;
                    }
                }
            }
        }

        check(limit == KNOWN_CHARACTER_LIMIT,
            "game character limit is still "
            + KNOWN_CHARACTER_LIMIT
            + " (data.cdb: "
            + limit
            + "); check NumberKeys, more than 9 needs other keys");
    }

    static function entries():Array<ListEntry> {
        return [
            {id: "1", name: "Bram", kind: "mage", level: 30},
            {id: "2", name: "zed", kind: "archer", level: 10},
            {id: "3", name: "aria", kind: "rogue", level: 30},
            {id: "4", name: "Cole", kind: "archer", level: 50},
        ];
    }

    static function ids(list:Array<ListEntry>):String {
        return [for (e in list) e.id].join(",");
    }

    static function throws(f:Void->Void):Bool {
        try {
            f();
        } catch (e:Dynamic) {
            return true;
        }

        return false;
    }

    static function check(ok:Bool, name:String):Void {
        if (!ok) {
            failures++;
            Sys.println("FAIL " + name);
        }
    }
}
