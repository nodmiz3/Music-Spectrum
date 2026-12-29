package;
import sys.FileSystem;
import sys.io.Process;
import haxe.io.Path;
class AudioConverter {
 public static var lastError:String="";
 public static function hasFFmpeg():Bool {try{var p=new Process("ffmpeg",["-version"]);var ok=p.exitCode()==0;p.close();return ok;}catch(e:Dynamic){return false;}}
 public static function convert(path:String):String {
  if(StringTools.endsWith(path.toLowerCase(),".wav"))return path;
  if(!hasFFmpeg()){lastError="FFmpeg not found";ErrorLogger.write(lastError);return null;}
  var out=Path.join([Path.directory(Sys.programPath()),"analysis_"+Std.string(Date.now().getTime())+".wav"]);
  try{var p=new Process("ffmpeg",["-y","-loglevel","error","-i",path,"-ac","1","-ar","11025","-acodec","pcm_s16le",out]);var ok=p.exitCode()==0;p.close();if(ok)return out;lastError="FFmpeg conversion failed";}catch(e:Dynamic){lastError=Std.string(e);}
  ErrorLogger.write(lastError);return null;
 }
 public static function cleanup(path:String,original:String):Void {if(path!=null&&path!=original&&FileSystem.exists(path))try FileSystem.deleteFile(path) catch(e:Dynamic){};}
}
