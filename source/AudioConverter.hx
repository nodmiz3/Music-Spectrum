package;

#if sys

import haxe.io.Path;
import sys.FileSystem;
import sys.io.Process;

class AudioConverter
{
    public static var lastError:String = "";

    public static function hasFFmpeg():Bool
    {
        try
        {
            var p = new Process(
                "ffmpeg",
                ["-version"]
            );

            var code = p.exitCode();
            p.close();

            return code == 0;
        }
        catch (e:Dynamic)
        {
            return false;
        }
    }

    public static function convert(path:String):String
    {
        lastError = "";

        if (!FileSystem.exists(path))
        {
            lastError = "File not found: " + path;
            return null;
        }

        var ext = Path.extension(path).toLowerCase();

        if (ext == "wav")
            return path;

        if (ext != "mp3" && ext != "ogg")
        {
            lastError = "Unsupported audio format: " + ext;
            return null;
        }

        if (!hasFFmpeg())
        {
            lastError =
                "FFmpeg was not found. " +
                "MP3/OGG spectrum analysis requires FFmpeg.";

            return null;
        }

        var tempRoot = Sys.getEnv("TEMP");

        if (tempRoot == null || tempRoot == "")
            tempRoot = Sys.getCwd();

        var dir = Path.join([
            tempRoot,
            "MusicSpectrum"
        ]);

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
            var p = new Process("ffmpeg", [
                "-y",
                "-v", "error",
                "-i", path,
                "-vn",
                "-ac", "2",
                "-ar", "44100",
                "-c:a", "pcm_s16le",
                output
            ]);

            var errorOutput = p.stderr.readAll().toString();
            var code = p.exitCode();
            p.close();

            if (code != 0 || !FileSystem.exists(output))
            {
                lastError = "FFmpeg conversion failed.";

                if (errorOutput != "")
                    lastError += " " + errorOutput;

                return null;
            }

            return output;
        }
        catch (e:Dynamic)
        {
            lastError = "FFmpeg error: " + Std.string(e);
            return null;
        }
    }

    public static function cleanup(
        analysisPath:String,
        originalPath:String
    ):Void
    {
        if (analysisPath == null ||
            analysisPath == originalPath)
            return;

        try
        {
            if (FileSystem.exists(analysisPath))
                FileSystem.deleteFile(analysisPath);
        }
        catch (e:Dynamic)
        {
            trace("Cleanup error: " + e);
        }
    }
}

#else

class AudioConverter
{
    public static var lastError:String = "";

    public static function hasFFmpeg():Bool
    {
        return false;
    }

    public static function convert(path:String):String
    {
        return null;
    }

    public static function cleanup(
        analysisPath:String,
        originalPath:String
    ):Void
    {
    }
}

#end
