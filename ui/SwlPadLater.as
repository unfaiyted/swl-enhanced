// The parts of the three small windows that are opened with a press in play (main menu, target menu, keyboard), which the client would otherwise have to make in the one frame in which it opens all its windows, at each teleport too. One window a frame, soon after the start. Together they are about 520 elements.
// All other windows are made when they are opened: the client goes through everything there is, also hidden things (docs/performance.md), and the three with settings alone were two thirds of all we had.
// All windows are there from the start, listen to the game and can be opened: if that comes first, show() makes the parts itself.
class SwlPadLater {
    var host:SwlPadBar; var left:Array; var all:Number; var longest:Number; // left: whose parts are still missing, the likeliest first; ms for all of them so far, and for one
    function SwlPadLater(b:SwlPadBar, began:Number) { host = b; left = [3, 12, 14]; all = longest = 0; SwlPadBar.say("the interface was built in " + (getTimer() - began) + " ms, the parts of " + left.length + " windows follow"); }
    function frame():Void {
        var s:Object; do { s = host.screens[left.shift()]; } while (s.made == true && left.length > 0); if (s.made != true) { var t:Number = getTimer(); s.make(); t = getTimer() - t; all += t; longest = Math.max(longest, t); }
        if (left.length == 0) SwlPadBar.say("the parts of the windows took " + all + " ms, longest " + longest);
    }
}
