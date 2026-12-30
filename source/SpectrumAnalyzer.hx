package;

import haxe.io.Bytes;

#if sys
import sys.io.File;
#end

class SpectrumAnalyzer
{
    public var sampleRate(default, null):Int = 44100;
    public var lastError:String = "";

    var samples:Array<Float> = [];

    static inline var FFT_SIZE:Int = 2048;

    public function new()
    {
    }

    public function clear():Void
    {
        samples = [];
        lastError = "";
    }

    public function load(path:String):Bool
    {
        clear();

        #if sys

        try
        {
            return loadBytes(File.getBytes(path));
        }
        catch (e:Dynamic)
        {
            lastError = "WAV read error: " + Std.string(e);
            return false;
        }

        #else

        lastError = "File reading is unavailable.";
        return false;

        #end
    }

    public function loadBytes(b:Bytes):Bool
    {
        clear();

        if (b.length < 44)
        {
            lastError = "WAV file is too small.";
            return false;
        }

        if (b.getString(0, 4) != "RIFF" ||
            b.getString(8, 4) != "WAVE")
        {
            lastError = "Invalid WAV header.";
            return false;
        }

        var channels = 0;
        var bits = 0;
        var format = 0;
        var dataStart = -1;
        var dataLength = 0;

        var pos = 12;

        while (pos + 8 <= b.length)
        {
            var id = b.getString(pos, 4);
            var size = b.getInt32(pos + 4);

            if (size < 0 || pos + 8 + size > b.length)
            {
                lastError = "Invalid WAV chunk.";
                return false;
            }

            if (id == "fmt " && size >= 16)
            {
                format = b.getUInt16(pos + 8);
                channels = b.getUInt16(pos + 10);
                sampleRate = b.getInt32(pos + 12);
                bits = b.getUInt16(pos + 22);
            }

            if (id == "data")
            {
                dataStart = pos + 8;
                dataLength = size;
            }

            pos += 8 + size + (size % 2);
        }

        if (format != 1)
        {
            lastError = "Unsupported WAV encoding. Use PCM.";
            return false;
        }

        if (bits != 16)
        {
            lastError = "Unsupported WAV bit depth. Use 16-bit PCM.";
            return false;
        }

        if (channels < 1 || channels > 2)
        {
            lastError = "Only mono/stereo WAV is supported.";
            return false;
        }

        if (sampleRate <= 0 || dataStart < 0)
        {
            lastError = "Invalid WAV audio data.";
            return false;
        }

        var frameBytes = channels * 2;
        var frames = Std.int(dataLength / frameBytes);

        for (i in 0...frames)
        {
            var total = 0.0;

            for (ch in 0...channels)
            {
                var p = dataStart + i * frameBytes + ch * 2;
                var value = b.getUInt16(p);

                if (value >= 32768)
                    value -= 65536;

                total += value / 32768.0;
            }

            samples.push(total / channels);
        }

        if (samples.length <= FFT_SIZE)
        {
            lastError = "WAV audio is too short.";
            return false;
        }

        return true;
    }

    public function getSpectrum(
        timeMs:Float,
        count:Int
    ):Array<Float>
    {
        var result:Array<Float> = [];

        for (i in 0...count)
            result.push(0);

        if (samples.length == 0)
            return result;

        var center = Std.int(timeMs * sampleRate / 1000);
        var start = center - Std.int(FFT_SIZE / 2);

        var real:Array<Float> = [];
        var imag:Array<Float> = [];

        for (i in 0...FFT_SIZE)
        {
            var index = start + i;
            var value = 0.0;

            if (index >= 0 && index < samples.length)
                value = samples[index];

            var window = 0.5 -
                0.5 * Math.cos(
                    2 * Math.PI * i / (FFT_SIZE - 1)
                );

            real.push(value * window);
            imag.push(0);
        }

        var j = 0;

        for (i in 1...FFT_SIZE)
        {
            var bit = FFT_SIZE >> 1;

            while ((j & bit) != 0)
            {
                j ^= bit;
                bit >>= 1;
            }

            j ^= bit;

            if (i < j)
            {
                var temp = real[i];
                real[i] = real[j];
                real[j] = temp;

                temp = imag[i];
                imag[i] = imag[j];
                imag[j] = temp;
            }
        }

        var len = 2;

        while (len <= FFT_SIZE)
        {
            var angle = -2 * Math.PI / len;
            var half = len >> 1;
            var offset = 0;

            while (offset < FFT_SIZE)
            {
                for (k in 0...half)
                {
                    var a = angle * k;
                    var wr = Math.cos(a);
                    var wi = Math.sin(a);

                    var p = offset + k;
                    var q = p + half;

                    var tr = wr * real[q] - wi * imag[q];
                    var ti = wr * imag[q] + wi * real[q];

                    real[q] = real[p] - tr;
                    imag[q] = imag[p] - ti;

                    real[p] += tr;
                    imag[p] += ti;
                }

                offset += len;
            }

            len *= 2;
        }

        var minFreq = 40.0;
        var maxFreq = Math.min(16000.0, sampleRate / 2);

        for (bar in 0...count)
        {
            var f1 = minFreq * Math.pow(
                maxFreq / minFreq,
                bar / count
            );

            var f2 = minFreq * Math.pow(
                maxFreq / minFreq,
                (bar + 1) / count
            );

            var bin1 = Std.int(f1 * FFT_SIZE / sampleRate);
            var bin2 = Std.int(f2 * FFT_SIZE / sampleRate);

            bin1 = Std.int(Math.max(1, bin1));
            bin2 = Std.int(Math.max(bin1 + 1, bin2));
            bin2 = Std.int(Math.min(FFT_SIZE >> 1, bin2));

            var peak = 0.0;

            for (bin in bin1...bin2)
            {
                var magnitude = Math.sqrt(
                    real[bin] * real[bin] +
                    imag[bin] * imag[bin]
                );

                peak = Math.max(peak, magnitude);
            }

            result[bar] = Math.min(
                1,
                Math.sqrt(peak * 28 / FFT_SIZE)
            );
        }

        return result;
    }

    public function detectBPM():Float
    {
        if (samples.length == 0)
            return 120;

        var duration = Math.min(
            30.0,
            samples.length / sampleRate
        );

        var stepMs = 20.0;
        var count = Std.int(duration * 1000 / stepMs);

        var onset:Array<Float> = [];
        var previous:Array<Float> = [];

        for (frame in 0...count)
        {
            var spectrum = getSpectrum(frame * stepMs, 32);
            var strength = 0.0;

            if (previous.length == 32)
            {
                for (i in 0...32)
                {
                    var diff = spectrum[i] - previous[i];

                    if (diff > 0)
                        strength += diff;
                }
            }

            onset.push(strength);
            previous = spectrum;
        }

        if (onset.length < 100)
            return 120;

        var bestBPM = 120.0;
        var bestScore = -1.0;

        for (candidate in 60...241)
        {
            var lag = Std.int(Math.round(
                60000.0 / (candidate * stepMs)
            ));

            var score = 0.0;

            for (i in lag...onset.length)
            {
                score += onset[i] * onset[i - lag];
            }

            score /= onset.length - lag;

            if (score > bestScore)
            {
                bestScore = score;
                bestBPM = candidate;
            }
        }

        return bestBPM;
    }

    public function detectBeatOffset(bpm:Float):Float
    {
        if (samples.length == 0 || bpm <= 0)
            return 0;

        var beatLength = 60000.0 / bpm;
        var stepMs = 20.0;

        var duration = Math.min(
            20.0,
            samples.length / sampleRate
        );

        var onset:Array<Float> = [];
        var previous:Array<Float> = [];

        var count = Std.int(duration * 1000 / stepMs);

        for (frame in 0...count)
        {
            var spectrum = getSpectrum(frame * stepMs, 32);
            var strength = 0.0;

            if (previous.length == 32)
            {
                for (i in 0...32)
                {
                    var diff = spectrum[i] - previous[i];

                    if (diff > 0)
                        strength += diff;
                }
            }

            onset.push(strength);
            previous = spectrum;
        }

        var bestOffset = 0.0;
        var bestScore = -1.0;

        var candidates = Std.int(beatLength / stepMs);

        for (candidate in 0...candidates)
        {
            var score = 0.0;
            var timeMs = candidate * stepMs;

            while (timeMs < duration * 1000)
            {
                var index = Std.int(timeMs / stepMs);

                if (index >= 0 && index < onset.length)
                    score += onset[index];

                timeMs += beatLength;
            }

            if (score > bestScore)
            {
                bestScore = score;
                bestOffset = candidate * stepMs;
            }
        }

        return bestOffset;
    }
}
