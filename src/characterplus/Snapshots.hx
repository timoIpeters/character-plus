package characterplus;

import haxe.DynamicAccess;
import haxe.Json;

/// Earned and spent amount of one currency over the character's life.
typedef CurrencyStats = {
    earned:Int,
    spent:Int,
}

/// A character's values as last saved while it was played. A value the game client didn't provide is null.
typedef Snapshot = {
    /// When it was saved, seconds since 1970 (UTC).
    savedAt:Float,
    /// Total play time in seconds, including time before the mod was installed.
    ?playTime:Float,
    /// Play time in seconds when the character reached its current level.
    ?levelReachedAt:Float,
    /// The game's currency item ids in its order, when the snapshot was saved.
    ?currencyIds:Array<String>,
    /// Amount per currency item id (`Gold`, `DemonicSoul`, `Nightblood`, `BadgeOfGlory` today).
    currencies:DynamicAccess<Int>,
    /// Earned and spent per currency item id.
    currencyStats:DynamicAccess<CurrencyStats>,
    /// Value per `counter` sheet id, e.g. `Rift_NbCompleted`.
    counters:DynamicAccess<Int>,
    /// Achievements unlocked on the account, of `achievementsTotal` available ones.
    ?achievements:Int,
    ?achievementsTotal:Int,
    /// Achievements this character unlocked itself, of the same `achievementsTotal`.
    ?characterAchievements:Int,
    /// Zones the character explored, of `zonesTotal` released ones.
    ?zones:Int,
    ?zonesTotal:Int,
    /// Pets in the account's collection, of `petsTotal` collectable ones.
    ?pets:Int,
    ?petsTotal:Int,
    /// Mounts and gliders in the account's collection, of the collectable ones.
    ?mounts:Int,
    ?mountsTotal:Int,
    ?gliders:Int,
    ?glidersTotal:Int,
    /// Masteries the character learnt, of `masteriesTotal` its class has.
    ?masteries:Int,
    ?masteriesTotal:Int,
    /// Recipes the character learnt, of `recipesTotal` recipes of all crafting jobs.
    ?recipes:Int,
    ?recipesTotal:Int,
    /// Infusions the character learnt, of `infusionsTotal` infusion patterns.
    ?infusions:Int,
    ?infusionsTotal:Int,
    /// Crafting jobs there are; the learnt ones are the counter `Jobs_NbLearnt`.
    ?jobsTotal:Int,
    /// Level per learnt crafting job id, e.g. `Blacksmith`.
    ?jobs:DynamicAccess<Int>,
    /// Reputation level per discovered faction id, e.g. `Pilgrims`.
    ?reputations:DynamicAccess<Int>,
    /// Per discovered faction id: the experience in the current level, of `reputationExpNeeded` for the next.
    ?reputationExp:DynamicAccess<Int>,
    ?reputationExpNeeded:DynamicAccess<Int>,
    /// Ids of what is done, to mark it in the full lists: explored zones, learnt masteries, achievements of
    /// the account and of the character, and owned pets, mounts and gliders (of the account).
    ?zonesDone:Array<String>,
    ?masteriesDone:Array<String>,
    ?achievementsDone:Array<String>,
    ?characterAchievementsDone:Array<String>,
    ?petsDone:Array<String>,
    ?mountsDone:Array<String>,
    ?glidersDone:Array<String>,
    /// Learnt recipes, by the id of the item they make.
    ?recipesDone:Array<String>,
    /// Learnt infusions, by their skill id, e.g. `Infusion_Manfish_Tank`.
    ?infusionsDone:Array<String>,
}

/// The last snapshot of each character, by `heroID`. No game objects, so it is testable offline.
class Snapshots {
    public static inline var VERSION = 1;

    var byId:Map<String, Snapshot> = [];

    public function new() {}

    public function get(id:String):Null<Snapshot> {
        return byId.get(id);
    }

    public function set(id:String, snapshot:Snapshot):Void {
        if (!CharacterData.validId(id)) {
            throw "invalid character id: " + id;
        }

        byId.set(id, snapshot);
    }

    public function toJson():String {
        var characters:DynamicAccess<Snapshot> = {};

        for (id => s in byId) {
            characters.set(id, s);
        }

        return Json.stringify({version: VERSION, characters: characters}, null, "  ");
    }

    /// Snapshots from JSON text. Throws on invalid JSON or structure; fields of the wrong type are dropped.
    public static function fromJson(json:String):Snapshots {
        var raw:Dynamic = Json.parse(json);
        var chars:Dynamic = raw == null ? null : raw.characters;

        if (chars == null || !Reflect.isObject(chars)) {
            throw "characters is not an object";
        }

        var result = new Snapshots();

        for (id in Reflect.fields(chars)) {
            var v:Dynamic = Reflect.field(chars, id);

            if (v == null || !isNumber(v.savedAt)) {
                throw "snapshot without savedAt: " + id;
            }

            result.set(id, {
                savedAt: v.savedAt,
                playTime: isNumber(v.playTime) ? v.playTime : null,
                levelReachedAt: isNumber(v.levelReachedAt) ? v.levelReachedAt : null,
                currencyIds: strings(v.currencyIds),
                currencies: ints(v.currencies),
                currencyStats: currencyStats(v.currencyStats),
                counters: ints(v.counters),
                achievements: intOrNull(v.achievements),
                achievementsTotal: intOrNull(v.achievementsTotal),
                characterAchievements: intOrNull(v.characterAchievements),
                zones: intOrNull(v.zones),
                zonesTotal: intOrNull(v.zonesTotal),
                pets: intOrNull(v.pets),
                petsTotal: intOrNull(v.petsTotal),
                mounts: intOrNull(v.mounts),
                mountsTotal: intOrNull(v.mountsTotal),
                gliders: intOrNull(v.gliders),
                glidersTotal: intOrNull(v.glidersTotal),
                masteries: intOrNull(v.masteries),
                masteriesTotal: intOrNull(v.masteriesTotal),
                recipes: intOrNull(v.recipes),
                recipesTotal: intOrNull(v.recipesTotal),
                infusions: intOrNull(v.infusions),
                infusionsTotal: intOrNull(v.infusionsTotal),
                jobsTotal: intOrNull(v.jobsTotal),
                jobs: v.jobs == null ? null : ints(v.jobs),
                reputations: v.reputations == null ? null : ints(v.reputations),
                reputationExp: v.reputationExp == null ? null : ints(v.reputationExp),
                reputationExpNeeded: v.reputationExpNeeded == null ? null : ints(v.reputationExpNeeded),
                zonesDone: strings(v.zonesDone),
                masteriesDone: strings(v.masteriesDone),
                achievementsDone: strings(v.achievementsDone),
                characterAchievementsDone: strings(v.characterAchievementsDone),
                petsDone: strings(v.petsDone),
                mountsDone: strings(v.mountsDone),
                glidersDone: strings(v.glidersDone),
                recipesDone: strings(v.recipesDone),
                infusionsDone: strings(v.infusionsDone),
            });
        }

        return result;
    }

    static function ints(v:Dynamic):DynamicAccess<Int> {
        var out:DynamicAccess<Int> = {};

        if (v != null && Reflect.isObject(v)) {
            for (key in Reflect.fields(v)) {
                var n = intOrNull(Reflect.field(v, key));

                if (n != null) {
                    out.set(key, n);
                }
            }
        }

        return out;
    }

    static function strings(v:Dynamic):Null<Array<String>> {
        if (!Std.isOfType(v, Array)) {
            return null;
        }

        return [for (x in (v : Array<Dynamic>)) if (Std.isOfType(x, String)) (x : String)];
    }

    static function currencyStats(v:Dynamic):DynamicAccess<CurrencyStats> {
        var out:DynamicAccess<CurrencyStats> = {};

        if (v != null && Reflect.isObject(v)) {
            for (key in Reflect.fields(v)) {
                var s:Dynamic = Reflect.field(v, key);
                var earned = s == null ? null : intOrNull(s.earned);
                var spent = s == null ? null : intOrNull(s.spent);

                if (earned != null && spent != null) {
                    out.set(key, {earned: earned, spent: spent});
                }
            }
        }

        return out;
    }

    static function intOrNull(v:Dynamic):Null<Int> {
        return Std.isOfType(v, Int) ? v : null;
    }

    static function isNumber(v:Dynamic):Bool {
        return Std.isOfType(v, Float) || Std.isOfType(v, Int);
    }
}
