package;

import haxe.io.Path;
import sys.FileSystem;

class AudioConverter
{
    public static function convert(path:String):String
    {
        if (!FileSystem.exists(path))
            return null;

        var ext = Path.extension(path).toLowerCase();

        if (ext != "mp3" && ext != "ogg" && ext != "wav")
            return null;

        var tempRoot = Sys.getEnv("TEMP");

        if (tempRoot == null || tempRoot == "")
            tempRoot = Sys.getCwd();

        var dir = Path.join([tempRoot, "MusicSpectrum"]);

        if (!FileSystem.exists(dir))
            FileSystem.createDirectory(dir);

        var output = Path.join([
            dir,
            "analysis_" +
            Std.string(Std.random(1000000000)) +
            ".wav"
        ]);

        try
        {
            var result = Sys.command("ffmpeg", [
                "-y",
                "-v", "error",
                "-i", path,
                "-vn",
                "-ac", "2",
                "-ar", "44100",
                "-c:a", "pcm_s16le",
                output
            ]);

            if (result == 0 && FileSystem.exists(output))
                return output;
        }
        catch (e:Dynamic)
        {
            trace(e);
        }

        return null;
    }

    public static function cleanup(path:String):Void
    {
        if (path == null)
            return;

        try
        {
            if (FileSystem.exists(path))
                FileSystem.deleteFile(path);
        }
        catch (e:Dynamic)
        {
            trace(e);
        }
    }
}
