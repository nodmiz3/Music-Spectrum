package;

#if cpp

import llua.Lua;
import llua.LuaL;
import llua.State;

import flixel.FlxG;
import sys.FileSystem;

private class LuaScript
{
    public var state:State;
    public var path:String;

    public function new(state:State, path:String)
    {
        this.state = state;
        this.path = path;
    }
}

class LuaManager
{
    var scripts:Array<LuaScript> = [];

    public function new()
    {
        loadScripts();
    }

    function loadScripts():Void
    {
        var folder = "scripts";

        if (!FileSystem.exists(folder))
        {
            FileSystem.createDirectory(folder);
            return;
        }

        for (file in FileSystem.readDirectory(folder))
        {
            if (!StringTools.endsWith(
                file.toLowerCase(), ".lua"
            ))
                continue;

            var path = folder + "/" + file;

            if (FileSystem.isDirectory(path))
                continue;

            var lua:State = LuaL.newstate();

            LuaL.openlibs(lua);

            setNumber(lua, "camX", 0);
            setNumber(lua, "camY", 0);
            setNumber(lua, "camAngle", 0);
            setNumber(lua, "camZoom", 1);

            setNumber(lua, "curBeat", 0);
            setNumber(lua, "songElapsed", 0);

            var result = LuaL.dofile(lua, path);

            if (result != 0)
            {
                trace(
                    "Lua load error [" + path + "]: " +
                    Lua.tostring(lua, -1)
                );

                Lua.pop(lua, 1);
                Lua.close(lua);
                continue;
            }

            scripts.push(new LuaScript(lua, path));

            trace("Loaded Lua: " + path);
        }
    }

    function setNumber(
        lua:State,
        name:String,
        value:Float
    ):Void
    {
        Lua.pushnumber(lua, value);
        Lua.setglobal(lua, name);
    }

    function getNumber(
        lua:State,
        name:String,
        fallback:Float
    ):Float
    {
        Lua.getglobal(lua, name);

        var value = fallback;

        if (Lua.isnumber(lua, -1))
            value = Lua.tonumber(lua, -1);

        Lua.pop(lua, 1);

        return value;
    }

    public function update(elapsed:Float):Void
    {
        for (script in scripts)
        {
            var lua:State = script.state;

            setNumber(lua, "songElapsed", elapsed);

            Lua.getglobal(lua, "onUpdate");

            if (Lua.isfunction(lua, -1) != 0)
            {
                Lua.pushnumber(lua, elapsed);

                var result = Lua.pcall(lua, 1, 0, 0);

                if (result != 0)
                {
                    trace(
                        "Lua update error [" +
                        script.path + "]: " +
                        Lua.tostring(lua, -1)
                    );

                    Lua.pop(lua, 1);
                }
            }
            else
            {
                Lua.pop(lua, 1);
            }

            applyCamera(lua);
        }
    }

    public function beatHit(beat:Int):Void
    {
        for (script in scripts)
        {
            var lua:State = script.state;

            setNumber(lua, "curBeat", beat);

            Lua.getglobal(lua, "onBeatHit");

            if (Lua.isfunction(lua, -1) != 0)
            {
                var result = Lua.pcall(lua, 0, 0, 0);

                if (result != 0)
                {
                    trace(
                        "Lua onBeatHit error [" +
                        script.path + "]: " +
                        Lua.tostring(lua, -1)
                    );

                    Lua.pop(lua, 1);
                }
            }
            else
            {
                Lua.pop(lua, 1);
            }

            applyCamera(lua);
        }
    }

    function applyCamera(lua:State):Void
    {
        FlxG.camera.scroll.x =
            getNumber(lua, "camX", FlxG.camera.scroll.x);

        FlxG.camera.scroll.y =
            getNumber(lua, "camY", FlxG.camera.scroll.y);

        FlxG.camera.angle =
            getNumber(lua, "camAngle", FlxG.camera.angle);

        FlxG.camera.zoom =
            getNumber(lua, "camZoom", FlxG.camera.zoom);
    }

    public function destroy():Void
    {
        for (script in scripts)
            Lua.close(script.state);

        scripts = [];
    }
}

#else

class LuaManager
{
    public function new()
    {
    }

    public function update(elapsed:Float):Void
    {
    }

    public function beatHit(beat:Int):Void
    {
    }

    public function destroy():Void
    {
    }
}

#end
