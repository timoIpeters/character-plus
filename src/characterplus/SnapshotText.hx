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
}

/// A heading of a progress list with its entries, each marked done or not.
typedef ProgressGroup = {
    title:String,
    entries:Array<{name:String, done:Bool}>,
}

/// The progress bars, by what they count.
enum abstract ProgressKind(String) to String {
    var Zones = "zones";
    var Masteries = "masteries";
    var Achievements = "achievements";
    var Pets = "pets";
}

/// A progress bar of the stats card, with what it counts for its tooltip.
typedef StatsBar = {
    kind:ProgressKind,
    label:String,
    value:Int,
    total:Int,
    help:String,
}

/// A label with its value on the right.
typedef StatsRow = {
    label:String,
    value:String,
}

/// What the stats card shows for a `Snapshot`, as plain text; the caller escapes it.
typedef StatsCard = {
    /// Play time, e.g. "80 h 12 min", null when unknown.
    played:Null<String>,
    /// Play time since the current level was reached, null when the game didn't record the level-up.
    onLevel:Null<String>,
    /// When it was last played, relative and as a date, e.g. "2 days ago · Nov 26".
    lastPlayed:String,
    currencies:Array<StatsCurrency>,
    /// Progress bars: the character's, then the account's (their help says so).
    bars:Array<StatsBar>,
    rows:Array<StatsRow>,
}

/// Texts of the stats card for a `Snapshot`.
class SnapshotText {
    static final MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

    /// Shown for a character without a snapshot.
    public static inline var NO_STATS = "No stats yet. They are saved when you log out with this character.";

    static inline var HELP_ZONES = "Areas this character has explored. An area counts once its name has appeared on screen when you first entered it.";
    static inline var HELP_MASTERIES = "Skill masteries this character has learnt.";
    static inline var HELP_ACHIEVEMENTS = "Achievements unlocked on this account. The same for every character.";
    static inline var HELP_PETS = "Pets in this account's collection. The same for every character.";

    /// The card for `s`, with times relative to `now` (seconds since 1970). Values the snapshot lacks are
    /// left out; a count without a known total becomes a row instead of a bar.
    public static function card(s:Snapshot, now:Float):StatsCard {
        var card:StatsCard = {
            played: s.playTime == null ? null : duration(s.playTime),
            onLevel: s.playTime != null
            && s.levelReachedAt != null
            && s.levelReachedAt <= s.playTime ? duration(s.playTime - s.levelReachedAt) : null,
            lastPlayed: lastPlayed(s.savedAt, now),
            currencies: [],
            bars: [],
            rows: [],
        };

        for (id in currencyOrder(s)) {
            var amount = s.currencies.get(id);
            var stats = s.currencyStats.get(id);
            var counters = DataRules.CURRENCY_COUNTERS.get(id);
            var earned = counters != null
                && counters.earned != null ? s.counters.get(counters.earned) : (stats == null ? null : stats.earned);
            var spent = counters != null
                && counters.spent != null ? s.counters.get(counters.spent) : (stats == null ? null : abs(stats.spent));
            var tip = [];

            if (earned != null) {
                tip.push("Earned: " + number(earned));
            }

            if (spent != null) {
                tip.push("Spent: " + number(spent));
            }

            if (amount != null || tip.length > 0) {
                card.currencies.push({id: id, amount: amount == null ? "?" : number(amount), tip: tip});
            }
        }

        progress(card, Zones, "Zones", s.zones, s.zonesTotal, HELP_ZONES);
        progress(card, Masteries, "Masteries", s.masteries, s.masteriesTotal, HELP_MASTERIES);
        progress(card, Achievements, "Achievements", s.achievements, s.achievementsTotal, HELP_ACHIEVEMENTS);
        progress(card, Pets, "Pets", s.pets, s.petsTotal, HELP_PETS);
        row(card, "Rifts completed", s.counters.get("Rift_NbCompleted"), null);
        row(card, "Most gates in one rift", s.counters.get("Rift_NbGatesClosed_InOneRift"), null);
        row(card, "Jobs learnt", s.counters.get("Jobs_NbLearnt"), s.jobsTotal);

        return card;
    }

    /// The ids the snapshot marks done for `kind`, null when it was saved before it kept them.
    public static function done(s:Snapshot, kind:ProgressKind):Null<Array<String>> {
        return switch (kind) {
            case Zones: s.zonesDone;
            case Masteries: s.masteriesDone;
            case Achievements: s.achievementsDone;
            case Pets: s.petsDone;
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
                group = {title: e.group, entries: []};
                byTitle.set(e.group, group);
                result.push(group);
            }

            group.entries.push({name: e.name, done: done.indexOf(e.id) >= 0});
        }

        return result;
    }

    /// Only the missing entries of `groups`, without the groups that have none.
    public static function missing(groups:Array<ProgressGroup>):Array<ProgressGroup> {
        var result:Array<ProgressGroup> = [];

        for (g in groups) {
            var open = [for (e in g.entries) if (!e.done) e];

            if (open.length > 0) {
                result.push({title: g.title, entries: open});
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
