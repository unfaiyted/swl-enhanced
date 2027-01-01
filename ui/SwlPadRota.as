// The clocks that run while a window of ours is closed: each looks whether the game has opened something that is ours to show, or watches over something under way. One handler for all of them, with a turn for each (docs/client/uicode.md, "How often what runs").
// A clock that has nothing to do rests: it looks four times a second, twice in a fight, each at a step of its own. All of them look in every step for a second when the client loads a window (not for a tooltip or a line of text, which come and go all the time), when one of the variables below changes (the game opens its windows with them), when a screen of ours comes or goes, or when a signal of the game says so; and one that is busy looks in every step until it is done.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.CharacterBase;
class SwlPadRota {
    static var REST:Number = 15; static var FIGHT:Number = 30; static var BLIND:Number = 3; static var AWAKE:Number = 1000; // steps between two looks at rest; without the client's list of windows; ms
    static var VARS:Array = ["bank_window", "ItemUpgradeWindow", "claim_window", "pvp_spoils_window", "tradepost_window", "dressingRoom_window", "guild_window", "groupFinder_window", "friends_window", "achievement_lore_window", "dailyLogin_window", "challengeJournal_window", "agentSystem_window"];
    static var mc:MovieClip; static var host:SwlPadBar; static var L:Array = []; static var heard:Array = []; static var step:Number = 0; static var until:Number = 0; static var made:Number; static var many:Number; static var fight:Boolean = false; static var all:Boolean = true;
    static var hot:Array; static var aims:Boolean = false; // hot: the clocks that come in every step, as they always do or are busy; undefined: to be made anew. aims: is the player aiming? Asked once a step, for all of ours
    static var ear:Object = {}; static var aimAt:Number = -9999; // when the player was last seen aiming: the game's windows end that

    // o[what](), and o.rests(): true while nothing is going on. safe: also between two servers, when there is no character. always: in every step, it knows itself when there is little to do
    static function add(b:SwlPadBar, name:String, o:Object, safe:Boolean, what:String, always:Boolean):Void {
        if (host != b) { stop(); host = b; mc = b.root.createEmptyMovieClip("rota", 41); mc.onEnterFrame = function() { SwlPadRota.run(); }; for (var i:Number = 0; i < VARS.length; i++) { var v:DistributedValue = DistributedValue.Create(VARS[i]); v.SignalChanged.Connect(wake, ear); heard.push(v); } }
        L.push({name:name, o:o, safe:safe == true, busy:true, what:what == undefined ? "tick" : what, always:always == true, off:false}); hot = undefined; wake();
    }
    static function end(o:Object):Void { for (var i:Number = L.length - 1; i >= 0; i--) if (L[i].o == o) { L[i].off = true; L.splice(i, 1); hot = undefined; } }
    static function stop():Void { for (var i:Number = 0; i < heard.length; i++) heard[i].SignalChanged.Disconnect(wake, ear); heard = []; L = []; hot = undefined; if (mc._parent != undefined) mc.removeMovieClip(); mc = undefined; host = undefined; }
    static function wake():Void { until = getTimer() + AWAKE; }
    static function opens(s:Object):Void { wake(); SwlPadIdle.opened(host.next); if (s.n != undefined) s.n = getTimer(); } // a screen comes or goes. n: its time of the last look, which show() works with
    static var there:String; static function windows(T:Array):String { var o:String = ""; for (var i:Number = 0; i < T.length; i++) { var n:String = String(T[i].m_ObjectName); var c:String = n.charAt(0); if (c == "T" && n.substr(0, 13) == "TooltipWindow" || c == "L" && n.substr(0, 12) == "Layer2DText_") continue; o += n + " "; } return o; } // the client's windows without those two
    static function resting():Boolean { return !all; }
    static function often(steps:Number):Number { return fight ? steps * 2 : steps; }
    static var spare:SwlPadMadeUp = new SwlPadMadeUp();
    static function run():Void {
        if (spare.is() && host.shown == 0) return; step++; var n:Number = getTimer(); var S:Object = _global.GUIFramework.SFClipLoader; var a:Number = S.m_NextClipID; var b:Number = S.s_TopLevelClips.length; if (a !== made || b !== many) { made = a; many = b; var w:String = windows(S.s_TopLevelClips); if (w !== there) { there = w; wake(); } }
        aims = CharacterBase.IsInReticuleMode() == true; if (aims) aimAt = n; if (step % 15 == 0) fight = host.character.IsInCombat() == true; all = n < until; var every:Number = a > 0 && b > 0 ? fight ? FIGHT : REST : BLIND; var i:Number;
        if (all) { for (i = 0; i < L.length; i++) turn(L[i]); return; } if (hot == undefined) { hot = []; for (i = 0; i < L.length; i++) if (L[i].always || L[i].busy) hot.push(L[i]); }
        var H:Array = hot; for (i = 0; i < H.length; i++) { var e:Object = H[i]; if (e.off) continue; if (e.always) e.o[e.what](); else turn(e); } for (i = (every - step % every) % every; i < L.length; i += every) if (!L[i].always && !L[i].busy) turn(L[i]); // of those at rest only the one or two whose step it is are looked at, not all of them
    }
    static function turn(e:Object):Void { if (e.always) { e.o[e.what](); return; } if (!e.safe && host.gone()) return; /* worked out once a step */ e.o[e.what](); var b:Boolean = !e.o.rests(); if (b != e.busy) { e.busy = b; hot = undefined; } }
}
