package;
#if cpp
import llua.Lua;
import llua.LuaL;
import llua.State;
import sys.FileSystem;
import flixel.FlxG;
private class LuaEntry {public var state:State;public function new(s:State){state=s;}}
class LuaManager {
 var scripts:Array<LuaEntry>=[];
 public function new(){if(FileSystem.exists("scripts"))for(f in FileSystem.readDirectory("scripts"))if(StringTools.endsWith(f,".lua")){
  var s=LuaL.newstate();LuaL.openlibs(s);set(s,"camX",0);set(s,"camY",0);set(s,"camAngle",0);set(s,"camZoom",1);
  if(LuaL.dofile(s,"scripts/"+f)==0)scripts.push(new LuaEntry(s));else{ErrorLogger.write("Lua load error: "+f);Lua.close(s);}
 }}
 function set(s:State,k:String,v:Float):Void{Lua.pushnumber(s,v);Lua.setglobal(s,k);}
 function get(s:State,k:String,d:Float):Float{Lua.getglobal(s,k);var v=Lua.isnumber(s,-1)?Lua.tonumber(s,-1):d;Lua.pop(s,1);return v;}
 function call(s:State,k:String,?arg:Null<Float>):Void {Lua.getglobal(s,k);if(Lua.isfunction(s,-1)!=0){var n=0;if(arg!=null){Lua.pushnumber(s,arg);n=1;}if(Lua.pcall(s,n,0,0)!=0){ErrorLogger.write("Lua callback "+k+": "+Lua.tostring(s,-1));Lua.pop(s,1);}}else Lua.pop(s,1);}
 public function beatHit(beat:Int):Void {for(e in scripts){set(e.state,"curBeat",beat);call(e.state,"onBeatHit");}}
 public function update(elapsed:Float):Void {for(e in scripts){var s=e.state;set(s,"songElapsed",elapsed);call(s,"onUpdate",elapsed);FlxG.camera.scroll.x=get(s,"camX",FlxG.camera.scroll.x);FlxG.camera.scroll.y=get(s,"camY",FlxG.camera.scroll.y);FlxG.camera.angle=get(s,"camAngle",FlxG.camera.angle);FlxG.camera.zoom=get(s,"camZoom",FlxG.camera.zoom);set(s,"camZoom",FlxG.camera.zoom);}}
 public function destroy():Void{for(e in scripts)Lua.close(e.state);scripts=[];}
}
#else
class LuaManager {public function new(){} public function beatHit(b:Int):Void{} public function update(e:Float):Void{} public function destroy():Void{}}
#end
