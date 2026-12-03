package characterplus;

import characterplus.SnapshotText;
import characterplus.Game as G;

/// The entries the game counts for each progress bar, from the game data, in its order. The snapshot reader
/// counts with them and the stats card lists them, so both agree.
class ProgressList {
    /// Sub-locations of the released game (`Progress.discoverZone` only records type 2), under their location.
    public static function zones():Array<ProgressEntry> {
        var all = sheet("zone");
        var byId = [for (z in all) G.text(G.field(z, "id")) => z];

        return [
            for (z in all)
                if (G.integer(G.field(z, "type")) == DataRules.SUB_LOCATION
                    && released(z, byId)) entry(z, name(byId.get(G.text(G.field(z, "parent")))))
        ];
    }

    /// Achievements as the game's achievement window lists them: type `Achievement` with a category, of the
    /// ones `Progress.checkAchievementAvailable` accepts, under their category's name. Names are filled in as the
    /// game shows them (`HText.achievement`: `::target::`, `::targetValue::`). Tiers of a chain (`parent`) have
    /// no name of their own: they take the chain's and, where names repeat, their target, e.g.
    /// "Money Time (5,000)".
    public static function achievements():Array<ProgressEntry> {
        var all = sheet("ach");
        var byId = [for (a in all) G.text(G.field(a, "id")) => a];
        var list = [];
        var targets = new Map<String, Null<Int>>();

        for (a in all) {
            var category = byId.get(G.text(G.field(a, "category")));

            if (G.integer(G.field(a, "type")) == DataRules.ACHIEVEMENT_TYPE
                && category != null
                && G.staticCall("st.player.Progress", "checkAchievementAvailable", [a]) == true) {
                var id = G.text(G.field(a, "id"));
                list.push({id: id, name: achievementName(a, byId), group: G.text(G.field(category, "name"))});
                targets.set(id, target(a));
            }
        }

        var counts = new Map<String, Int>();

        for (e in list) {
            var key = e.group + "\n" + e.name;
            counts.set(key, (counts.exists(key) ? counts.get(key) : 0) + 1);
        }

        for (e in list) {
            var t = targets.get(e.id);

            if (counts.get(e.group + "\n" + e.name) > 1 && t != null) {
                e.name += " (" + SnapshotText.number(t) + ")";
            }
        }

        return list;
    }

    // The achievement's name as the game shows it, else its chain's, else its description, else its id.
    static function achievementName(a:Dynamic, byId:Map<String, Dynamic>):String {
        var name = achievementText(a, "Name");
        var link = a;

        while (name == "" && link != null) {
            link = byId.get(G.text(G.field(link, "parent")));
            name = link == null ? "" : achievementText(link, "Name");
        }

        if (name == "") {
            name = achievementText(a, "Desc");
        }

        return name == "" ? G.text(G.field(a, "id")) : name;
    }

    // `HText.achievement` with an `ETextKind`; the raw data text when the game can't format it.
    static function achievementText(a:Dynamic, kind:String):String {
        try {
            return G.text(G.staticCall("HText", "achievement", [a, G.enumValue("ETextKind", kind)]));
        } catch (e:Dynamic) {
            Log.once("achievement text", "achievement names unformatted: " + Std.string(e));

            return G.text(G.field(a, kind == "Name" ? "name" : "desc"));
        }
    }

    // The value of the achievement's first objective, e.g. 5000 gold.
    static function target(a:Dynamic):Null<Int> {
        var objectives = G.elements(G.field(a, "objectives"));
        var v:Dynamic = objectives.length == 0 ? null : G.field(G.field(objectives[0], "value"), "v");

        return Std.isOfType(v, Int) ? v : null;
    }

    /// Pets as the collection window lists them: critters without the `NoCollection` flag that have an icon,
    /// by name, each with a tooltip like the window's preview.
    public static function pets():Array<ProgressEntry> {
        var list = [];

        for (u in sheet("unit")) {
            if (G.text(G.field(u, "type")) == DataRules.PET_TYPE
                && G.integer(G.field(u, "flags")) & (1 << DataRules.NO_COLLECTION_BIT) == 0 && G.field(u, "gfx") != null) {
                var e = entry(u, "");
                e.pet = e.id;
                list.push(e);
            }
        }

        return byName(list);
    }

    /// Mounts as the collection window lists them, by name.
    public static function mounts():Array<ProgressEntry> {
        return collectionItems(DataRules.MOUNT_TYPE);
    }

    /// Gliders as the collection window lists them, by name.
    public static function gliders():Array<ProgressEntry> {
        return collectionItems(DataRules.GLIDER_TYPE);
    }

    // Items of a collection window tab (`CollectionUI.buildListSource`): items with an icon whose collection
    // type is `type`, by name, each showing its game item tooltip.
    static function collectionItems(type:String):Array<ProgressEntry> {
        var types = [for (t in sheet("itemType")) G.text(G.field(t, "id")) => t];
        var list = [];

        for (i in sheet("item")) {
            if (G.field(i, "gfx") != null && collectionType(G.text(G.field(i, "type")), types) == type) {
                var e = entry(i, "");
                e.item = e.id;
                list.push(e);
            }
        }

        return byName(list);
    }

    // The item type itself or the first one it inherits from whose parent is `Collection`, null for none
    // (`getCollectionType`).
    static function collectionType(id:String, types:Map<String, Dynamic>):Null<String> {
        var t = types.get(id);

        while (t != null) {
            var parent = G.text(G.field(t, "inherit"));

            if (parent == DataRules.COLLECTION_INHERIT) {
                return G.text(G.field(t, "id"));
            }

            t = types.get(parent);
        }

        return null;
    }

    static function byName(list:Array<ProgressEntry>):Array<ProgressEntry> {
        list.sort((a, b) -> a.name.toLowerCase() < b.name.toLowerCase() ? -1 : 1);

        return list;
    }

    /// Masteries of a class's skills (`unit.skills`, the class's unit data), under their skill's name, each with
    /// its skill's id.
    public static function masteries(unit:Dynamic):Array<ProgressEntry> {
        var skills = G.field(G.staticField("Data", "skill"), "byId");
        var list = [];

        for (s in G.elements(G.field(unit, "skills"))) {
            var skillId = G.text(G.field(s, "skill"));
            var skill = G.call("haxe.ds.StringMap", "get", skills, [skillId]);

            for (m in G.elements(G.field(skill, "mastery"))) {
                var title = G.field(G.field(m, "text"), "name");
                var id = G.text(G.field(m, "id"));
                list.push({id: id, name: Std.isOfType(title, String) ? title : id, group: name(skill), skill: skillId});
            }
        }

        return list;
    }

    /// Recipes of the crafting jobs under their job's name, jobs in `craftJobs` order, by level and name. All
    /// lines of the `craft` sheet count, as the game's job lists take them (`DataCache.initCrafts`). A recipe is
    /// named after the item it makes and has that item's id, as `HeroSpecialization.jobs[].learnedCrafts` keeps
    /// it. One taught by a recipe item (`unlockSource`) has that item as its icon. The tooltip is the made item's,
    /// with how the recipe is learnt below it.
    public static function recipes():Array<ProgressEntry> {
        var items = G.field(G.staticField("Data", "item"), "byId");
        var list:Array<ProgressEntry> = [];

        for (job in craftJobs()) {
            var recipes = [
                for (c in sheet("craft"))
                    if (G.text(G.field(c, "job")) == job.id) {
                        var id = G.text(G.field(c, "item"));
                        var level = G.integer(G.field(c, "level"));
                        var unlock = G.field(c, "unlockSource");
                        var source:Null<String> = unlock == null ? null : G.text(unlock);
                        {
                            level: level,
                            entry: {
                                id: id,
                                name: name(G.call("haxe.ds.StringMap", "get", items, [id]), id),
                                group: job.name,
                                icon: source,
                                item: id,
                                tip: SnapshotText.recipeTip(source != null, level),
                            },
                        };
                    }
            ];
            recipes.sort((a, b) -> a.level != b.level ? a.level - b.level : a.entry.name.toLowerCase() < b.entry.name.toLowerCase() ? -1 : 1);

            for (r in recipes) {
                list.push(r.entry);
            }
        }

        return list;
    }

    /// Crafting jobs (the jobs with recipes) in the game data's order, named by `texts.v`, e.g. "Jeweler".
    public static function craftJobs():Array<CraftJob> {
        // Every job with recipes, with the levels of its level-up recipes (those with a cost).
        var levelUps = new Map<String, Array<Int>>();

        for (recipe in sheet("craft")) {
            var job = G.text(G.field(recipe, "job"));

            if (!levelUps.exists(job)) {
                levelUps.set(job, []);
            }

            if (G.integer(G.field(recipe, "cost")) > 0) {
                levelUps.get(job).push(G.integer(G.field(recipe, "level")));
            }
        }

        var list:Array<CraftJob> = [];

        for (j in sheet("job")) {
            var id = G.text(G.field(j, "id"));
            var title = G.field(G.field(j, "texts"), "v");

            if (levelUps.exists(id)) {
                list.push({
                    id: id,
                    name: Std.isOfType(title, String) && title != "" ? title : id,
                    maxLevel: SnapshotText.maxJobLevel(levelUps.get(id)),
                });
            }
        }

        return list;
    }

    /// Infusions as the game's infusion window lists them (`HInfusion.getAllInfusions`): one per `InfusionPattern`
    /// item, by the skill it teaches (`props.ref.skill`), named after that skill and listed under the pattern's
    /// faction in data order. Every class can learn every infusion (patterns have no `aptitudes`). Those of
    /// `DataRules.UPCOMING_INFUSION_FACTIONS` are marked as not yet available.
    public static function infusions():Array<ProgressEntry> {
        var skills = G.field(G.staticField("Data", "skill"), "byId");
        var factions = G.field(G.staticField("Data", "faction"), "byId");
        var list:Array<ProgressEntry> = [];

        for (item in sheet("item")) {
            if (G.text(G.field(item, "type")) != DataRules.INFUSION_PATTERN_TYPE) {
                continue;
            }

            var id = G.text(G.field(G.field(G.field(item, "props"), "ref"), "skill"));
            var faction = G.text(G.field(item, "faction"));
            var upcoming = DataRules.UPCOMING_INFUSION_FACTIONS.indexOf(faction) >= 0;
            list.push({
                id: id,
                name: name(G.call("haxe.ds.StringMap", "get", skills, [id]), id),
                group: name(G.call("haxe.ds.StringMap", "get", factions, [faction]), faction),
                tipSkill: id,
                tip: upcoming ? [SnapshotText.NOT_YET_AVAILABLE] : null,
                mark: upcoming ? SnapshotText.SOON : null,
            });
        }

        return list;
    }

    /// Factions with reputation, as the game's reputation window lists them: those whose `reputation.maxLevel` is
    /// above 0, in data order, with the reward text of each level (`reputation.rewards[].desc`).
    public static function factions():Array<Faction> {
        var list:Array<Faction> = [];

        for (f in sheet("faction")) {
            var reputation = G.field(f, "reputation");
            var maxLevel = G.integer(G.field(reputation, "maxLevel"));

            if (maxLevel > 0) {
                var rewards = [for (r in G.elements(G.field(reputation, "rewards"))) G.text(G.field(r, "desc"))];
                list.push({id: G.text(G.field(f, "id")), name: name(f), maxLevel: maxLevel, rewards: rewards});
            }
        }

        return list;
    }

    /// The class's unit data by its id (`header.kind`), e.g. `Warrior`.
    public static function classUnit(kind:String):Dynamic {
        return G.call("haxe.ds.StringMap", "get", G.field(G.staticField("Data", "unit"), "byId"), [kind]);
    }

    static function entry(line:Dynamic, group:String):ProgressEntry {
        return {id: G.text(G.field(line, "id")), name: name(line), group: group};
    }

    // A data line's name (`texts.name`), its id (or `fallback` without a line) when it has none.
    static function name(line:Dynamic, ?fallback:String):String {
        var n = G.field(G.field(line, "texts"), "name");

        return Std.isOfType(n, String) && n != "" ? n : line == null ? fallback : G.text(G.field(line, "id"));
    }

    static function sheet(name:String):Array<Dynamic> {
        return G.elements(G.field(G.staticField("Data", name), "all"));
    }

    // Whether a zone is in the released game: `releaseAllowed`, which applies to the zone's children, set
    // on it or on the closest parent that has it.
    static function released(zone:Dynamic, byId:Map<String, Dynamic>):Bool {
        var z = zone;

        while (z != null) {
            var allowed:Dynamic = G.field(G.field(z, "props"), "releaseAllowed");

            if (allowed != null) {
                return allowed == true;
            }

            z = byId.get(G.text(G.field(z, "parent")));
        }

        return false;
    }
}
