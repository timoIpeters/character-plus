package characterplus;

import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;

/// Reads and writes one JSON data file, e.g. `CharacterData` or `Snapshots`. Writes go through
/// `<path>.tmp` and keep the previous file as `<path>.bak`. An unreadable file is never overwritten.
class DataFile<T> {
    public final path:String;

    /// False after a failed load, so the unreadable file stays untouched.
    public var writable(default, null) = true;

    final parse:String->T;
    final serialize:T->String;
    final empty:Void->T;

    /// `parse` throws on text it can't read; `empty` gives the data when there is no file.
    public function new(path:String, parse:String->T, serialize:T->String, empty:Void->T) {
        this.path = path;
        this.parse = parse;
        this.serialize = serialize;
        this.empty = empty;
    }

    /// The stored data, from `<path>.bak` when the file is missing or can't be read, empty when neither
    /// can be read. `onError` gets the reason a file can't be read; the data is then read-only.
    public function load(onError:String->Void):T {
        var source = FileSystem.exists(path) ? path : path + ".bak";

        if (!FileSystem.exists(source)) {
            return empty();
        }

        try {
            return parse(File.getContent(source));
        } catch (e:Dynamic) {
            writable = false;
            onError(source + ": " + Std.string(e));
        }

        // A damaged file is shown from its `.bak`; saving stays off, so the damaged file can still be repaired.
        if (source == path && FileSystem.exists(path + ".bak")) {
            try {
                return parse(File.getContent(path + ".bak"));
            } catch (e:Dynamic) {
                onError(path + ".bak: " + Std.string(e));
            }
        }

        return empty();
    }

    public function save(data:T):Void {
        if (!writable) {
            throw "not saved: " + path + " could not be read at start and is kept unchanged";
        }

        var dir = Path.directory(path);

        if (dir != "" && !FileSystem.exists(dir)) {
            FileSystem.createDirectory(dir);
        }

        File.saveContent(path + ".tmp", serialize(data));

        if (FileSystem.exists(path)) {
            if (FileSystem.exists(path + ".bak")) {
                FileSystem.deleteFile(path + ".bak");
            }

            FileSystem.rename(path, path + ".bak");
        }

        FileSystem.rename(path + ".tmp", path);
    }
}
