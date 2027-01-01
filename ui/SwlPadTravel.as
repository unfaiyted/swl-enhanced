// Teleport window: the places of the game's own window (Shift+T) by region, with what each costs, its cooldown and lock, and its picture.
// Down goes on into the next region, L1 / R1 jump to one. What costs something asks first: the game itself does not.
import com.GameInterface.LoreBase;
import com.GameInterface.SpellBase;
import com.Utils.ID32;
class SwlPadTravel {
    static var W:Number = 800; static var H:Number = 570; static var PW:Number = 250; static var PH:Number = 144; static var LOW:Number = 370; static var SX:Number = 262; // the size of the picture, where the lower part begins, and the left edge of the places
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var sel:Number; var list:Array; var groups:Array; var areas:SwlPadList; var spots:SwlPadList; var money:SwlPadHint; var frameOf:MovieClip; var pic:MovieClip; var picId:Number; var noPic:Object; var loader:MovieClipLoader; var none:TextField;
    var name:TextField; var cost:SwlPadHint; var note:SwlPadHint; var text:TextField; var help:SwlPadHint; var sure:SwlPadSure; var why:Boolean; var written:String; var told:Boolean; var prices:Object; var aim:Number;
    function SwlPadTravel(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; sel = 0; list = []; groups = []; why = false; noPic = {}; prices = {}; aim = 0; told = false; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window: one window a frame soon after the start, see SwlPadLater, or at once when it is opened before that
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Teleport"); money = new SwlPadHint(mc, "money", 260, 13, W - 282, 15, "right", false, SwlPadArt.COIN);
        SwlPadArt.key(mc, "from", 116, 50, "L1"); areas = new SwlPadList(mc, "areas", b, 20, 74, 222, 7, 36, 0, 16); SwlPadArt.key(mc, "to", 116, 332, "R1"); for (var i:Number = 0; i < areas.lines.length; i++) areas.lines[i].hot._alpha = 55; // the brighter bar is where you are choosing
        var rules:MovieClip = SwlPadArt.clip(mc, "rules"); SwlPadArt.rule(rules, 252, 52, 1, 304, 55); SwlPadArt.group(rules, 14, LOW - 6, W - 28, PH + 20); spots = new SwlPadList(mc, "spots", b, SX, 54, W - SX - 28, 9, 34, 140, 16); none = SwlPadArt.text(mc, "none", 24, 200, W - 48, 16, "center", false, SwlPadArt.FAINT); none.multiline = true; none._height = 60;
        frameOf = SwlPadArt.clip(mc, "pic"); frameOf._x = 24; frameOf._y = LOW + 4; SwlPadArt.box(frameOf, 0, 0, PW, PH, 6, SwlPadArt.CELL, 80); var hold:MovieClip = SwlPadArt.clip(frameOf, "hold"); var mask:MovieClip = SwlPadArt.clip(frameOf, "mask"); SwlPadArt.box(mask, 0, 0, PW, PH, 6, 0xFFFFFF, 100); hold.setMask(mask); SwlPadArt.ring(SwlPadArt.clip(frameOf, "edge"), 0, 0, PW, PH, 6, 1, SwlPadArt.LINE, 40);
        name = SwlPadArt.text(mc, "name", 0, LOW + 1, 100, 19, "left", true, SwlPadArt.TEXT); cost = new SwlPadHint(mc, "cost", 0, LOW + 32, 100, 15, "left", false, SwlPadArt.COIN); note = new SwlPadHint(mc, "note", 0, LOW + 60, 100, 15, "left", false, SwlPadArt.BAD); text = SwlPadArt.text(mc, "text", 0, LOW + 59, 100, 15, "left", false, SwlPadArt.SOFT); text.multiline = text.wordWrap = true; text._height = 86; sure = new SwlPadSure(mc, "ask", 0, LOW + 60, W - 48 - PW - 16, 62);
        help = new SwlPadHint(mc, "help", 12, H - 29, W - 24, 13, "center", false, SwlPadArt.SOFT); var self:SwlPadTravel = this;
        loader = new MovieClipLoader(); loader.addListener({onLoadInit:function(t:MovieClip) { self.fill(t); }, onLoadError:function(t:MovieClip) { self.lost(t); }});
    }

    // ---- the places ----
    static function hub(s:String):Boolean { return s.toLowerCase().indexOf("agartha") >= 0; }
    static function kids(id:Number):Array { var a:Array = LoreBase.GetTagChildrenIdArray(id, 0); return a == undefined ? [] : a; }
    static function places():Array { // sorted by region, the one with Agartha first
        var out:Array = []; var regions:Array = kids(LoreBase.GetHeaderNodeId(_global.Enums.LoreNodeType.e_HeaderTeleports));
        for (var i:Number = 0; i < regions.length; i++) { var a:Array = []; collect(a, regions[i], 0); var region:String = LoreBase.GetTagName(regions[i]); var top:Boolean = hub(region); var j:Number;
            for (j = 0; j < a.length; j++) { a[j].region = region; a[j].group = regions[i]; a[j].hub = hub(region + a[j].name); if (a[j].hub) top = true; }
            for (j = 0; j < a.length; j++) { a[j].order = (top ? (a[j].hub ? 0 : 1000) : 2000) + out.length; out.push(a[j]); } }
        out.sortOn("order", Array.NUMERIC); return out;
    }
    static function collect(out:Array, id:Number, depth:Number):Void { // a region without places of its own is a place
        if (SwlPadCfg.lib("Utils", "GetGameTweak").GetGameTweak("HideTeleport_" + id) > 0) return; var c:Array = kids(id); // the game hides these too
        if (c.length && depth < 4) { for (var j:Number = 0; j < c.length; j++) collect(out, c[j], depth + 1); return; } if (LoreBase.HasPlayerFaction(id)) out.push({id:id, name:LoreBase.GetTagName(id)});
    }
    static function recall(host:SwlPadBar):Boolean { // the first Agartha entry that is ready. One that costs something, or may, is asked about in the window; true: that is needed
        var p:Array = places(); var me:SwlPadTravel = host.screens[6]; for (var i:Number = 0; i < p.length; i++) if (p[i].hub && me.state(p[i].id) == "") { if (me.ask(p[i].id).sum === 0) { SpellBase.CastTeleportFromTag(p[i].id); return false; } me.aim = p[i].id; return true; }
        SwlPadPopup.message(me.notNow(p)); SwlPadSound.play("refuse"); return false;
    }
    function notNow(p:Array):String { // why none of them is ready: the one that is ready first counts
        var s:String; var least:Number; for (var i:Number = 0; i < p.length; i++) if (p[i].hub && state(p[i].id) == "on cooldown") { var n:Number = Number(lockout(p[i].id).m_TotalTime); if (s == undefined || n < least) { s = left(p[i].id); least = n; } }
        return s == undefined ? "You have not unlocked the way to Agartha yet." : s == "" ? "You were in Agartha not long ago. Try again later." : "You can return to Agartha in " + s + ".";
    }
    function lockout(id:Number):Object { return host.character.m_InvisibleBuffList[LoreBase.GetTagTeleportLockout(id)]; }
    function state(id:Number):String { return LoreBase.IsLocked(id) ? "not unlocked" : lockout(id) != undefined ? "on cooldown" : ""; }
    function left(id:Number):String { // of the cooldown, "" if the game does not tell
        var s:Number = Math.floor(lockout(id).m_TotalTime / 1000 - Number(SwlPadCfg.lib("Utils", "GetNormalTime").GetNormalTime())); if (!(s > 0 && s < 1e7)) return "";
        var m:Number = Math.floor(s / 60); return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + ":" + (s % 60 < 10 ? "0" : "") + (s % 60);
    }
    // Asked once for each opening: for some places the client writes two lines of errors into its log every time.
    function price(id:Number):Object { var k:String = "p" + id; if (prices[k] == undefined) prices[k] = ask(id); return prices[k]; }
    function ask(id:Number):Object { // {sum, type}; sum undefined if the game does not say, type 0 if it does not say in what
        var p:Object = _global.com.GameInterface.ShopInterface.GetTagPriceInfo(id); var n:Number = p == undefined || p[1] == undefined ? NaN : Number(p[1]); var t:Number = Number(p[0]); if (!(t > 0)) t = 0;
        if (SwlPadQuestData.member()) return {sum:0, type:t, member:n > 0}; if ((!(n >= 0) || (n > 0 && !t)) && !told) { told = true; SwlPadBar.say("teleport: no usable price for " + id + ", type " + p[0]); }
        return {sum:n >= 0 ? n : undefined, type:t};
    }
    function have(t:Number):Number { var n:Number = Number(host.character.GetTokens(t)); return n > 0 ? n : 0; }
    function poor(p:Object):Boolean { return p.sum > 0 && p.type > 0 && have(p.type) < p.sum; }
    static function amount(p:Object, named:Boolean):String { return SwlPadShop.count(p.sum) + (!p.type ? "" : " " + (named ? SwlPadIcon.named(p.type) : SwlPadIcon.coin(p.type))); }

    // The game does not link its places to playfields, so go by names: "The Savage Coast" is Savage Coast, the British Museum of the Occult is London's, and in Kaidan it could be any of three.
    static function bare(s:String):String { s = s.toLowerCase(); return s.substr(0, 4) == "the " ? s.substr(4) : s; }
    function here():Object {
        var w:String = _global.com.Utils.LDBFormat.LDBGetText("Playfieldnames", host.character.GetPlayfieldID()); if (w == undefined || w == "") return {}; w = bare(w); var i:Number; var near:Number;
        for (i = 0; i < list.length; i++) if (bare(list[i].name) == w) return {id:list[i].id, group:list[i].group};
        for (i = 0; i < list.length; i++) { var n:String = bare(list[i].name); var d:Number = n.indexOf(" - "); if (d > 0 && w.indexOf(n.substr(d + 3)) >= 0) return {id:list[i].id, group:list[i].group}; if (near == undefined && (bare(list[i].region) == w || (d > 0 && n.substr(0, d) == w))) near = list[i].group; }
        return {group:near};
    }

    // ---- the picture, which the game has for every place ----
    function show(v:Boolean):Void { if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; sure.no(); why = false; if (v) { prices = {}; SwlPadArt.place(mc, W, H); load(); redraw(); } else picture(0); }
    function load():Void {
        var was:Number = aim > 0 ? aim : list[sel].id; aim = 0; list = places(); groups = []; for (var i:Number = 0; i < list.length; i++) { var g:Object = groups[groups.length - 1]; if (g == undefined || g.id != list[i].group) groups.push(g = {id:list[i].group, name:list[i].region, from:i, n:0}); g.n++; list[i].at = groups.length - 1; if (list[i].id == was) sel = i; } if (sel >= list.length) sel = 0;
    }
    static function image(id:Number):Number { var n:Number = LoreBase.GetIcon(id); for (var i:Number = 0; i < 4 && !(n > 0); i++) { id = LoreBase.GetTagParent(id); if (!(id > 0)) return 0; n = LoreBase.GetIcon(id); } return n > 0 ? n : 0; }
    function picture(id:Number):Void {
        if (id == picId) return; picId = id; pic.removeMovieClip(); pic = undefined; if (!id) return;
        pic = SwlPadArt.clip(frameOf.hold, "p" + id); pic._visible = false; loader.loadClip(SwlPadBar.path(new ID32(_global.Enums.RDBID.e_RDB_GUI_Image, id)), SwlPadArt.clip(pic, "i"));
    }
    function fill(t:MovieClip):Void { if (t._parent != pic) return; var w:Number = t._width; var h:Number = t._height; if (!(w > 0 && h > 0)) { lost(t); return; } var k:Number = Math.max(PW / w, PH / h); t._xscale = t._yscale = k * 100; t._x = (PW - w * k) / 2; t._y = (PH - h * k) / 2; pic._visible = true; }
    function lost(t:MovieClip):Void { if (t._parent != pic) return; noPic["i" + picId] = true; SwlPadBar.say("teleport: picture " + picId + " not loaded"); redraw(); }

    // ---- controller ----
    function deep():Boolean { return sure.key != ""; }
    function back():Void { sure.no(); redraw(); }
    function press(b:Number):Void {
        var n:Number = list.length; why = false; if (b != SwlPadMenu.CROSS) sure.no();
        if (b == 7) { host.showScreen(0); com.GameInterface.DistributedValue.SetDValue("regionTeleport_window", true); SwlPadCfg.tap("NONE"); return; } if (!n) return;
        if (b == SwlPadMenu.UP) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.DOWN) sel = (sel + 1) % n;
        else if (b == SwlPadMenu.L1 || b == SwlPadMenu.LEFT || b == SwlPadMenu.R1 || b == SwlPadMenu.RIGHT) { var c:Number = groups.length; sel = groups[(list[sel].at + (b == SwlPadMenu.L1 || b == SwlPadMenu.LEFT ? c - 1 : 1)) % c].from; }
        else if (b == SwlPadMenu.CROSS && go()) return;
        redraw();
    }
    function against(e:Object, p:Object):String { // why you cannot go there, "" if you can
        var s:String = state(e.id); var l:String = left(e.id); if (s == "not unlocked") return "You have not unlocked this place yet."; if (s != "") return l == "" ? "You were there not long ago. Try again later." : "You can teleport there again in " + l + ".";
        return poor(p) ? "You cannot pay for this. You need " + SwlPadShop.count(p.sum - have(p.type)) + " " + SwlPadIcon.coin(p.type) + " more." : "";
    }
    function go():Boolean {
        var e:Object = list[sel]; delete prices["p" + e.id]; var p:Object = price(e.id); if (against(e, p) != "") { sure.no(); why = true; SwlPadSound.play("refuse"); return false; }
        if (p.sum !== 0 && !sure.yes(asks(e, p))) return false;
        SpellBase.CastTeleportFromTag(e.id); host.showScreen(0); SwlPadCfg.tap("NONE"); return true;
    }

    static function asks(e:Object, p:Object):String { return e.id + ":" + p.sum + ":" + p.type; }

    // ---- drawing ----
    function row(e:Object, at:Object):Object {
        var s:String = state(e.id); var o:Object = {id:e.id, name:e.name, mark:e.id == at.id, dim:s == "not unlocked"}; if (s != "") { var l:String = left(e.id); o.vcolour = SwlPadArt.FAINT; o.colour = SwlPadArt.SOFT; o.coins = s == "on cooldown" ? (SwlPadIcon.ok("Icon_Modifier_Cooldown") ? "{Icon_Modifier_Cooldown} " : "") + (l == "" ? s : l) : (SwlPadIcon.ok("Icon_Modifier_Lock") ? "{Icon_Modifier_Lock} " : "") + s; return o; }
        var p:Object = price(e.id); if (p.sum === 0) { o.value = "Free"; o.vcolour = SwlPadArt.GOOD; } else if (p.sum > 0) { o.coins = p.type && !SwlPadIcon.ok("T" + p.type) ? SwlPadShop.count(p.sum) : amount(p, false); if (poor(p)) o.vcolour = SwlPadArt.BAD; } else { o.value = "price unknown"; o.vcolour = SwlPadArt.FAINT; } return o;
    }
    function widen():Void { // the list keeps the same room for every price; short ones leave more to the name
        for (var r:Number = 0; r < spots.rows; r++) { var o:Object = spots.items[spots.top + r]; if (o == undefined) return; var s:String = o.coins == undefined ? o.value : o.coins; var icon:Number = s.lastIndexOf("}") < 0 ? 0 : 30; if (s.charAt(0) == "{") s = s.substr(s.indexOf("}") + 2); else if (icon) s = s.substr(0, s.indexOf("{")); var t:TextField = spots.lines[r].name; t._width = W - SX - 28 - 17 - 14 - icon - s.length * 8.6; spots.fit(t, o.name); }
    }
    function wallet():String { var o:Array = []; var seen:Object = {}; for (var i:Number = 0; i < list.length && o.length < (SwlPadIcon.ok("T10") ? 3 : 1); i++) { var p:Object = price(list[i].id); if (p.sum > 0 && p.type && seen["t" + p.type] == undefined) { seen["t" + p.type] = 1; o.push(SwlPadShop.count(have(p.type)) + " " + SwlPadIcon.coin(p.type)); } } return o.length ? "You have  " + o.join("     ") : ""; }
    function words(s:String):Void { // ends in dots where there is no room for more
        if (written == s) return; written = s; text.text = s; while (text.textHeight > text._height - 3 && s.length > 3) { var c:Number = s.lastIndexOf(" "); s = s.substr(0, c > 0 ? c : s.length - 4); text.text = s + "..."; }
    }
    function redraw():Void {
        if (!open) return; if (!list.length) load(); var e:Object = list[sel]; var some:Boolean = e != undefined; mc.rules._visible = areas.mc._visible = spots.mc._visible = name._visible = text._visible = cost.visible = note.visible = mc.from._visible = mc.to._visible = some; none.text = some ? "" : "The game lists no places to teleport to yet.\nThey come as you travel through the world."; frameOf._visible = false;
        if (!some) { picture(0); money.text = ""; sure.no(); help.text = host.help(["R3: the game's window"]); return; }
        var at:Object = here(); var i:Number; var o:Array = []; for (i = 0; i < groups.length; i++) { var g:Object = groups[i]; var shut:Boolean = true; for (var j:Number = 0; j < g.n; j++) if (!LoreBase.IsLocked(list[g.from + j].id)) shut = false; o.push({id:g.id, name:g.name, mark:g.id == at.group, dim:shut}); }
        areas.items = o; areas.sel = e.at; areas.draw(); mc.from._visible = mc.to._visible = groups.length > 1; var u:Object = groups[e.at]; o = []; for (i = 0; i < u.n; i++) o.push(row(list[u.from + i], at)); spots.items = o; spots.sel = sel - u.from; spots.draw(); widen(); money.text = wallet();

        var id:Number = image(e.id); var has:Boolean = id > 0 && noPic["i" + id] == undefined; picture(has ? id : 0); frameOf._visible = has; var s:String = state(e.id); frameOf.hold._alpha = s == "not unlocked" ? 45 : 100; var x:Number = has ? 24 + PW + 16 : 24; var w:Number = W - x - 24;
        name._x = text._x = x - 2; cost.mc._x = note.mc._x = sure.mc._x = x; if (text._width != w) { name._width = text._width = w; written = undefined; cost.w = note.w = w; cost.text = note.text = ""; }
        spots.fit(name, e.name == e.region ? e.name : e.name + ", " + e.region); var p:Object = price(e.id); var l:String = left(e.id); if (s != "" || poor(p) || !sure.asks(asks(e, p))) sure.no(); var asking:Boolean = sure.key != "";
        cost.text = (e.id == at.id ? "{#FFFFFF}You are here.{#}  " : "") + (s == "not unlocked" ? "{#AAAAAA}Not unlocked yet" : s != "" ? "{#AAAAAA}On cooldown" + (l == "" ? "" : ", ready in " + l) : p.member ? "{#9BE3B0}Free for members" : p.sum === 0 ? "{#9BE3B0}Free" : p.sum > 0 ? (poor(p) ? "{#FF8A7A}" : "") + "Costs " + amount(p, true) : "{#AAAAAA}The game does not say what it costs");
        sure.show("Cross again: teleport" + (p.sum > 0 ? " for " + amount(p, false) : ", whatever it costs") + "\n" + e.name); note.text = why ? against(e, p) : ""; words(asking || note.text != "" ? "" : SwlPadPets.lines(LoreBase.GetTagText(e.id)).join(" "));
        help.text = asking ? host.helpAsk("teleport") : host.help([s != "" || poor(p) ? "" : "Cross: teleport", "R3: the game's window"]);
    }
    function frame():Void { if (host.tick % 30 == 0) redraw(); }
}
