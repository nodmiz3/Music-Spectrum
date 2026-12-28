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

#if sys
import sys.FileSystem;
#end

class PlayState extends FlxState
{
    static inline var FONT_PATH:String = "assets/fonts/vcr.ttf";

    static inline var BAR_COUNT:Int = 32;
    static inline var BAR_WIDTH:Int = 23;

    var music:FlxSound;
    var analyzer:SpectrumAnalyzer;
    var luaManager:LuaManager;

    var bars:Array<FlxSprite> = [];
    var heights:Array<Float> = [];

    var title:FlxText;
    var status:FlxText;
    var warningText:FlxText;

    var volumeText:FlxText;
    var speedText:FlxText;
    var bpmText:FlxText;
    var offsetText:FlxText;
    var timeText:FlxText;

    var fullscreenButton:FlxButton;
    var loopButton:FlxButton;

    var normalButtons:Array<FlxButton> = [];

    var volume:Float = 0.8;
    var playbackSpeed:Float = 1.0;

    var paused:Bool = false;
    var loopEnabled:Bool = false;
    var hasSpectrum:Bool = false;

    var currentPath:String = "";
    var analysisPath:String = null;

    var bpm:Float = 120;
    var beatOffset:Float = 0;

    var detectedBPM:Float = 120;
    var detectedOffset:Float = 0;

    var lastBeat:Int = -1;

    var zoomAmount:Float = 0.05;
    var zoomDecay:Float = 8.0;

    var isSpectrumFullscreen:Bool = false;

    var spectrumBaseY:Float = 435;
    var spectrumMaxHeight:Float = 280;

    override public function create():Void
    {
        super.create();

        FlxG.mouse.visible = true;
        FlxG.autoPause = false;

        FlxG.sound.volume = 1;
        FlxG.sound.muted = false;

        FlxG.sound.volumeDownKeys = [];
        FlxG.sound.volumeUpKeys = [];
        FlxG.sound.muteKeys = [];

        analyzer = new SpectrumAnalyzer();

        createBackground();
        createTexts();
        createSpectrum();
        createButtons();

        resizeSpectrum();

        luaManager = new LuaManager();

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

        warningText = new FlxText(
            20, 100, 960,
            "", 14
        );

        warningText.font = FONT_PATH;
        warningText.color = FlxColor.YELLOW;
        warningText.alignment = "center";
        add(warningText);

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
            var x = 36 + i * 29;

            var bar = new FlxSprite(x, 431);

            bar.makeGraphic(
                BAR_WIDTH,
                1,
                FlxColor.fromHSB(
                    120 + i / BAR_COUNT * 170,
                    0.85,
                    1
                )
            );

            bar.scale.y = 4;
            bar.updateHitbox();

            add(bar);

            bars.push(bar);
            heights.push(4);
        }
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

        createButton(40, 150, "BPM -", bpmDown);
        createButton(200, 150, "BPM +", bpmUp);
        createButton(360, 150, "Offset -", offsetDown);
        createButton(520, 150, "Offset +", offsetUp);
        createButton(680, 150, "Auto Detect", autoDetectBeat);
        createButton(840, 150, "Reset Beat", resetBeat);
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

    function showWarning(message:String):Void
    {
        warningText.text = "Warning: " + message;
        trace(warningText.text);
    }

    function clearWarning():Void
    {
        warningText.text = "";
    }

    function loadDefault():Void
    {
        #if sys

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

        #end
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
            showWarning("File dialog is unavailable.");
        }
    }

    function loadMusic(path:String):Void
    {
        #if sys

        if (!FileSystem.exists(path))
        {
            showWarning("File not found.");
            return;
        }

        stopMusic();
        clearWarning();

        status.text = "Loading music...";

        try
        {
            analysisPath = AudioConverter.convert(path);

            if (analysisPath == null)
            {
                showWarning(AudioConverter.lastError);
            }
            else
            {
                hasSpectrum = analyzer.load(analysisPath);

                if (!hasSpectrum)
                    showWarning(analyzer.lastError);
            }

            if (hasSpectrum)
            {
                autoDetectBeat();
            }
            else
            {
                bpm = 120;
                beatOffset = 0;

                bpmText.text = "BPM: Unknown";
                offsetText.text = "Offset: Unknown";
            }

            var sound = Sound.fromFile(path);

            if (sound == null)
            {
                showWarning("Audio playback failed.");
                return;
            }

            music = new FlxSound();

            // load() は2引数
            music.load(
                sound,
                loopEnabled
            );

            FlxG.sound.list.add(music);

            music.volume = volume;
            music.pitch = playbackSpeed;
            music.play();

            currentPath = path;
            paused = false;
            lastBeat = -1;

            status.text =
                haxe.io.Path.withoutDirectory(path);
        }
        catch (e:Dynamic)
        {
            showWarning("Load error: " + Std.string(e));
        }

        #end
    }

    function autoDetectBeat():Void
    {
        if (!hasSpectrum)
            return;

        bpm = analyzer.detectBPM();
        beatOffset = analyzer.detectBeatOffset(bpm);

        detectedBPM = bpm;
        detectedOffset = beatOffset;

        lastBeat = -1;
        updateBeatTexts();
    }

    function updateBeatTexts():Void
    {
        bpmText.text = "BPM: " + bpm;
        offsetText.text = "Offset: " + beatOffset + "ms";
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

        loopButton.label.text =
            loopEnabled ? "Loop: ON" : "Loop: OFF";
    }

    function speedDown():Void
    {
        playbackSpeed = Math.max(
            0.5,
            playbackSpeed - 0.1
        );

        updateSpeed();
    }

    function speedUp():Void
    {
        playbackSpeed = Math.min(
            2,
            playbackSpeed + 0.1
        );

        updateSpeed();
    }

    function resetSpeed():Void
    {
        playbackSpeed = 1;
        updateSpeed();
    }

    function updateSpeed():Void
    {
        playbackSpeed =
            Math.round(playbackSpeed * 10) / 10;

        if (music != null)
            music.pitch = playbackSpeed;

        speedText.text =
            "Speed: " + playbackSpeed + "x";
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
        volume = Math.round(volume * 10) / 10;

        if (music != null)
            music.volume = volume;

        volumeText.text =
            "Volume: " +
            Std.int(Math.round(volume * 100)) +
            "%";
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

        AudioConverter.cleanup(
            analysisPath,
            currentPath
        );

        analysisPath = null;
        currentPath = "";

        analyzer.clear();

        hasSpectrum = false;
        paused = false;
        lastBeat = -1;

        FlxG.camera.zoom = 1;
    }

    function toggleFullscreen():Void
    {
        FlxG.fullscreen = !FlxG.fullscreen;
        isSpectrumFullscreen = FlxG.fullscreen;

        title.visible = !isSpectrumFullscreen;
        status.visible = !isSpectrumFullscreen;
        warningText.visible = !isSpectrumFullscreen;

        volumeText.visible = !isSpectrumFullscreen;
        speedText.visible = !isSpectrumFullscreen;
        bpmText.visible = !isSpectrumFullscreen;
        offsetText.visible = !isSpectrumFullscreen;
        timeText.visible = !isSpectrumFullscreen;

        for (button in normalButtons)
        {
            button.visible = !isSpectrumFullscreen;
            button.active = !isSpectrumFullscreen;
        }

        fullscreenButton.visible = true;

        resizeSpectrum();
    }

    function resizeSpectrum():Void
    {
        var width = FlxG.width;
        var height = FlxG.height;

        var margin = width * 0.03;
        var gap = Math.max(3, width * 0.006);

        var barWidth =
            (width - margin * 2 - gap * (BAR_COUNT - 1))
            / BAR_COUNT;

        spectrumBaseY = height * 0.75;
        spectrumMaxHeight = height * 0.5;

        for (i in 0...BAR_COUNT)
        {
            var bar = bars[i];

            bar.x = margin + i * (barWidth + gap);
            bar.scale.x = barWidth / BAR_WIDTH;
            bar.updateHitbox();
        }

        if (fullscreenButton != null)
        {
            fullscreenButton.x =
                isSpectrumFullscreen ? FlxG.width - 160 : 840;

            fullscreenButton.y =
                isSpectrumFullscreen ? 20 : 440;
        }
    }

    function updateBeatZoom(elapsed:Float):Void
    {
        if (music != null && music.playing && bpm > 0)
        {
            var beatLength = 60000.0 / bpm;
            var position = music.time - beatOffset;

            if (position >= 0)
            {
                var beat = Std.int(
                    Math.floor(position / beatLength)
                );

                if (beat != lastBeat)
                {
                    lastBeat = beat;

                    // FNF風カメラズーム
                    FlxG.camera.zoom = 1 + zoomAmount;

                    // LuaのonBeatHit
                    if (luaManager != null)
                    {
                        luaManager.beatHit(beat);
                    }
                }
            }
        }

        // ズームを元に戻す
        FlxG.camera.zoom +=
            (1 - FlxG.camera.zoom) *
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

        if (luaManager != null)
            luaManager.update(elapsed);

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
        if (luaManager != null)
        {
            luaManager.destroy();
            luaManager = null;
        }

        stopMusic();
        super.destroy();
    }
}
