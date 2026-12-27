import com.Utils.*;
class com.GameInterface.Resource { static var SignalResourceChanged:Signal = new Signal(); static function GetResourceAmount(t:Number, i:ID32):Number { return t == 1 ? 15 : 9; } }
