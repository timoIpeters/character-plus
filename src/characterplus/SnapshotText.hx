package characterplus;

import characterplus.Snapshots;

/// A currency of the stats card: its item id (for the icon), amount and earned/spent tooltip lines.
typedef StatsCurrency = {
    id:String,
    amount:String,
    tip:Array<String>,
}

/// One entry of a progress list: its game data id, its name (game markup, may hold `[ref]`s the game resolves)
/// and the heading it is listed under.
typedef ProgressEntry = {
    id:String,
    name:String,
    group:String,
    /// While the entry is missing: an item whose icon marks it (e.g. the recipe item that teaches it).
    ?icon:String,
    /// An item whose game tooltip the entry shows (e.g. the item a recipe makes), with `tip` below it.
    ?item:String,
    /// Tooltip lines, below the item's tooltip when there is one.
    ?tip:Array<String>,
    /// The skill a mastery belongs to: its heading shows the skill's game tooltip, the entry the tooltip of
    /// mastery `id`.
    ?skill:String,
    /// A skill whose game tooltip the entry shows (e.g. an infusion).
    ?tipSkill:String,
    /// Text in place of the missing entry's hollow dot, e.g. "Soon".
    ?mark:String,
    /// A pet (its unit id) whose portrait, name and description the entry's tooltip shows.
    ?pet:String,
}

/// A faction with reputation, its highest reputation level (`reputation.maxLevel`) and the reward text of each
/// level from 1 (game markup, may hold `[ref]`s).
typedef Faction = {
    id:String,
    name:String,
    maxLevel:Int,
    rewards:Array<String>,
}

/// A crafting job with the highest level its recipes lead to, null when unknown.
typedef CraftJob = {
    id:String,
    name:String,
    maxLevel:Null<Int>,
}

/// A heading of a progress list with its entries, each marked done or not.
typedef ProgressGroup = {
    title:String,
    /// The skill whose game tooltip the heading shows.
    ?skill:String,
    /// The number of entries of the full group, when `entries` holds only the missing ones.
    ?total:Int,
    entries:Array<{
        name:String,
        done:Bool,
        ?icon:String,
        ?item:String,
        ?tip:Array<String>,
        /// The mastery whose game tooltip the entry shows.
        ?mastery:String,
        /// A skill whose game tooltip the entry shows.
        ?tipSkill:String,
        ?mark:String,
        ?pet:String
    }>,
}

/// The progress bars, by what they count.
enum abstract ProgressKind(String) to String {
    var Zones = "zones";
    var Masteries = "masteries";
    var Achievements = "achievements";
    var CharacterAchievements = "characterAchievements";
    var Pets = "pets";
    var Mounts = "mounts";
    var Gliders = "gliders";
    var Recipes = "recipes";
    var Infusions = "infusions";
}

/// A progress bar of the stats card, with what it counts for its tooltip.
typedef StatsBar = {
    kind:ProgressKind,
    label:String,
    value:Int,
    total:Int,
    help:String,
}

/// A crafting job or reputation faction of the stats card; `level` is "Lv. 4/7", null when not learnt or not
/// discovered.
typedef StatsJob = {
    name:String,
    level:Null<String>,
    /// A faction's tooltip: the next level ("Next: Lv. 8") or that the maximum is reached, the next level's reward
    /// (game markup) and the experience in the current level ("XP: 1,200/3,000"). Each null when unknown.
    ?next:String,
    ?reward:String,
    ?xp:String,
}

/// A label with its value on the right.
typedef StatsRow = {
    label:String,
    value:String,
}

/// One tab of the stats card (account or character), as plain text; the caller escapes it.
typedef StatsCard = {
    /// Characters with stats of all, e.g. "4 of 5"; account only.
    characters:Null<String>,
    /// Play time, e.g. "80 h 12 min", null when unknown.
    played:Null<String>,
    /// Play time since the current level was reached, null when the game didn't record the level-up.
    onLevel:Null<String>,
    /// When it was last played, relative and as a date, e.g. "2 days ago · Nov 26"; character only.
    lastPlayed:Null<String>,
    currencies:Array<StatsCurrency>,
    bars:Array<StatsBar>,
    /// Learnt crafting jobs, e.g. "4/6", and all crafting jobs; character only.
    jobsLearnt:Null<String>,
    jobs:Array<StatsJob>,
    /// Reputation of each faction; character only.
    reputation:Array<StatsJob>,
    rows:Array<StatsRow>,
}

// Each null when unknown.
private typedef CurrencyValues = {
    amount:Null<Int>,
    earned:Null<Int>,
    spent:Null<Int>,
}

/// Texts of the stats card for a `Snapshot`.
class SnapshotText {
    static inline var RIFTS = "Rift_NbCompleted";
    static inline var GATES = "Rift_NbGatesClosed_InOneRift";
    static inline var JOBS = "Jobs_NbLearnt";
    static final MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

    /// Shown for a character without a snapshot.
    public static inline var NO_STATS = "No stats yet. They are saved when you log out with this character.";

    static inline var HELP_ZONES = "Areas this character has explored. An area counts once its name has appeared on screen when you first entered it.";
    static inline var HELP_MASTERIES = "Skill masteries this character has learnt.";
    static inline var HELP_CHARACTER_ACHIEVEMENTS = "Achievements this character has unlocked itself.";
    static inline var HELP_ACHIEVEMENTS = "Achievements unlocked on this account by any character.";
    static inline var HELP_PETS = "Pets in this account's collection.";
    static inline var HELP_MOUNTS = "Mounts in this account's collection.";
    static inline var HELP_GLIDERS = "Gliders in this account's collection.";
    static inline var HELP_RECIPES = "Crafting recipes this character has learnt, of all crafting jobs.";
    /// Tooltip line and mark of an entry the game data has but the game doesn't give out yet.
    public static inline var NOT_YET_AVAILABLE = "Not yet available in the game.";
    public static inline var SOON = "Soon";

    static inline var HELP_INFUSIONS = "Infusions this character has learnt from infusion patterns.";

    /// The character tab for `s`, times relative to `now` (seconds since 1970); `craftJobs` lists the jobs,
    /// `factions` the factions with reputation. Missing values are left out; a count without a total becomes a row.
    public static function card(s:Snapshot, now:Float, ?craftJobs:Array<CraftJob>, ?factions:Array<Faction>):StatsCard {
        var card:StatsCard = {
            characters: null,
            played: s.playTime == null ? null : duration(s.playTime),
            onLevel: s.playTime != null
            && s.levelReachedAt != null
            && s.levelReachedAt <= s.playTime ? duration(s.playTime - s.levelReachedAt) : null,
            lastPlayed: lastPlayed(s.savedAt, now),
            currencies: [],
            bars: [],
            jobsLearnt: null,
            jobs: [],
            reputation: [],
            rows: [],
        };

        for (id in currencyOrder(s)) {
            currency(card, id, currencyValues(s, id));
        }

        progress(card, Zones, "Zones", s.zones, s.zonesTotal, HELP_ZONES);
        progress(card, Masteries, "Masteries", s.masteries, s.masteriesTotal, HELP_MASTERIES);
        progress(card, CharacterAchievements, "Achievements", s.characterAchievements, s.achievementsTotal, HELP_CHARACTER_ACHIEVEMENTS);
        progress(card, Recipes, "Recipes", s.recipes, s.recipesTotal, HELP_RECIPES);
        progress(card, Infusions, "Infusions", s.infusions, s.infusionsTotal, HELP_INFUSIONS);
        row(card, "Rifts completed", s.counters.get(RIFTS), null);
        row(card, "Most gates in one rift", s.counters.get(GATES), null);

        // Snapshots saved before the levels were kept have only the count.
        if (s.jobs != null && craftJobs != null && craftJobs.length > 0) {
            var levels = s.jobs;
            card.jobs = [
                for (j in craftJobs) {name: j.name, level: levels.exists(j.id) ? jobLevel(levels.get(j.id), j.maxLevel) : null}
            ];
            card.jobsLearnt = Lambda.count(card.jobs, j -> j.level != null) + "/" + craftJobs.length;
        } else {
            row(card, "Jobs learnt", s.counters.get(JOBS), s.jobsTotal);
        }

        // Snapshots saved before reputation was kept have none. The game shows a level above the faction's
        // maximum as the maximum (`ReputationDetail`).
        if (s.reputations != null && factions != null) {
            card.reputation = [for (f in factions) reputation(f, s)];
        }

        return card;
    }

    // A faction's row: its level, the next level with its reward, and the experience in the current level. An
    // undiscovered faction's next level is 1.
    static function reputation(f:Faction, s:Snapshot):StatsJob {
        var known = s.reputations.exists(f.id);
        var level = known ? Std.int(Math.min(s.reputations.get(f.id), f.maxLevel)) : 0;
        var row:StatsJob = {name: f.name, level: known ? jobLevel(level, f.maxLevel) : null};

        if (level >= f.maxLevel) {
            row.next = "Maximum level reached";

            return row;
        }

        row.next = "Next: Lv. " + (level + 1);
        row.reward = f.rewards[level];
        var exp = s.reputationExp == null ? null : s.reputationExp.get(f.id);
        var needed = s.reputationExpNeeded == null ? null : s.reputationExpNeeded.get(f.id);

        if (known && exp != null && needed != null) {
            row.xp = "XP: " + number(exp) + "/" + number(needed);
        }

        return row;
    }

    /// The account tab from the snapshots of all characters (null without stats): sums, the best rift, and
    /// achievements and the collection from the newest snapshot.
    public static function account(characters:Array<Null<Snapshot>>):StatsCard {
        var saved = newestFirst([for (s in characters) if (s != null) s]);
        var card:StatsCard = {
            characters: saved.length + " of " + characters.length,
            played: null,
            onLevel: null,
            lastPlayed: null,
            currencies: [],
            bars: [],
            jobsLearnt: null,
            jobs: [],
            reputation: [],
            rows: [],
        };
        var times = [for (s in saved) if (s.playTime != null) s.playTime];

        if (times.length > 0) {
            card.played = duration(Lambda.fold(times, (t, total) -> total + t, 0.0));
        }

        var ids:Array<String> = [];

        for (s in saved) {
            for (id in currencyOrder(s)) {
                if (ids.indexOf(id) < 0) {
                    ids.push(id);
                }
            }
        }

        for (id in ids) {
            var values = [for (s in saved) currencyValues(s, id)];
            currency(card, id, {
                amount: sum([for (v in values) v.amount]),
                earned: sum([for (v in values) v.earned]),
                spent: sum([for (v in values) v.spent]),
            });
        }

        var achievements = Lambda.find(saved, s -> s.achievements != null);
        var pets = Lambda.find(saved, s -> s.pets != null);
        var mounts = Lambda.find(saved, s -> s.mounts != null);
        var gliders = Lambda.find(saved, s -> s.gliders != null);

        if (achievements != null) {
            progress(card, Achievements, "Achievements", achievements.achievements, achievements.achievementsTotal, HELP_ACHIEVEMENTS);
        }

        if (pets != null) {
            progress(card, Pets, "Pets", pets.pets, pets.petsTotal, HELP_PETS);
        }

        if (mounts != null) {
            progress(card, Mounts, "Mounts", mounts.mounts, mounts.mountsTotal, HELP_MOUNTS);
        }

        if (gliders != null) {
            progress(card, Gliders, "Gliders", gliders.gliders, gliders.glidersTotal, HELP_GLIDERS);
        }

        row(card, "Rifts completed", sum([for (s in saved) s.counters.get(RIFTS)]), null);
        var gates = [for (s in saved) if (s.counters.get(GATES) != null) s.counters.get(GATES)];
        row(card, "Most gates in one rift", gates.length == 0 ? null : Lambda.fold(gates, (g, best) -> g > best ? g : best, 0), null);
        // Each character can learn every job, so the total is the sum of theirs.
        var learning = [for (s in saved) if (s.counters.get(JOBS) != null) s];
        var jobsTotal = Lambda.exists(learning, s -> s.jobsTotal == null) ? null : sum([for (s in learning) s.jobsTotal]);
        row(card, "Jobs learnt", sum([for (s in learning) s.counters.get(JOBS)]), jobsTotal);

        return card;
    }

    /// The newest snapshot with done ids for `kind`, for the list of an account bar.
    public static function newest(characters:Array<Null<Snapshot>>, kind:ProgressKind):Null<Snapshot> {
        return Lambda.find(newestFirst([for (s in characters) if (s != null) s]), s -> done(s, kind) != null);
    }

    /// The ids the snapshot marks done for `kind`, null when it was saved before it kept them.
    public static function done(s:Snapshot, kind:ProgressKind):Null<Array<String>> {
        return switch (kind) {
            case Zones: s.zonesDone;
            case Masteries: s.masteriesDone;
            case Achievements: s.achievementsDone;
            case CharacterAchievements: s.characterAchievementsDone;
            case Pets: s.petsDone;
            case Mounts: s.mountsDone;
            case Gliders: s.glidersDone;
            case Recipes: s.recipesDone;
            case Infusions: s.infusionsDone;
        }
    }

    /// `entries` under their headings, in the order the headings first appear, each marked done when its id is
    /// in `done`.
    public static function groups(entries:Array<ProgressEntry>, done:Array<String>):Array<ProgressGroup> {
        var result:Array<ProgressGroup> = [];
        var byTitle = new Map<String, ProgressGroup>();

        for (e in entries) {
            var group = byTitle.get(e.group);

            if (group == null) {
                group = {title: e.group, skill: e.skill, entries: []};
                byTitle.set(e.group, group);
                result.push(group);
            }

            group.entries.push({
                name: e.name,
                done: done.indexOf(e.id) >= 0,
                icon: e.icon,
                item: e.item,
                tip: e.tip,
                mastery: e.skill == null ? null : e.id,
                tipSkill: e.tipSkill,
                mark: e.mark,
                pet: e.pet,
            });
        }

        return result;
    }

    /// Tooltip lines of a recipe: learnt from a recipe item or automatically; `level` is the recipe's.
    public static function recipeTip(fromItem:Bool, level:Int):Array<String> {
        return ["Source: " + (fromItem ? "Recipe item" : "Automatic"), "Recipe: Lv. " + level];
    }

    /// Whether `name` contains every space-separated word of `query`, case ignored. An empty query matches.
    public static function matches(name:String, query:String):Bool {
        var lower = name.toLowerCase();

        for (word in query.toLowerCase().split(" ")) {
            if (word != "" && lower.indexOf(word) < 0) {
                return false;
            }
        }

        return true;
    }

    /// The entries of `group` that a search for `query` shows: all of them when the group's title matches, else
    /// those whose name matches. `plainName` turns a game name into the text the game shows.
    public static function searchEntries(group:ProgressGroup, query:String, plainName:String->String) {
        if (group.title != "" && matches(plainName(group.title), query)) {
            return group.entries;
        }

        return [for (e in group.entries) if (matches(plainName(e.name), query)) e];
    }

    /// Only the missing entries of `groups`, without the groups that have none.
    public static function missing(groups:Array<ProgressGroup>):Array<ProgressGroup> {
        var result:Array<ProgressGroup> = [];

        for (g in groups) {
            var open = [for (e in g.entries) if (!e.done) e];

            if (open.length > 0) {
                result.push({title: g.title, skill: g.skill, total: g.entries.length, entries: open});
            }
        }

        return result;
    }

    /// How long ago `seconds` is from `now`: "just now", "5 min ago", "3 h ago", "1 day ago", "12 days ago".
    public static function ago(seconds:Float, now:Float):String {
        var minutes = Math.floor((now - seconds) / 60);

        if (minutes < 1) {
            return "just now";
        }

        if (minutes < 60) {
            return minutes + " min ago";
        }

        if (minutes < 24 * 60) {
            return Math.floor(minutes / 60) + " h ago";
        }

        var days = Math.floor(minutes / (24 * 60));

        return days == 1 ? "1 day ago" : days + " days ago";
    }

    /// "45 min", "3 h 05 min", "1,234 h 05 min"; under a minute "< 1 min".
    public static function duration(seconds:Float):String {
        var minutes = Math.floor(seconds / 60);

        if (minutes < 1) {
            return "< 1 min";
        }

        if (minutes < 60) {
            return minutes + " min";
        }

        var m = minutes % 60;

        return number(Math.floor(minutes / 60)) + " h " + (m < 10 ? "0" : "") + m + " min";
    }

    /// How long ago, then the local time within a day ("6 min ago · 18:05"), the date within a year
    /// ("2 days ago · Nov 26") and the date with its year after that ("400 days ago · Nov 26, 2025").
    public static function lastPlayed(seconds:Float, now:Float):String {
        var d = Date.fromTime(seconds * 1000.0);
        var days = (now - seconds) / 86400;
        var when = if (days < 1) {
            DateTools.format(d, "%H:%M");
        } else if (days < 365) {
            MONTHS[d.getMonth()] + " " + d.getDate();
        } else {
            MONTHS[d.getMonth()] + " " + d.getDate() + ", " + d.getFullYear();
        }

        return ago(seconds, now) + " · " + when;
    }

    /// `ui.comp.FmtText` markup as plain text: `<b>Skylight</b> &amp; Tower` gives "Skylight & Tower".
    public static function plain(markup:String):String {
        var text = ~/<[^>]*>/g.replace(markup, "");

        // `&amp;` last, so "&amp;lt;" stays "&lt;".
        for (entity in [["&lt;", "<"], ["&gt;", ">"], ["&quot;", "\""], ["&#39;", "'"], ["&amp;", "&"]]) {
            text = text.split(entity[0]).join(entity[1]);
        }

        return StringTools.trim(~/\s+/g.replace(text, " "));
    }

    /// The opacity `t` seconds in: 1 for `hold` seconds, then down to 0 over `fadeOut` seconds.
    public static function fade(t:Float, hold:Float, fadeOut:Float):Float {
        if (t < hold) {
            return 1;
        }

        return Math.max(0, 1 - (t - hold) / fadeOut);
    }

    /// Digits in groups of three: "12,345".
    public static function number(n:Int):String {
        var digits = Std.string(abs(n));
        var out = "";

        while (digits.length > 3) {
            out = "," + digits.substr(digits.length - 3) + out;
            digits = digits.substr(0, digits.length - 3);
        }

        return (n < 0 ? "-" : "") + digits + out;
    }

    static function currencyValues(s:Snapshot, id:String):CurrencyValues {
        var stats = s.currencyStats.get(id);
        var counters = DataRules.CURRENCY_COUNTERS.get(id);

        return {
            amount: s.currencies.get(id),
            earned: counters != null && counters.earned != null ? s.counters.get(counters.earned) : (stats == null ? null : stats.earned),
            spent: counters != null && counters.spent != null ? s.counters.get(counters.spent) : (stats == null ? null : abs(stats.spent)),
        };
    }

    // Amount ("?" when unknown) with earned and spent as its tip; left out when nothing is known.
    static function currency(card:StatsCard, id:String, v:CurrencyValues):Void {
        var tip = [];

        if (v.earned != null) {
            tip.push("Earned: " + number(v.earned));
        }

        if (v.spent != null) {
            tip.push("Spent: " + number(v.spent));
        }

        if (v.amount != null || tip.length > 0) {
            card.currencies.push({id: id, amount: v.amount == null ? "?" : number(v.amount), tip: tip});
        }
    }

    // "Lv. 4/7"; "Lv. 9" when the maximum is unknown or the level is above it.
    static function jobLevel(level:Int, maxLevel:Null<Int>):String {
        return "Lv. " + level + (maxLevel != null && level <= maxLevel ? "/" + maxLevel : "");
    }

    /// One above the highest level-up recipe level (`HeroSpecialization.willLevelUp`), null without any.
    public static function maxJobLevel(recipeLevels:Array<Int>):Null<Int> {
        return recipeLevels.length == 0 ? null : Lambda.fold(recipeLevels, (l, best) -> l > best ? l : best, 0) + 1;
    }

    // The sum of the known values, null when none is known.
    static function sum(values:Array<Null<Int>>):Null<Int> {
        var known = [for (v in values) if (v != null) (v : Int)];

        return known.length == 0 ? null : Lambda.fold(known, (v, total) -> total + v, 0);
    }

    static function newestFirst(list:Array<Snapshot>):Array<Snapshot> {
        var sorted = list.copy();
        sorted.sort((a, b) -> a.savedAt < b.savedAt ? 1 : (a.savedAt > b.savedAt ? -1 : 0));

        return sorted;
    }

    // The game's order saved with the snapshot, otherwise every currency it has values for, A-Z.
    static function currencyOrder(s:Snapshot):Array<String> {
        if (s.currencyIds != null) {
            return s.currencyIds;
        }

        var ids = s.currencies.keys();

        for (id in s.currencyStats.keys()) {
            if (ids.indexOf(id) < 0) {
                ids.push(id);
            }
        }

        ids.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));

        return ids;
    }

    // A bar when the total is known, a row otherwise.
    static function progress(card:StatsCard, kind:ProgressKind, label:String, value:Null<Int>, total:Null<Int>, help:String):Void {
        if (value != null && total != null && total > 0) {
            card.bars.push({kind: kind, label: label, value: value, total: total, help: help});
        } else {
            row(card, label, value, total);
        }
    }

    // "12" or, with a total, "12/20".
    static function row(card:StatsCard, label:String, value:Null<Int>, total:Null<Int>):Void {
        if (value != null) {
            card.rows.push({label: label, value: number(value) + (total == null ? "" : "/" + number(total))});
        }
    }

    static function abs(n:Int):Int {
        return n < 0 ? -n : n;
    }
}
