package;
import flixel.*;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.sound.FlxSound;
import flixel.util.FlxColor;
import openfl.media.Sound;
import lime.ui.FileDialog;
import lime.ui.FileDialogType;
import sys.FileSystem;
import haxe.io.Path;

class PlayState extends FlxState {
 var music:FlxSound;
 var analyzer = new SpectrumAnalyzer();
 var lua:LuaManager;
 var recorder = new VideoRecorder();
 var tracks:Array<String> = [];
 var trackIndex:Int = -1;
 var bars:Array<FlxSprite> = [];
 var labels:Array<FlxText> = [];
 var controls:Array<FlxButton> = [];
 var status:FlxText;
 var fpsText:FlxText;
 var barCount:Int = 32;
 var mode:Int = 0;
 var language:Int = 0;
 var fullscreen:Bool = false;
 var lastBeat:Int = -1;
 var bpm:Float = 120;
 var beatOffset:Float = 0;
 var volume:Float = 0.8;
 var speed:Float = 1;
 var looping:Bool = false;
 var analysisFile:String = null;
 var currentPath:String = null;
 var updateChecker = new UpdateChecker();
 override public function create():Void {
  super.create();
  FlxG.mouse.visible = true;
  FlxG.autoPause = false;
  var bg = new FlxSprite().makeGraphic(1000,600,FlxColor.fromRGB(12,12,22)); add(bg);
  status = text(20,15,960,18,"MusicSpectrum",true);
  fpsText = text(810,40,170,16,"FPS: --",true);
  button(20,510,"Open",openTrack);
  button(145,510,"Next",nextTrack);
  button(270,510,"Play/Pause",pauseTrack);
  button(395,510,"Stop",stopTrack);
  button(520,510,"Bars",changeBars);
  button(645,510,"Mode",changeMode);
  button(770,510,"Language",changeLanguage);
  button(20,555,"Updates",checkUpdate);
  button(145,555,"Record",toggleRecord);
  button(270,555,"Fullscreen",toggleFullscreen);
  button(395,555,"Vol -",function(){volume=Math.max(0,volume-0.1);applyAudio();});
  button(520,555,"Vol +",function(){volume=Math.min(1,volume+0.1);applyAudio();});
  button(645,555,"Speed -",function(){speed=Math.max(0.5,speed-0.1);applyAudio();});
  button(770,555,"Speed +",function(){speed=Math.min(2,speed+0.1);applyAudio();});
  button(895,555,"Loop",function(){looping=!looping;if(music!=null)music.looped=looping;});
  buildBars();
  lua = new LuaManager();
  var defaults=["assets/music/song.ogg","assets/music/song.mp3","assets/music/song.wav"];
  for (f in defaults) if (FileSystem.exists(f)) {tracks.push(f);playIndex(0);break;}
 }
 function text(x:Float,y:Float,w:Float,size:Int,s:String,ui:Bool):FlxText {
  var t=new FlxText(x,y,w,s,size); if(FileSystem.exists("assets/fonts/vcr.ttf"))t.font="assets/fonts/vcr.ttf";
  t.scrollFactor.set(0,0);add(t);if(ui)labels.push(t);return t;
 }
 function button(x:Float,y:Float,s:String,fn:Void->Void):Void {
  var b=new FlxButton(x,y,s,fn);b.setGraphicSize(115,32);b.updateHitbox();b.scrollFactor.set(0,0);add(b);controls.push(b);
 }
 function buildBars():Void {
  for(b in bars){remove(b,true);b.destroy();}bars=[];
  for(i in 0...barCount){var b=new FlxSprite().makeGraphic(1,1,FlxColor.fromHSB(180+i*170/barCount,0.8,1));add(b);bars.push(b);}
 }
 function changeBars():Void {barCount=barCount==8?16:barCount==16?32:barCount==32?64:barCount==64?128:8;buildBars();}
 function changeMode():Void {mode=(mode+1)%3;}
 function changeLanguage():Void {language=1-language;status.text=language==0?"日本語モード":"English mode";}
 function toggleFullscreen():Void {fullscreen=!fullscreen;FlxG.fullscreen=fullscreen;for(b in controls)b.visible=!fullscreen;for(t in labels)t.visible=!fullscreen;}
 function openTrack():Void {
  var dialog=new FileDialog();dialog.onSelect.add(function(p:String){tracks.push(p);playIndex(tracks.length-1);});
  dialog.browse(FileDialogType.OPEN,"*.mp3;*.ogg;*.wav",null,"Add music to playlist");
 }
 function playIndex(i:Int):Void {
  if(i<0||i>=tracks.length)return;
  stopTrack();trackIndex=i;currentPath=tracks[i];
  try {
   analysisFile=AudioConverter.convert(currentPath);
   if(analysisFile!=null && analyzer.load(analysisFile)){bpm=analyzer.detectBPM();beatOffset=analyzer.detectBeatOffset(bpm);}else ErrorLogger.write("Analysis unavailable: "+currentPath);
   var sound=Sound.fromFile(currentPath);
   music=new FlxSound();music.load(sound,looping);FlxG.sound.list.add(music);applyAudio();music.play();lastBeat=-1;
   status.text=Path.withoutDirectory(currentPath)+" ("+(trackIndex+1)+"/"+tracks.length+")";
  }catch(e:Dynamic){ErrorLogger.write("Music load: "+e);status.text="Error: "+e;}
 }
 function nextTrack():Void {if(tracks.length>0)playIndex((trackIndex+1)%tracks.length);}
 function pauseTrack():Void {if(music!=null){if(music.playing)music.pause();else music.resume();}}
 function stopTrack():Void {
  if(music!=null){music.stop();FlxG.sound.list.remove(music,true);music=null;}
  if(analysisFile!=null)AudioConverter.cleanup(analysisFile,currentPath);
  analysisFile=null;analyzer.clear();
 }
 function applyAudio():Void {if(music!=null){music.volume=volume;music.pitch=speed;}}
 function checkUpdate():Void {UpdateChecker.check();status.text="Checking releases...";}
 function toggleRecord():Void {if(recorder.recording)recorder.stop();else recorder.start();status.text=recorder.lastResult;}
 override public function update(elapsed:Float):Void {
  super.update(elapsed);
  if(FlxG.keys.justPressed.F11)toggleFullscreen();
  fpsText.text="FPS: "+Std.int(elapsed > 0 ? 1 / elapsed : 0)+" | "+barCount+" bars | "+["Bars","Mirror","Wave"][mode];
  if(music!=null && music.playing && bpm>0){
   var beat=Std.int(Math.floor((music.time-beatOffset)/(60000/bpm)));
   if(beat>=0&&beat!=lastBeat){lastBeat=beat;FlxG.camera.zoom+=0.05;if(lua!=null)lua.beatHit(beat);}
   if(!looping&&music.time>=music.length-50&&music.length>0)nextTrack();
  }
  if(lua!=null)lua.update(elapsed);
  FlxG.camera.zoom+=(1-FlxG.camera.zoom)*(1-Math.exp(-elapsed*8));
  var values:Array<Float>=[];
  if(music!=null&&music.playing)values=analyzer.getSpectrum(music.time,barCount);
  var width=FlxG.width*0.94/barCount;
  for(i in 0...barCount){
   var b=bars[i];var v=i<values.length?values[i]:0.01;
   var height=Math.max(2,Math.min(300,v*280));
   var x=FlxG.width*0.03+i*width;
   if(mode==1){x=FlxG.width/2+(i%2==0?-1:1)*Math.floor(i/2)*width;}
   if(mode==2)height=4+Math.abs(Math.sin(i*0.35+musicTime()/400))*height;
   b.scale.set(Math.max(1,width-2),height);b.updateHitbox();b.x=x;b.y=410-height;
  }
  if(!UpdateChecker.busy && UpdateChecker.message!="" && status.text=="Checking releases...")status.text=UpdateChecker.message;
  if(recorder.recording){recorder.update(elapsed,FlxG.stage);if(!recorder.recording)status.text=recorder.lastResult;}
 }
 function musicTime():Float{return music==null?0:music.time;}
 override public function destroy():Void {if(recorder.recording)recorder.stop();if(lua!=null)lua.destroy();stopTrack();super.destroy();}
}
