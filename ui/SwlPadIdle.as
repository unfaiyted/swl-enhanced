// Windows that have been closed for a while are taken away with all their parts, and a new one, still without parts, takes their place: the client goes through everything there is, also hidden things (docs/performance.md).
// Not here: the group finder and the lore window, which keep track of things while they are closed, and the small windows.
class SwlPadIdle {
    static var LONG:Number = 300000; static var SOON:Number = 60000; static var MANY:Number = 4; static var STEP:Number = 10000; // ms closed; ms closed while more than MANY are built; ms between two looks, each takes away one window at most
    static var ALL:Array = [[1, "menu", 20], [2, "bags", 21], [4, "quests", 23], [7, "gear", 25], [8, "skills", 26], [16, "bankwindow", 33], [19, "agents", 65], [22, "petwindow", 36], [23, "daily", 37], [24, "tradewindow", 38], [25, "cabal", 39], [26, "craft", 40], [29, "wardrobe", 67], [30, "inspect", 68], [32, "addons", 71], [34, "hotbar", 51], [35, "padmenu", 53]]; // screen, clip, depth: as in SwlPadBar
    var host:SwlPadBar; var at:Number; var used:Array;
    function SwlPadIdle(b:SwlPadBar) { host = b; at = getTimer(); used = []; }
    static function busy(s:Object):Boolean { return s.open == true || s.parked == true || s.given > 0 || s.seen == true || s.opening > 0 || s.emptying == true || s.wait != undefined || s.who != undefined; } // open, behind a question, or in the middle of something with the game
    function frame():Void {
        var n:Number = getTimer(); if (n - at < STEP) return; at = n; var old:Array; var built:Number = 0;
        for (var i:Number = 0; i < ALL.length; i++) { var w:Array = ALL[i]; var s:Object = host.screens[w[0]]; if (s.made != true) continue; built++; if (used[w[0]] == undefined || busy(s) || (s.theirs != undefined && (s.theirs[0].seen || s.theirs[1].seen))) used[w[0]] = n; else if (old == undefined || used[w[0]] < used[old[0]]) old = w; }
        if (old == undefined || n - used[old[0]] < (built > MANY ? Math.min(SOON, LONG) : LONG) || host.shown != 0 || host.next != 0 || host.editing || SwlPadStage.live || host.character.IsInCombat() == true) return; renew(old);
    }
    function renew(w:Array):Void {
        var k:Number = w[0]; var old:Object = host.screens[k]; if (old.stop != undefined) old.stop(); host.root[w[1]].removeMovieClip(); used[k] = undefined; host.mouse.taken[k] = false; var big:Number = SwlPadParty.BIG.length;
        var m:MovieClip = host.root.createEmptyMovieClip(w[1], w[2]); host.screens[k] = make(k, m, host); if (k == 4) host.quests = host.screens[4]; if (k == 1) host.menu = host.screens[1]; if (k == 1 || k == 35) { host.screens[k].page = old.page; host.screens[k].kept = old.kept; } /* where the player was in the settings */ SwlPadParty.BIG.length = big; SwlPadBar.say("window " + k + " was closed for a while, its parts are gone"); // a window enters itself there each time
    }
    static function make(k:Number, m:MovieClip, b:SwlPadBar):Object {
        switch (k) {
            case 2: return new SwlPadBag(m, b); case 4: return new SwlPadQuests(m, b); case 7: return new SwlPadGear(m, b); case 8: return new SwlPadSkills(m, b); case 16: return new SwlPadBank(m, b); case 19: return new SwlPadAgents(m, b); case 22: return new SwlPadPets(m, b);
            case 23: return new SwlPadDaily(m, b); case 24: return new SwlPadTrade(m, b); case 25: return new SwlPadCabal(m, b); case 26: return new SwlPadCraft(m, b); case 29: return new SwlPadWardrobe(m, b); case 30: return new SwlPadInspect(m, b); case 32: return new SwlPadAddons(m, b); case 1: case 35: return new SwlPadMenu(m, b, k); case 34: return new SwlPadHotbar(m, b);
        } return undefined;
    }
}
