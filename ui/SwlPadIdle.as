// Windows that have been closed for a while are taken away with all their parts, and a new one, still without parts, takes their place: the client goes through everything there is, also hidden things (docs/performance.md).
// When: half a minute after it was closed; one that was opened three times within five minutes is in use, and stays until five minutes after. Only in a quiet moment: no fight, no window open, and the player has stood still for two seconds, as taking a large one away is work for the client in one step. One at a time.
// And all that are closed at once after a teleport within the zone that we stay for (SwlPadArrive), in the long frame there is anyway. Any other change of place loads all of our UI anew, so nothing is left of them.
// Not here: main menu, target menu and keyboard, which are opened with a press in play, and the small windows.
class SwlPadIdle {
    static var LONG:Number = 30000; static var USED:Number = 300000; static var OFTEN:Number = 3; static var STEP:Number = 2000; // ms closed; the same for one in use, and the time in which OFTEN openings make it so; ms between two looks, each takes away one window at most
    static var ALL:Array = [[1, "menu", 20], [2, "bags", 21], [4, "quests", 23], [6, "travel", 24], [7, "gear", 25], [8, "skills", 26], [16, "bankwindow", 33], [19, "agents", 65], [20, "lore", 66], [22, "petwindow", 36], [23, "daily", 37], [24, "tradewindow", 38], [25, "cabal", 39], [26, "craft", 40], [27, "group", 49], [29, "wardrobe", 67], [30, "inspect", 68], [32, "addons", 71], [34, "hotbar", 51], [35, "padmenu", 53], [37, "diagram", 54], [38, "welcome", 55]]; // screen, clip, depth: as in SwlPadBar
    static var came:Array = []; // when each was opened, the last few times
    var host:SwlPadBar; var at:Number; var used:Array; var place:String;
    function SwlPadIdle(b:SwlPadBar) { host = b; at = getTimer(); used = []; came = []; place = ""; }
    static function opened(n:Number):Void { if (!(n > 0)) return; if (came[n] == undefined) came[n] = []; came[n].push(getTimer()); if (came[n].length > OFTEN) came[n].shift(); }
    static function busy(s:Object):Boolean { return s.open == true || s.parked == true || s.given > 0 || s.seen == true || s.opening > 0 || s.emptying == true || some(s.wait) || some(s.who) || some(s.now) || (s.theirs != undefined && (s.theirs[0].seen || s.theirs[1].seen)) || (s.rests != undefined && !s.rests()); } // open, behind a question, or in the middle of something with the game
    static function some(v:Object):Boolean { return v != undefined && typeof(v) != "function"; } // two windows have a function of that name, and would never be let go
    static function stays(k:Number, n:Number):Number { return came[k].length >= OFTEN && n - came[k][0] < USED ? USED : LONG; } // ms that it may still be there after it was closed
    function away():Boolean { return host.shown != 0 || host.next != 0 || host.editing || SwlPadStage.live; }
    function frame():Void {
        var n:Number = getTimer(); if (n - at < STEP) return; at = n; var old:Array; var least:Number = 0;
        for (var i:Number = 0; i < ALL.length; i++) { var w:Array = ALL[i]; var k:Number = w[0]; var s:Object = host.screens[k]; if (s.made != true) continue; if (used[k] == undefined || busy(s)) { used[k] = n; continue; } var over:Number = n - used[k] - stays(k, n); if (over >= least) { least = over; old = w; } }
        if (old == undefined) { place = ""; return; } if (away() || host.character.IsInCombat() == true) { place = ""; return; } var p:Object = host.character.GetPosition(_global.Enums.AttractorPlace.e_Ground); var here:String = p.x + " " + p.y + " " + p.z; if (here != place) { place = here; return; } renew(old);
    }
    function sweep():Void { for (var i:Number = 0; i < ALL.length; i++) { var s:Object = host.screens[ALL[i][0]]; if (s.made == true && !busy(s) && !away()) renew(ALL[i]); } }
    function renew(w:Array):Void {
        var old:Object = host.screens[w[0]]; if (old.bare != undefined) { used[w[0]] = undefined; host.mouse.taken[w[0]] = false; old.bare(w[1], w[2]); SwlPadBar.say("window " + w[0] + " was closed for a while, its parts are gone"); return; } /* it keeps track of things while it is closed, so only the parts go */ if (old.stop != undefined) old.stop(); host.root[w[1]].removeMovieClip(); anew(w); if (w[0] == 1 || w[0] == 35) { host.screens[w[0]].page = old.page; host.screens[w[0]].kept = old.kept; } /* where the player was in the settings */ SwlPadBar.say("window " + w[0] + " was closed for a while, its parts are gone");
    }
    function anew(w:Array):Void { // in place of one that was stopped and taken away
        var k:Number = w[0]; used[k] = undefined; host.mouse.taken[k] = false; var big:Number = SwlPadParty.BIG.length; var K:Function = kind(k); host.screens[k] = new K(host.root.createEmptyMovieClip(w[1], w[2]), host, k); if (k == 4) host.quests = host.screens[4]; if (k == 1) host.menu = host.screens[1]; SwlPadParty.BIG.length = big; // a window enters itself there each time
    }
    static function kind(k:Number):Function { // whose windows can be made one by one
        switch (k) {
            case 1: return SwlPadMenu; case 2: return SwlPadBag; case 3: return SwlPadHub; case 4: return SwlPadQuests; case 6: return SwlPadTravel; case 7: return SwlPadGear; case 8: return SwlPadSkills; case 9: return SwlPadShop; case 10: return SwlPadTalk; case 11: return SwlPadMap; case 12: return SwlPadTargetMenu;
            case 16: return SwlPadBank; case 17: return SwlPadPerson; case 19: return SwlPadAgents; case 20: return SwlPadLore; case 21: return SwlPadPopup; case 22: return SwlPadPets; case 23: return SwlPadDaily; case 24: return SwlPadTrade; case 25: return SwlPadCabal; case 26: return SwlPadCraft; case 27: return SwlPadGroup; case 28: return SwlPadWorld; case 29: return SwlPadWardrobe; case 30: return SwlPadInspect; case 31: return SwlPadClaim; case 32: return SwlPadAddons; case 34: return SwlPadHotbar; case 35: return SwlPadMenu; case 37: return SwlPadDiagram; case 38: return SwlPadWelcome;
        } return undefined;
    }
}
