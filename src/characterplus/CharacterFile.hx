package characterplus;

import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;

/// Reads and writes `CharacterData`. Writes go through `<path>.tmp` and keep the previous file as
/// `<path>.bak`. An unreadable file is never overwritten.
class CharacterFile {
    public final path:String;

    /// False after a failed load, so the unreadable file stays untouched.
    public var writable(default, null) = true;

    public function new(path:String) {
        this.path = path;
    }

    /// The stored data, from `<path>.bak` when the file is missing or can't be read, empty when neither
    /// can be read. `onError` gets the reason a file can't be read; the data is then read-only.
    public function load(onError:String->Void):CharacterData {
        var source = FileSystem.exists(path) ? path : path + ".bak";

        if (!FileSystem.exists(source)) {
            return new CharacterData();
        }

        try {
            return CharacterData.fromJson(File.getContent(source));
        } catch (e:Dynamic) {
            writable = false;
            onError(source + ": " + Std.string(e));
        }

        // A damaged file is shown from its `.bak`; saving stays off, so the damaged file can still be repaired.
        if (source == path && FileSystem.exists(path + ".bak")) {
            try {
                return CharacterData.fromJson(File.getContent(path + ".bak"));
            } catch (e:Dynamic) {
                onError(path + ".bak: " + Std.string(e));
            }
        }

        return new CharacterData();
    }

    public function save(data:CharacterData):Void {
        if (!writable) {
            throw "not saved: " + path + " could not be read at start and is kept unchanged";
        }

        var dir = Path.directory(path);

        if (dir != "" && !FileSystem.exists(dir)) {
            FileSystem.createDirectory(dir);
        }

        File.saveContent(path + ".tmp", data.toJson());

        if (FileSystem.exists(path)) {
            if (FileSystem.exists(path + ".bak")) {
                FileSystem.deleteFile(path + ".bak");
            }

            FileSystem.rename(path, path + ".bak");
        }

        FileSystem.rename(path + ".tmp", path);
    }
}
