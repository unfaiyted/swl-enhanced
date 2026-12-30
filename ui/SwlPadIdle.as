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
        var old:Object = host.screens[w[0]]; if (old.stop != undefined) old.stop(); host.root[w[1]].removeMovieClip(); anew(w); if (w[0] == 1 || w[0] == 35) { host.screens[w[0]].page = old.page; host.screens[w[0]].kept = old.kept; } /* where the player was in the settings */ SwlPadBar.say("window " + w[0] + " was closed for a while, its parts are gone");
    }
    function anew(w:Array):Void { // in place of one that was stopped and taken away
        var k:Number = w[0]; used[k] = undefined; host.mouse.taken[k] = false; var big:Number = SwlPadParty.BIG.length; var K:Function = kind(k); host.screens[k] = new K(host.root.createEmptyMovieClip(w[1], w[2]), host, k); if (k == 4) host.quests = host.screens[4]; if (k == 1) host.menu = host.screens[1]; SwlPadParty.BIG.length = big; // a window enters itself there each time
    }
    static function kind(k:Number):Function { // whose windows can be made one by one
        switch (k) {
            case 1: return SwlPadMenu; case 2: return SwlPadBag; case 3: return SwlPadHub; case 4: return SwlPadQuests; case 6: return SwlPadTravel; case 7: return SwlPadGear; case 8: return SwlPadSkills; case 9: return SwlPadShop; case 10: return SwlPadTalk; case 11: return SwlPadMap; case 12: return SwlPadTargetMenu;
            case 16: return SwlPadBank; case 17: return SwlPadPerson; case 19: return SwlPadAgents; case 20: return SwlPadLore; case 21: return SwlPadPopup; case 22: return SwlPadPets; case 23: return SwlPadDaily; case 24: return SwlPadTrade; case 25: return SwlPadCabal; case 26: return SwlPadCraft; case 27: return SwlPadGroup; case 28: return SwlPadWorld; case 29: return SwlPadWardrobe; case 30: return SwlPadInspect; case 31: return SwlPadClaim; case 32: return SwlPadAddons; case 34: return SwlPadHotbar; case 35: return SwlPadMenu;
        } return undefined;
    }
}
