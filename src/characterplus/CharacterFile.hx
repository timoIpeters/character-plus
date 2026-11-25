package characterplus;

import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;

/// Reads and writes `CharacterData`. A write goes to `<path>.tmp` first, the previous file is kept as
/// `<path>.bak`. A file that can't be read is never overwritten: `load` reports it and `writable` stays false.
class CharacterFile {
    public final path:String;

    /// False after a failed load, so the user's unreadable file is not replaced by an empty one.
    public var writable(default, null) = true;

    public function new(path:String) {
        this.path = path;
    }

    /// The stored data, from the backup when the main file is missing. Empty data when neither exists.
    /// `onError` gets the reason when a file exists but can't be read.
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

            return new CharacterData();
        }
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
