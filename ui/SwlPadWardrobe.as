// Dressing room: our list at the left, your character beside it. The game's window stays open behind it, unseen: it turns the camera to you and puts the rest of the screen away. Nothing here buys anything.
import com.GameInterface.LoreBase;
import com.GameInterface.DressingRoom;
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.CharacterBase;
class SwlPadWardrobe {
    static var ME:Number = 29; static var L2:Number = 16; static var VAR:String = "dressingRoom_window"; static var CLIP:String = "dressingroom"; static var PATIENCE:Number = 4000; static var REST:Number = 260; static var BUDGET:Number = 3; // waiting for the game's window; how long a choice stays before it is tried on; milliseconds of reading in one frame
    static var W:Number = 430; static var H:Number = 620; static var ROWS:Number = 10; static var RH:Number = 28; static var TOP:Number = 112; static var LOW:Number = 404; static var DOTS:Number = 24; static var LINE:Number = 12; static var DOT:Number = 26; static var STEP:Number = 32;
    static var SKINS:Number = 28101; static var BUNDLES:Number = 102; static var WINGS:Number = 12; static var WINGTAG:Number = 7783; // two groups hold named things instead of colours; the last one needs this tag
    static var AWAY:Array = ["bar", "chatlog", "cast", "party", "mapwindow", "tracker"]; // of our own displays, while you look at yourself
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var slots:Array; var tabs:Array; var strip:MovieClip; var slot:Number; var kept:Array; var title:TextField; var sides:MovieClip; var count:TextField; var list:SwlPadList; var none:TextField;
    var name:TextField; var tone:TextField; var state:SwlPadHint; var dots:Array; var help:SwlPadHint; var news:SwlPadHint;
    var every:Boolean; var kinds:Array; var kind:Number; var raw:Array; var at:Number; var all:Array; var ready:Boolean; var whole:Boolean; var alike:Number; var apart:Number; var turn_:Number; var colour:Number; var tried:Object; var restAt:Number; var rested:Boolean; var wait:Object; var said:String; var bad:Boolean; var saidAt:Number;
    var seen:Boolean; var given:Number; var tries:Number; var askedAt:Number; var shownAt:Number; var aimAt:Number; var aimed:Boolean; var backAt:Number; var came:Boolean;

    function SwlPadWardrobe(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = every = whole = ready = rested = seen = aimed = came = false; slots = []; tabs = []; kinds = []; raw = []; all = []; kept = []; tried = {}; slot = kind = at = turn_ = colour = restAt = saidAt = given = tries = askedAt = shownAt = backAt = 0; aimAt = -9999; said = ""; mc._visible = false;
        var self:SwlPadWardrobe = this; clock = b.root.createEmptyMovieClip("dressclock", 74); clock.onEnterFrame = function() { if (!b.gone()) self.tick(); }; // runs while we are hidden too
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; var i:Number; SwlPadArt.panel(mc, W, H, "Dressing room"); count = SwlPadArt.text(mc, "count", W - 224, 14, 200, 13, "right", false, SwlPadArt.FAINT); title = SwlPadArt.text(mc, "title", 22, 80, W - 44, 16, "left", true, SwlPadArt.TEXT); sides = SwlPadArt.clip(mc, "sides"); SwlPadArt.key(sides, "k", 22, 81, "Left / Right");
        list = new SwlPadList(mc, "list", b, 20, TOP, W - 46, ROWS, RH, 110, 14); none = SwlPadArt.text(mc, "none", 30, TOP + 8, W - 64, 15, "left", false, SwlPadArt.FAINT); none.multiline = none.wordWrap = true; none._height = 120; SwlPadArt.group(SwlPadArt.clip(mc, "pane"), 12, LOW - 8, W - 24, 156);
        name = SwlPadArt.text(mc, "name", 20, LOW - 2, W - 40, 17, "left", true, SwlPadArt.TEXT); tone = SwlPadArt.text(mc, "tone", 20, LOW + 21, W - 40, 14, "left", false, SwlPadArt.SOFT); state = new SwlPadHint(mc, "state", 22, LOW + 40, W - 44, 14, "left", false, SwlPadArt.COIN);
        dots = []; for (i = 0; i < DOTS; i++) { var d:MovieClip = SwlPadArt.clip(mc, "dot" + i); d._x = 24 + (i % LINE) * STEP; d._y = LOW + 82 + Math.floor(i / LINE) * STEP; var pick:MovieClip = SwlPadArt.clip(d, "pick"); SwlPadArt.ring(pick, -3, -3, DOT + 6, DOT + 6, 6, 3, SwlPadArt.GOLD, 100); dots.push({mc:d, paint:SwlPadArt.clip(d, "paint"), on_:SwlPadDaily.tick_(d, "tick", DOT / 2, DOT / 2, 1.2), pick:pick, was:""}); }
        help = new SwlPadHint(mc, "help", 10, H - 46, W - 20, 13, "center", false, SwlPadArt.SOFT); news = new SwlPadHint(mc, "news", 22, LOW + 152, W - 44, 13, "left", false, SwlPadArt.GOOD);
    }
    function stop():Void { clock.removeMovieClip(); if (open) undress(); }

    // ---- the game's window ----
    static function there():Boolean { return _root[CLIP] != undefined && DistributedValue.GetDValue(VAR, false) == true; }
    function tick():Void {
        var n:Number = getTimer(); if (CharacterBase.IsInReticuleMode()) aimAt = n; if (backAt > 0 && n > backAt) { backAt = 0; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
        if (!there()) { if (seen || n - given > PATIENCE) given = 0; if (seen && open && came) { came = false; leave(); } seen = false; return; } // closed with its key or Esc
        if (!seen) { seen = true; tries = 0; aimed = n - aimAt < 1500; } if (open) { came = true; return; } if (given > 0 || SwlPadCfg.num("Settings.OurWardrobe") == 0 || host.shown == 10 || host.shown == 14 || tries > 2 || (tries > 0 && n - askedAt < 3000)) return;
        tries++; askedAt = n; host.request(ME); // again if the DLL missed it
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function original():Void { given = getTimer(); if (there()) _root[CLIP]._visible = true; else DistributedValue.SetDValue(VAR, true); leave(); }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && SwlPadCfg.num("Settings.OurWardrobe") == 0) { original(); return; } if (v && !made) make(); open = v; mc._visible = v; if (!v) { undress(); return; }
        given = 0; shownAt = getTimer(); said = ""; wait = undefined; tried = {}; came = there(); if (!came) DistributedValue.SetDValue(VAR, true); var s:Object = Stage["visibleRect"]; SwlPadArt.place(mc, W, H); var k:Number = mc._yscale / 100; mc._x = Math.min(mc._x, s.x + s.width * .05); mc._y = s.y + (s.height - H * k) / 2; strips(); turn(slot);
    }
    function undress():Void { // back to what you wear, and to the game
        if (any()) DressingRoom.ClearPreview(); tried = {}; came = false; if (!(given > 0)) { if (there()) backAt = getTimer() + 250; DistributedValue.SetDValue(VAR, false); }
        for (var i:Number = 0; i < AWAY.length; i++) { var c:MovieClip = host.root[AWAY[i]]; if (AWAY[i] != "mapwindow" && AWAY[i] != "party") c._visible = true; } host.map.mc._visible = host.map.open; host.edit(false); host.log.apply(); host.tracker.redraw(); // the party list looks after itself
    }

    // ---- what there is ----
    // GetChildren makes the client look up the names of all it returns, once in each session, and it writes a line of errors for every name it lacks: that is every single colour. So the colours are asked for only where they are needed:
    // of the pieces that are yours, and of the others once they are to be shown. The game's own list relies on the same: NodeOwned of a piece says whether any of its colours is yours. trust: whether that held in a list we read completely (0 not known yet, 1 yes, -1 no)
    static var trust:Number = 0; static var full:Object = {}; // full: the lists read completely, whose names the client knows by now
    static function kids(id:Number):Array { var a:Array = DressingRoom.GetChildren(id); return a == undefined ? [] : a; }
    function strips():Void { // a picture for every kind of clothing
        slots = kids(DressingRoom.GetRootNodeId()); if (slots.length == WINGS + 1 && LoreBase.IsLocked(WINGTAG) == true) slots.pop(); if (slot >= slots.length) slot = 0; if (tabs.length == slots.length) return; if (strip != undefined) strip.removeMovieClip(); strip = SwlPadArt.clip(mc, "strip"); tabs = []; if (!slots.length) return;
        var L:Array = []; var i:Number; for (i = 0; i < slots.length; i++) L.push(""); tabs = SwlPadArt.strip(strip, "tab", 16, 46, W - 32, 1, L); for (i = 0; i < tabs.length; i++) { var c:MovieClip = tabs[i]; var h:MovieClip = SwlPadArt.clip(c, "pic"); var room:Number = c.hot._width; var w:Number = SwlPadIcon.put(h, "i", "Slot_" + i, 0, 3, 19); if (w > 0) h._x = (room - w) / 2; else c.t.text = String(i + 1); }
    }
    function named():Boolean { var id:Number = slots[slot].m_NodeId; return id == SKINS || id == BUNDLES; }
    function turn(to:Number):Void {
        var i:Number; slot = to; for (i = 0; i < tabs.length; i++) { SwlPadArt.lit(tabs[i], i == slot); tabs[i].pic._alpha = i == slot ? 100 : 55; } var a:Array = slots.length ? kids(slots[slot].m_NodeId) : []; kinds = []; kind = 0; if (named()) { kinds = a; var k:Object = kept[slot]; if (k.kind < a.length) kind = k.kind; a = things(1); if (!a.length) kinds = []; } gather(a);
    }
    function things(way:Number):Array { // of the kind chosen, or of the next one that has any
        for (var i:Number = 0; i < kinds.length; i++) { var a:Array = kids(kinds[kind].m_NodeId); if (a.length) return a; kind = (kind + kinds.length + way) % kinds.length; } return [];
    }
    function gather(a:Array):Void { whole = every || trust < 1 || named() || full["s" + slots[slot].m_NodeId] == true; alike = apart = 0; raw = a; at = turn_ = 0; all = []; ready = false; list.items = []; list.sel = list.top = 0; wait = undefined; list.draw(); redraw(); }
    function read():Void { // a few of them in every frame; the list comes when all are known, as those you wear and own stand first
        var t:Number = getTimer(); var n:Boolean = named(); while (at < raw.length && getTimer() - t < BUDGET) { var c:Object = raw[at++]; var mine:Boolean = !n && (DressingRoom.NodeOwned(c.m_NodeId) == true || DressingRoom.NodeEquipped(c.m_NodeId) == true); var k:Array = n ? [c] : ((whole || mine) ? kids(c.m_NodeId) : undefined); if (k != undefined && !k.length) continue; var p:Object = {id:c.m_NodeId, node:c, name:SwlPadQuestData.plain(c.m_Name), kids:k, own:0, worn:false}; if (p.name == "") p.name = "Without a name"; look(p); all.push(p); if (whole && !n) { if (mine != (p.own > 0 || p.worn)) apart++; else if (mine) alike++; } }
        if (at < raw.length) return; ready = true; if (whole && !n && raw.length) full["s" + slots[slot].m_NodeId] = true; if (apart) trust = -1; else if (alike && alike < all.length && trust == 0) trust = 1; SwlPadBar.say("dressing room: " + all.length + " pieces" + (apart ? ", " + apart + " told apart from their colours" : whole ? "" : ", only yours looked at")); all.sort(function(a:Object, b:Object):Number { return a.worn != b.worn ? (a.worn ? -1 : 1) : (a.own > 0) != (b.own > 0) ? (a.own > 0 ? -1 : 1) : a.name < b.name ? -1 : a.name > b.name ? 1 : a.id - b.id; }); filter(); var keep:Object = kept[slot]; if (keep != undefined && keep.kind == kind) for (var i:Number = 0; i < list.items.length; i++) if (list.items[i].id == keep.id) list.sel = i; pick();
    }
    static function look(p:Object):Boolean { // what of it is yours and worn now; true if that changed
        if (p.kids == undefined) { if (DressingRoom.NodeOwned(p.id) != true) return false; p.kids = kids(p.id); } var own:Number = 0; var worn:Boolean = false; for (var i:Number = 0; i < p.kids.length; i++) { var id:Number = p.kids[i].m_NodeId; if (DressingRoom.NodeOwned(id) == true) own++; if (DressingRoom.NodeEquipped(id) == true) worn = true; } var other:Boolean = p.own != own || p.worn != worn; p.own = own; p.worn = worn; return other;
    }
    function filter():Void { var i:Number; var o:Array = []; for (i = 0; i < all.length; i++) if (every || all[i].own > 0) o.push({id:all[i].id, p:all[i]}); var keep:Number = list.current().id; list.items = o; list.sel = Math.max(0, Math.min(list.sel, o.length - 1)); for (i = 0; i < o.length; i++) if (o[i].id == keep) list.sel = i; }
    function piece():Object { return list.current().p; }
    function now():Object { return piece().kids[colour]; } // the colour, or the thing itself
    function pick():Void { // another piece: begin with the colour you wear, or the first that is yours
        var p:Object = piece(); colour = 0; if (p != undefined) { kept[slot] = {id:p.id, kind:kind}; var mine:Number = -1; for (var i:Number = p.kids.length - 1; i >= 0; i--) { var id:Number = p.kids[i].m_NodeId; if (DressingRoom.NodeEquipped(id) == true) { mine = i; break; } if (DressingRoom.NodeOwned(id) == true) mine = i; } if (mine >= 0) colour = mine; } changed(); redraw();
    }
    function changed():Void { restAt = getTimer(); rested = false; }

    // ---- trying on and wearing ----
    function any():Boolean { for (var k:String in tried) return true; return false; }
    function tryOn():Void { rested = true; var n:Object = now(); if (n == undefined) return; var k:String = "s" + slot; var worn:Boolean = DressingRoom.NodeEquipped(n.m_NodeId) == true; if (worn && tried[k] == undefined) return; if (tried[k] == n.m_NodeId) return; DressingRoom.PreviewNodeItem(n.m_NodeId); tried[k] = n.m_NodeId; hints(); }
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; saidAt = getTimer(); }
    function wear():Void {
        var n:Object = now(); if (n == undefined || wait != undefined) return; if (DressingRoom.NodeOwned(n.m_NodeId) != true) { say(price(n) > 0 ? "Not yours. The game's window sells it." : "This one is not yours yet.", true); SwlPadSound.play("refuse"); return; }
        var was:Boolean = DressingRoom.NodeEquipped(n.m_NodeId) == true; DressingRoom.EquipNode(n.m_NodeId); wait = {id:n.m_NodeId, worn:!was, at:getTimer()}; var c:Object = host.character; if (!was) SwlPadSound.game(c, "item_equip_clothing");
    }
    function follow():Void { // did it work? The game gives no answer
        if (wait == undefined) return; var ok:Boolean = (DressingRoom.NodeEquipped(wait.id) == true) == wait.worn; if (!ok && getTimer() - wait.at < 2500) return; say(ok ? wait.worn ? "You wear it now." : "Taken off." : wait.worn ? "The game did not put it on." : "The game keeps this on. Wear something else instead.", !ok); if (ok) delete tried["s" + slot]; wait = undefined; for (var i:Number = 0; i < all.length; i++) if (all[i].worn || all[i] == piece()) look(all[i]); redraw();
    }
    static function up(n:Object, field:String):Object { var x:Object = n; for (var i:Number = 0; i < 6 && x != undefined; i++) { var v = x[field]; if (v != undefined && v != "" && v != 0) return v; if (!(x.m_NodeId > 0)) break; x = DressingRoom.GetParent(x.m_NodeId); } return undefined; } // the game writes such things on the piece or on the group above it
    static function price(n:Object):Number { return Number(up(n, "m_Price")); }

    // ---- drawing ----
    function redraw():Void {
        var p:Object = piece(); var n:Object = now(); var k:Boolean = named() && kinds.length > 1; var i:Number; SwlPadArt.label(title, !slots.length ? "" : SwlPadQuestData.plain(slots[slot].m_Name) + (named() && kinds.length ? "  -  " + SwlPadQuestData.plain(kinds[kind].m_Name) : "")); title._x = k ? 52 : 20; sides._visible = k;
        var last:Number = Math.min(list.items.length, Math.max(list.top, list.sel) + ROWS + 1); for (i = Math.max(0, Math.min(list.top, list.sel) - ROWS); i < last; i++) { var e:Object = list.items[i]; var q:Object = e.p; e.name = q.name; e.colour = q.own == 0 ? SwlPadArt.FAINT : undefined; e.value = q.worn ? "you wear it" : q.own == 0 ? "not yours" : q.kids.length > 1 ? q.own + " of " + q.kids.length + " colours" : ""; e.vcolour = q.worn ? SwlPadArt.GOOD : q.own ? SwlPadArt.COIN : SwlPadArt.FAINT; } list.draw(); // only what is on the screen, and a page around it
        var mine:Number = 0; for (i = 0; i < all.length; i++) if (all[i].own > 0) mine++; SwlPadArt.label(count, !ready || !all.length ? "" : whole ? mine + " of " + all.length + " are yours" : mine + (mine == 1 ? " is yours" : " are yours"));
        SwlPadArt.words(none, !slots.length ? "The game does not show your clothes yet. Try again in a moment." : !ready ? "Looking..." : list.items.length ? "" : all.length ? "Nothing of this kind is yours. L2 shows what there is." : "There is nothing of this kind.");
        name.text = tone.text = state.text = ""; if (p != undefined) { list.fit(name, p.name); }
        var many:Number = p == undefined || named() ? 0 : p.kids.length; var first:Number = many > DOTS ? Math.max(0, Math.min(many - DOTS, (Math.floor(colour / LINE) - 1) * LINE)) : 0; for (i = 0; i < DOTS; i++) dot(dots[i], i < many - first ? p.kids[first + i] : undefined, first + i == colour);
        if (n != undefined) {
            if (many) list.fit(tone, tones(n) + (many > 1 ? "     " + (colour + 1) + " of " + many : "")); var own:Boolean = DressingRoom.NodeOwned(n.m_NodeId) == true; var worn:Boolean = DressingRoom.NodeEquipped(n.m_NodeId) == true; state.mc._y = LOW + (many ? 40 : 22); state.textColor = worn ? SwlPadArt.GOOD : own ? SwlPadArt.COIN : SwlPadArt.FAINT; var from:String = SwlPadQuestData.plain(String(up(n, "m_Source"))); var c:Number = price(n);
            state.text = worn ? "You wear this" : own ? "Yours" : c > 0 ? "Not yours. Costs " + SwlPadQuestData.number(c) + " " + SwlPadIcon.named(Number(up(n, "m_TokenType")), undefined) : "Not yours" + (from != "" ? ". " + (from.length > 96 ? from.substr(0, 94) + "..." : from) : "");
        } hints();
    }
    static function tones(n:Object):String { var a:String = SwlPadQuestData.plain(n.m_Color1Name); var b:String = SwlPadQuestData.plain(n.m_Color2Name); if (a.toLowerCase() == "default") a = "As it comes"; return a == "" ? SwlPadQuestData.plain(n.m_Name) : b == "" || b == n.m_Color1Name ? a : a + " / " + b; }
    static function dot(d:Object, n:Object, chosen:Boolean):Void {
        d.mc._visible = n != undefined; if (n == undefined) return; var a:Number = n.m_Color1 >= 0 ? n.m_Color1 : 0x808080; var b:Number = n.m_Color2 > 0 ? n.m_Color2 : a; var own:Boolean = DressingRoom.NodeOwned(n.m_NodeId) == true; var s:String = a + " " + b + " " + own; d.pick._visible = chosen; d.on_._visible = DressingRoom.NodeEquipped(n.m_NodeId) == true; if (s == d.was) return; d.was = s; var p:MovieClip = d.paint; SwlPadArt.wipe(p);
        SwlPadArt.box(p, 0, 0, DOT, DOT, 4, a, 100); if (b != a) { p.beginFill(b, 100); p.moveTo(DOT - 2, 2); p.lineTo(DOT, 4); p.lineTo(DOT, DOT - 4); p.lineTo(DOT - 4, DOT); p.lineTo(4, DOT); p.lineTo(2, DOT - 2); p.lineTo(DOT - 2, 2); p.endFill(); } SwlPadArt.ring(p, 0, 0, DOT, DOT, 4, 1.5, SwlPadArt.TEXT, own ? 75 : 25); if (!own) { p.lineStyle(3, SwlPadArt.GROUND, 100); p.moveTo(4, 4); p.lineTo(DOT - 4, DOT - 4); p.lineStyle(1.5, SwlPadArt.TEXT, 90); p.moveTo(4, 4); p.lineTo(DOT - 4, DOT - 4); p.lineStyle(); } // a line through what is not yours
    }
    function hints():Void {
        var n:Object = now(); var a:Array = []; news.text = said; news.textColor = bad ? SwlPadArt.BAD : SwlPadArt.GOOD; if (n != undefined && DressingRoom.NodeOwned(n.m_NodeId) == true) a.push(DressingRoom.NodeEquipped(n.m_NodeId) == true ? "Cross: take off" : "Cross: wear"); if (any()) a.push("Square: undo trying on"); if (!named() ? piece().kids.length > 1 : kinds.length > 1) a.push("Left / Right: " + (named() ? "kind" : "colour"));
        a.push("L2: " + (every ? "only yours" : "show all"), "R3: the game's window"); help.text = host.help(a);
    }

    // ---- buttons ----
    function press(b:Number):Void {
        said = ""; var n:Number = list.items.length; var p:Object = piece(); var s:Number = slots.length;
        if (b == 7) { original(); return; } if (!s) return;
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn((slot + s + (b == SwlPadMenu.L1 ? -1 : 1)) % s); return; }
        if (b == L2) { every = !every; if (every && !whole) { gather(raw); return; } if (ready) { filter(); pick(); } }
        else if ((b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) && named()) { if (kinds.length > 1) { var way:Number = b == SwlPadMenu.LEFT ? -1 : 1; kind = (kind + kinds.length + way) % kinds.length; gather(things(way)); return; } }
        else if (p == undefined) {}
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { var c:Number = p.kids.length; colour = (colour + c + (b == SwlPadMenu.LEFT ? -1 : 1)) % c; changed(); }
        else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { list.sel = (list.sel + n + (b == SwlPadMenu.UP ? -1 : 1)) % n; pick(); return; }
        else if (b == SwlPadMenu.CROSS) wear();
        else if (b == SwlPadMenu.SQUARE && any()) { DressingRoom.ClearPreview(); tried = {}; rested = true; say("This is what you wear."); }
        redraw();
    }
    function frame():Void { // the last to run in a frame, so what is put away here stays away
        var i:Number; var n:Number = getTimer(); if (there()) _root[CLIP]._visible = false; for (i = 0; i < AWAY.length; i++) { var c:MovieClip = host.root[AWAY[i]]; if (c._visible) c._visible = false; }
        if (!came && shownAt > 0 && n - shownAt > PATIENCE) { shownAt = 0; SwlPadBar.say("dressing room: the game's window did not come, allowed " + DistributedValue.GetDValue("DressingRoom_Allowed", "unknown")); say("The game does not show your character now.", true); hints(); }
        if (said != "" && n - saidAt > 5000) { said = ""; hints(); } if (!ready && slots.length) { read(); return; } if (!slots.length) { if (host.tick % 30 == 0) { strips(); if (slots.length) turn(slot); } return; } if (!rested && n - restAt > REST) tryOn(); if (host.tick % 5 == 0) follow();
        var other:Boolean = false; for (i = 0; i < 6 && all.length; i++) { turn_ = (turn_ + 1) % all.length; if (look(all[turn_])) other = true; } if (other) redraw(); // new pieces and changes made elsewhere, a few looked at in every frame
    }
}
