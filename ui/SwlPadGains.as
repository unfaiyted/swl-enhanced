// What you just got, as a summary: experience, money and things, each kind once with its sum. All of it stays until nothing new has come for a while, then the lines go one after another and the next list begins. Loot above all, but also rewards and what comes by mail. Read from the bags themselves, so it does not matter who took it: you, our loot window or the game's auto loot. See docs/loot.md.
import com.GameInterface.Game.Character;
class SwlPadGains {
    static var POOL:Number = 60; static var RH:Number = 32; static var W:Number = 300; static var TAIL:Number = 56; /* how far the ground runs on behind the longest line */ static var CALM:Number = 300; static var LATEST:Number = 900; static var EVERY:Number = 1500; static var QUIET:Number = 4000; static var LOST:Number = 2500; /* LATEST: signals that never pause must not put it off for ever; EVERY: looked at without any signal, too, QUIET: in a fight, unless something is missing just now, as it is some hundred questions in one step; LOST: something is really gone only after this long, as a thing on its way from one place to another is in neither for a moment */ static var LOAD:Number = 8000; static var STEP:Number = 150; static var FALL:Number = 450; static var RISE:Number = 200; /* clearing: the next line starts after STEP and is gone after FALL; RISE: what comes back does so in this time */ // CALM: a move within the bags is several signals, look when they are over; LOAD: after entering a place everything is announced anew
    var fresh:Boolean = false; var drawn:Number = -1; static var EACH:Number = 2; // something is new, to be drawn in our next step: all that comes at once in one drawing, and at most EACH lines that were never needed before, as each has ten texts and a slot; drawn: the step of the last one
    var host:SwlPadBar; var mc:MovieClip; var back:MovieClip; var rows:Array; var got:Array; var had:Object; var due:Number; var quiet:Number; var bags:Array; var who:Object; var pf:Number; var trying:Boolean; var at:Number; var lines:Number; var first:Number; var looked:Number; var heard:Number; var missing:Boolean; var told:Number; var things:Number; var named:Array; var came:Array; var lastAt:Number; var had_:Number; var shown:Array; var tall:Number; var leaving:Boolean; var began:Number; var stepped:Number; // shown: the lines on the screen from the lowest up, each with a (1 or undefined: all there, 0: gone); tall: how many of them the ground was drawn for, and the clearing began with; lastAt: when the last gain came; had_: your experience at the last look; named: what the chat says you got, until the bags have had time to show it; came: what the bags have shown lately
    function SwlPadGains(m:MovieClip, b:SwlPadBar) { host = b; mc = SwlPadArt.clip(m, "gains"); back = SwlPadArt.clip(mc, "back"); rows = []; got = []; bags = []; named = []; came = []; shown = []; tall = began = stepped = 0; leaving = false; things = lastAt = had_ = 0; due = lines = first = looked = heard = told = 0; quiet = getTimer() + LOAD; trying = false; mc._visible = false; }
    function stop():Void { still(); unwire(); }
    function unwire():Void { for (var i:Number = 0; i < bags.length; i++) wire(bags[i], false); bags = []; if (who != undefined) who.SignalTokenAmountChanged.Disconnect(onCoins, this); who = undefined; }
    function wire(o:Object, v:Boolean):Void { var N:Array = ["Added", "Removed", "Moved", "Changed", "StatChanged", "Loaded"]; for (var i:Number = 0; i < N.length; i++) { var s:Object = o["SignalItem" + N[i]]; if (s == undefined) continue; if (v) s.Connect(onChange, this); else s.Disconnect(onChange, this); } }
    function apply():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + SwlPadCfg.at("Loot.X"); mc._y = v.y + v.height + SwlPadCfg.at("Loot.Y"); mc._xscale = mc._yscale = SwlPadCfg.size("Loot"); if (SwlPadCfg.num("Loot.X") == 40 && SwlPadCfg.num("Loot.Y") == -420 && v.height + SwlPadCfg.at("Loot.Y") - SwlPadCfg.num("Loot.Max") * RH * mc._yscale / 100 < SwlPadParty.foot()) { mc._x = v.x + 28 + SwlPadParty.W * SwlPadCfg.size("Party") / 100; mc._y = Math.min(mc._y, v.y + SwlPadParty.foot()); } /* no room between a full group and the chat: beside the group */ SwlPadPlaces.inside(mc, 0, -RH, W, RH); draw(); }
    function preview(v:Boolean):Void { trying = v; lastAt = getTimer(); draw(); } // while the HUD is being arranged. What comes meanwhile is kept, and has its full time afterwards

    // ---- noticing ----
    function onChange():Void { heard++; var n:Number = getTimer(); if (!due) first = n; due = Math.min(n + CALM, first + LATEST); }
    function count():Object { // how many of each thing you have, in the bags, among the things of missions, and worn: putting something on or taking it off is no gain
        var o:Object = {}; for (var i:Number = 0; i < bags.length; i++) { var v:Object = bags[i]; var most:Number = v.GetMaxItems(); for (var p:Number = 0; p < most; p++) { var it:Object = v.GetItemAt(p); if (it == undefined || it.m_Name == undefined || it.m_Name == "") continue; var k:String = "i" + it.m_Name + "|" + it.m_Rarity; if (o[k] == undefined) o[k] = {n:0, it:it}; o[k].n += Math.max(1, SwlPadCells.size(it)); o[k].it = it; } }
        return o;
    }
    static function dealing(s:Number):Boolean { return s == 9 || s == 16 || s == 24 || s == 26; } // shop, bank, auctions, crafting: there you know what you get, and the bank only gives back
    function look():Void {
        at = host.tick; due = 0; looked = getTimer(); SwlPadFresh.loaded(host, looked >= quiet); var signs:Number = heard; heard = 0; var now:Object = count(); var was:Object = had; had = now; if (was == undefined || getTimer() < quiet || dealing(host.shown)) return; var a:Array = [];
        for (var k:String in now) { var d:Number = now[k].n - (was[k] == undefined ? 0 : was[k].n); if (d > 0) a.push({key:k, n:d, name:now[k].it.m_Name, it:now[k].it, colour:SwlPadBag.rarity(now[k].it)}); }
        missing = false; for (var g:String in was) { var c:Number = now[g] == undefined ? 0 : now[g].n; if (c < was[g].n) { var t:Number = was[g].low == undefined ? looked : was[g].low; if (looked - t < LOST) { missing = true; now[g] = {n:was[g].n, it:was[g].it, low:t}; } } }
        if (a.length && told++ < 20) SwlPadBar.say("gains: " + a.length + " new in the bags, " + (signs ? signs + " signals" : "found without a signal"));
        if (a.length > 14) { SwlPadBar.say("gains: " + a.length + " at once, the bags were only read anew"); return; } for (var i:Number = 0; i < a.length; i++) add(a[i]);
    }
    function onCoins(id:Number, now:Number, old:Number):Void { if (!(now > old) || getTimer() < quiet || dealing(host.shown)) return; var s:String = SwlPadIcon.coinName(id); if (s == "tokens") return; if (SwlPadCfg.num("Loot.Money") == 0) { SwlPadOpened.gained({key:"c" + id, n:now - old, name:s}); return; } add({key:"c" + id, coin:id, n:now - old, name:s, colour:SwlPadArt.COIN}); }
    function add(e:Object):Void { // more of the same counts up in its line, which stays where it is
        SwlPadFeel.gained(e);
        var twice:Boolean = false; if (e.it != undefined && !e.chat) { came.push({name:same(e.name), n:e.n, at:getTimer()}); for (var j:Number = 0; j < got.length; j++) if (got[j].key == "n" + same(e.name) && getTimer() - got[j].at < 10000) { got[j].n -= e.n; if (!(got[j].n > 0)) got.splice(j, 1); twice = true; break; } } if (!twice && e.key != "xp") SwlPadOpened.gained(e); // the chat was quicker: the line with the real thing takes its place
        lastAt = e.at = getTimer(); var old:Boolean = false; for (var i:Number = 0; i < got.length; i++) if (got[i].key == e.key) { got[i].n += e.n; got[i].at = e.at; if (e.it != undefined) got[i].it = e.it; old = true; } if (!old) { got.unshift(e); if (got.length > POOL) got.length = POOL; } if (e.it == undefined && !e.chat ? lines++ < 5 : things++ < 20) SwlPadBar.say("gains: " + (e.chat ? "an item, from the chat" : e.it == undefined ? "money" : "an item") + ", " + got.length + " on the list"); fresh = true;
    }

    function learn():Void { var x:Number = SwlPadOpened.xp(); var was:Number = had_; had_ = x; if (was > 0 && x > was && getTimer() > quiet && SwlPadCfg.num("Loot.XP") != 0) add({key:"xp", n:x - was, name:"XP", pic:"Icon_XP", colour:SwlPadArt.COIN}); }

    // Some things never come into a bag: clothes go to the wardrobe, and other things to where only the client knows. But the game's chat names everything: "You received [Lump of Coal]", in every language with the brackets.
    static function same(s):String { return SwlPadQuestData.plain(String(s)).toLowerCase(); }
    static function find(name:String):Object { var a:Array = [SwlPadBar.inst.bag, SwlPadOpened.store, SwlPadBar.inst.gadgets, SwlPadBar.inst.quest]; for (var i:Number = 0; i < a.length; i++) for (var p:Number = 0; p < a[i].GetMaxItems(); p++) { var it:Object = a[i].GetItemAt(p); if (it.m_Name != undefined && it.m_Name != "" && same(it.m_Name) == same(name)) return it; } return undefined; } // for its picture
    function word(text:String, tab:String):Void { // a line of the channel for loot. The same line comes once for each tab that shows the channel
        var p:Number = text.indexOf("["); var q:Number = text.indexOf("]", p); if (p < 0 || q < p + 2 || dealing(host.shown)) return; if (other(text.substring(0, p))) return;
        var n:String = text.substring(p + 1, q); for (var j:Number = 0; j < named.length; j++) if (named[j].name == n) { if (named[j].tab == tab) named[j].n++; return; } named.push({name:n, tab:tab, n:1, at:getTimer()});
    }
    var crowd:Array; var heads:Object; // the group as it was when this was last asked, and what was found out about it
    function other(head:String):Boolean { // did somebody else of the group get it? A boss that falls in a raid is forty such lines in one step: so not the client is asked who is there, but the list on the screen, which is made anew every second, and the same beginning of a line only once
        var a:Array = host.party.list; if (crowd !== a) { crowd = a; heads = {}; } var was = heads["h" + head]; if (was != undefined) return was; var s:String = head.toLowerCase(); var r:Boolean = false;
        for (var i:Number = 0; i < a.length && !r; i++) { var e:Object = a[i]; if (e.me || e.el.m_Name == undefined) continue; if (e.low == undefined) e.low = e.el.m_Name.toLowerCase(); r = e.low != "" && s.indexOf(e.low) >= 0; } heads["h" + head] = r; return r;
    }
    function settle():Void { // what the bags have not shown by now
        var t:Number = getTimer(); while (came.length && t - came[0].at > 10000) came.shift(); while (named.length && t - named[0].at > LATEST + CALM) {
            var e:Object = named.shift(); var s:String = same(e.name); for (var i:Number = 0; i < came.length; i++) if (came[i].name == s && came[i].at > e.at - 2500) { var k:Number = Math.min(came[i].n, e.n); came[i].n -= k; e.n -= k; } if (!(e.n > 0)) continue;
            var it:Object = find(e.name); add({key:"n" + s, chat:true, n:e.n, name:e.name, it:it, colour:it == undefined ? SwlPadArt.TEXT : SwlPadBag.rarity(it)}); }
    }
    function has(name:String):Boolean { for (var i:Number = 0; i < got.length; i++) if (same(got[i].name) == same(name)) return true; return false; }

    // ---- drawing ----
    function row(i:Number):Object { if (rows[i] != undefined) return rows[i]; var m:MovieClip = SwlPadArt.clip(mc, "r" + i); m._y = -(i + 1) * RH; var o:Object = {mc:m, slot:new SwlPadSlot(m, "slot", 1, 1, 28 / SwlPadBar.SIZE * 100, true), t:new SwlPadEdge(m, "t", 38, 4, W - 42, 15, "left", true, SwlPadArt.TEXT)}; rows[i] = o; return o; }
    function order():Array { // from the lowest line up: things, the newest lowest, then money, and experience on top. What has no room is counted in one line
        var o:Array = []; var i:Number; for (var k:Number = 0; k < 3; k++) for (i = 0; i < got.length; i++) if ((got[i].key == "xp" ? 2 : got[i].coin != undefined ? 1 : 0) == k) o.push(got[i]);
        var most:Number = SwlPadCfg.num("Loot.Max"); var over:Number = o.length - most; if (over < 1) return o; var t:Number = 0; for (i = 0; i < o.length; i++) if (o[i].key != "xp" && o[i].coin == undefined) t++; if (most < 2) { o.length = 1; return o; }
        var at:Number = Math.max(0, Math.min(t, o.length) - over - 1); var h:Array = o.splice(at, over + 1); o.splice(at, 0, {name:"and " + h.length + " more", n:1, plain:true, hides:h, colour:SwlPadArt.SOFT}); return o; // the oldest things give way first
    }
    static function said(e:Object):String { return (e.n > 1 || e.pic != undefined || e.coin != undefined ? SwlPadQuestData.number(e.n) + (e.pic == undefined && e.coin == undefined ? " x " : " ") : "") + e.name; } // "1,200 XP", "40 Anima Shards", "2 x Old Coin"
    // While the HUD is being arranged: invented things, as many lines as there can be, one of them as long as a line gets. The pictures are signs of the game that we carry anyway.
    static var SAMPLE:Array = [["Lantern Keeper's Hat", 1, 3, "Cloth_Hats"], ["Sword of the Drowned Harbour Master", 1, 4, "BladesIcon"], ["Vial of Black Blood", 3, 2, "BloodIcon"], ["Fogbound Pendant", 1, 5, "Cloth_Neck"], ["Ferryman's Gloves", 1, 1, "Cloth_Hands"], ["Jar of Embers", 2, 2, "ElementalsIcon"], ["Coat of Many Moths", 1, 6, "Cloth_Chest"], ["Bell Hammer", 1, 3, "HammersIcon"], ["Unquiet Dust", 5, 1, "ChaosIcon"], ["Marsh Boots", 1, 2, "Cloth_Feet"]]; // name, how many, rarity, picture
    static function sample():Array {
        var end:Array = []; if (SwlPadCfg.num("Loot.Money") != 0) end.push({name:"Anima Shards", n:1240, coin:10, colour:SwlPadArt.COIN}); if (SwlPadCfg.num("Loot.XP") != 0) end.push({name:"XP", n:3600, pic:"Icon_XP", colour:SwlPadArt.COIN});
        var most:Number = SwlPadCfg.num("Loot.Max"); var a:Array = []; var n:Number = Math.min(SAMPLE.length, Math.max(1, most - end.length)); for (var i:Number = 0; i < n; i++) { var p:Array = SAMPLE[i]; var it:Object = {m_Rarity:p[2]}; a.push({name:p[0], n:p[1], it:it, sign:p[3], colour:SwlPadBag.rarity(it)}); }
        a = a.concat(end); if (a.length > most) a.length = most; return a;
    }
    static function there(e:Object):Number { return e.a == undefined ? 1 : e.a; } // how much of a line is there
    function news():Void { if (drawn == host.tick) return; drawn = host.tick; fresh = false; if (!trying) draw(); }
    static function key(e:Object):String { return e.key + "|" + e.colour + "|" + e.pic + "|" + e.coin + "|" + e.sign; }
    function follow():Void { // the newest thing stands lowest, so with each one all others go up by a line: the lines themselves do, with their pictures, instead of each being written anew with what the next one had
        for (var i:Number = 0; i < shown.length && i < rows.length; i++) { if (rows[i].id === key(shown[i]) && rows[i].it === shown[i].it) continue; for (var j:Number = i + 1; j < rows.length; j++) if (rows[j].id === key(shown[i]) && rows[j].it === shown[i].it) { rows.splice(i, 0, rows.splice(j, 1)[0]); break; } }
        for (var k:Number = 0; k < rows.length; k++) if (rows[k].at != k) { rows[k].at = k; rows[k].mc._y = -(k + 1) * RH; }
    }
    function draw():Void { // everything anew, but a line that shows the same as before is left alone. A clearing that was on its way ends here: what is left comes back
        var rest:Number; for (var j:Number = 0; j < shown.length; j++) if (shown[j].hides != undefined) rest = shown[j].a;
        leaving = false; var pics:Number = 0; shown = SwlPadCfg.num("Loot.Show") == 0 ? [] : trying ? sample() : order(); var n:Number = tall = shown.length; mc._visible = n > 0; var wide:Number = 0; var whole:Boolean = true; var made:Number = 0; follow();
        for (var i:Number = 0; i < Math.max(n, rows.length); i++) {
            if (i >= n) { rows[i].mc._visible = false; continue; } if (rows[i] == undefined && !trying && made++ >= EACH) { fresh = true; continue; } var o:Object = row(i); var e:Object = shown[i]; if (!trying && e.it != undefined && o.it !== e.it && pics++ > 0) { fresh = true; o.mc._visible = false; o.is = undefined; continue; } /* one picture a step: each is a file to load */ o.mc._visible = true; var is:String = e.key + "|" + said(e) + "|" + e.colour + "|" + e.pic + "|" + e.coin + "|" + e.sign + "|" + (e.it != undefined); if (o.is === is && o.it === e.it) { wide = Math.max(wide, o.t.textWidth); if (e.hides != undefined) e.a = rest; if (there(e) < 1) whole = false; continue; } o.is = is; o.it = e.it; o.id = key(e); var pic:Boolean = e.it != undefined; o.slot.mc._visible = pic; if (pic && o.had === e.it && o.sign === e.sign) o.slot.count.text = ""; else if (pic) { o.had = e.it; o.sign = e.sign; o.slot.item(host, e.it); o.slot.count.text = ""; if (e.sign != undefined) { SwlPadIcon.put(o.slot.art, "icon", e.sign, 5, 5, 32); o.slot.icon = o.slot.art["icon"]; o.slot.path = e.sign; } } money(o.mc, e.pic != undefined ? e.pic : e.coin == undefined ? undefined : "T" + e.coin);
            SwlPadArt.short(o.t.t, said(e)); var s:String = o.t.t.text; o.t.t.text = ""; o.t.text = s; o.t.textColor = e.colour; wide = Math.max(wide, o.t.textWidth); if (e.hides != undefined) e.a = rest; if (there(e) < 1) whole = false;
        }
        // One ground for all lines, straight at the left where the pictures stand and gone at the right, where every line ends somewhere else. It stands on its lower edge, so it only has to be scaled
        var b:Number = SwlPadCfg.num("Loot.Back"); if (trying && b < 1) b = 1; /* its place is measured */ var w:Number = 46 + wide + TAIL; SwlPadArt.wipe(back); if (n > 0 && b > 0) { var c:Number = SwlPadArt.GROUND; var g:MovieClip = SwlPadArt.fade(back, 0, -n * RH - 1, w, n * RH + 1, false, [c, c, c, c, c], [b, b, b * .8, b * .35, 0], [0, 125, 175, 218, 255]); SwlPadArt.path(g, 0, -n * RH - 1, w, n * RH + 1, 4); g.endFill(); }
        level(); if (whole) still(); else moving();
    }
    function level():Void { // each line as visible as it is, and the ground as high as they need: it gives way in the last STEP of a line, so that it goes down evenly
        var h:Number = 0; for (var i:Number = 0; i < shown.length; i++) { var a:Number = there(shown[i]); rows[i].mc._alpha = 100 * a; h += Math.min(1, a * FALL / STEP); } back._yscale = tall > 0 ? 100 * h / tall : 100;
    }

    // ---- clearing ---- from the top down: the list stands on its lowest line, so whatever is left never has to move. Only while this goes on is anything done in every frame
    function moving():Void { stepped = getTimer(); moves = true; }
    function still():Void { moves = false; } var moves:Boolean; // see SwlPadTrack.animate: no handler of its own
    function leave():Void { if (!shown.length) { got = []; return; } leaving = true; began = getTimer(); moving(); }
    function forget(e:Object):Void { if (e.hides != undefined) { for (var j:Number = 0; j < e.hides.length; j++) forget(e.hides[j]); return; } for (var i:Number = 0; i < got.length; i++) if (got[i] == e) { got.splice(i, 1); return; } }
    function step():Void {
        var t:Number = getTimer(); var i:Number; if (!leaving) { var whole:Boolean = true; for (i = 0; i < shown.length; i++) { var a:Number = Math.min(1, there(shown[i]) + (t - stepped) / RISE); shown[i].a = a; if (a < 1) whole = false; } stepped = t; level(); if (whole) still(); return; }
        for (i = shown.length - 1; i > -1; i--) { var e:Object = shown[i]; e.a = Math.max(0, Math.min(1, 1 - (t - began - (tall - 1 - i) * STEP) / FALL)); if (e.a > 0) continue; forget(e); shown.length = i; rows[i].mc._visible = false; }
        if (shown.length) { level(); return; } got = []; leaving = false; mc._visible = false; still();
    }
    static function money(m:MovieClip, id:String):Void { // the game's own sign of a currency where an item has its picture; a plain coin for one that has none
        if (id == undefined) { m["coin"].removeMovieClip(); return; } var w:Number = SwlPadIcon.put(m, "coin", id, 0, 3, 24); if (w > 0) { m["coin"]._x = 1 + (28 - w) / 2; return; }
        var c:MovieClip = SwlPadArt.clip(m, "coin"); SwlPadArt.circle(c, 9, SwlPadArt.COIN, 30, 2, 100); c._x = c._y = 15;
    }
    function frame():Void {
        if (fresh) news(); if (moves) step(); // first what is new, which ends a clearing
        if (host.bag != undefined && host.bag != bags[0]) { unwire(); bags = [host.bag, host.gadgets]; if (host.quest != undefined) bags.push(host.quest); /* things of a mission have a bag of their own */ for (var w:Number = 0; w < bags.length; w++) wire(bags[w], true); SwlPadOpened.start(host); quiet = getTimer() + LOAD; due = getTimer() + CALM; }
        if (host.character != undefined && who != host.character) { if (who != undefined) who.SignalTokenAmountChanged.Disconnect(onCoins, this); who = host.character; who.SignalTokenAmountChanged.Connect(onCoins, this); }
        if (host.tick % 30 == 11) { var here:Number = Character.GetClientCharacter().GetPlayfieldID(); if (here != pf) { pf = here; quiet = getTimer() + LOAD; } }
        if (host.tick % 10 == 4) learn(); if (SwlPadOpened.now != undefined) SwlPadOpened.tick(); if (named.length) settle(); if (due > 0 ? getTimer() > due : getTimer() - looked > (!missing && SwlPadRota.fight ? QUIET : EVERY)) look(); if (fresh) news(); if (trying || leaving || !got.length) return; if (getTimer() - lastAt > SwlPadCfg.num("Loot.Time") * 1000) leave();
    }
}
