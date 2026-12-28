// Anima allocation: how much of the power rating goes to damage, survivability and healing. A page of the abilities window (SwlPadSkills); drawn by SwlPadAnimaView, counted by SwlPadAnimaMath.
// Same calls and rules as the game's own page (SkillHiveSimple/CombatTriangle): the saved values are two stats of the character, a preview comes from GetCombatTrianglePreview, SetCombatTriangle saves. See docs/anima.md.
import com.GameInterface.Game.Character;
class SwlPadAnima {
    static var W:Number = 1000; static var H:Number = 560; static var LEVEL:Number = 20; static var ANSWER:Number = 4000; static var CALM:Number = 3000; // from this level on; how long the game may take to show what was saved; the game's own button rests that long after each use
    static var SPEED:Number = 1.05; static var HELD:Number = 160; // sides of the triangle a second with the stick all the way; two presses closer than this many ms come from a button that is held
    static var STATS:Array = ["CombatPower", "", "HealingPower", "PhysicalMitigation", "HateGainMod"]; // in the order of the game's preview; the second is a stat of the character, the hit points
    var mc:MovieClip; var s:SwlPadSkills; var host:SwlPadBar; var view:SwlPadAnimaView; var open:Boolean; var saved:Array; var now:Array; var at:Object; var part:Number; var stats:Array; var next:Array; var fight:Boolean; var low:Boolean; // saved: what the game says, undefined if it does not; now: what the marker shows; at: its place in a triangle with sides of 1
    var wait:Object; var sent:Number; var said:String; var bad:Boolean; var way:Number; var run:Number; var hit:Number; var clock:Number; var known:String;

    function SwlPadAnima(m:MovieClip, owner:SwlPadSkills) { mc = m; s = owner; host = s.host; open = fight = low = bad = false; said = known = ""; now = [34, 33, 33]; part = .5; sent = -99999; hit = clock = 0; way = -1; run = 0; stats = []; next = []; mc._visible = false; view = new SwlPadAnimaView(m, this); }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; forget(); view.pick.hide(); said = ""; if (!v) return;
        var S:Object = lib(); if (S.UpdateAllSkills != undefined) S.UpdateAllSkills(); known = ""; clock = getTimer(); read(); if (wait == undefined) reset(); else put(wait.to); redraw();
    }
    function stop():Void {} // no signals: the values are compared a few times a second while the page is open

    // ---- what the game knows ----
    static function lib():Object { return _global.com.GameInterface.SkillsBase; }
    static function stat(key:String):Number { var id:Number = _global.Enums.Stat[key]; return id == undefined ? undefined : Number(Character.GetClientCharacter()["GetStat"](id, 2)); }
    static function allocation():Array { var h:Number = stat("e_TriangleHealingRatio"); var t:Number = stat("e_TriangleHealthRatio"); var a:Array = [100 - h - t, t, h]; return SwlPadAnimaMath.valid(a) ? a : undefined; }
    static function value(i:Number):Number { if (i == 1) return stat("e_Life"); var id:Number = _global.Enums.SkillType["e_Skill_" + STATS[i]]; return id == undefined ? undefined : parseFloat(String(lib().GetSkill(id, 0))) * (i == 4 ? 100 : 1); }
    function read():Boolean { // true: something is different
        var a:Array = allocation(); stats = []; for (var i:Number = 0; i < 5; i++) stats.push(value(i)); fight = s.combat(); low = stat("e_Level") < LEVEL;
        var k:String = [a.join("/"), stats.join("/"), fight, low].join(" "); if (k == known) return false; known = k; var still:Boolean = !changed(); saved = a; if (still && wait == undefined) reset(); else look(); return true;
    }
    function look():Void { next = []; if (!changed()) return; var a:Array = lib().GetCombatTrianglePreview(now[0], now[1], now[2]); for (var i:Number = 0; i < 5; i++) next.push(a == undefined ? undefined : parseFloat(String(a[i]))); }
    function changed():Boolean { return saved != undefined && !SwlPadAnimaMath.same(saved, now); }
    function shown(i:Number):Number { return changed() ? next[i] : stats[i]; }
    function gain(i:Number):Number { if (!changed()) return 0; var d:Number = Math.round((next[i] - stats[i]) * 10) / 10; return isNaN(d) ? 0 : d; }

    // ---- the marker ----
    function put(p:Array):Void { now = [p[0], p[1], p[2]]; at = SwlPadAnimaMath.place(now, 1); part = SwlPadAnimaMath.ratio(now, part); look(); }
    function reset():Void { if (saved != undefined) put(saved); else { at = SwlPadAnimaMath.place(now, 1); next = []; } }
    function stuck():String { return saved == undefined ? "The game does not tell the allocation here. Its own window has it." : low ? locked() : wait != undefined ? "Still waiting for the game's answer." : ""; } // why the marker stays where it is
    static function locked():String { return SwlPadGear.ldb("SkillhiveGUI", "TriangleLockedText", "Anima allocation opens at level " + LEVEL + "."); }
    function push(b:Number):Void {
        var t:Number = getTimer(); run = b == way && t - hit < HELD ? run + 1 : 0; way = b; hit = t; var p:Array = SwlPadAnimaMath.push(now, b, SwlPadAnimaMath.pace(run), part); if (SwlPadAnimaMath.same(p, now)) return;
        var keep:Number = part; put(p); if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) part = keep; // the ratio as it was, not as it came out in whole numbers
    }
    function steer(dt:Number):Void { // the left stick, see SwlPadBar.sticks and analog()
        var z:String = host.sticks; if (z.length != 9 || z.substr(0, 4) == "1010" || view.pick.open || stuck() != "") return; var x:Number = (parseInt(z.substr(0, 2), 10) - 10) / 10; var y:Number = (parseInt(z.substr(2, 2), 10) - 10) / 10; var l:Number = Math.min(1, Math.sqrt(x * x + y * y)); if (!(l > 0) || (asking() && l < .5)) return; // a thumb that only rests there answers no question
        var was:Boolean = asking() || said != ""; forget(); said = ""; at = SwlPadAnimaMath.inside(at.x + x * l * SPEED * dt, at.y - y * l * SPEED * dt, 1); var p:Array = SwlPadAnimaMath.whole(SwlPadAnimaMath.shares(at.x, at.y, 1)); if (SwlPadAnimaMath.same(p, now)) { view.move(); if (was) redraw(); return; }
        now = p; part = SwlPadAnimaMath.ratio(p, part); look(); redraw();
    }
    function analog():Boolean { return open && !view.pick.open; }

    // ---- buttons ----
    function asking():Boolean { return view.ask.key != ""; }
    function forget():Void { view.ask.no(); }
    function deep():Boolean { return view.pick.open || asking() || (changed() && wait == undefined); }
    function back():Void { said = ""; if (view.pick.open) view.pick.hide(); else if (asking()) forget(); else reset(); redraw(); }
    function press(b:Number):Void {
        if (view.pick.open) { var id:String = view.pick.press(b); if (id != "") preset(id); redraw(); return; }
        if (asking() && b == SwlPadMenu.CROSS) { if (!view.ask.yes(now.join("/"))) return; commit(); redraw(); return; }
        var asked:Boolean = asking(); forget(); said = ""; if (b == 7) { host.showScreen(0); SwlPadCfg.tap("N"); return; } // the game's own window
        if ((asked && b == SwlPadMenu.SQUARE) || (b > 3 && b != SwlPadMenu.CROSS && b != SwlPadMenu.SQUARE && b != SwlPadMenu.TRIANGLE)) { redraw(); return; } var no:String = stuck();
        if (no != "") refuse(no); else if (b < 4) push(b); else if (b == SwlPadMenu.TRIANGLE) reset(); else if (b == SwlPadMenu.SQUARE) menu();
        else if (b == SwlPadMenu.CROSS) { no = barred(); if (no != "") refuse(no); else view.ask.yes(now.join("/")); } redraw();
    }
    function refuse(t:String):Void { said = t; bad = true; SwlPadSound.play("refuse"); }
    function menu():Void {
        var a:Array = [{id:"100/0/0", name:"Only damage"}, {id:"0/100/0", name:"Only survivability"}, {id:"0/0/100", name:"Only healing"}, {id:"34/33/33", name:"Even"}]; a.push({id:saved.join("/"), name:"Saved: " + saved.join(" / ")}); view.pick.show(SwlPadAnimaView.CX - SwlPadPick.W / 2, 150, "Move the marker to", a);
    }
    function preset(id:String):Void { var a:Array = id.split("/"); put([Number(a[0]), Number(a[1]), Number(a[2])]); }
    // The game's page also holds its button back in a fight and for three seconds after each use.
    function barred():String { return !changed() ? "Nothing to commit. Move the marker first." : fight ? "This cannot be committed during a fight." : getTimer() - sent < CALM ? "The game needs a moment between two changes." : ""; }
    function commit():Void {
        read(); var no:String = stuck(); if (no == "") no = barred(); if (no == "" && !SwlPadAnimaMath.valid(now)) no = "These numbers do not add up to 100. Nothing was sent."; if (no != "") { refuse(no); return; }
        sent = getTimer(); wait = {to:now, from:saved, t:sent}; lib().SetCombatTriangle(now[0], now[1], now[2]);
    }
    function check():Void { // the call gives no answer: it worked once the character's own values say so
        if (wait == undefined) return; var w:Object = wait; if (SwlPadAnimaMath.same(saved, w.to)) { wait = undefined; said = "Saved. The game now shows " + saved.join(" / ") + "."; bad = false; SwlPadSound.game(Character.GetClientCharacter(), "anima_allocation_commit"); reset(); redraw(); return; }
        if (getTimer() - w.t < ANSWER) return; wait = undefined; look(); refuse("The game did not take this" + (fight ? ", probably because of the fight" : "") + ". It still shows " + (saved == undefined ? "nothing" : saved.join(" / ")) + "."); redraw();
    }
    function frame():Void {
        var t:Number = getTimer(); var dt:Number = Math.min(.1, (t - clock) / 1000); clock = t; if (!open) return; steer(dt); if (host.tick % 10 != 0) return;
        var was:String = String(saved); if (read()) { if (asking() && (was != String(saved) || stuck() != "" || barred() != "")) { forget(); refuse(barred() == "" ? "The saved allocation has just changed. Look again." : barred()); } redraw(); } check();
    }
    function redraw():Void { if (open) view.draw(); }
    function help():String {
        if (view.pick.open) return host.help(["Cross: choose"]); if (asking()) return host.helpAsk("commit"); var free:Boolean = stuck() == ""; var c:Boolean = free && changed();
        return host.help([c && !fight ? "Cross: commit" : "", free ? "Square: presets" : "", c ? "Triangle: saved values" : "", free ? "D-pad: 1 % a press" : "", "R3: game window"]);
    }
}
