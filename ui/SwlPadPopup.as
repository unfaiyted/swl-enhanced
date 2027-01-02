// Windows of the game that open by themselves, used with the controller: the game's own window stays, the choice is marked in it, and a line below names the buttons.
import com.GameInterface.Game.CharacterBase;
class SwlPadPopup {
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var n:Number; var loot:SwlPadLoot; var prompt:SwlPadPrompt; var again:SwlPadAgain; var sizes:SwlPadSizePop; var mine:Boolean; var now:Object; var at:Number; var tries:Number; var aimed:Boolean; var light:Boolean; var back:Number; var waiting:Object; var toldAt:Number; var later:Boolean; var going:Boolean;
    var small:MovieClip; var keys:SwlPadHint; var plate:MovieClip; var dark:MovieClip; var name:TextField; var help:SwlPadHint; var drawn:String; static var W:Number = 420;
    function SwlPadPopup(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = later = aimed = light = mine = false; back = toldAt = 0; n = getTimer(); at = tries = 0; loot = new SwlPadLoot(this); prompt = new SwlPadPrompt(this); again = new SwlPadAgain(this); sizes = new SwlPadSizePop(this); plate = SwlPadArt.clip(mc, "plate"); dark = SwlPadArt.clip(plate, "dark"); plate._visible = false; drawn = "";
        name = SwlPadArt.text(plate, "name", 10, 5, W - 20, 15, "center", true, SwlPadArt.TEXT); help = new SwlPadHint(plate, "help", 10, 29, W - 20, 14, "center", false, SwlPadArt.SOFT);
        small = SwlPadArt.clip(mc, "small"); small._visible = false; SwlPadArt.glass(small, 0, 0, 92, 72, 6, SwlPadArt.CLEAR); keys = new SwlPadHint(small, "keys", 9, 5, 80, 14, "left", false, SwlPadArt.TEXT);
        var self:SwlPadPopup = this; waiting = {box:function(where) { return self.host.screens[10].ask.now.d.m_Window.getBounds(where); }, title:function() { return "This question waits for you"; }, colour:function() { return SwlPadArt.TEXT; }, hint:function() { return SwlPadPopup.key() + ": answer"; }}; SwlPadRota.add(b, "popupclock", this, true, "tick", true);
    }
    function stop():Void { SwlPadRota.end(this); SwlPadLeave.stop(); now.end(now.held); loot.stop(); plate._visible = small._visible = false; }
    // Where the cursor is in one of the game's own windows: a golden line, a little light, and Cross (or another button) on a dark dot at gx, gy. SwlPadLogin has the same, as it is a clip of its own.
    static function mark(p:MovieClip, x:Number, y:Number, w:Number, h:Number, gx:Number, gy:Number):MovieClip {
        var m:MovieClip = p.createEmptyMovieClip("swlpadmark", p.getNextHighestDepth()); m._x = x; m._y = y; SwlPadArt.box(m, -1, -1, w + 2, h + 2, 4, SwlPadArt.LINE, 14); SwlPadArt.ring(m, -1, -1, w + 2, h + 2, 4, 4, SwlPadArt.GROUND, 45); SwlPadArt.ring(m, -1, -1, w + 2, h + 2, 4, 2, SwlPadArt.GOLD, 100);
        if (gx == undefined) return m; var g:MovieClip = m.createEmptyMovieClip("g", 1); g._x = gx; g._y = gy; SwlPadArt.box(g, -9, -9, 18, 18, 9, SwlPadArt.GROUND, 92); SwlPadArt.glyph(g.createEmptyMovieClip("x", 1), true, 2, 1.2); return m;
    }
    static function message(s:String):Void { _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit(s, 0); }

    function tick():Void {
        if (SwlPadLeave.until != 0) SwlPadLeave.look(host); n = getTimer(); // the window itself ends aiming, so remember how it was just before
        var was:Object = now; if (now != undefined && !now.alive()) { if (back > 0 && toldAt == 0) SwlPadBar.say("popup: the window closed " + (n - back) + " ms after going back to aiming, aiming " + CharacterBase.IsInReticuleMode()); now.end(false); now = undefined; }
        if (now == undefined) { var t:Number = host.tick; if (t % (SwlPadRota.fight ? 12 : 6) == 1 && prompt.find()) now = prompt; /* at steps of their own, none together with what the hotbar holds */ else if (_root["lootcontroller"]["m_LootBags"].length > 0 ? loot.find() : (loot.told = false)) now = prompt.find() ? prompt : loot; else if (t % 30 == 10 && again.find()) now = again; else if (t % 30 == 20 && sizes.find()) now = sizes; else if (t % 30 == 25 && !sizes.find()) SwlPadWelcome.look(host); if (now != undefined) start(); } // loot is waited for with a button in hand, the others can take a tenth of a second
        else if ((now == again || now == sizes) && (prompt.find() || loot.find())) { if (open) leave(); now.end(false); now = prompt.find() ? prompt : loot; start(); } // the game comes first, ours asks again afterwards
        else if (now == prompt && !open && (later || !now.ready()) && loot.find()) { now.end(false); now = loot; start(); } // loot does not wait for a window that is waiting itself
        if (now == undefined) { if (was == undefined) { if (plate._visible || (host.shown == 0 && SwlPadRota.aims && host.screens[10].ask.now != undefined)) remind(); } else { plate._visible = small._visible = false; if (open) leave(); else if (was.ours()) aim(); } return; }
        if (now.held && aimed) steer(); now.tick(open); if (now == undefined) return;
        if (open) { if (light && !now.easy && toldAt > 0 && !CharacterBase.IsInReticuleMode()) { light = false; SwlPadBar.say("popup: the pointer is up, the pad belongs to the window"); SwlPadCfg.ask(21); } draw(); return; } plate._visible = small._visible = false; if (now.easy && host.shown == 0 && now.wants() && (later || !now.ready())) draw(); // still up: say how to answer it
        if (later || !now.ready() || (host.shown != 0 && !(now.over() && host.shown != 14 && host.shown != 15)) || tries > 2 || (tries > 0 && n - at < 3000)) return; // again if the DLL missed it
        light = now.easy ? host.shown == 0 : now.held && CharacterBase.IsInReticuleMode(); if (!now.easy && now.held && aimed && (light ? back > 0 && n - back < 150 : back == 0 || n - back < 500)) return; // aiming is on its way, and has to last
        tries++; at = n; if (light) SwlPadCfg.askLight(21); else host.request(21);
    }
    function start():Void { aimed = n - SwlPadRota.aimAt < 1500; tries = 0; later = mine = false; if (!open) light = false; at = n; back = toldAt = 0; now.begin(); if (open) now.shown(); }
    // The client lets go of the aim when it opens some windows. Back to it, once: if the client insists, the pointer stays and the pad drives the window alone.
    function steer():Void {
        var a:Boolean = CharacterBase.IsInReticuleMode(); if (back == 0) { if (!a && n - now.since < 1500) { back = n; CharacterBase.SetReticuleMode(); SwlPadBar.say("popup: aiming before, pointer now, going back to aiming"); } return; }
        if (toldAt == 0 && n - back > 500) { toldAt = n; SwlPadBar.say("popup: half a second later aiming " + a + ", window still open"); }
    }
    function aim():Void { if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); aimed = false; }
    function leave():Void { going = true; host.showScreen(0); going = false; SwlPadCfg.tap("NONE"); }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; if (v) { if (now == undefined) { open = false; leave(); return; } now.shown(); draw(); return; }
        plate._visible = small._visible = false; if (now.stay != undefined && !going && host.next == 0) now.stay(); if (now != undefined) { now.end(host.next != 10); later = true; mine = false; now.w.swlpadlater = true; } if (host.next == 0) aim(); // Circle; a question of the game may also come up over it
    }
    // The button for the quest list goes to a window of the game that still waits for an answer first. Returns the screen to show instead.
    static function key():String { return SwlPadCfg.num("Settings.TabTarget") != 0 ? "Touchpad" : "D-pad left"; }
    function summon():Number {
        if (now.easy && !open && now.wants()) { later = false; mine = true; tries = 0; now.w.swlpadlater = false; SwlPadCfg.tap("NONE"); return 0; } // comes back at once with only a few buttons
        return asks() ? 10 : 5;
    }
    function asks():Boolean { var a:Object = host.screens[10].ask; return a.now != undefined && a.now.d.m_Window._visible == true; } // yes / no questions wait while you aim
    function remind():Void {
        if (host.shown != 0 || !SwlPadRota.aims || !asks()) { if (plate._visible) plate._visible = false; return; } var was:Object = now; now = waiting; draw(); now = was;
    }
    function press(b:Number):Void { if (now != undefined) now.press(b); if (open && now != undefined) draw(); }
    function beside():Void { // for windows whose tooltips would cover a line below: a small column at the left, or at the right if there is no room
        plate._visible = false; var b:Object = now.box(mc); if (b == undefined || b.xMin > 100000) { small._visible = false; return; } var v:Object = Stage["visibleRect"]; var k:Number = Math.max(.7, Math.min(1.7, Math.max(.95, Math.min(1.25, v.height / 1000)) * SwlPadArt.wanted())); keys.text = now.side();
        small._visible = true; small._xscale = small._yscale = k * 100; var x:Number = b.xMin - 92 * k - 6; small._x = x < v.x + 4 ? b.xMax + 6 : x; small._y = Math.max(v.y + 4, Math.min(v.y + v.height - 72 * k - 4, b.yMin));
    }
    function draw():Void { // below the game's window, as ours lies under it
        if (open && now.bare()) { plate._visible = small._visible = false; return; } if (now.side != undefined) { beside(); return; } small._visible = false;
        var b:Object = now.box(mc); if (b == undefined || b.xMin > 100000) { plate._visible = small._visible = false; return; } var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.strip_(W); plate._visible = true; plate._xscale = plate._yscale = k * 100;
        var s:String = now.title(); var c:Number = now.colour(); var h:String = now.hint(); var g:Object = now == prompt ? prompt.sign() : undefined; if (drawn != s + "|" + c + "|" + h) { drawn = s + "|" + c + "|" + h; name.text = s; plate["sign"].removeMovieClip(); if (g != undefined) SwlPadParty.role_(plate, "sign", g.i, g.on_, W / 2 - name.textWidth / 2 - 30, 5, 22); name.textColor = c; help.text = h; SwlPadArt.wipe(dark); SwlPadArt.glass(dark, 0, 0, W, 56, 6, SwlPadArt.CLEAR); }
        plate._x = Math.max(v.x + 4, Math.min(v.x + v.width - W * k - 4, (b.xMin + b.xMax) / 2 - W * k / 2)); var y:Number = b.yMax + 8; if (y + 56 * k > v.y + v.height) y = b.yMin - 56 * k - 8; plate._y = Math.max(v.y + 4, y);
    }
    function spot(px:Number, py:Number):Object { return open && now == prompt ? prompt.spot(px, py) : undefined; }
    function frame():Void {}
}
