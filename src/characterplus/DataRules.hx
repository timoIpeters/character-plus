package characterplus;

/// Ids and values of the game data the mod relies on, as game code uses them. No game objects: the
/// offline test `dataRules` checks them against the extracted `data.cdb` after a game update.
class DataRules {
    /// `counter` sheet ids saved in a snapshot. Ids the game data no longer has are skipped.
    public static final COUNTERS = [
        "Gold_TotalEarned", "Gold_TotalEarned_FromActivity", "CraftPoint_TotalEarned", "CraftPoint_TotalSpent",
        "Scrap_NbItemsScrapped", "Jobs_NbLearnt", "Rift_NbCompleted", "Rift_NbGatesClosed", "Rift_NbGatesClosed_InOneRift",
        "Luck_LegendaryWeapon", "Luck_Mount", "Luck_Glider", "Luck_RareMaterial", "Luck_PrismaticGear",
    ];

    /// `item.type` of currencies (gold, craft points, …).
    public static inline var CURRENCY_TYPE = "Currency";

    /// Counters with a currency's earned and spent amount, where the game counts them there instead of in
    /// `Progress.currenciesStats`, as its achievements check them (`EarnGold_*`, `EarnCraftPoints_*`,
    /// `SpendCraftPoints_*`). Gold's spending is in `currenciesStats`.
    public static final CURRENCY_COUNTERS:Map<String, {?earned:String, ?spent:String}> = [
        "Gold" => {earned: "Gold_TotalEarned"},
        "CraftPoint" => {earned: "CraftPoint_TotalEarned", spent: "CraftPoint_TotalSpent"},
    ];

    /// `zone.type` of sub-locations (`Region, Location, SubLocation`), the only zones
    /// `Progress.discoverZone` records.
    public static inline var SUB_LOCATION = 2;

    /// Bit of `NoCollection` in `unit.flags`; the collection window skips such units (`1048576`).
    public static inline var NO_COLLECTION_BIT = 20;

    /// `ach.type` of achievements (`Achievement, Category, SubAchievement`); the achievement window lists only
    /// these.
    public static inline var ACHIEVEMENT_TYPE = 0;

    /// `unit.type` of the units the collection window lists as pets.
    public static inline var PET_TYPE = "Critter";

    /// `itemType.inherit` of the item types the collection window has a tab for (`getCollectionType`).
    public static inline var COLLECTION_INHERIT = "Collection";

    /// Item types of the collection window's mount and glider tabs.
    public static inline var MOUNT_TYPE = "Mount";

    public static inline var GLIDER_TYPE = "GearGlider";

    /// Item type of the patterns that teach an infusion.
    public static inline var INFUSION_PATTERN_TYPE = "InfusionPattern";

    /// Factions (`item.faction`) whose infusion patterns are in the game data but can't be obtained yet: Blackbird
    /// (`Swarowl`) in 0.4.0.34385, whose patterns no loot table drops and whose effect texts are unfinished. Their
    /// infusions are marked as not yet available. Nightling patterns have no loot table either but come from
    /// vendor recipes, which aren't in the game data.
    public static final UPCOMING_INFUSION_FACTIONS = ["Swarowl"];
}
