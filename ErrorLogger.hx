package;
#if sys
import sys.FileSystem;
import sys.io.File;
import haxe.io.Path;
#end
class ErrorLogger {
    public static var root:String = "";
    public static function init():Void {
        #if sys
        root = Path.join([Path.directory(Sys.programPath()), "logs"]);
        try if (!FileSystem.exists(root)) FileSystem.createDirectory(root) catch(e:Dynamic) trace(e);
        #end
    }
    public static function write(message:String):Void {
        trace(message);
        #if sys
        try {
            if (root == "") init();
            var file = File.append(Path.join([root,"MusicSpectrum.log"]));
            file.writeString(Date.now().toString() + " | " + message + "\n");
            file.close();
        } catch(e:Dynamic) trace("Logger error: " + e);
        #end
    }
}
