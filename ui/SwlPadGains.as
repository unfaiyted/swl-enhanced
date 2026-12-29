// What you just got, as a summary: experience, money and things, each kind once with its sum. All of it stays until nothing new has come for a while, then the whole list clears and the next one begins. Loot above all, but also rewards and what comes by mail. Read from the bags themselves, so it does not matter who took it: you, our loot window or the game's auto loot. See docs/loot.md.
import com.GameInterface.Game.Character;
class SwlPadGains {
    static var POOL:Number = 60; static var RH:Number = 32; static var W:Number = 300; static var CALM:Number = 300; static var LATEST:Number = 900; static var EVERY:Number = 1500; static var LOST:Number = 2500; /* LATEST: signals that never pause must not put it off for ever; EVERY: looked at without any signal, too; LOST: something is really gone only after this long, as a thing on its way from one place to another is in neither for a moment */ static var LOAD:Number = 8000; static var FADE:Number = 1200; // CALM: a move within the bags is several signals, look when they are over; LOAD: after entering a place everything is announced anew
    var host:SwlPadBar; var mc:MovieClip; var back:MovieClip; var rows:Array; var got:Array; var had:Object; var due:Number; var quiet:Number; var bags:Array; var who:Object; var pf:Number; var trying:Boolean; var lines:Number; var first:Number; var looked:Number; var heard:Number; var told:Number; var things:Number; var named:Array; var came:Array; var lastAt:Number; var had_:Number; // lastAt: when the last gain came; had_: your experience at the last look; named: what the chat says you got, until the bags have had time to show it; came: what the bags have shown lately
    function SwlPadGains(m:MovieClip, b:SwlPadBar) { host = b; mc = SwlPadArt.clip(m, "gains"); back = SwlPadArt.clip(mc, "back"); rows = []; got = []; bags = []; named = []; came = []; things = lastAt = had_ = 0; due = lines = first = looked = heard = told = 0; quiet = getTimer() + LOAD; trying = false; mc._visible = false; }
    function stop():Void { for (var i:Number = 0; i < bags.length; i++) wire(bags[i], false); bags = []; if (who != undefined) who.SignalTokenAmountChanged.Disconnect(onCoins, this); who = undefined; }
    function wire(o:Object, v:Boolean):Void { var N:Array = ["Added", "Removed", "Moved", "Changed", "StatChanged", "Loaded"]; for (var i:Number = 0; i < N.length; i++) { var s:Object = o["SignalItem" + N[i]]; if (s == undefined) continue; if (v) s.Connect(onChange, this); else s.Disconnect(onChange, this); } }
    function apply():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + SwlPadCfg.at("Loot.X"); mc._y = v.y + v.height + SwlPadCfg.at("Loot.Y"); mc._xscale = mc._yscale = SwlPadCfg.size("Loot"); draw(); }
    function preview(v:Boolean):Void { trying = v; draw(); }

    // ---- noticing ----
    function onChange():Void { heard++; var n:Number = getTimer(); if (!due) first = n; due = Math.min(n + CALM, first + LATEST); }
    function count():Object { // how many of each thing you have, in the bags and worn: putting something on or taking it off is no gain
        var o:Object = {}; for (var i:Number = 0; i < bags.length; i++) for (var p:Number = 0; p < bags[i].GetMaxItems(); p++) { var it:Object = bags[i].GetItemAt(p); if (it == undefined || it.m_Name == undefined || it.m_Name == "") continue; var k:String = "i" + it.m_Name + "|" + it.m_Rarity; if (o[k] == undefined) o[k] = {n:0, it:it}; o[k].n += Math.max(1, SwlPadCells.size(it)); o[k].it = it; }
        return o;
    }
    static function dealing(s:Number):Boolean { return s == 9 || s == 16 || s == 24 || s == 26; } // shop, bank, auctions, crafting: there you know what you get, and the bank only gives back
    function look():Void {
        due = 0; looked = getTimer(); var signs:Number = heard; heard = 0; var now:Object = count(); var was:Object = had; had = now; if (was == undefined || getTimer() < quiet || dealing(host.shown)) return; var a:Array = [];
        for (var k:String in now) { var d:Number = now[k].n - (was[k] == undefined ? 0 : was[k].n); if (d > 0) a.push({key:k, n:d, name:now[k].it.m_Name, it:now[k].it, colour:SwlPadBag.rarity(now[k].it)}); }
        for (var g:String in was) { var c:Number = now[g] == undefined ? 0 : now[g].n; if (c < was[g].n) { var t:Number = was[g].low == undefined ? looked : was[g].low; if (looked - t < LOST) now[g] = {n:was[g].n, it:was[g].it, low:t}; } }
        if (a.length && told++ < 20) SwlPadBar.say("gains: " + a.length + " new in the bags, " + (signs ? signs + " signals" : "found without a signal"));
        if (a.length > 14) { SwlPadBar.say("gains: " + a.length + " at once, the bags were only read anew"); return; } for (var i:Number = 0; i < a.length; i++) add(a[i]);
    }
    function onCoins(id:Number, now:Number, old:Number):Void { if (!(now > old) || getTimer() < quiet || dealing(host.shown)) return; var s:String = SwlPadIcon.coinName(id); if (s == "tokens") return; if (SwlPadCfg.num("Loot.Money") == 0) { SwlPadOpened.gained({key:"c" + id, n:now - old, name:s}); return; } add({key:"c" + id, coin:id, n:now - old, name:s, colour:SwlPadArt.COIN}); }
    function add(e:Object):Void { // more of the same counts up in its line, which stays where it is
        SwlPadFeel.gained(e);
        var twice:Boolean = false; if (e.it != undefined && !e.chat) { came.push({name:same(e.name), n:e.n, at:getTimer()}); for (var j:Number = 0; j < got.length; j++) if (got[j].key == "n" + same(e.name) && getTimer() - got[j].at < 10000) { got[j].n -= e.n; if (!(got[j].n > 0)) got.splice(j, 1); twice = true; break; } } if (!twice && e.key != "xp") SwlPadOpened.gained(e); // the chat was quicker: the line with the real thing takes its place
        lastAt = e.at = getTimer(); var old:Boolean = false; for (var i:Number = 0; i < got.length; i++) if (got[i].key == e.key) { got[i].n += e.n; got[i].at = e.at; if (e.it != undefined) got[i].it = e.it; old = true; } if (!old) { got.unshift(e); if (got.length > POOL) got.length = POOL; } if (e.it == undefined && !e.chat ? lines++ < 5 : things++ < 20) SwlPadBar.say("gains: " + (e.chat ? "an item, from the chat" : e.it == undefined ? "money" : "an item") + ", " + got.length + " on the list"); draw();
    }

    function learn():Void { var x:Number = SwlPadOpened.xp(); var was:Number = had_; had_ = x; if (was > 0 && x > was && getTimer() > quiet && SwlPadCfg.num("Loot.XP") != 0) add({key:"xp", n:x - was, name:"XP", pic:"Icon_XP", colour:SwlPadArt.COIN}); }

    // Some things never come into a bag: clothes go to the wardrobe, and other things to where only the client knows. But the game's chat names everything: "You received [Lump of Coal]", in every language with the brackets.
    static function same(s):String { return SwlPadQuestData.plain(String(s)).toLowerCase(); }
    static function find(name:String):Object { var a:Array = [SwlPadBar.inst.bag, SwlPadOpened.store, SwlPadBar.inst.gadgets]; for (var i:Number = 0; i < 3; i++) for (var p:Number = 0; p < a[i].GetMaxItems(); p++) { var it:Object = a[i].GetItemAt(p); if (it.m_Name != undefined && it.m_Name != "" && same(it.m_Name) == same(name)) return it; } return undefined; } // for its picture
    function word(text:String, tab:String):Void { // a line of the channel for loot. The same line comes once for each tab that shows the channel
        var p:Number = text.indexOf("["); var q:Number = text.indexOf("]", p); if (p < 0 || q < p + 2 || dealing(host.shown)) return; var who:String = text.substring(0, p).toLowerCase(); var a:Array = SwlPadParty.order(); for (var i:Number = 0; i < a.length; i++) { var m:String = String(a[i].el.m_Name).toLowerCase(); if (!a[i].me && a[i].el.m_Name != undefined && m != "" && who.indexOf(m) >= 0) return; } // somebody else got it
        var n:String = text.substring(p + 1, q); for (var j:Number = 0; j < named.length; j++) if (named[j].name == n) { if (named[j].tab == tab) named[j].n++; return; } named.push({name:n, tab:tab, n:1, at:getTimer()});
    }
    function settle():Void { // what the bags have not shown by now
        var t:Number = getTimer(); while (came.length && t - came[0].at > 10000) came.shift(); while (named.length && t - named[0].at > LATEST + CALM) {
            var e:Object = named.shift(); var s:String = same(e.name); for (var i:Number = 0; i < came.length; i++) if (came[i].name == s && came[i].at > e.at - 2500) { var k:Number = Math.min(came[i].n, e.n); came[i].n -= k; e.n -= k; } if (!(e.n > 0)) continue;
            var it:Object = find(e.name); add({key:"n" + s, chat:true, n:e.n, name:e.name, it:it, colour:it == undefined ? SwlPadArt.TEXT : SwlPadBag.rarity(it)}); }
    }
    function has(name:String):Boolean { for (var i:Number = 0; i < got.length; i++) if (same(got[i].name) == same(name)) return true; return false; }

    // ---- drawing ----
    function row(i:Number):Object { if (rows[i] != undefined) return rows[i]; var m:MovieClip = SwlPadArt.clip(mc, "r" + i); m._y = -(i + 1) * RH; var o:Object = {mc:m, plate:SwlPadArt.clip(m, "plate"), slot:new SwlPadSlot(m, "slot", 1, 1, 28 / SwlPadBar.SIZE * 100, true), t:new SwlPadEdge(m, "t", 38, 4, W - 42, 15, "left", true, SwlPadArt.TEXT)}; rows[i] = o; return o; }
    function order():Array { // from the lowest line up: things, the newest lowest, then money, and experience on top. What has no room is counted in one line
        var o:Array = []; var i:Number; for (var k:Number = 0; k < 3; k++) for (i = 0; i < got.length; i++) if ((got[i].key == "xp" ? 2 : got[i].coin != undefined ? 1 : 0) == k) o.push(got[i]);
        var most:Number = SwlPadCfg.num("Loot.Max"); var over:Number = o.length - most; if (over < 1) return o; var t:Number = 0; for (i = 0; i < o.length; i++) if (o[i].key != "xp" && o[i].coin == undefined) t++; if (most < 2) { o.length = 1; return o; }
        var at:Number = Math.max(0, Math.min(t, o.length) - over - 1); o.splice(at, over + 1, {name:"and " + (over + 1) + " more", n:1, plain:true, colour:SwlPadArt.SOFT}); return o; // the oldest things give way first
    }
    static function said(e:Object):String { return (e.n > 1 || e.pic != undefined || e.coin != undefined ? SwlPadQuestData.number(e.n) + (e.pic == undefined && e.coin == undefined ? " x " : " ") : "") + e.name; } // "1,200 XP", "40 Anima Shards", "2 x Old Coin"
    function draw():Void {
        var on_:Boolean = SwlPadCfg.num("Loot.Show") != 0; var a:Array = trying ? [{name:"What you got", n:1, plain:true, colour:SwlPadArt.TEXT}, {name:"Anima Shards", n:40, coin:10, colour:SwlPadArt.COIN}, {name:"XP", n:1200, pic:"Icon_XP", colour:SwlPadArt.COIN}] : order(); SwlPadArt.wipe(back); if (trying) SwlPadArt.box(back, 0, -3 * RH, W, 3 * RH, 4, SwlPadArt.GROUND, 30);
        var n:Number = on_ ? a.length : 0; mc._visible = n > 0; mc._alpha = 100; var wide:Number = 0; var i:Number;
        for (i = 0; i < Math.max(n, rows.length); i++) {
            if (i >= n) { rows[i].mc._visible = false; continue; } var o:Object = row(i); var e:Object = a[i]; o.mc._visible = true; var pic:Boolean = e.it != undefined; o.slot.mc._visible = pic; if (pic) { o.slot.item(host, e.it); o.slot.count.text = ""; } money(o.mc, e.pic != undefined ? e.pic : e.coin == undefined ? undefined : "T" + e.coin);
            SwlPadArt.short(o.t.t, said(e)); var s:String = o.t.t.text; o.t.t.text = ""; o.t.text = s; o.t.textColor = e.colour; wide = Math.max(wide, o.t.textWidth);
        }
        for (i = 0; i < n; i++) { SwlPadArt.wipe(rows[i].plate); SwlPadArt.box(rows[i].plate, 0, 0, 46 + wide, RH - 2, 4, SwlPadArt.GROUND, SwlPadCfg.num("Loot.Back")); } // all as wide as the widest, so that it is one list
    }
    static function money(m:MovieClip, id:String):Void { // the game's own sign of a currency where an item has its picture; a plain coin for one that has none
        if (id == undefined) { m["coin"].removeMovieClip(); return; } var w:Number = SwlPadIcon.put(m, "coin", id, 0, 3, 24); if (w > 0) { m["coin"]._x = 1 + (28 - w) / 2; return; }
        var c:MovieClip = SwlPadArt.clip(m, "coin"); SwlPadArt.circle(c, 9, SwlPadArt.COIN, 30, 2, 100); c._x = c._y = 15;
    }
    function frame():Void {
        if (host.bag != undefined && host.bag != bags[0]) { stop(); bags = [host.bag, host.gadgets]; wire(bags[0], true); wire(bags[1], true); SwlPadOpened.start(host); quiet = getTimer() + LOAD; due = getTimer() + CALM; }
        if (host.character != undefined && who != host.character) { if (who != undefined) who.SignalTokenAmountChanged.Disconnect(onCoins, this); who = host.character; who.SignalTokenAmountChanged.Connect(onCoins, this); }
        if (host.tick % 30 == 11) { var here:Number = Character.GetClientCharacter().GetPlayfieldID(); if (here != pf) { pf = here; quiet = getTimer() + LOAD; } }
        if (host.tick % 10 == 4) learn(); SwlPadOpened.tick(); if (named.length) settle(); if (due > 0 ? getTimer() > due : getTimer() - looked > EVERY) look(); if (trying || !got.length) return;
        var left:Number = lastAt + SwlPadCfg.num("Loot.Time") * 1000 - getTimer(); if (left <= 0) { got = []; draw(); } else mc._alpha = left < FADE ? 100 * left / FADE : 100;
    }
}
