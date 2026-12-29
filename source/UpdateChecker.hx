package;
#if sys
import sys.thread.Thread;
#end
import haxe.Json;
class UpdateChecker {
    public static var currentVersion:String = "1.1.3";
    public static var message:String = "";
    public static var busy:Bool = false;
    public static function check():Void {
        #if sys
        if (busy) return;
        busy = true;
        message = "Checking...";
        Thread.create(function() {
            try {
                var http = new haxe.Http("https://api.github.com/repos/nodmiz3/Music-Spectrum/releases/latest");
                http.setHeader("User-Agent", "MusicSpectrum");
                http.setHeader("Accept", "application/vnd.github+json");
                http.onData = function(data:String) {
                    try {
                        var obj:Dynamic = Json.parse(data);
                        var latest:String = Std.string(obj.tag_name);
                        var a = latest.charAt(0) == "v" ? latest.substr(1) : latest;
                        var b = currentVersion;
                        message = compare(a,b) > 0 ? "Update available: " + latest : "Latest version: " + latest;
                    } catch(e:Dynamic) message = "Invalid release response: " + e;
                };
                http.onError = function(e:String) { message = "Update check failed: " + e; ErrorLogger.write(message); };
                http.request(false);
            } catch(e:Dynamic) { message = "Update check failed: " + e; ErrorLogger.write(message); }
            busy = false;
        });
        #else
        message = "Unsupported platform";
        #end
    }
    static function compare(a:String,b:String):Int {
        var x=a.split("."), y=b.split(".");
        for (i in 0...3) {
            var u=Std.parseInt(i<x.length ? x[i] : "0");
            var v=Std.parseInt(i<y.length ? y[i] : "0");
            var uu = u == null ? 0 : u; var vv = v == null ? 0 : v;
            if (uu != vv) return uu > vv ? 1 : -1;
        }
        return 0;
    }
}
