package;

class Localization {
    public static var japanese:Bool = true;
    public static function tr(ja:String, en:String):String return japanese ? ja : en;
    public static function toggle():Void japanese = !japanese;
}
