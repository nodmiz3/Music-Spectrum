package;

#if cpp

import llua.Lua;
import llua.LuaL;
import llua.State;

import flixel.FlxG;

import sys.FileSystem;

class LuaManager
{
    var scripts:Array<State> = [];

    public function new()
    {
        loadScripts();
    }

    function loadScripts():Void
    {
        if (!FileSystem.exists("scripts"))
        {
            FileSystem.createDirectory("scripts");
            return;
        }

        for (file in FileSystem.readDirectory("scripts"))
        {
            if (!StringTools.endsWith(
                file.toLowerCase(), ".lua"
            ))
                continue;

            var path = "scripts/" + file;

            if (FileSystem.isDirectory(path))
                continue;

            var lua:State = LuaL.newstate();

            LuaL.openlibs(lua);

            // 初期値
            setNumber(lua, "camX", 0);
            setNumber(lua, "camY", 0);
            setNumber(lua, "camAngle", 0);
            setNumber(lua, "camZoom", 1);

            var result = LuaL.dofile(lua, path);

            if (result != 0)
            {
                trace("Lua error: " + Lua.tostring(lua, -1));
                Lua.close(lua);
                continue;
            }

            scripts.push(lua);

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
        for (lua in scripts)
        {
            // 現在のカメラ情報をLuaへ渡す
            setNumber(lua, "songElapsed", elapsed);

            // onUpdateを実行
            Lua.getglobal(lua, "onUpdate");

            if (Lua.isfunction(lua, -1))
            {
                Lua.pushnumber(lua, elapsed);

                var result = Lua.pcall(lua, 1, 0, 0);

                if (result != 0)
                {
                    trace("Lua update error: " +
                        Lua.tostring(lua, -1));

                    Lua.pop(lua, 1);
                }
            }
            else
            {
                Lua.pop(lua, 1);
            }

            // Luaの値をカメラに反映
            FlxG.camera.scroll.x =
                getNumber(lua, "camX", 0);

            FlxG.camera.scroll.y =
                getNumber(lua, "camY", 0);

            FlxG.camera.angle =
                getNumber(lua, "camAngle", 0);

            FlxG.camera.zoom =
                getNumber(
                    lua,
                    "camZoom",
                    FlxG.camera.zoom
                );
        }
    }

    public function destroy():Void
    {
        for (lua in scripts)
            Lua.close(lua);

        scripts = [];
    }
}

#else

class LuaManager
{
    public function new() {}

    public function update(elapsed:Float):Void {}

    public function destroy():Void {}
}

#end
