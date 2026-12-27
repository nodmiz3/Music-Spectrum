package;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.ui.FlxButton;
import flixel.sound.FlxSound;
import flixel.util.FlxColor;

import lime.ui.FileDialog;
import lime.ui.FileDialogType;

import openfl.media.Sound;

import sys.FileSystem;

class PlayState extends FlxState
{
    static inline var FONT_PATH:String = "assets/fonts/vcr.ttf";

    static inline var BAR_COUNT:Int = 32;
    static inline var BAR_WIDTH:Int = 23;
    static inline var BAR_GAP:Int = 6;

    static inline var BASE_Y:Int = 435;
    static inline var MAX_HEIGHT:Int = 280;

    var music:FlxSound;
    var analyzer:SpectrumAnalyzer;

    var bars:Array<FlxSprite> = [];
    var heights:Array<Float> = [];

    var title:FlxText;
    var status:FlxText;
    var volumeText:FlxText;
    var timeText:FlxText;
    var bpmText:FlxText;
    var offsetText:FlxText;
    var speedText:FlxText;

    var fullscreenButton:FlxButton;
    var loopButton:FlxButton;

    var normalButtons:Array<FlxButton> = [];

    var volume:Float = 0.8;
    var playbackSpeed:Float = 1.0;

    var paused:Bool = false;
    var hasSpectrum:Bool = false;
    var loopEnabled:Bool = false;

    var currentPath:String = "";
    var analysisPath:String = null;

    var isSpectrumFullscreen:Bool = false;

    var spectrumBaseY:Float = BASE_Y;
    var spectrumMaxHeight:Float = MAX_HEIGHT;

    // BPMとOffset
    var bpm:Float = 120;
    var beatOffset:Float = 0;

    var detectedBPM:Float = 120;
    var detectedOffset:Float = 0;

    var lastBeat:Int = -1;

    // FNF風ズーム
    var zoomEnabled:Bool = true;
    var zoomAmount:Float = 0.05;
    var zoomDecay:Float = 8.0;

    override public function create():Void
    {
        super.create();

        FlxG.mouse.visible = true;
        FlxG.autoPause = false;

        // HaxeFlixel全体の音量を100%に復元
        FlxG.sound.volume = 1.0;
        FlxG.sound.muted = false;

        // 標準音量ショートカットを無効化
        FlxG.sound.volumeDownKeys = [];
        FlxG.sound.volumeUpKeys = [];
        FlxG.sound.muteKeys = [];

        analyzer = new SpectrumAnalyzer();

        createBackground();
        createTexts();
        createSpectrum();
        createButtons();

        resizeSpectrum();
        loadDefault();
    }

    function createBackground():Void
    {
        var bg = new FlxSprite();

        bg.makeGraphic(
            1000,
            600,
            FlxColor.fromRGB(12, 12, 22)
        );

        add(bg);

        var line = new FlxSprite(30, BASE_Y + 3);

        line.makeGraphic(
            940,
            2,
            FlxColor.fromRGB(60, 60, 85)
        );

        add(line);
    }

    function createTexts():Void
    {
        title = new FlxText(
            20, 20, 960,
            "MUSIC SPECTRUM", 30
        );
        title.font = FONT_PATH;
        title.alignment = "center";
        add(title);

        status = new FlxText(
            20, 75, 960,
            "Select a music file", 16
        );
        status.font = FONT_PATH;
        status.alignment = "center";
        add(status);

        volumeText = new FlxText(
            20, 550, 200,
            "Volume: 80%", 16
        );
        volumeText.font = FONT_PATH;
        add(volumeText);

        speedText = new FlxText(
            20, 515, 200,
            "Speed: 1.0x", 16
        );
        speedText.font = FONT_PATH;
        add(speedText);

        bpmText = new FlxText(
            400, 550, 200,
            "BPM: ---", 16
        );
        bpmText.font = FONT_PATH;
        bpmText.alignment = "center";
        add(bpmText);

        offsetText = new FlxText(
            400, 515, 250,
            "Offset: 0ms", 16
        );
        offsetText.font = FONT_PATH;
        offsetText.alignment = "center";
        add(offsetText);

        timeText = new FlxText(
            700, 550, 280,
            "00:00 / 00:00", 16
        );
        timeText.font = FONT_PATH;
        timeText.alignment = "right";
        add(timeText);
    }

    function createSpectrum():Void
    {
        for (i in 0...BAR_COUNT)
        {
            var x = 36 + i * (BAR_WIDTH + BAR_GAP);

            var bar = new FlxSprite(x, BASE_Y - 4);

            bar.makeGraphic(
                BAR_WIDTH,
                1,
                getBarColor(i)
            );

            bar.scale.y = 4;
            bar.updateHitbox();

            add(bar);

            bars.push(bar);
            heights.push(4);
        }
    }

    function getBarColor(i:Int):FlxColor
    {
        var hue = 120 + (i / BAR_COUNT) * 170;

        return FlxColor.fromHSB(hue, 0.85, 1);
    }

    function createButtons():Void
    {
        createButton(40, 485, "Open File", openFile);
        createButton(200, 485, "Default", loadDefault);
        createButton(360, 485, "Play/Pause", togglePause);
        createButton(520, 485, "Stop", stopMusic);
        createButton(680, 485, "Vol -", volumeDown);
        createButton(840, 485, "Vol +", volumeUp);

        createButton(40, 440, "Speed -", speedDown);
        createButton(200, 440, "Speed +", speedUp);
        createButton(360, 440, "Speed 1.0x", resetSpeed);

        createButton(680, 440, "Loop: OFF", toggleLoop);
        createButton(840, 440, "Fullscreen", toggleFullscreen);

        createButton(40, 120, "BPM -", bpmDown);
        createButton(200, 120, "BPM +", bpmUp);
        createButton(360, 120, "Offset -", offsetDown);
        createButton(520, 120, "Offset +", offsetUp);
        createButton(680, 120, "Auto Detect", autoDetectBeat);
        createButton(840, 120, "Reset Beat", resetBeat);
    }

    function createButton(
        x:Float,
        y:Float,
        label:String,
        callback:Void->Void
    ):Void
    {
        var button = new FlxButton(x, y, label, callback);

        button.setGraphicSize(140, 40);
        button.updateHitbox();

        button.label.font = FONT_PATH;
        button.label.size = 14;
        button.label.alignment = "center";

        add(button);

        if (label == "Fullscreen")
            fullscreenButton = button;
        else
            normalButtons.push(button);

        if (label == "Loop: OFF")
            loopButton = button;
    }

    function updateBeatTexts():Void
    {
        bpmText.text = "BPM: " + Std.string(bpm);
        offsetText.text = "Offset: " + Std.string(beatOffset) + "ms";
    }

    function autoDetectBeat():Void
    {
        if (!hasSpectrum)
        {
            bpmText.text = "BPM: Unknown";
            offsetText.text = "Offset: Unknown";
            return;
        }

        bpm = analyzer.detectBPM();
        beatOffset = analyzer.detectBeatOffset(bpm);

        detectedBPM = bpm;
        detectedOffset = beatOffset;

        lastBeat = -1;
        updateBeatTexts();
    }

    function bpmDown():Void
    {
        bpm = Math.max(30, bpm - 1);
        lastBeat = -1;
        updateBeatTexts();
    }

    function bpmUp():Void
    {
        bpm = Math.min(300, bpm + 1);
        lastBeat = -1;
        updateBeatTexts();
    }

    function offsetDown():Void
    {
        beatOffset -= 10;
        lastBeat = -1;
        updateBeatTexts();
    }

    function offsetUp():Void
    {
        beatOffset += 10;
        lastBeat = -1;
        updateBeatTexts();
    }

    function resetBeat():Void
    {
        bpm = detectedBPM;
        beatOffset = detectedOffset;
        lastBeat = -1;
        updateBeatTexts();
    }

    function toggleLoop():Void
    {
        loopEnabled = !loopEnabled;

        if (music != null)
            music.looped = loopEnabled;

        if (loopButton != null)
        {
            loopButton.label.text =
                loopEnabled ? "Loop: ON" : "Loop: OFF";
        }
    }

    function speedDown():Void
    {
        playbackSpeed = Math.max(0.5, playbackSpeed - 0.1);
        updateSpeed();
    }

    function speedUp():Void
    {
        playbackSpeed = Math.min(2.0, playbackSpeed + 0.1);
        updateSpeed();
    }

    function resetSpeed():Void
    {
        playbackSpeed = 1.0;
        updateSpeed();
    }

    function updateSpeed():Void
    {
        playbackSpeed =
            Math.round(playbackSpeed * 10) / 10;

        if (music != null)
            music.pitch = playbackSpeed;

        speedText.text = "Speed: " + playbackSpeed + "x";
    }

    function toggleFullscreen():Void
    {
        FlxG.fullscreen = !FlxG.fullscreen;
        isSpectrumFullscreen = FlxG.fullscreen;

        title.visible = !isSpectrumFullscreen;
        status.visible = !isSpectrumFullscreen;
        volumeText.visible = !isSpectrumFullscreen;
        timeText.visible = true;
        bpmText.visible = true;
        offsetText.visible = !isSpectrumFullscreen;
        speedText.visible = true;

        for (button in normalButtons)
        {
            button.visible = !isSpectrumFullscreen;
            button.active = !isSpectrumFullscreen;
        }

        fullscreenButton.visible = true;
        fullscreenButton.active = true;

        if (isSpectrumFullscreen)
        {
            FlxG.resizeGame(
                FlxG.stage.stageWidth,
                FlxG.stage.stageHeight
            );
        }
        else
        {
            FlxG.resizeGame(1000, 600);
        }

        resizeSpectrum();
    }

    function resizeSpectrum():Void
    {
        var screenWidth:Float = FlxG.width;
        var screenHeight:Float = FlxG.height;

        var margin:Float = screenWidth * 0.03;
        var gap:Float = Math.max(3, screenWidth * 0.006);

        var barWidth:Float =
            (screenWidth - margin * 2 - gap * (BAR_COUNT - 1))
            / BAR_COUNT;

        spectrumBaseY = screenHeight * 0.75;
        spectrumMaxHeight = screenHeight * 0.5;

        for (i in 0...BAR_COUNT)
        {
            var bar = bars[i];

            bar.x = margin + i * (barWidth + gap);
            bar.scale.x = barWidth / BAR_WIDTH;
            bar.scale.y = heights[i];
            bar.updateHitbox();
            bar.y = spectrumBaseY - heights[i];
        }

        if (fullscreenButton != null)
        {
            if (isSpectrumFullscreen)
            {
                fullscreenButton.x = FlxG.width - 160;
                fullscreenButton.y = 20;
            }
            else
            {
                fullscreenButton.x = 840;
                fullscreenButton.y = 440;
            }
        }
    }

    function loadDefault():Void
    {
        var files = [
            "assets/music/song.mp3",
            "assets/music/song.ogg",
            "assets/music/song.wav"
        ];

        for (path in files)
        {
            if (FileSystem.exists(path))
            {
                loadMusic(path);
                return;
            }
        }

        status.text = "Default music file not found";
    }

    function openFile():Void
    {
        var dialog = new FileDialog();

        dialog.onSelect.add(function(path:String)
        {
            loadMusic(path);
        });

        if (!dialog.browse(
            FileDialogType.OPEN,
            "*.mp3;*.ogg;*.wav",
            null,
            "Select Music"
        ))
        {
            status.text = "File dialog is not supported";
        }
    }

    function loadMusic(path:String):Void
    {
        if (!FileSystem.exists(path))
        {
            status.text = "File not found";
            return;
        }

        stopMusic();

        try
        {
            status.text = "Loading music...";

            analysisPath = AudioConverter.convert(path);
            hasSpectrum = false;

            if (analysisPath != null)
                hasSpectrum = analyzer.load(analysisPath);

            autoDetectBeat();

            var sound = Sound.fromFile(path);

            if (sound == null)
            {
                status.text = "Cannot load audio";
                AudioConverter.cleanup(analysisPath);
                analysisPath = null;
                return;
            }

            music = new FlxSound();

            music.loadEmbedded(sound, loopEnabled, false);
            FlxG.sound.list.add(music);

            music.volume = volume;
            music.pitch = playbackSpeed;
            music.play();

            currentPath = path;
            paused = false;
            lastBeat = -1;
            FlxG.camera.zoom = 1.0;

            status.text = haxe.io.Path.withoutDirectory(path);

            if (!hasSpectrum)
                status.text += " (Spectrum unavailable)";
        }
        catch (e:Dynamic)
        {
            stopMusic();
            status.text = "Load error: " + Std.string(e);
        }
    }

    function togglePause():Void
    {
        if (music == null)
            return;

        if (paused)
        {
            music.resume();
            paused = false;
        }
        else if (music.playing)
        {
            music.pause();
            paused = true;
        }
        else
        {
            music.play();
            paused = false;
        }
    }

    function stopMusic():Void
    {
        if (music != null)
        {
            music.stop();
            FlxG.sound.list.remove(music, true);
            music = null;
        }

        AudioConverter.cleanup(analysisPath);

        analysisPath = null;
        currentPath = "";

        if (analyzer != null)
            analyzer.clear();

        hasSpectrum = false;
        paused = false;
        lastBeat = -1;

        FlxG.camera.zoom = 1.0;
    }

    function volumeDown():Void
    {
        volume = Math.max(0, volume - 0.1);
        updateVolume();
    }

    function volumeUp():Void
    {
        volume = Math.min(1, volume + 0.1);
        updateVolume();
    }

    function updateVolume():Void
    {
        if (music != null)
            music.volume = volume;

        volumeText.text =
            "Volume: " +
            Std.int(Math.round(volume * 100)) +
            "%";
    }

    function updateBeatZoom(elapsed:Float):Void
    {
        if (music != null && music.playing && zoomEnabled && bpm > 0)
        {
            var beatLength = 60000.0 / bpm;
            var songPosition = music.time - beatOffset;

            if (songPosition >= 0)
            {
                var currentBeat = Std.int(
                    Math.floor(songPosition / beatLength)
                );

                if (currentBeat != lastBeat)
                {
                    lastBeat = currentBeat;
                    FlxG.camera.zoom = 1.0 + zoomAmount;
                }
            }
            else
            {
                lastBeat = -1;
            }
        }

        FlxG.camera.zoom +=
            (1.0 - FlxG.camera.zoom) *
            Math.min(1, elapsed * zoomDecay);
    }

    function formatTime(ms:Float):String
    {
        var seconds = Std.int(Math.max(0, ms) / 1000);
        var minutes = Std.int(seconds / 60);
        var remainder = seconds % 60;

        return StringTools.lpad(
            Std.string(minutes), "0", 2
        ) + ":" + StringTools.lpad(
            Std.string(remainder), "0", 2
        );
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (FlxG.keys.justPressed.F11)
            toggleFullscreen();

        updateBeatZoom(elapsed);

        var values:Array<Float> = [];

        if (music != null && music.playing && hasSpectrum)
        {
            values = analyzer.getSpectrum(
                music.time,
                BAR_COUNT
            );
        }

        for (i in 0...BAR_COUNT)
        {
            var target = 4.0;

            if (i < values.length)
                target = 4 + values[i] * spectrumMaxHeight;

            var speed = target > heights[i] ? 18.0 : 7.0;
            var blend = Math.min(1, elapsed * speed);

            heights[i] += (target - heights[i]) * blend;

            var height = Math.max(1, heights[i]);

            bars[i].scale.y = height;
            bars[i].updateHitbox();
            bars[i].y = spectrumBaseY - height;
        }

        if (music != null)
        {
            timeText.text =
                formatTime(music.time) +
                " / " +
                formatTime(music.length);
        }
        else
        {
            timeText.text = "00:00 / 00:00";
        }
    }

    override public function destroy():Void
    {
        stopMusic();
        super.destroy();
    }
}
