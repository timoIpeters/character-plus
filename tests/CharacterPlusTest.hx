import characterplus.CharacterData;
import characterplus.BadgeTheme;
import characterplus.DataFile;
import characterplus.DataRules;
import characterplus.Snapshots;
import characterplus.SnapshotText;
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
        snapshots();
        snapshotText();
        tagColors();
        settings();
        characterLimit();
        dataRules();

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

    static function snapshots():Void {
        var s = new Snapshots();
        s.set("-12345678901234567", sample());
        var back = Snapshots.fromJson(s.toJson());
        var got = back.get("-12345678901234567");
        check(got != null && got.playTime == 7384.5 && got.currencies.get("Gold") == 12345, "snapshot json round trip");
        check(got.currencyStats.get("Gold").spent == 244841 && got.counters.get("Rift_NbCompleted") == 4, "stats and counters round trip");
        check(got.achievementsTotal == 214 && got.jobsTotal == 6 && got.zonesTotal == null, "totals round trip");
        var withDone = sample();
        withDone.achievementsDone = ["EarnGold_1000", "Complete_Rift"];
        check(Snapshots.fromJson(snapshotJson("7", withDone)).get("7").achievementsDone.join(",") == "EarnGold_1000,Complete_Rift", "done ids round trip");
        check(got.zones == null && got.pets == 3, "missing collection value stays null");
        var collected = sample();
        collected.mounts = 2;
        collected.mountsTotal = 95;
        collected.glidersDone = ["Glider_A"];
        var c = Snapshots.fromJson(snapshotJson("8", collected)).get("8");
        check(c.mounts == 2 && c.mountsTotal == 95 && c.gliders == null && c.glidersDone.join(",") == "Glider_A", "mounts and gliders round trip");
        var crafted = sample();
        crafted.recipes = 2;
        crafted.recipesTotal = 291;
        crafted.recipesDone = ["HonedCopperPlate", "Potion_Health"];
        var r = Snapshots.fromJson(snapshotJson("9", crafted)).get("9");
        check(r.recipes == 2
            && r.recipesTotal == 291
            && r.recipesDone.join(",") == "HonedCopperPlate,Potion_Health", "recipes round trip");
        var infused = sample();
        infused.infusions = 1;
        infused.infusionsTotal = 18;
        infused.infusionsDone = ["Infusion_Manfish_Tank"];
        var i = Snapshots.fromJson(snapshotJson("10", infused)).get("10");
        check(i.infusions == 1
            && i.infusionsTotal == 18
            && SnapshotText.done(i, Infusions).join(",") == "Infusion_Manfish_Tank", "infusions round trip");
        check(back.get("1") == null, "unknown character has no snapshot");
        check(throws(() -> s.set("abc", sample())), "non-integer id refused");
        check(throws(() -> Snapshots.fromJson('{"characters":{"1":{"playTime":5}}}')), "snapshot without savedAt refused");
        check(throws(() -> Snapshots.fromJson('{broken')), "broken json refused");
        var loose = Snapshots.fromJson('{"characters":{"1":{"savedAt":1,"playTime":"x","currencies":{"Gold":"a","Nightblood":2},"currencyStats":{"Gold":{"earned":1}}}}}');
        var l = loose.get("1");
        check(l.playTime == null && l.currencies.get("Gold") == null && l.currencies.get("Nightblood") == 2, "fields of the wrong type dropped");
        check(l.currencyStats.get("Gold") == null, "incomplete currency stats dropped");
    }

    static function snapshotText():Void {
        check(SnapshotText.duration(30) == "< 1 min", "duration under a minute");
        check(SnapshotText.duration(45 * 60 + 59) == "45 min", "duration in minutes");
        check(SnapshotText.duration(3 * 3600 + 5 * 60) == "3 h 05 min", "duration in hours");
        check(SnapshotText.duration(250 * 3600) == "250 h 00 min", "long duration stays in hours");
        check(SnapshotText.number(0) == "0" && SnapshotText.number(999) == "999", "small numbers");
        check(SnapshotText.number(1234567) == "1,234,567" && SnapshotText.number(-1000) == "-1,000", "grouped numbers");
        var now = 1764264300 + 2 * 86400 + 600;
        var card = SnapshotText.card(sample(), now);
        check(card.played == "2 h 03 min" && card.onLevel == "1 h 03 min", "exact play time and time on this level");
        var saved = Date.fromTime(1764264300 * 1000.0);
        check(card.lastPlayed == "2 days ago · "
            + ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][saved.getMonth()] + " " + saved.getDate(),
            "last played with how long ago and the date");
        var gold = card.currencies[0];
        check(gold.id == "Gold" && gold.amount == "12,345" && gold.tip.join("|") == "Earned: 245,329|Spent: 244,841",
            "gold earned from its counter, spent from the stats");
        var night = card.currencies[1];
        check(night.id == "Nightblood" && night.amount == "0" && night.tip.join("|") == "Earned: 30|Spent: 30", "zero amount with stats");
        check(card.currencies.length == 2, "currencies without amount or stats left out");
        check(card.bars.length == 1 && card.bars[0].label == "Achievements" && card.bars[0].value == 40 && card.bars[0].total == 214,
            "character achievements against all achievements");
        var learning = sample();
        learning.recipes = 120;
        learning.recipesTotal = 291;
        var recipeBars = SnapshotText.card(learning, now).bars;
        check(recipeBars.length == 2 && recipeBars[1].kind == Recipes && recipeBars[1].label == "Recipes" && recipeBars[1].value == 120
            && recipeBars[1].total == 291,
            "recipes bar after achievements");
        learning.infusions = 3;
        learning.infusionsTotal = 18;
        var infusionBars = SnapshotText.card(learning, now).bars;
        check(infusionBars.length == 3
            && infusionBars[2].kind == Infusions
            && infusionBars[2].label == "Infusions"
            && infusionBars[2].value == 3
            && infusionBars[2].total == 18,
            "infusions bar after recipes");
        var infusionGroups = SnapshotText.groups([
            {id: "Infusion_Manfish_Tank", name: "Life-giving Spring", group: "Nepsids", tipSkill: "Infusion_Manfish_Tank"},
        ], []);
        check(infusionGroups[0].entries[0].tipSkill == "Infusion_Manfish_Tank" && infusionGroups[0].entries[0].mastery == null,
            "entries keep the skill of their tooltip");
        var upcoming = SnapshotText.groups([
            {
                id: "Infusion_Swarowl_Tank",
                name: "Lightning Rod",
                group: "Blackbird",
                tipSkill: "Infusion_Swarowl_Tank",
                tip: [SnapshotText.NOT_YET_AVAILABLE],
                mark: SnapshotText.SOON,
            },
        ], []);
        check(upcoming[0].entries[0].mark == "Soon" && upcoming[0].entries[0].tip.join("|") == "Not yet available in the game.",
            "upcoming entries keep their mark and tooltip line");
        var petGroups = SnapshotText.groups([{id: "Rabbit_Yellow", name: "Buttontail", group: "", pet: "Rabbit_Yellow"}], ["Rabbit_Yellow"]);
        check(petGroups[0].entries[0].pet == "Rabbit_Yellow"
            && petGroups[0].entries[0].done, "pet entries keep their unit for the tooltip");
        check(SnapshotText.recipeTip(true, 4).join("|") == "Source: Recipe item|Recipe: Lv. 4"
            && SnapshotText.recipeTip(false, 6).join("|") == "Source: Automatic|Recipe: Lv. 6",
            "recipe tooltips");
        var noted = SnapshotText.missing(SnapshotText.groups([
            {id: "a", name: "Plate", group: "Blacksmith", icon: "Recipe_Plate", item: "a", tip: ["Source: Recipe item"]},
            {id: "b", name: "Sword", group: "Blacksmith"},
        ], ["b"]));
        check(noted.length == 1
            && noted[0].entries.length == 1
            && noted[0].entries[0].icon == "Recipe_Plate"
            && noted[0].entries[0].item == "a"
            && noted[0].entries[0].tip.join("|") == "Source: Recipe item",
            "missing entries keep their icon, item and tooltip");
        var skillGroups = SnapshotText.groups([
            {id: "m1", name: "Swift", group: "Slash", skill: "Slash"},
            {id: "m2", name: "Heavy", group: "Slash", skill: "Slash"},
            {id: "z", name: "Zone", group: "Region"},
        ], ["m1"]);
        var open = SnapshotText.missing(skillGroups);
        check(skillGroups[0].skill == "Slash"
            && skillGroups[0].entries[0].mastery == "m1"
            && skillGroups[1].skill == null
            && skillGroups[1].entries[0].mastery == null
            && open[0].skill == "Slash"
            && open[0].entries[0].mastery == "m2",
            "mastery groups keep their skill, entries their mastery");
        check(card.bars[0].kind == CharacterAchievements && card.characters == null, "character bar kind, no character count");
        accountCard();
        jobs(now);
        reputation(now);
        var entries:Array<ProgressEntry> = [
            {id: "a", name: "Shore", group: "Meridion"},
            {id: "b", name: "Hills", group: "Enripit"},
            {id: "c", name: "Bay", group: "Meridion"},
        ];
        var grouped = SnapshotText.groups(entries, ["c"]);
        check(grouped.length == 2 && grouped[0].title == "Meridion" && grouped[1].title == "Enripit", "groups in order of first appearance");
        check(grouped[0].entries.length == 2 && !grouped[0].entries[0].done && grouped[0].entries[1].done, "entries marked done by id");
        var open = SnapshotText.missing(SnapshotText.groups(entries, ["b", "c"]));
        check(open.length == 1 && open[0].title == "Meridion" && open[0].total == 2 && open[0].entries.length == 1 && open[0].entries[0].name == "Shore",
            "missing only: done entries and complete groups left out");
        check(SnapshotText.matches("Skylight Tower", "")
            && SnapshotText.matches("Skylight Tower", "tow  SKY")
            && !SnapshotText.matches("Skylight Tower", "sky bay"),
            "search: every word, any order, case ignored");
        var plainName = (name:String) -> name == "[Zone]" ? "Meridion Coast" : name;
        var zones = SnapshotText.groups([
            {id: "a", name: "Shore", group: "[Zone]"},
            {id: "b", name: "Bay", group: "[Zone]"},
        ], []);
        check(SnapshotText.searchEntries(zones[0], "bay", plainName).map(e -> e.name).join("|") == "Bay"
            && SnapshotText.searchEntries(zones[0], "coast", plainName).length == 2
            && SnapshotText.searchEntries(zones[0], "hills", plainName).length == 0,
            "search: matching entries, or all when the shown group title matches");
        check(SnapshotText.plain('<img src="/icon/x"/> <font color="#fff">Sky</font>light &amp;  <b>Tower</b>') == "Skylight & Tower",
            "plain text: tags dropped, entities decoded, spaces collapsed");
        check(SnapshotText.plain("Skylight Tower") == "Skylight Tower", "plain text unchanged without markup");
        check(SnapshotText.fade(0, 1, 0.5) == 1 && SnapshotText.fade(0.9, 1, 0.5) == 1, "fade holds");
        check(SnapshotText.fade(1.25, 1, 0.5) == 0.5 && SnapshotText.fade(3, 1, 0.5) == 0, "fade falls to 0");
        var marked = sample();
        marked.zonesDone = ["z1"];
        marked.mountsDone = ["m1"];
        check(SnapshotText.done(marked, Zones).join(",") == "z1"
            && SnapshotText.done(marked, Mounts).join(",") == "m1"
            && SnapshotText.done(marked, Pets) == null
            && SnapshotText.done(marked, Gliders) == null
            && SnapshotText.done(marked, Recipes) == null,
            "done ids per kind, null when not kept");
        check([for (r in card.rows) r.label + "=" + r.value].join("|") == "Rifts completed=4|Jobs learnt=3/6",
            "counts without total become rows, jobs with their total");
        var ordered = sample();
        ordered.currencyIds = ["Gold", "DemonicSoul", "Nightblood"];
        ordered.currencies.set("DemonicSoul", 0);
        check([for (c in SnapshotText.card(ordered, now).currencies) c.id].join(",") == "Gold,DemonicSoul,Nightblood", "currencies in the saved game order");
        var craft = sample();
        craft.currencyIds = ["Gold", "CraftPoint"];
        craft.currencies.set("CraftPoint", 120);
        craft.counters.set("CraftPoint_TotalEarned", 900);
        craft.counters.set("CraftPoint_TotalSpent", 780);
        var cp = SnapshotText.card(craft, now).currencies[1];
        check(cp.id == "CraftPoint" && cp.amount == "120" && cp.tip.join("|") == "Earned: 900|Spent: 780",
            "craft points with earned and spent from their counters");
        check(Snapshots.fromJson('{"characters":{"1":{"savedAt":1,"currencyIds":["Gold",3,"Nightblood"]}}}')
            .get("1")
            .currencyIds.join(",") == "Gold,Nightblood",
            "currency ids read, wrong entries dropped");
        var unread:Snapshot = {savedAt: 0, currencies: {}, currencyStats: {}, counters: {}};
        unread.currencyStats.set("DemonicSoul", {earned: 5, spent: 0});
        check(SnapshotText.card(unread, 0).currencies[0].amount == "?", "unknown amount with known stats shows ?");
        var bare = SnapshotText.card({savedAt: 0, currencies: {}, currencyStats: {}, counters: {}}, 30);
        check(bare.played == null
            && bare.onLevel == null
            && StringTools.startsWith(bare.lastPlayed, "just now · ")
            && bare.currencies.length == 0
            && bare.rows.length == 0,
            "empty snapshot shows only when it was saved");
        check(SnapshotText.ago(0, 59) == "just now"
            && SnapshotText.ago(0, 300) == "5 min ago"
            && SnapshotText.ago(0, 3 * 3600) == "3 h ago",
            "ago in minutes and hours");
        check(SnapshotText.ago(0, 86400) == "1 day ago" && SnapshotText.ago(0, 12 * 86400) == "12 days ago", "ago in days");
        check(SnapshotText.duration(1234 * 3600 + 300) == "1,234 h 05 min", "long play time grouped");
        var t = 1764264300.0;
        check(SnapshotText.lastPlayed(t, t + 360) == "6 min ago · " + DateTools.format(Date.fromTime(t * 1000), "%H:%M"), "within a day: the time");
        check(StringTools.endsWith(SnapshotText.lastPlayed(t, t + 400 * 86400), ", " + Date.fromTime(t * 1000).getFullYear()), "after a year: with the year");
        var zones = sample();
        zones.zones = 89;
        zones.zonesTotal = 97;
        zones.masteries = 5;
        zones.masteriesTotal = 0;
        var zc = SnapshotText.card(zones, now);
        check([for (x in zc.bars) x.label].join(",") == "Zones,Achievements" && zc.rows[0].label == "Masteries",
            "character bars before account bars, a bar needs a positive total");
    }

    static function jobs(now:Float):Void {
        var craftJobs:Array<CraftJob> = [
            {id: "Blacksmith", name: "Blacksmith", maxLevel: 7},
            {id: "Jeweller", name: "Jeweler", maxLevel: 7},
            {id: "Cook", name: "Cook", maxLevel: null},
            {id: "Enchanter", name: "Enchanter", maxLevel: 7},
        ];
        var s = sample();
        s.jobs = {};
        s.jobs.set("Blacksmith", 4);
        s.jobs.set("Cook", 1);
        s.jobs.set("Enchanter", 9);
        var card = SnapshotText.card(s, now, craftJobs);
        check(card.jobsLearnt == "3/4"
            && [for (j in card.jobs) j.name + "=" + j.level].join(",") == "Blacksmith=Lv. 4/7,Jeweler=null,Cook=Lv. 1,Enchanter=Lv. 9",
            "jobs in game order with level and maximum; no maximum when unknown or exceeded");
        check(SnapshotText.maxJobLevel([1, 6, 4, 6]) == 7
            && SnapshotText.maxJobLevel([]) == null, "max job level one above the highest level-up recipe");
        check(!Lambda.exists(card.rows, r -> r.label == "Jobs learnt"), "jobs section replaces the jobs learnt row");
        var old = SnapshotText.card(sample(), now, craftJobs);
        check(old.jobs.length == 0 && old.jobsLearnt == null && Lambda.exists(old.rows, r -> r.value == "3/6"),
            "snapshot without levels keeps the jobs learnt row");
        var read = Snapshots.fromJson(snapshotJson("7", s)).get("7");
        check(read.jobs.get("Blacksmith") == 4 && read.jobs.get("Cook") == 1, "job levels saved and read");
        check(Snapshots.fromJson(snapshotJson("7", sample())).get("7").jobs == null, "no job levels stay null");
    }

    static function reputation(now:Float):Void {
        var factions:Array<Faction> = [
            {id: "Pilgrims", name: "Pilgrims of Merilam", maxLevel: 11, rewards: [for (i in 1...12) "Pilgrims reward " + i]},
            {id: "Riftstalkers", name: "Riftstalkers Sisterhood", maxLevel: 11, rewards: [for (i in 1...12) "Riftstalkers reward " + i]},
            {id: "Herald", name: "Heralds Assembly", maxLevel: 8, rewards: []},
        ];
        var s = sample();
        s.reputations = {};
        s.reputations.set("Pilgrims", 7);
        s.reputations.set("Herald", 12);
        var card = SnapshotText.card(s, now, [], factions);
        check([for (f in card.reputation)
            f.name + "=" + f.level].join(",") == "Pilgrims of Merilam=Lv. 7/11,Riftstalkers Sisterhood=null,Heralds Assembly=Lv. 8/8",
            "reputation per faction in data order, undiscovered null, level capped at the maximum");
        check(SnapshotText.card(sample(), now, [], factions).reputation.length == 0, "snapshot without reputation has none");
        var pilgrims = card.reputation[0];
        var rift = card.reputation[1];
        var herald = card.reputation[2];
        check(pilgrims.next == "Next: Lv. 8" && pilgrims.reward == "Pilgrims reward 8" && pilgrims.xp == null,
            "next level and its reward, no xp without saved experience");
        check(rift.next == "Next: Lv. 1"
            && rift.reward == "Riftstalkers reward 1"
            && rift.xp == null, "undiscovered faction's next reward is level 1");
        check(herald.next == "Maximum level reached" && herald.reward == null && herald.xp == null, "maximum level has no next reward");
        s.reputationExp = {};
        s.reputationExp.set("Pilgrims", 1200);
        s.reputationExpNeeded = {};
        s.reputationExpNeeded.set("Pilgrims", 3000);
        check(SnapshotText.card(s, now, [], factions).reputation[0].xp == "XP: 1,200/3,000", "experience in the current level");
        check(SnapshotText.card(s, now, []).reputation.length == 0, "no factions, no reputation");
        var read = Snapshots.fromJson(snapshotJson("7", s)).get("7");
        check(read.reputations.get("Pilgrims") == 7 && !read.reputations.exists("Riftstalkers"), "reputation levels saved and read");
        check(read.reputationExp.get("Pilgrims") == 1200
            && read.reputationExpNeeded.get("Pilgrims") == 3000, "reputation experience saved and read");
        check(Snapshots.fromJson(snapshotJson("7", sample())).get("7").reputations == null, "no reputation stays null");
    }

    static function accountCard():Void {
        var older = sample();
        older.savedAt -= 86400;
        older.achievements = 90;
        older.pets = 1;
        older.counters.set("Rift_NbGatesClosed_InOneRift", 9);
        older.currencyIds = ["Gold", "DemonicSoul"];
        older.currencies.set("DemonicSoul", 7);
        var newer = sample();
        newer.counters.set("Rift_NbGatesClosed_InOneRift", 5);
        var account = SnapshotText.account([older, null, newer]);
        check(account.characters == "2 of 3" && account.played == "4 h 06 min" && account.lastPlayed == null,
            "account: characters with stats and summed play time");
        check([for (c in account.currencies) c.id + "=" + c.amount].join(",") == "Gold=24,690,Nightblood=0,DemonicSoul=7",
            "account currencies summed, newest snapshot's order first");
        check(account.currencies[0].tip.join("|") == "Earned: 490,658|Spent: 489,682", "account earned and spent summed");
        check([for (b in account.bars) b.label + "=" + b.value + "/" + b.total].join(",") == "Achievements=103/214"
            && account.bars[0].kind == Achievements,
            "account achievements from the newest snapshot, pets without total as a row");
        check([for (r in account.rows) r.label + "=" + r.value].join("|") == "Pets=3|Rifts completed=8|Most gates in one rift=9|Jobs learnt=6/12",
            "account rows: summed rifts and jobs, best gates");
        check(SnapshotText.newest([older, newer], Achievements) == null, "no list without done ids");
        older.achievementsDone = ["a"];
        check(SnapshotText.newest([older, null, newer], Achievements) == older, "list from the newest snapshot with done ids");
        newer.mounts = 12;
        newer.mountsTotal = 95;
        older.gliders = 4;
        older.glidersTotal = 71;
        newer.gliders = 6;
        newer.glidersTotal = 100;
        var collection = SnapshotText.account([older, newer]);
        check([for (b in collection.bars) b.label + "=" + b.value + "/" + b.total].join(",") == "Achievements=103/214,Mounts=12/95,Gliders=6/100"
            && collection.bars[1].kind == Mounts
            && collection.bars[2].kind == Gliders,
            "account mounts and gliders from the newest snapshot that has them");
        var none = SnapshotText.account([null]);
        check(none.characters == "0 of 1" && none.played == null && none.currencies.length == 0 && none.rows.length == 0, "account without stats");
    }

    static function snapshotJson(id:String, snapshot:Snapshot):String {
        var s = new Snapshots();
        s.set(id, snapshot);

        return s.toJson();
    }

    static function sample():Snapshot {
        var s:Snapshot = {
            savedAt: 1764264300,
            playTime: 7384.5,
            levelReachedAt: 3600,
            currencies: {},
            currencyStats: {},
            counters: {},
            achievements: 103,
            achievementsTotal: 214,
            characterAchievements: 40,
            pets: 3,
            jobsTotal: 6,
        };
        s.currencies.set("Nightblood", 0);
        s.currencies.set("Gold", 12345);
        s.currencyStats.set("Gold", {earned: 0, spent: 244841});
        s.currencyStats.set("Nightblood", {earned: 30, spent: 30});
        s.counters.set("Gold_TotalEarned", 245329);
        s.counters.set("Jobs_NbLearnt", 3);
        s.counters.set("Rift_NbCompleted", 4);
        s.counters.set("Luck_Mount", 2);

        return s;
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
        check(keys.join(",") == "numberKeys,numberKeysConnect,resetSortAndFilter,badgeTheme,statsPanel,characterSelectKey,characterSelectConfirm",
            "settings page lists all options");
        check(d.characterSelectKey == 36, "character selection key defaults to Home");
        check(Settings.parse('{"characterSelectKey":116}').characterSelectKey == 116, "character selection key read");
        check(Settings.parse('{"characterSelectKey":0}').characterSelectKey == 0, "character selection key can be unbound");
        check(Settings.parse('{"characterSelectKey":"F5"}').characterSelectKey == 36, "character selection key of wrong type keeps the default");
        check(Settings.parse(d.toJson()).characterSelectKey == 36, "character selection key json round trip");
        check(d.characterSelectConfirm && !Settings.parse('{"characterSelectConfirm":false}').characterSelectConfirm,
            "character selection key asks by default, can leave right away");
        check(d.statsPanel && !Settings.parse('{"statsPanel":false}').statsPanel, "stats panel on by default, can be turned off");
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

    // The game data rules the mod shares with game code (`DataRules`), against the extracted game data
    // (`update_data.py`). A failure after a game update names the rule to adjust.
    static function dataRules():Void {
        var path = "../game-files/data/data.cdb";

        if (!FileSystem.exists(path)) {
            Sys.println("SKIP data rules: " + path + " missing");

            return;
        }

        var data:Dynamic = haxe.Json.parse(File.getContent(path));
        var sheets = new Map<String, Dynamic>();

        for (sheet in (data.sheets : Array<Dynamic>)) {
            sheets.set(sheet.name, sheet);
        }

        var unitFlags = enumNames(sheets.get("unit"), "flags");
        check(unitFlags.indexOf("NoCollection") == DataRules.NO_COLLECTION_BIT,
            "unit flag NoCollection is bit "
            + DataRules.NO_COLLECTION_BIT
            + " (data.cdb: "
            + unitFlags.indexOf("NoCollection")
            + ")");
        var achTypes = enumNames(sheets.get("ach"), "type");
        check(achTypes.indexOf("Achievement") == DataRules.ACHIEVEMENT_TYPE,
            "achievement type Achievement is "
            + DataRules.ACHIEVEMENT_TYPE
            + " (data.cdb: "
            + achTypes.indexOf("Achievement")
            + ")");
        var zoneTypes = enumNames(sheets.get("zone"), "type");
        check(zoneTypes.indexOf("SubLocation") == DataRules.SUB_LOCATION,
            "zone type SubLocation is "
            + DataRules.SUB_LOCATION
            + " (data.cdb: "
            + zoneTypes.indexOf("SubLocation")
            + ")");
        var itemTypes:Array<Dynamic> = sheets.get("itemType").lines;

        for (id in [DataRules.MOUNT_TYPE, DataRules.GLIDER_TYPE]) {
            check(Lambda.exists(itemTypes, t -> t.id == id
                && t.inherit == DataRules.COLLECTION_INHERIT), "item type " + id + " is a collection type");
        }

        // An upcoming faction's patterns must still drop from no loot table; once one does, the faction is out.
        var items:Array<Dynamic> = sheets.get("item").lines;
        var loot = haxe.Json.stringify(sheets.get("lootTable").lines);

        for (faction in DataRules.UPCOMING_INFUSION_FACTIONS) {
            for (p in items) {
                if (p.type == "InfusionPattern" && p.faction == faction) {
                    check(loot.indexOf('"' + p.id + '"') < 0, "infusion pattern " + p.id + " drops from no loot table yet");
                }
            }
        }

        var units:Array<Dynamic> = sheets.get("unit").lines;
        check(Lambda.exists(units, u -> u.type == DataRules.PET_TYPE), "units of pet type " + DataRules.PET_TYPE + " exist");
        var counters = [for (c in (sheets.get("counter").lines : Array<Dynamic>)) (c.id : String)];

        for (id in DataRules.COUNTERS) {
            check(counters.indexOf(id) >= 0, "counter " + id + " exists");
        }

        var items:Array<Dynamic> = sheets.get("item").lines;

        for (id => c in DataRules.CURRENCY_COUNTERS) {
            var item:Dynamic = Lambda.find(items, i -> i.id == id);
            check(item != null && item.type == DataRules.CURRENCY_TYPE, "item " + id + " is a currency");

            for (counter in [c.earned, c.spent]) {
                check(counter == null || DataRules.COUNTERS.indexOf(counter) >= 0, "currency counter " + counter + " is saved");
            }
        }
    }

    // Value names of an enum or flags column, in order: its type is "<kind>:<name>,<name>,…".
    static function enumNames(sheet:Dynamic, column:String):Array<String> {
        for (c in (sheet.columns : Array<Dynamic>)) {
            if (c.name == column) {
                var type:String = c.typeStr;

                return type.substr(type.indexOf(":") + 1).split(",");
            }
        }

        return [];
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
