package characterplus;

import haxe.Json;

/// Orders for the character list. `Manual` follows the order the user set.
enum abstract SortMode(String) to String {
    var Manual = "manual";
    var Name = "name";
    var Alias = "alias";
    var Kind = "class";
    var Level = "level";
    var Tag = "tag";

    public static function parse(s:String):Null<SortMode> {
        for (m in [Manual, Name, Alias, Kind, Level, Tag]) {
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

/// Per-character data (by `heroID`), sort mode, tag filter and manual order.
/// No game objects, so it is testable offline.
class CharacterData {
    public static inline var VERSION = 1;

    public var sort:SortMode = Manual;

    /// Shows only characters with this tag. Ignored when no character has it.
    public var filterTag:Null<String>;

    var order:Array<String> = [];
    var characters:Map<String, CharacterInfo> = [];

    public function new() {}

    /// `heroID` as text: digits, optional minus sign. An I64 loses digits as a Float.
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

    /// Distinct tags of all characters, case-insensitive, A-Z. A tag spelled differently on several
    /// characters is shown as the oldest character (lowest `heroID`) spells it.
    public function tags():Array<String> {
        var seen = new Map<String, String>();
        var ids = [for (id in characters.keys()) id];
        ids.sort(compareId);

        for (id in ids) {
            var tag = characters.get(id).tag;

            if (tag != null && !seen.exists(tag.toLowerCase())) {
                seen.set(tag.toLowerCase(), tag);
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
                case Alias: compareLast(get(a.id).alias, get(b.id).alias);
                case Kind: compareText(a.kind, b.kind);
                case Level: compareInt(b.level, a.level);
                case Tag: compareLast(get(a.id).tag, get(b.id).tag);
            }

            return c != 0 ? c : compareInt(index.get(a.id), index.get(b.id));
        });

        return result;
    }

    /// Whether a manual order is stored. Without one, the manual order is the game's order.
    public function hasManualOrder():Bool {
        return order.length > 0;
    }

    /// Forgets the manual order, so it is the game's order again.
    public function resetOrder():Void {
        order = [];
    }

    /// Moves a character by `delta` places in the shown list and stores that as the manual order.
    /// Characters hidden by the filter keep their places.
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
        // The shown characters take the places the shown characters had in the full order, in their new
        // order; the places in between stay with the hidden ones.
        var full = order.concat([for (s in shown) if (order.indexOf(s.id) < 0) s.id]);
        var next = 0;

        for (i in 0...full.length) {
            if (ids.indexOf(full[i]) >= 0) {
                full[i] = ids[next++];
            }
        }

        order = full;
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

    /// Reads the stored file. Throws on unexpected content.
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

    // A-Z, characters without a value last.
    static function compareLast(a:String, b:String):Int {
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

    // `heroID` text by number, also beyond the Int range: shorter is smaller, same length compares as text.
    static function compareId(a:String, b:String):Int {
        var na = StringTools.startsWith(a, "-");
        var nb = StringTools.startsWith(b, "-");

        if (na != nb) {
            return na ? -1 : 1;
        }

        var c = a.length != b.length ? compareInt(a.length, b.length) : (a < b ? -1 : (a > b ? 1 : 0));

        return na ? -c : c;
    }

    static function compareInt(a:Int, b:Int):Int {
        return a < b ? -1 : (a > b ? 1 : 0);
    }
}
