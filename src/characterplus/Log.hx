package characterplus;

/// Lines in `hlx.log`, prefixed with the mod name.
class Log {
    static var logged:Map<String, Bool> = [];

    public static function info(message:String):Void {
        trace("[CharacterPlus] " + message);
    }

    /// Logs `message` only the first time `kind` occurs in a session, e.g. for an error every frame.
    public static function once(kind:String, message:String):Void {
        if (!logged.exists(kind)) {
            logged.set(kind, true);
            info(message);
        }
    }
}
