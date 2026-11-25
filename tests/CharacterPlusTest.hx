import characterplus.Version;

class CharacterPlusTest {
    static var failures = 0;

    static function main():Void {
        version();

        if (failures > 0) {
            Sys.println(failures + " check(s) failed");
            Sys.exit(1);
        }

        Sys.println("All checks passed");
    }

    static function version():Void {
        check(~/^\d+\.\d+\.\d+$/.match(Version.VERSION), "VERSION is x.y.z");
    }

    static function check(ok:Bool, name:String):Void {
        if (!ok) {
            failures++;
            Sys.println("FAIL " + name);
        }
    }
}
