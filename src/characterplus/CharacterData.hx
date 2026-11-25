package characterplus;

import haxe.Json;

/// Orders for the character list. `Manual` follows the order the user set.
enum abstract SortMode(String) to String {
    var Manual = "manual";
    var Name = "name";
    var Kind = "class";
    var Level = "level";
    var Tag = "tag";

    public static function parse(s:String):Null<SortMode> {
        for (m in [Manual, Name, Kind, Level, Tag]) {
            if ((m : String) == s) {
                return m;
            }
        }

        return null;
    }
}

/// What the user set for one character. Empty fields are not stored.
typedef CharacterInfo = {
    ?alias:String,
    ?tag:String,
    ?tagColor:Int,
    ?note:String,
}

/// One entry of the game's character list, reduced to what sorting and filtering need.
typedef ListEntry = {
    id:String,
    name:String,
    kind:String,
    level:Int,
}

/// Aliases, tags, notes, manual order, sort mode and tag filter, keyed by the character's `heroID`.
/// Holds no game objects, so it can be tested without the game.
class CharacterData {
    public static inline var VERSION = 1;

    public var sort:SortMode = Manual;

    /// Shows only characters with this tag. Ignored when no character has it.
    public var filterTag:Null<String>;

    var order:Array<String> = [];
    var characters:Map<String, CharacterInfo> = [];

    public function new() {}

    /// `heroID` as text: digits with an optional minus sign. The game's I64 must not pass through a Float.
    public static function validId(id:String):Bool {
        return id != null && ~/^-?[0-9]+$/.match(id);
    }

    public function get(id:String):CharacterInfo {
        var info = characters.get(id);

        return info == null ? {} : info;
    }

    public function setAlias(id:String, alias:String):Void {
        update(id, info -> info.alias = clean(alias));
    }

    /// Sets the tag text and color. An empty text removes the tag and its color.
    public function setTag(id:String, text:String, color:Int):Void {
        update(id, info -> {
            info.tag = clean(text);
            info.tagColor = info.tag == null ? null : color & 0xFFFFFF;
        });
    }

    public function setNote(id:String, note:String):Void {
        update(id, info -> info.note = clean(note));
    }

    /// Distinct tags of all characters, case-insensitive, A-Z.
    public function tags():Array<String> {
        var seen = new Map<String, String>();

        for (info in characters) {
            if (info.tag != null && !seen.exists(info.tag.toLowerCase())) {
                seen.set(info.tag.toLowerCase(), info.tag);
            }
        }

        var list = [for (t in seen) t];
        list.sort((a, b) -> compareText(a, b));

        return list;
    }

    /// The list as shown: filtered by `filterTag`, then sorted by `sort`. Ties keep the game's order.
    public function arrange(entries:Array<ListEntry>):Array<ListEntry> {
        var shown = entries;

        if (filterTag != null && hasTag(entries, filterTag)) {
            shown = entries.filter(e -> sameTag(get(e.id).tag, filterTag));
        }

        var index = new Map<String, Int>();

        for (i in 0...entries.length) {
            index.set(entries[i].id, i);
        }

        var manual = new Map<String, Int>();

        for (i in 0...order.length) {
            manual.set(order[i], i);
        }

        var result = shown.copy();
        result.sort((a, b) -> {
            var c = switch (sort) {
                case Manual: compareInt(position(manual, a.id), position(manual, b.id));
                case Name: compareText(a.name, b.name);
                case Kind: compareText(a.kind, b.kind);
                case Level: compareInt(b.level, a.level);
                case Tag: compareTag(get(a.id).tag, get(b.id).tag);
            }

            return c != 0 ? c : compareInt(index.get(a.id), index.get(b.id));
        });

        return result;
    }

    /// Moves a character by `delta` places in the manual order of the list as currently shown.
    /// Characters missing from the stored order keep their shown position.
    public function move(shown:Array<ListEntry>, id:String, delta:Int):Void {
        var ids = [for (e in shown) e.id];
        var from = ids.indexOf(id);

        if (from < 0) {
            return;
        }

        var to = from + delta;

        if (to < 0) {
            to = 0;
        }

        if (to > ids.length - 1) {
            to = ids.length - 1;
        }

        ids.splice(from, 1);
        ids.insert(to, id);
        // Characters hidden by the filter keep their stored place after the shown ones.
        order = ids.concat(order.filter(o -> ids.indexOf(o) < 0));
    }

    public function toJson():String {
        var chars:Dynamic = {};

        for (id => info in characters) {
            Reflect.setField(chars, id, info);
        }

        var out:Dynamic = {
            version: VERSION,
            sort: (sort : String),
            order: order,
            characters: chars,
        };

        if (filterTag != null) {
            out.filterTag = filterTag;
        }

        return Json.stringify(out, null, "  ");
    }

    /// Reads the stored file. Throws on anything unexpected, so the caller can keep the file untouched.
    public static function fromJson(text:String):CharacterData {
        var raw:Dynamic = Json.parse(text);

        if (raw == null || raw.version != VERSION) {
            throw "unknown file version";
        }

        var data = new CharacterData();
        var sort = SortMode.parse(raw.sort);

        if (sort != null) {
            data.sort = sort;
        }

        if (Std.isOfType(raw.filterTag, String)) {
            data.filterTag = raw.filterTag;
        }

        if (raw.order != null) {
            if (!Std.isOfType(raw.order, Array)) {
                throw "order is not a list";
            }

            for (id in (raw.order : Array<Dynamic>)) {
                if (!Std.isOfType(id, String) || !validId(id)) {
                    throw "invalid id in order: " + id;
                }

                data.order.push(id);
            }
        }

        var chars:Dynamic = raw.characters;

        if (chars == null || !Reflect.isObject(chars)) {
            throw "characters is not an object";
        }

        for (id in Reflect.fields(chars)) {
            if (!validId(id)) {
                throw "invalid character id: " + id;
            }

            var v:Dynamic = Reflect.field(chars, id);
            var info:CharacterInfo = {
                alias: textField(v.alias),
                tag: textField(v.tag),
                tagColor: Std.isOfType(v.tagColor, Int) ? v.tagColor : null,
                note: textField(v.note),
            };
            data.update(id, i -> {
                i.alias = info.alias;
                i.tag = info.tag;
                i.tagColor = info.tag == null ? null : info.tagColor;
                i.note = info.note;
            });
        }

        return data;
    }

    function update(id:String, change:CharacterInfo->Void):Void {
        if (!validId(id)) {
            throw "invalid character id: " + id;
        }

        var info:CharacterInfo = Reflect.copy(get(id));
        change(info);

        for (f in Reflect.fields(info)) {
            if (Reflect.field(info, f) == null) {
                Reflect.deleteField(info, f);
            }
        }

        if (Reflect.fields(info).length == 0) {
            characters.remove(id);
        } else {
            characters.set(id, info);
        }
    }

    static function textField(v:Dynamic):Null<String> {
        return Std.isOfType(v, String) ? clean(v) : null;
    }

    static function clean(s:String):Null<String> {
        if (s == null) {
            return null;
        }

        s = StringTools.trim(s);

        return s == "" ? null : s;
    }

    function hasTag(entries:Array<ListEntry>, tag:String):Bool {
        for (e in entries) {
            if (sameTag(get(e.id).tag, tag)) {
                return true;
            }
        }

        return false;
    }

    static function sameTag(a:String, b:String):Bool {
        return a != null && b != null && a.toLowerCase() == b.toLowerCase();
    }

    static function position(manual:Map<String, Int>, id:String):Int {
        var p = manual.get(id);

        return p == null ? 0x7FFFFFFF : p;
    }

    // Tagged characters first, A-Z by tag; untagged last.
    static function compareTag(a:String, b:String):Int {
        if (a == null || b == null) {
            return a == b ? 0 : (a == null ? 1 : -1);
        }

        return compareText(a, b);
    }

    static function compareText(a:String, b:String):Int {
        a = a == null ? "" : a.toLowerCase();
        b = b == null ? "" : b.toLowerCase();

        return a < b ? -1 : (a > b ? 1 : 0);
    }

    static function compareInt(a:Int, b:Int):Int {
        return a < b ? -1 : (a > b ? 1 : 0);
    }
}
