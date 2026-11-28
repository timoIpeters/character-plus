package characterplus;

import hlx.runtime.ResolvedMember;

/// Reflection helpers: game objects are only read and called through these.
class Game {
    static var members:Map<String, ResolvedMember> = [];

    /// Value of a field, or null when the object is null or has no such field.
    public static function field(object:Dynamic, name:String):Dynamic {
        if (object == null) {
            return null;
        }

        try {
            return HlxRuntime.resolveField(object, name);
        } catch (_:Dynamic) {
            return null;
        }
    }

    /// Sets a field of a game object. Does nothing when the object is null.
    public static function set(object:Dynamic, name:String, value:Dynamic):Void {
        if (object != null) {
            HlxRuntime.setField(object, name, value);
        }
    }

    /// A game value as text, "" for null. Keeps all digits of an I64 such as `heroID`.
    public static function text(value:Dynamic):String {
        return value == null ? "" : Std.string(value);
    }

    /// A game value as Int, or `fallback` when it is null or not a number.
    public static function integer(value:Dynamic, fallback:Int = 0):Int {
        if (value == null) {
            return fallback;
        }

        var n = Std.parseFloat(Std.string(value));

        return Math.isFinite(n) ? Std.int(n) : fallback;
    }

    /// Runtime type name of a game object, e.g. `h2d.Text`.
    public static function typeName(object:Dynamic):String {
        return hl.Type.getDynamic(object).getTypeName();
    }

    // Looks up a method of a game type once and caches it. Throws when the game has no such method.
    static function member(type:String, name:String):ResolvedMember {
        var key = type + "." + name;

        if (members.exists(key)) {
            return members[key];
        }

        var t = HlxRuntime.resolveType(type);
        var m = t == null ? null : HlxRuntime.resolveMember(t, name);

        if (m == null) {
            throw "Game member unavailable: " + key;
        }

        members[key] = m;

        return m;
    }

    /// Calls the method `name` declared on game type `type`.
    public static function call(type:String, name:String, object:Dynamic, ?args:Array<Dynamic>):Dynamic {
        var all:Array<Dynamic> = [object];

        if (args != null) {
            for (a in args) {
                all.push(a);
            }
        }

        return HlxRuntime.callResolved(member(type, name), all);
    }

    /// Calls the static method `name` of game type `type`.
    public static function staticCall(type:String, name:String, args:Array<Dynamic>):Dynamic {
        var t = HlxRuntime.resolveType(type);
        var m = t == null ? null : HlxRuntime.resolveStaticMember(t, name);

        if (m == null) {
            throw "Game member unavailable: " + type + "::" + name;
        }

        return HlxRuntime.callResolved(m, args);
    }

    /// Value of the static field `name` of game type `type`, or null when it doesn't exist.
    public static function staticField(type:String, name:String):Dynamic {
        var t = HlxRuntime.resolveType(type);

        return t == null ? null : HlxRuntime.resolveStaticField(t, name);
    }

    /// Creates the game UI component `name` (e.g. `text`, `button-icon`) as a child of `parent` and returns it.
    /// It gets the game's CSS like the game's own components. `className` sets its CSS class, `id` its id.
    public static function component(name:String, parent:Dynamic, args:Array<Dynamic>, ?className:String, ?id:String):Dynamic {
        var attributes:Dynamic = {};

        // `class` is a Haxe keyword, so the attributes are set by name.
        if (className != null) {
            Reflect.setField(attributes, "class", className);
        }

        if (id != null) {
            Reflect.setField(attributes, "id", id);
        }

        // createNew takes the parent's `dom`, not the h2d object.
        return field(staticCall("domkit.Properties", "createNew", [name, field(parent, "dom"), args, attributes]), "obj");
    }

    /// Takes `child` out of the layout of `flow` and the game's CSS positioning, to place it by hand.
    public static function absolute(flow:Dynamic, child:Dynamic):Void {
        var props = call("h2d.Flow", "getProperties", flow, [child]);
        call("h2d.FlowProperties", "set_isAbsolute", props, [true]);
        var dom = field(child, "dom");

        if (dom != null) {
            call("domkit.Properties", "initStyle", dom, ["position", true]);
        }
    }

    /// A parameterless game enum value. The game compares these by identity, so it must be the game's own.
    public static function enumValue(type:String, name:String):Dynamic {
        var t = HlxRuntime.resolveType(type);

        if (t == null) {
            throw "Game type unavailable: " + type;
        }

        return HlxRuntime.resolveStaticField(t, name);
    }

    /// Creates an instance of game type `type` through its constructor with `args`.
    public static function create(type:String, args:Array<Dynamic>):Dynamic {
        var t = HlxRuntime.resolveType(type);

        if (t == null) {
            throw "Game type unavailable: " + type;
        }

        return HlxRuntime.constructInstanceByName(t, args.length, args);
    }

    /// Elements of a game array (`hl.types.ArrayObj`, `ArrayDyn`, `ArrayBytes_*`) or of a list that holds one in `array`.
    public static function elements(array:Dynamic):Array<Dynamic> {
        if (array == null) {
            return [];
        }

        var type = typeName(array);

        if (type != "hl.types.ArrayObj" && type != "hl.types.ArrayDyn" && !StringTools.startsWith(type, "hl.types.ArrayBytes")) {
            return elements(field(array, "array"));
        }

        var count = integer(field(array, "length"));

        return [for (i in 0...count) call(type, "getDyn", array, [i])];
    }

    /// A game `hl.types.ArrayObj` holding `items`. Game code can't read the mod's own arrays.
    public static function gameArray(items:Array<Dynamic>):Dynamic {
        var array = create("hl.types.ArrayObj", []);

        for (item in items) {
            call("hl.types.ArrayObj", "push", array, [item]);
        }

        return array;
    }
}
