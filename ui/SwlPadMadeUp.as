// After a long frame the engine runs up to three steps of the interface at once, to make up for the time (docs/client/uicode.md, E1). For ours the second and third bring nothing, nothing has happened since, and they make the next frame long as well. So ours leaves them out.
// Such a step is known by the game's clock, which stands still within a frame. NEAR: steps that are due come 16.7 ms apart, so one that comes later than this is never left out, whatever the clock says. ROW: nor are more than this one after the other.
class SwlPadMadeUp {
    static var NEAR:Number = 14; static var ROW:Number = 2; static var left:Number = 0; var g:Number; var n:Number; var k:Number; // left: how many were left out, for "/pad cost"
    function SwlPadMadeUp() { k = 0; n = -9999; }
    function is():Boolean { // to be asked once in each step
        var c:Number = com.GameInterface.Utils.GetGameTime(); var t:Number = getTimer(); var r:Boolean = c === g && t - n < NEAR && k < ROW; g = c; n = t; k = r ? k + 1 : 0; if (r) left++; return r;
    }
}
