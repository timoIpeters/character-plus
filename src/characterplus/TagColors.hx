package characterplus;

/// One color of the tag palette.
typedef TagColor = {
    name:String,
    rgb:Int,
}

/// Tag colors for the right-click menu, light enough for the dark badge.
class TagColors {
    public static final PALETTE:Array<TagColor> = [
        {name: "Red", rgb: 0xE5604D},
        {name: "Orange", rgb: 0xF0983F},
        {name: "Yellow", rgb: 0xF0D16A},
        {name: "Green", rgb: 0x78C46C},
        {name: "Blue", rgb: 0x62A0E6},
        {name: "Purple", rgb: 0xB383E6},
        {name: "Grey", rgb: 0xBDB3AA},
    ];

    /// Color of a new tag.
    public static inline var DEFAULT = 0x62A0E6;
}
