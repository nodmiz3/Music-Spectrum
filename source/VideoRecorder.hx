package;
#if sys
import sys.FileSystem;
import sys.io.File;
import sys.io.Process;
import haxe.io.Path;
import openfl.display.BitmapData;
import openfl.display.PNGEncoderOptions;
import openfl.display.IBitmapDrawable;
#end
class VideoRecorder {
    public var recording(default,null):Bool = false;
    public var lastResult(default,null):String = "";
    public var fps:Int = 15;
    public var maxSeconds:Int = 20;
    var timer:Float = 0;
    var frames:Int = 0;
    var folder:String = "";
    var output:String = "";
    public function new() {}
    public function start():Void {
        #if sys
        if (recording) return;
        if (!AudioConverter.hasFFmpeg()) { lastResult = "Recording requires FFmpeg"; ErrorLogger.write(lastResult); return; }
        var stamp = Date.now().getTime();
        var root = Path.join([Path.directory(Sys.programPath()),"recordings"]);
        if (!FileSystem.exists(root)) FileSystem.createDirectory(root);
        folder = Path.join([root,"frames_"+stamp]); FileSystem.createDirectory(folder);
        output = Path.join([root,"MusicSpectrum_"+stamp+".mp4"]);
        frames = 0; timer = 0; recording = true; lastResult = "Recording...";
        #end
    }
    public function update(elapsed:Float, drawable:Dynamic):Void {
        #if sys
        if (!recording) return;
        timer += elapsed;
        var target = Std.int(Math.floor(timer * fps));
        if (target > frames) {
            // Capture the OpenFL game display, including camera effects and UI.
            try {
                var bmp = new BitmapData(1000,600,false,0xff101018);
                bmp.draw(cast drawable);
                var png = bmp.encode(bmp.rect, new PNGEncoderOptions());
                File.saveBytes(Path.join([folder, "frame_"+StringTools.lpad(Std.string(frames),"0",6)+".png"]),haxe.io.Bytes.ofData(png));
                bmp.dispose(); frames++;
            } catch(e:Dynamic) { ErrorLogger.write("Capture error: " + e); stop(); return; }
        }
        if (timer >= maxSeconds) stop();
        #end
    }
    public function stop():Void {
        #if sys
        if (!recording) return;
        recording = false;
        if (frames == 0) { lastResult = "No frames captured"; return; }
        try {
            var pattern = Path.join([folder,"frame_%06d.png"]);
            var p = new Process("ffmpeg",["-y","-loglevel","error","-framerate",Std.string(fps),"-i",pattern,"-c:v","libx264","-pix_fmt","yuv420p",output]);
            var code = p.exitCode(); p.close();
            if (code != 0) { lastResult = "Video encoding failed; PNG frames retained"; ErrorLogger.write(lastResult); return; }
            for (f in FileSystem.readDirectory(folder)) FileSystem.deleteFile(Path.join([folder,f]));
            FileSystem.deleteDirectory(folder);
            lastResult = "Saved: " + output;
        } catch(e:Dynamic) { lastResult = "Recording error: " + e; ErrorLogger.write(lastResult); }
        #end
    }
}
