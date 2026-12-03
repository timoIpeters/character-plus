package characterplus;

/// The mod's version, shown at start in `hlx.log`. `release.sh` names the zip after it.
class Version {
    public static inline var VERSION = "2.0.0";

    /// Newest Farever version the mod supports, e.g. "0.3.1.32082", or "" for no limit. `release.sh` writes it to
    /// `mod.info` (hlx-core skips the mod on newer game versions) and appends `-max<version>` to the Nexus version
    /// (Vortex disables the mod on newer game versions).
    public static inline var MAX_GAME_VERSION = "0.3.1.32082";
}
