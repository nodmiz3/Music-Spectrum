package;

import haxe.io.Bytes;
import sys.io.File;

class SpectrumAnalyzer
{
    public var sampleRate(default, null):Int = 44100;

    var samples:Array<Float> = [];

    static inline var FFT_SIZE:Int = 2048;

    public function new() {}

    public function clear():Void
    {
        samples = [];
    }

    public function load(path:String):Bool
    {
        clear();

        try
        {
            var b:Bytes = File.getBytes(path);

            if (b.length < 44 ||
                b.getString(0, 4) != "RIFF" ||
                b.getString(8, 4) != "WAVE")
                return false;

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
                    return false;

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

            if (format != 1 || bits != 16 ||
                channels < 1 || channels > 2 ||
                sampleRate <= 0 || dataStart < 0)
                return false;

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

            return samples.length > FFT_SIZE;
        }
        catch (e:Dynamic)
        {
            trace("Analyzer load error: " + e);
            clear();
            return false;
        }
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
                var tr = real[i];
                real[i] = real[j];
                real[j] = tr;

                var ti = imag[i];
                imag[i] = imag[j];
                imag[j] = ti;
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
                maxFreq / minFreq, bar / count
            );

            var f2 = minFreq * Math.pow(
                maxFreq / minFreq, (bar + 1) / count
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

            var normalized = peak * 2 / FFT_SIZE;

            result[bar] = Math.min(
                1,
                Math.sqrt(normalized * 14)
            );
        }

        return result;
    }

    // 周波数の変化から音の立ち上がりを検出
    function getOnsets(
        duration:Float,
        stepMs:Float
    ):Array<Float>
    {
        var result:Array<Float> = [];
        var previous:Array<Float> = [];

        var frameCount = Std.int(duration * 1000 / stepMs);

        for (frame in 0...frameCount)
        {
            var spectrum = getSpectrum(frame * stepMs, 32);
            var strength = 0.0;

            if (previous.length == 32)
            {
                for (i in 0...32)
                {
                    var diff = spectrum[i] - previous[i];

                    if (diff > 0)
                    {
                        var weight = (i >= 3 && i <= 20)
                            ? 1.5 : 1.0;

                        strength += diff * weight;
                    }
                }
            }

            result.push(strength);
            previous = spectrum;
        }

        return result;
    }

    // BPM自動推定
    public function detectBPM():Float
    {
        if (samples.length == 0)
            return 120;

        var duration = Math.min(
            60.0,
            samples.length / sampleRate
        );

        var stepMs = 20.0;
        var onset = getOnsets(duration, stepMs);

        if (onset.length < 150)
            return 120;

        var smoothed:Array<Float> = [];

        for (i in 0...onset.length)
        {
            var sum = 0.0;
            var count = 0;

            for (j in -2...3)
            {
                var index = i + j;

                if (index >= 0 && index < onset.length)
                {
                    sum += onset[index];
                    count++;
                }
            }

            smoothed.push(sum / count);
        }

        var mean = 0.0;

        for (v in smoothed)
            mean += v;

        mean /= smoothed.length;

        var centered:Array<Float> = [];

        for (v in smoothed)
            centered.push(v - mean);

        var scores:Array<Float> = [];

        for (candidate in 60...241)
        {
            var lag = Std.int(Math.round(
                60000.0 / (candidate * stepMs)
            ));

            var score = 0.0;
            var count = 0;
            var segmentLength = 500;
            var start = 0;

            while (start < centered.length)
            {
                var end = Std.int(Math.min(
                    centered.length,
                    start + segmentLength
                ));

                var localScore = 0.0;
                var localCount = 0;

                for (i in (start + lag)...end)
                {
                    localScore +=
                        centered[i] * centered[i - lag];

                    localCount++;
                }

                if (localCount > 0)
                {
                    score += localScore / localCount;
                    count++;
                }

                start += segmentLength;
            }

            if (count > 0)
                score /= count;

            scores.push(score);
        }

        var bestBPM = 120.0;
        var bestScore = -1.0;

        for (candidate in 60...241)
        {
            var score = scores[candidate - 60];

            var half = Std.int(candidate / 2);
            var doubleBPM = candidate * 2;

            if (half >= 60 && half <= 240)
                score += scores[half - 60] * 0.25;

            if (doubleBPM >= 60 && doubleBPM <= 240)
                score += scores[doubleBPM - 60] * 0.25;

            if (candidate < 75 || candidate > 200)
                score *= 0.95;

            if (score > bestScore)
            {
                bestScore = score;
                bestBPM = candidate;
            }
        }

        return bestBPM;
    }

    // 最初のビート位置を推定
    public function detectBeatOffset(bpm:Float):Float
    {
        if (samples.length == 0 || bpm <= 0)
            return 0;

        var beatLength = 60000.0 / bpm;
        var stepMs = 10.0;

        var duration = Math.min(
            20.0,
            samples.length / sampleRate
        );

        var onset = getOnsets(duration, stepMs);

        var bestOffset = 0.0;
        var bestScore = -1.0;

        var candidates = Std.int(beatLength / stepMs);

        for (candidate in 0...candidates)
        {
            var score = 0.0;
            var count = 0;

            var timeMs = candidate * stepMs;

            while (timeMs < duration * 1000)
            {
                var index = Std.int(timeMs / stepMs);

                if (index >= 0 && index < onset.length)
                {
                    score += onset[index];
                    count++;
                }

                timeMs += beatLength;
            }

            if (count > 0)
                score /= count;

            if (score > bestScore)
            {
                bestScore = score;
                bestOffset = candidate * stepMs;
            }
        }

        return bestOffset;
    }
}
