// What you just got, one line each, fading away after a while: loot above all, but also rewards and what comes by mail. Read from the bags themselves, so it does not matter who took it: you, our loot window or the game's auto loot. See docs/loot.md.
import com.GameInterface.Game.Character;
class SwlPadGains {
    static var POOL:Number = 10; static var RH:Number = 32; static var W:Number = 300; static var CALM:Number = 300; static var LOAD:Number = 8000; static var FADE:Number = 1200; // CALM: a move within the bags is several signals, look when they are over; LOAD: after entering a place everything is announced anew
    var host:SwlPadBar; var mc:MovieClip; var back:MovieClip; var rows:Array; var got:Array; var had:Object; var due:Number; var quiet:Number; var bags:Array; var who:Object; var pf:Number; var trying:Boolean; var lines:Number;
    function SwlPadGains(m:MovieClip, b:SwlPadBar) { host = b; mc = SwlPadArt.clip(m, "gains"); back = SwlPadArt.clip(mc, "back"); rows = []; got = []; bags = []; due = lines = 0; quiet = getTimer() + LOAD; trying = false; mc._visible = false; }
    function stop():Void { for (var i:Number = 0; i < bags.length; i++) wire(bags[i], false); bags = []; if (who != undefined) who.SignalTokenAmountChanged.Disconnect(onCoins, this); who = undefined; }
    function wire(o:Object, v:Boolean):Void { var N:Array = ["Added", "Removed", "Moved", "Changed", "StatChanged", "Loaded"]; for (var i:Number = 0; i < N.length; i++) { var s:Object = o["SignalItem" + N[i]]; if (s == undefined) continue; if (v) s.Connect(onChange, this); else s.Disconnect(onChange, this); } }
    function apply():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + SwlPadCfg.at("Loot.X"); mc._y = v.y + v.height + SwlPadCfg.at("Loot.Y"); mc._xscale = mc._yscale = SwlPadCfg.size("Loot"); draw(); }
    function preview(v:Boolean):Void { trying = v; draw(); }

    // ---- noticing ----
    function onChange():Void { due = getTimer() + CALM; }
    function count():Object { // how many of each thing you have, in the bags and worn: putting something on or taking it off is no gain
        var o:Object = {}; for (var i:Number = 0; i < bags.length; i++) for (var p:Number = 0; p < bags[i].GetMaxItems(); p++) { var it:Object = bags[i].GetItemAt(p); if (it == undefined || it.m_Name == undefined || it.m_Name == "") continue; var k:String = "i" + it.m_Name + "|" + it.m_Rarity; if (o[k] == undefined) o[k] = {n:0, it:it}; o[k].n += Math.max(1, SwlPadCells.size(it)); o[k].it = it; }
        return o;
    }
    static function dealing(s:Number):Boolean { return s == 9 || s == 16 || s == 24 || s == 26; } // shop, bank, auctions, crafting: there you know what you get, and the bank only gives back
    function look():Void {
        due = 0; var now:Object = count(); var was:Object = had; had = now; if (was == undefined || getTimer() < quiet || dealing(host.shown)) return; var a:Array = [];
        for (var k:String in now) { var d:Number = now[k].n - (was[k] == undefined ? 0 : was[k].n); if (d > 0) a.push({key:k, n:d, name:now[k].it.m_Name, it:now[k].it, colour:SwlPadBag.rarity(now[k].it)}); }
        if (a.length > 14) { SwlPadBar.say("gains: " + a.length + " at once, the bags were only read anew"); return; } for (var i:Number = 0; i < a.length; i++) add(a[i]);
    }
    function onCoins(id:Number, now:Number, old:Number):Void { if (!(now > old) || getTimer() < quiet || dealing(host.shown) || SwlPadCfg.num("Loot.Money") == 0) return; var s:String = SwlPadIcon.coinName(id); if (s == "tokens") return; add({key:"c" + id, n:now - old, name:s, colour:SwlPadArt.COIN}); }
    function add(e:Object):Void { // the newest stands lowest; more of the same counts up in its line
        for (var i:Number = 0; i < got.length; i++) if (got[i].key == e.key) { e.n += got[i].n; got.splice(i, 1); break; } e.at = getTimer(); got.unshift(e); if (got.length > POOL) got.length = POOL; if (lines++ < 5) SwlPadBar.say("gains: " + (e.it == undefined ? "money" : "an item") + ", " + got.length + " on the list"); draw();
    }

    // ---- drawing ----
    function row(i:Number):Object { if (rows[i] != undefined) return rows[i]; var m:MovieClip = SwlPadArt.clip(mc, "r" + i); m._y = -(i + 1) * RH; var o:Object = {mc:m, plate:SwlPadArt.clip(m, "plate"), slot:new SwlPadSlot(m, "slot", 1, 1, 28 / SwlPadBar.SIZE * 100, true), t:new SwlPadEdge(m, "t", 38, 4, W - 42, 15, "left", true, SwlPadArt.TEXT)}; rows[i] = o; return o; }
    function draw():Void {
        var most:Number = SwlPadCfg.num("Loot.Max"); var on_:Boolean = SwlPadCfg.num("Loot.Show") != 0; var a:Array = got; SwlPadArt.wipe(back);
        if (trying) { a = [{name:"What you get", n:1, colour:SwlPadArt.TEXT}, {name:"stands here", n:5, colour:SwlPadArt.GOOD}, {name:"for a while", n:1, colour:SwlPadArt.COIN}]; SwlPadArt.box(back, 0, -3 * RH, W, 3 * RH, 4, SwlPadArt.GROUND, 30); }
        var n:Number = on_ ? Math.min(most, a.length) : 0; mc._visible = n > 0;
        for (var i:Number = 0; i < Math.max(n, rows.length); i++) {
            if (i >= n) { rows[i].mc._visible = false; continue; } var o:Object = row(i); var e:Object = a[i]; o.mc._visible = true; o.mc._alpha = 100; var pic:Boolean = e.it != undefined; o.slot.mc._visible = pic; if (pic) { o.slot.item(host, e.it); o.slot.count.text = ""; }
            SwlPadArt.short(o.t.t, (e.n > 1 ? SwlPadQuestData.number(e.n) + " x " : "") + e.name); var s:String = o.t.t.text; o.t.t.text = ""; o.t.text = s; o.t.textColor = e.colour; SwlPadArt.wipe(o.plate); SwlPadArt.box(o.plate, 0, 0, 46 + o.t.textWidth, RH - 2, 4, SwlPadArt.GROUND, SwlPadCfg.num("Loot.Back"));
        }
    }
    function frame():Void {
        if (host.bag != undefined && host.bag != bags[0]) { stop(); bags = [host.bag, host.gadgets]; wire(bags[0], true); wire(bags[1], true); quiet = getTimer() + LOAD; due = getTimer() + CALM; }
        if (host.character != undefined && who != host.character) { if (who != undefined) who.SignalTokenAmountChanged.Disconnect(onCoins, this); who = host.character; who.SignalTokenAmountChanged.Connect(onCoins, this); }
        if (host.tick % 30 == 11) { var here:Number = Character.GetClientCharacter().GetPlayfieldID(); if (here != pf) { pf = here; quiet = getTimer() + LOAD; } }
        if (due > 0 && getTimer() > due) look(); if (trying || !got.length) return;
        var life:Number = SwlPadCfg.num("Loot.Time") * 1000; var gone:Boolean = false; for (var i:Number = got.length - 1; i >= 0; i--) { var left:Number = got[i].at + life - getTimer(); if (left <= 0) { got.splice(i, 1); gone = true; } } if (gone) draw();
        for (var j:Number = 0; j < got.length && j < rows.length; j++) { var l:Number = got[j].at + life - getTimer(); rows[j].mc._alpha = l < FADE ? 100 * l / FADE : 100; }
    }
}
