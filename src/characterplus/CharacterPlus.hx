package characterplus;

/// Character selection improvements. Logs its version at start and a line each time the character
/// selection screen is built.
@:build(hlx.runtime.Mod.build())
class CharacterPlus {
    static function main():Void {
        trace("[CharacterPlus] version " + Version.VERSION);
    }

    @:hlx.postfix(ui.win.CharacterSelectScreen.init)
    static function afterCharacterSelectInit(instance:Dynamic, result:Void):Void {
        trace("[CharacterPlus] character selection opened");
    }
}
