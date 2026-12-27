import com.Utils.ID32;
class com.GameInterface.Utils { static function GetGameTime():Number { return 1000 + getTimer() / 1000; } static function CreateResourceString(i:ID32):String { return "icon" + (i.b % 12) + ".png"; } }
