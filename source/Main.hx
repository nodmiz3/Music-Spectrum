package;

import openfl.display.Sprite;
import flixel.FlxGame;

class Main extends Sprite
{
    public function new()
    {
        super();

        addChild(new FlxGame(
            1000,
            600,
            PlayState,
            60,
            60,
            true
        ));
    }
}
}
