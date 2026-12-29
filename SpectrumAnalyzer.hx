package;
import sys.io.File;
import sys.FileSystem;
class SpectrumAnalyzer {
 public var lastError:String="";
 var samples:Array<Float>=[];
 var sampleRate:Int=44100;
 public function new(){}
 public function clear():Void {samples=[];}
 public function load(path:String):Bool {
  clear();try {
   var b=File.getBytes(path);if(b.length<44||b.getString(0,4)!="RIFF"||b.getString(8,4)!="WAVE")throw "Not WAV";
   var channels=1;var bits=16;var pos=12;var start=0;var length=0;
   while(pos+8<=b.length){var id=b.getString(pos,4);var n=b.getInt32(pos+4);if(n<0||pos+8+n>b.length)break;
    if(id=="fmt "){channels=b.getUInt16(pos+10);sampleRate=b.getInt32(pos+12);bits=b.getUInt16(pos+22);}
    if(id=="data"){start=pos+8;length=n;break;}pos+=8+n+(n%2);
   }
   if(start==0||bits!=16||channels<1)throw "Only PCM 16-bit WAV supported";
   var stride=channels*2;var step=Math.max(1,Std.int(sampleRate/11025));
   for(i in 0...Std.int(length/stride/step)){var off=start+i*stride*step;var sum=0.0;for(c in 0...channels){var s=b.getUInt16(off+c*2);sum+=(s>=32768?s-65536:s)/32768;}samples.push(sum/channels);}
   sampleRate=Std.int(sampleRate/step);return samples.length>0;
  }catch(e:Dynamic){lastError=Std.string(e);ErrorLogger.write("WAV decode: "+e);return false;}
 }
 public function getSpectrum(ms:Float,count:Int):Array<Float> {
  var out:Array<Float>=[];var center=Std.int(ms*sampleRate/1000);var window=512;
  for(i in 0...count){var f=2+i*i*180/count/count;var real=0.0;var imag=0.0;
   for(k in 0...window){var idx=center-window+k;var s=idx>=0&&idx<samples.length?samples[idx]:0.;var a=2*Math.PI*f*k/window;real+=s*Math.cos(a);imag+=s*Math.sin(a);}
   out.push(Math.min(1,Math.sqrt(real*real+imag*imag)/window*8));
  }return out;
 }
 public function detectBPM():Float {return 120;}
 public function detectBeatOffset(bpm:Float):Float {return 0;}
}
