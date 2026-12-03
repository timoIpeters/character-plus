package characterplus;

import characterplus.Snapshots;
import characterplus.SnapshotText;
import characterplus.Game as G;
import haxe.DynamicAccess;

/// Reads a `Snapshot` of the played character from the running game (`GameApp`).
class SnapshotReader {
    // The client's copy of `HeroStats.totalPlayed` only changes when the server sends a new value; the time
    // since then is added. `connectionTime`, which the game's own `getTotalPlayed` adds to, is set on the server.
    var seenTotal:Null<Float>;
    var seenAt = 0.0;

    public function new() {}

    /// Follows the client's play time counter. Called every frame while a character is played.
    public function track(app:Dynamic):Void {
        var total = playedCounter(app);

        if (total != null && total != seenTotal) {
            seenTotal = total;
            seenAt = Sys.time();
        }
    }

    /// Why the game has no loaded character to read, or null when it has one, so its values are the
    /// server's. Once `GameApp.disconnect` has run, the world (`layer`) the character lives in is gone.
    public static function notReady(app:Dynamic):Null<String> {
        if (app == null) {
            return "not in the game";
        }

        if (G.field(app, "layer") == null) {
            return "no world";
        }

        if (G.call("GameApp", "get_isLoading", app) == true) {
            return "loading";
        }

        if (progress(app) == null) {
            return "no progress";
        }

        if (G.field(G.field(app, "hero"), "loadout") == null) {
            return "no hero";
        }

        return null;
    }

    /// The values of the played character now. Each part that can't be read stays empty; `errors` gets why.
    public function read(app:Dynamic, errors:Array<String>):Snapshot {
        var p = progress(app);
        var s:Snapshot = {
            savedAt: Sys.time(),
            currencies: {},
            currencyStats: {},
            counters: {},
        };

        part(errors, "play time", () -> {
            if (seenTotal != null) {
                s.playTime = seenTotal + (Sys.time() - seenAt);
            }

            var levels = G.elements(G.field(G.field(p, "stats"), "levelPlayed"));
            var reached:Null<Float> = levels.length == 0 ? null : levels[levels.length - 1];

            // Levels reached before the game kept this are 0.
            if (reached != null && reached > 0) {
                s.levelReachedAt = reached;
            }
        });
        var currencies:Array<String> = [];
        part(errors, "currencies", () -> {
            // The inventory's currency tab lists the loadout's currencies as they are (`CurrencyListComp`);
            // the list only holds the ones the character has.
            for (c in G.elements(G.field(G.field(G.field(app, "hero"), "loadout"), "currencies"))) {
                s.currencies.set(G.text(G.field(c, "kind")), G.integer(G.field(c, "amount")));
            }

            // Currency items in the game data's order: the owned ones, and the main ones (with a cap,
            // `props.currency`) at 0 when the character has none.
            for (item in sheet("item")) {
                var id = G.text(G.field(item, "id"));
                var main = G.field(G.field(item, "props"), "currency") != null;

                if (G.text(G.field(item, "type")) == DataRules.CURRENCY_TYPE && (main || s.currencies.exists(id))) {
                    currencies.push(id);

                    if (!s.currencies.exists(id)) {
                        s.currencies.set(id, 0);
                    }
                }
            }

            s.currencyIds = currencies;
        });
        part(errors, "currency stats", () -> {
            for (id in currencies) {
                var stats = G.call("st.player.Progress", "getCurrencyStats", p, [id]);
                s.currencyStats.set(id, {earned: G.integer(G.field(stats, "earned")), spent: G.integer(G.field(stats, "spent"))});
            }
        });
        part(errors, "counters", () -> {
            var known = G.field(G.staticField("Data", "counter"), "byId");

            for (id in DataRules.COUNTERS) {
                // A counter the game data no longer has would read 0.
                if (G.call("haxe.ds.StringMap", "get", known, [id]) == null) {
                    continue;
                }

                s.counters.set(id, G.integer(G.call("st.player.Progress", "getCounter", p, [id])));
            }
        });
        // Built once: each name goes through the game's text formatting.
        var achievements:Null<Array<ProgressEntry>> = null;
        function allAchievements():Array<ProgressEntry> {
            if (achievements == null) {
                achievements = ProgressList.achievements();
            }

            return achievements;
        }

        part(errors, "achievements", () -> {
            // Achievements belong to the account (`AccountProgress.achievements`: id → unlock time).
            var unlocked = G.field(G.field(account(app), "achievements"), "map");

            if (unlocked == null) {
                throw "no account achievements";
            }

            var all = allAchievements();
            s.achievementsDone = [for (a in all) if (G.call("haxe.ds.StringMap", "get", unlocked, [a.id]) != null) a.id];
            s.achievements = s.achievementsDone.length;
            s.achievementsTotal = all.length;
        });
        part(errors, "character achievements", () -> {
            // The character's own unlocks (`Progress.achievements`: id → true), also of achievements the account
            // already had (`workbench/research/achievements.md`).
            var unlocked = G.field(G.field(p, "achievements"), "map");

            if (unlocked == null) {
                throw "no character achievements";
            }

            var all = allAchievements();
            s.characterAchievementsDone = [for (a in all) if (G.call("haxe.ds.StringMap", "get", unlocked, [a.id]) == true) a.id];
            s.characterAchievements = s.characterAchievementsDone.length;
        });
        part(errors, "zones", () -> {
            var explored = G.field(G.field(p, "zones"), "map");

            if (explored == null) {
                throw "no explored zones";
            }

            var all = ProgressList.zones();
            s.zonesDone = [for (z in all) if (G.call("haxe.ds.StringMap", "get", explored, [z.id]) == true) z.id];
            s.zones = s.zonesDone.length;
            s.zonesTotal = all.length;
        });
        part(errors, "pets", () -> {
            var owned = collected(app, "pets");
            var all = ProgressList.pets();
            s.petsDone = [for (u in all) if (owned.indexOf(u.id) >= 0) u.id];
            s.pets = s.petsDone.length;
            s.petsTotal = all.length;
        });
        part(errors, "mounts", () -> {
            var owned = collected(app, "mounts");
            var all = ProgressList.mounts();
            s.mountsDone = [for (m in all) if (owned.indexOf(m.id) >= 0) m.id];
            s.mounts = s.mountsDone.length;
            s.mountsTotal = all.length;
        });
        part(errors, "gliders", () -> {
            var owned = collected(app, "gliders");
            var all = ProgressList.gliders();
            s.glidersDone = [for (g in all) if (owned.indexOf(g.id) >= 0) g.id];
            s.gliders = s.glidersDone.length;
            s.glidersTotal = all.length;
        });
        part(errors, "masteries", () -> {
            var learnt = [for (m in G.elements(G.field(p, "skillMasteriesLearnt"))) G.text(m)];
            var all = ProgressList.masteries(G.field(G.field(app, "hero"), "inf"));
            s.masteriesDone = [for (m in all) if (learnt.indexOf(m.id) >= 0) m.id];
            s.masteries = s.masteriesDone.length;
            s.masteriesTotal = all.length;
        });
        part(errors, "recipes", () -> {
            // Each learnt job keeps its learnt recipes, automatic ones included (`iterRecipesLearnt`); the
            // craft window lists exactly these (`getAvailableJobCrafts`).
            var specialization = G.field(G.field(app, "hero"), "specialization");

            if (specialization == null) {
                throw "no specialization";
            }

            var learnt = [
                for (j in G.elements(G.field(specialization, "jobs")))
                    for (c in G.elements(G.field(j, "learnedCrafts")))
                        G.text(c)
            ];
            var all = ProgressList.recipes();
            s.recipesDone = [for (r in all) if (learnt.indexOf(r.id) >= 0) r.id];
            s.recipes = s.recipesDone.length;
            s.recipesTotal = all.length;
        });
        part(errors, "infusions", () -> {
            if (p == null) {
                throw "no progress";
            }

            // Learnt infusions by skill id, as `Progress.hasLearnedInfusion` checks them.
            var learnt = [for (i in G.elements(G.field(p, "infusionsUnlocked"))) G.text(i)];
            var all = ProgressList.infusions();
            s.infusionsDone = [for (i in all) if (learnt.indexOf(i.id) >= 0) i.id];
            s.infusions = s.infusionsDone.length;
            s.infusionsTotal = all.length;
        });
        part(errors, "jobs", () -> {
            var craft = [for (j in ProgressList.craftJobs()) j.id];
            s.jobsTotal = craft.length;
            // One entry per learnt job (`HeroSpecialization.jobs`, `workbench/research/jobs.md`).
            var specialization = G.field(G.field(app, "hero"), "specialization");

            if (specialization == null) {
                throw "no specialization";
            }

            var levels:DynamicAccess<Int> = {};

            for (j in G.elements(G.field(specialization, "jobs"))) {
                var id = G.text(G.field(j, "job"));

                if (craft.indexOf(id) >= 0) {
                    levels.set(id, G.integer(G.field(j, "level")));
                }
            }

            s.jobs = levels;
        });
        part(errors, "reputations", () -> {
            if (p == null) {
                throw "no progress";
            }

            // The level and the experience in it as the game's reputation window computes them from the
            // faction's experience; the window's bar needs `getReputationRequiredXp(level + 1)` for the next.
            var levels:DynamicAccess<Int> = {};
            var exp:DynamicAccess<Int> = {};
            var needed:DynamicAccess<Int> = {};

            for (f in ProgressList.factions()) {
                var info = G.call("st.player.Progress", "getReputationInfo", p, [f.id]);

                if (G.field(info, "discovered") == true) {
                    var level = G.integer(G.field(info, "level"));
                    levels.set(f.id, level);
                    exp.set(f.id, G.integer(G.field(info, "exp")));
                    needed.set(f.id, G.integer(G.staticCall("st.player.Progress", "getReputationRequiredXp", [level + 1])));
                }
            }

            s.reputations = levels;
            s.reputationExp = exp;
            s.reputationExpNeeded = needed;
        });

        return s;
    }

    static function part(errors:Array<String>, name:String, read:Void->Void):Void {
        try {
            read();
        } catch (e:Dynamic) {
            errors.push(name + ": " + Std.string(e));
        }
    }

    static function progress(app:Dynamic):Dynamic {
        return G.field(G.field(app, "me"), "progress");
    }

    static function playedCounter(app:Dynamic):Null<Float> {
        var value:Dynamic = G.field(G.field(progress(app), "stats"), "totalPlayed");

        return Std.isOfType(value, Float) ? value : null;
    }

    // Ids of one list of the account's collection (`pets`, `mounts`, `gliders`), counted as `Collection.hasPet`
    // and `hasItem` count them: the account's own and those of its shop collection (`shopCollection`).
    static function collected(app:Dynamic, list:String):Array<String> {
        var collection = G.field(account(app), "collection");

        if (collection == null) {
            throw "no collection";
        }

        return [for (c in [collection, G.field(collection, "shopCollection")]) for (id in G.elements(G.field(c, list))) G.text(id)];
    }

    static function account(app:Dynamic):Dynamic {
        return G.field(G.field(app, "me"), "accountProgress");
    }

    // Lines of a game data sheet, e.g. `sheet("zone")`.
    static function sheet(name:String):Array<Dynamic> {
        return G.elements(G.field(G.staticField("Data", name), "all"));
    }
}
