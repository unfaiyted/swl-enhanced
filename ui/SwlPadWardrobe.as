// Dressing room: our list at the left, your character beside it (SwlPadMirror), your saved looks (SwlPadLooks). The game's window stays open behind it, unseen: it turns the camera to you and puts the rest of the screen away.
// Opening and closing it is spread over many frames, one thing in each: see build(), draw() and after. Buying asks first, and nothing else here costs anything.
import com.GameInterface.LoreBase;
import com.GameInterface.DressingRoom;
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.CharacterBase;
class SwlPadWardrobe {
    static var ME:Number = 29; static var WRITE:Number = 14; static var VAR:String = "dressingRoom_window"; static var CLIP:String = "dressingroom"; static var PATIENCE:Number = 4000; static var REST:Number = 260; static var BUDGET:Number = 3; static var FLIP:Number = 120; // waiting for the game's window; how long a choice stays before it is tried on; milliseconds of reading in one frame; how long a kind of clothing stays before its list is asked for
    static var W:Number = 400; static var H:Number = 600; static var ROWS:Number = 10; static var RH:Number = 27; static var TOP:Number = 106; static var LOW:Number = 384; static var DOTS:Number = 20; static var LINE:Number = 10; static var DOT:Number = 24; static var STEP:Number = 29; static var PIC:Number = 58;
    static var SKINS:Number = 28101; static var BUNDLES:Number = 102; static var WINGS:Number = 12; static var WINGTAG:Number = 7783; // two groups hold named things instead of colours; the last one needs this tag
    static var AWAY:Array = ["bar", "chatlog", "cast", "party", "mapwindow", "tracker"]; // of our own displays, while you look at yourself
    static var YOURS:Number = 0; static var FILTERS:Array = [["Yours", "Only yours"], ["Everything", "Everything there is"], ["Not yours yet", "Not yours yet"], ["Favourites", "Your favourites"], ["To buy", "What can be bought here"]]; // the name of the filter, and its row in the menu
    static var LOST:String = "Not kept: start the game anew once."; static var BUSY:String = "One moment, still busy with your clothes."; static var LIST:Number = 1; static var PANE:Number = 2; static var PAINT:Number = 4; static var HELP:Number = 8; static var HEAD:Number = 16; static var STRIP:Number = 32; static var EVERYTHING:Number = 63; // what is to be drawn anew: one of these in a frame
    var mc:MovieClip; var win:MovieClip; var shape:MovieClip; var host:SwlPadBar; var open:Boolean; var stage:Number; var dirty:Number; var dressing:Boolean; var parked:Boolean; var after:Array; // stage: how far the window is built; dressing: the game's window belongs to us, also while something is written; after: what is still to be put back
    var slots:Array; var tabs:Array; var base:MovieClip; var slot:Number; var kept:Array; var title:TextField; var sides:MovieClip; var sieve:TextField; var count:TextField; var list:SwlPadList; var none:TextField;
    var low:SwlPadPiece; var help:SwlPadHint; var news:SwlPadHint; var sure:SwlPadSure; var pick_:SwlPadPick; var menu:String; var mirror:SwlPadMirror; var looks:SwlPadLooks;
    var filter_:Number; var words:String; var kinds:Array; var kind:Number; var raw:Array; var at:Number; var all:Array; var order:Array; var ready:Boolean; var asks:Number; var whole:Boolean; var alike:Number; var apart:Number; var turn_:Number; var colour:Number; var tried:Object; var restAt:Number; var rested:Boolean; var mine:Object; var posed:Boolean; var zoned:Boolean; var wait:Object; var bought:Object; var said:String; var bad:Boolean; var saidAt:Number; var cache:Object;
    var seen:Boolean; var given:Number; var tries:Number; var askedAt:Number; var shownAt:Number; var aimed:Boolean; var backAt:Number; var came:Boolean;

    function SwlPadWardrobe(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = whole = ready = rested = seen = aimed = came = dressing = parked = false; slots = []; tabs = []; kinds = []; raw = []; all = []; kept = []; low = new SwlPadPiece(this); after = []; tried = {}; cache = {}; slot = kind = at = turn_ = colour = restAt = saidAt = given = tries = askedAt = shownAt = backAt = stage = dirty = asks = filter_ = 0; said = words = menu = ""; mc._visible = false;
        SwlPadRota.add(b, "dressclock", this, false); SwlPadRota.add(b, "dresszone", this, true, "zone"); mine = {}; posed = zoned = false;
    }
    // The parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones. One step in a frame, so that opening it is no hitch. False: all are there.
    var made:Boolean; function make():Void { while (build()) {} }
    function build():Boolean {
        var n:Number = stage++; if (n == 0) { made = true; SwlPadArt.clip(mc, "catcher"); mirror = new SwlPadMirror(SwlPadArt.clip(mc, "mirror"), this, host); win = shape = SwlPadArt.clip(mc, "win"); SwlPadArt.panel(win, W, H, "Dressing room"); return true; }
        if (n == 1) { count = SwlPadArt.text(win, "count", W - 214, 14, 192, 13, "right", false, SwlPadArt.FAINT); title = SwlPadArt.text(win, "title", 20, 76, 200, 16, "left", true, SwlPadArt.TEXT); sides = SwlPadArt.clip(win, "sides"); SwlPadArt.key(sides, "k", 20, 77, "Left / Right"); sieve = SwlPadArt.text(win, "sieve", W - 190, 78, 168, 13, "right", false, SwlPadArt.SOFT); dirty |= HEAD; return true; }
        if (n == 2) { none = SwlPadArt.text(win, "none", 28, TOP + 8, W - 60, 15, "left", false, SwlPadArt.FAINT); none.multiline = none.wordWrap = true; none._height = 120; list = new SwlPadList(win, "list", host, 18, TOP, W - 42, ROWS, RH, 96, 14, true); return true; }
        if (n > 2 && !list.whole()) { list.more(); if (list.whole()) dirty |= LIST; return true; } if (low.dots.length == 0) { low.ground(); low.dot(); return true; }
        if (low.name == undefined) { low.texts(); dirty |= PANE; return true; }
        if (low.dots.length < DOTS) { for (var i:Number = 0; i < 2 && low.dots.length < DOTS; i++) low.dot(); if (low.dots.length == DOTS) dirty |= PAINT; return true; }
        if (help == undefined) { news = new SwlPadHint(win, "news", 22, LOW + 139, W - 44, 13, "left", false, SwlPadArt.GOOD); sure = new SwlPadSure(win, "sure", 16, LOW + 98, W - 32, 62); help = new SwlPadHint(win, "help", 10, H - 45, W - 20, 13, "center", false, SwlPadArt.SOFT); dirty |= HELP; return true; }
        stage = n; return false;
    }
    function stop():Void { SwlPadRota.end(this); if (dressing) undress(); while (after.length) putBack(); looks.forget(); }

    // ---- the game's window ----
    static function there():Boolean { return _root[CLIP] != undefined && DistributedValue.GetDValue(VAR, false) == true; }
    function rests():Boolean { return !open && !parked && !seen && !after.length && !(given > 0) && !(backAt > 0); } // see SwlPadRota
    function tick():Void {
        var n:Number = getTimer(); if (after.length && !open) { putBack(); return; } if (backAt > 0 && n > backAt) { backAt = 0; if (aimed && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
        if (parked) { hideRest(); if (host.shown != WRITE) { parked = false; tries = 0; } } // written, or left with Circle: we come back
        if (!there()) { if (seen || n - given > PATIENCE) given = 0; if (seen && came) { came = false; if (open) leave(); else if (dressing) undress(); } seen = false; return; } // closed with its key or Esc
        if (!seen) { seen = true; tries = 0; aimed = n - SwlPadRota.aimAt < 1500; } if (open) { came = true; return; } if (dressing && !parked && tries > 2 && n - askedAt > 3000) { undress(); return; } if (parked || given > 0 || SwlPadCfg.num("Settings.OurWardrobe") == 0 || host.shown == 10 || host.shown == WRITE || tries > 2 || (tries > 0 && n - askedAt < 3000)) return;
        tries++; askedAt = n; host.request(ME); // again if the DLL missed it
    }
    function zone():Void { if (dressing && host.away) zoned = true; } // the character is away, between two servers: what was tried on is gone, and so is the camera. Once there is one again we close: see frame()
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function original():Void { given = getTimer(); if (there()) _root[CLIP]._visible = true; else DistributedValue.SetDValue(VAR, true); mirror.end(true); leave(); }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && SwlPadCfg.num("Settings.OurWardrobe") == 0) { original(); return; } if (v && !made) build(); open = v; mc._visible = v;
        if (!v) { sure.no(); pick_.hide(); if (host.next == WRITE && dressing) { parked = true; return; } undress(); return; }
        parked = false; saidAt = getTimer(); var back:Boolean = dressing; SwlPadArt.place(mc, W, H); var s:Object = Stage["visibleRect"]; var k:Number = mc._yscale / 100; mc._x = Math.min(mc._x, s.x + s.width * .03); mc._y = s.y + (s.height - H * k) / 2; catch_(s, k); win._visible = true; mirror.alone = false; dirty = EVERYTHING; if (back) { mirror.look(mirror.part); return; }
        dressing = true; mine = {}; posed = zoned = false; given = 0; shownAt = getTimer(); said = ""; wait = undefined; tried = {}; cache = {}; came = there(); if (looks == undefined) looks = new SwlPadLooks(this); after = after[0] == "preview" ? ["preview", "open"] : ["open"]; slots = []; asks = 0; raw = []; all = []; ready = false; list.items = []; mirror.look(SwlPadMirror.of(slot));
    }
    function catch_(s:Object, k:Number):Void { var c:MovieClip = mc["catcher"]; SwlPadArt.wipe(c); c.beginFill(0, 0); var x:Number = (s.x - mc._x) / k; var y:Number = (s.y - mc._y) / k; SwlPadArt.path(c, x, y, s.width / k, s.height / k, 0); c.endFill(); } // where there is a pointer, a click beside the window is for turning your character, not for the world
    function undress():Void { // back to what you wear, and to the game: your hotbar at once, the rest in the next frames
        dressing = parked = false; mirror.end(given > 0); looks.forget(); came = false; cache = {}; raw = all = kinds = []; order = undefined; ready = false; list.items = []; wait = undefined; low.picture(undefined); host.bar._visible = SwlPadCfg.num("Bar.Show") != 0; after = after[0] == "preview" || any() ? ["preview"] : []; tried = {}; if (!(given > 0)) { if (there()) backAt = getTimer() + 250; after.push("game"); } after.push("displays", "log", "bar");
    }
    function putBack():Void {
        var w:String = String(after.shift()); if (w == "preview") DressingRoom.ClearPreview(); else if (w == "game") DistributedValue.SetDValue(VAR, false); else if (w == "open") { if (!there()) DistributedValue.SetDValue(VAR, true); } else if (w == "log") host.log.apply(); else if (w == "bar") host.edit(false);
        else { for (var i:Number = 0; i < AWAY.length; i++) { var c:MovieClip = host.root[AWAY[i]]; if (AWAY[i] != "mapwindow" && AWAY[i] != "party" && AWAY[i] != "bar") c._visible = true; } host.map.mc._visible = host.map.open; host.tracker.redraw(); } // the party list looks after itself
    }
    function hideRest():Void { if (there()) _root[CLIP]._visible = false; for (var i:Number = 0; i < AWAY.length; i++) { var c:MovieClip = host.root[AWAY[i]]; if (c._visible) c._visible = false; } }

    // ---- what there is ----
    // GetChildren makes the client look up the names of all it returns, once in each session, and it writes a line of errors for every name it lacks: that is every single colour. So the colours are asked for only where they are needed:
    // of the pieces that are yours, and of another one when you choose it. The game's own list relies on the same: NodeOwned of a piece says whether any of its colours is yours. trust: whether that held in a list we read completely (0 not known yet, 1 yes, -1 no)
    static var trust:Number = 0;
    static function kids(id:Number):Array { var a:Array = DressingRoom.GetChildren(id); return a == undefined ? [] : a; }
    function pieces(id:Number):Array { var k:String = "k" + id; if (cache[k] == undefined) cache[k] = kids(id); return cache[k]; } // of a kind of clothing, kept while the window is open
    function strips():Void { // the kinds of clothing; their tabs follow, two in a frame
        slots = kids(DressingRoom.GetRootNodeId()); if (slots.length == WINGS + 1 && LoreBase.IsLocked(WINGTAG) == true) slots.pop(); if (slots.length && slot > slots.length) slot = 0; if (tabs.length == slots.length + 1) return; if (base != undefined) { base._parent.removeMovieClip(); base = undefined; } tabs = [];
    }
    function tab():Void {
        var x:Number = 14; var w:Number = W - 28; var room:Number = 33; var each:Number = (w - 2 * room + 1) / (slots.length + 1); if (base == undefined) { var strip:MovieClip = SwlPadArt.clip(win, "strip"); base = SwlPadArt.clip(strip, "tabbase"); SwlPadArt.box(base, x + room, 71, w - 2 * room, 1, 0, SwlPadArt.RULE, 100); SwlPadArt.key(strip, "tabfrom", x, 46, "L1"); SwlPadArt.key(strip, "tabto", x + w - 28.8, 46, "R1"); base["tabs"] = tabs; base["from"] = "L1"; base["to"] = "R1"; return; }
        var i:Number = tabs.length; var c:MovieClip = SwlPadArt.tab(base._parent, "tab" + i, x + room + i * each, 46, each - 1, ""); tabs.push(c); var h:MovieClip = SwlPadArt.clip(c, "pic"); if (i == slots.length) hanger(h, (each - 1) / 2); else { var wide:Number = SwlPadIcon.put(h, "i", "Slot_" + i, 0, 3, 18); if (wide > 0) h._x = (each - 1 - wide) / 2; else c.t.text = String(i + 1); } light(i);
    }
    static function hanger(m:MovieClip, x:Number):Void { m.lineStyle(1.6, SwlPadArt.TEXT, 100); m.moveTo(x - 3, 7); m.curveTo(x - 2, 4, x + 1, 5); m.curveTo(x + 4, 7, x, 10); m.lineTo(x, 12); m.lineTo(x + 9, 18); m.lineTo(x - 9, 18); m.lineTo(x, 12); m.lineStyle(); } // your looks: the game has no picture for it
    function light(i:Number):Void { SwlPadArt.lit(tabs[i], i == slot); tabs[i].pic._alpha = i == slot ? 100 : 55; }
    function saved():Boolean { return slots.length > 0 && slot == slots.length; } // the last tab: your looks
    function named():Boolean { var id:Number = slots[slot].m_NodeId; return id == SKINS || id == BUNDLES; }
    function kindId():Number { return slots[slot].m_NodeId; }
    function turn(to:Number):Void { var was:Number = slot; if (!saved()) outfit(); slot = to; light(was); light(to); empty(); asks = getTimer(); var p:Number = saved() ? SwlPadMirror.ALL : SwlPadMirror.of(slot); if (p != mirror.part) mirror.look(p); }
    function empty():Void { raw = []; kinds = []; kind = 0; all = []; order = undefined; ready = false; list.items = []; list.sel = list.top = 0; wait = undefined; dirty |= EVERYTHING; }
    function load():Void { // the list of this kind of clothing, once you stay at it
        asks = 0; if (saved()) { fill(); return; } var a:Array = pieces(kindId()); if (named()) { kinds = a; var k:Object = kept[slot]; if (k.kind < a.length) kind = k.kind; a = things(1); if (!a.length) kinds = []; } gather(a);
    }
    function things(way:Number):Array { // of the kind chosen, or of the next one that has any
        for (var i:Number = 0; i < kinds.length; i++) { var a:Array = pieces(kinds[kind].m_NodeId); if (a.length) return a; kind = (kind + kinds.length + way) % kinds.length; } return [];
    }
    function gather(a:Array):Void { whole = !named() && trust < 1; alike = apart = 0; raw = a; at = turn_ = 0; all = []; order = []; ready = false; list.items = []; list.sel = list.top = 0; wait = undefined; dirty |= EVERYTHING; }
    function read():Void { // a few of them in every frame; the list comes when all are known, as those you wear and own stand first
        var t:Number = getTimer(); var n:Boolean = named(); while (at < raw.length && getTimer() - t < BUDGET) { var c:Object = raw[at++]; var worn:Boolean = !n && DressingRoom.NodeEquipped(c.m_NodeId) == true; var mine:Boolean = !n && (worn || DressingRoom.NodeOwned(c.m_NodeId) == true); var k:Array = n ? [c] : ((whole || mine) ? kids(c.m_NodeId) : undefined); if (k != undefined && !k.length) continue; var p:Object = {id:c.m_NodeId, node:c, name:SwlPadQuestData.plain(c.m_Name), kids:k, own:0, worn:false}; if (p.name == "") p.name = "Without a name"; look(p); all.push(p); order.push((p.worn ? "0" : p.own ? "1" : "2") + p.name.toLowerCase() + "\t" + (all.length - 1)); if (whole) { if (mine != (p.own > 0 || p.worn)) apart++; else if (mine) alike++; } }
        if (at < raw.length) return; ready = true; if (apart) trust = -1; else if (alike && alike < all.length && trust == 0) trust = 1; SwlPadBar.say("dressing room: " + all.length + " pieces" + (apart ? ", " + apart + " told apart from their colours" : whole ? "" : ", only yours looked at"));
    }
    function sort():Void { order.sort(); var o:Array = []; for (var i:Number = 0; i < order.length; i++) { var s:String = order[i]; o.push(all[Number(s.substr(s.lastIndexOf("\t") + 1))]); } all = o; order = undefined; dirty |= EVERYTHING; filter(); var keep:Object = kept[slot]; if (keep != undefined && keep.kind == kind) for (var j:Number = 0; j < list.items.length; j++) if (list.items[j].id == keep.id) list.sel = j; pick(); } // the client sorts words much faster than it calls us to compare
    static function look(p:Object):Boolean { // what of it is yours and worn now; true if that changed
        if (p.kids == undefined) { if (DressingRoom.NodeOwned(p.id) != true) return false; p.kids = kids(p.id); } var own:Number = 0; var worn:Boolean = false; for (var i:Number = 0; i < p.kids.length; i++) { var id:Number = p.kids[i].m_NodeId; if (DressingRoom.NodeOwned(id) == true) own++; if (DressingRoom.NodeEquipped(id) == true) worn = true; } var other:Boolean = p.own != own || p.worn != worn; p.own = own; p.worn = worn; return other;
    }
    function passes(p:Object, w:Array):Boolean {
        if (filter_ == 0 && !(p.own > 0) || filter_ == 2 && p.own > 0 || filter_ == 3 && looks.fav["i" + p.id] != true || filter_ == 4 && (p.own > 0 || !(price(p) > 0))) return false; if (!w.length) return true;
        if (p.low == undefined || p.lowOf != p.kids.length) { p.low = p.name.toLowerCase(); p.lowOf = p.kids.length; for (var i:Number = 0; i < p.kids.length; i++) p.low += " " + String(p.kids[i].m_Color1Name).toLowerCase() + " " + String(p.kids[i].m_Color2Name).toLowerCase(); } for (var j:Number = 0; j < w.length; j++) if (p.low.indexOf(w[j]) < 0) return false; return true;
    }
    function filter():Void { var i:Number; var o:Array = []; var w:Array = words == "" ? [] : words.toLowerCase().split(" "); for (i = 0; i < all.length; i++) if (passes(all[i], w)) o.push({id:all[i].id, p:all[i]}); var keep:Number = list.current().id; list.items = o; list.sel = Math.max(0, Math.min(list.sel, o.length - 1)); for (i = 0; i < o.length; i++) if (o[i].id == keep) list.sel = i; }
    function piece():Object { return saved() ? undefined : list.current().p; }
    function now():Object { return piece().kids[colour]; } // the colour, or the thing itself
    function pick():Void { // another piece: begin with the colour you try on, wear, or the first that is yours
        var p:Object = piece(); colour = 0; if (p != undefined) { if (p.kids == undefined) p.kids = kids(p.id); kept[slot] = {id:p.id, kind:kind}; var mine:Number = -1; for (var i:Number = p.kids.length - 1; i >= 0; i--) { var id:Number = p.kids[i].m_NodeId; if (DressingRoom.NodeEquipped(id) == true) { mine = i; break; } if (DressingRoom.NodeOwned(id) == true) mine = i; } if (mine >= 0) colour = mine; } changed(); dirty |= LIST | PANE | PAINT | HELP;
    }
    function changed():Void { restAt = getTimer(); rested = false; }

    // ---- trying on, wearing and buying ----
    function any():Boolean { return some(tried); }
    static function some(o:Object):Boolean { for (var k:String in o) return true; return false; }
    function outfit():Void { mine = {}; posed = false; var w:Array = wearable(); for (var i:Number = 0; i < w.length; i++) if (tried["k" + w[i]] > 0) mine["k" + w[i]] = tried["k" + w[i]]; } // what you try on when you go to your looks: that is what is saved there, not the look you rest on
    function clothes():String { return some(mine) ? "the clothes you tried on" : "what you wear"; }
    function bare():Void { tried = {}; mine = {}; posed = false; if (saved() && list.items.length) list.items[0].name = "Save " + clothes(); }
    function tryOn():Void {
        rested = true; if (saved()) { var o:Object = list.current().look; if (o != undefined) { posed = true; looks.tryOn(o); } else if (posed) { posed = false; var a:Array = []; for (var m:String in mine) a.push({kind:Number(m.substr(1)), id:mine[m]}); looks.tryOn({on_:a}); } return; } var n:Object = now(); low.picture(n); if (n == undefined) return; var k:String = "k" + kindId(); var worn:Boolean = DressingRoom.NodeEquipped(n.m_NodeId) == true; if (worn && tried[k] == undefined || tried[k] == n.m_NodeId) return; DressingRoom.PreviewNodeItem(n.m_NodeId); tried[k] = n.m_NodeId; dirty |= HELP;
    }
    function undo():Void { looks.todo = []; DressingRoom.ClearPreview(); bare(); dirty |= LIST | PANE; rested = true; say("This is what you wear."); }
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; saidAt = getTimer(); dirty |= HELP; if (no) SwlPadSound.play("refuse"); }
    function main():Void {
        var n:Object = now(); if (n == undefined) { if (piece() != undefined) say("The game has nothing to put on here.", true); return; } if (wait != undefined || looks.busy()) return; if (DressingRoom.NodeOwned(n.m_NodeId) != true) { buy(n); return; }
        var was:Boolean = DressingRoom.NodeEquipped(n.m_NodeId) == true; DressingRoom.EquipNode(n.m_NodeId); wait = {id:n.m_NodeId, worn:!was, at:getTimer()}; if (!was) SwlPadSound.game(host.character, "item_equip_clothing");
    }
    function buy(n:Object):Void { // as the game's own window does it, with the question first
        var c:Number = price(n); if (!(c > 0)) { say("This is not yours, and it is not sold here.", true); return; } var t:Number = Number(up(n, "m_TokenType")); if (!(host.character.GetTokens(t) >= c)) { say("You do not have enough: " + SwlPadQuestData.number(c) + " " + SwlPadIcon.named(t), true); return; }
        if (bought.id == n.m_NodeId && getTimer() - bought.at < 6000) { say("You have bought it already. Wait a moment."); return; } if (!sure.yes("buy" + n.m_NodeId + "/" + c + "/" + t)) { dirty |= LIST | PANE | HELP; return; } wait = bought = {id:n.m_NodeId, buys:true, at:getTimer()}; if (DressingRoom.PurchaseNode(n.m_NodeId) === false) { wait = bought = undefined; say("The game did not sell it.", true); }
    }
    function follow():Void { // did it work? The game gives no answer
        if (wait == undefined) return; var ok:Boolean = wait.buys ? DressingRoom.NodeOwned(wait.id) == true : (DressingRoom.NodeEquipped(wait.id) == true) == wait.worn; if (!ok && getTimer() - wait.at < (wait.buys ? 6000 : 2500)) return;
        say(wait.buys ? ok ? "It is yours now." : "The game has not given it to you. Look at your money before you try again." : ok ? wait.worn ? "You wear it now." : "Taken off." : wait.worn ? "The game did not put it on." : "The game keeps this on. Wear something else instead.", !ok); if (ok && !wait.buys) delete tried["k" + kindId()]; wait = undefined; again();
    }
    function again():Void { for (var i:Number = 0; i < all.length; i++) if (all[i].worn || all[i] == piece()) look(all[i]); dirty |= LIST | PANE | PAINT | HELP; }
    function dressed(left:Number, lacks:Number):Void { bare(); DressingRoom.ClearPreview(); say(left > 0 ? "The game did not change " + left + (left == 1 ? " thing." : " things.") : lacks > 0 ? "You wear it, without " + lacks + (lacks == 1 ? " thing" : " things") + " not yours yet." : "You wear it now.", left > 0); again(); } // from SwlPadLooks
    static function up(n:Object, field:String):Object { var x:Object = n; for (var i:Number = 0; i < 6 && x != undefined; i++) { var v = x[field]; if (v != undefined && v != "" && v != 0) return v; if (!(x.m_NodeId > 0)) break; x = DressingRoom.GetParent(x.m_NodeId); } return undefined; } // the game writes such things on the piece or on the group above it
    static function price(n:Object):Number { if (n.node == undefined) return Number(up(n, "m_Price")); if (n.node.m_Price > 0) return n.node.m_Price; for (var i:Number = 0; i < n.kids.length; i++) if (n.kids[i].m_Price > 0) return n.kids[i].m_Price; return 0; } // of a colour, or of a piece in the list

    // ---- your looks ----
    function fill():Void { var o:Array = [{id:"new", name:"Save " + clothes(), value:""}]; for (var i:Number = 0; i < looks.all.length; i++) { var l:Object = looks.all[i]; var n:Number = 0; for (var j:Number = 0; j < l.on_.length; j++) if (l.on_[j].id > 0) n++; o.push({id:"l" + i, look:l, name:l.name, value:n + (n == 1 ? " thing" : " things"), vcolour:SwlPadArt.FAINT}); } var s:Number = Math.min(list.sel, o.length - 1); list.items = o; list.sel = s; ready = true; changed(); dirty |= EVERYTHING; }
    function wearable():Array { var o:Array = []; for (var i:Number = 0; i < slots.length; i++) { var id:Number = slots[i].m_NodeId; if (id != SKINS && id != BUNDLES) o.push(id); } return o; } // weapon skins and bundles are no part of a look
    var into:Object; function keep(l:Object):Void { if (looks.busy()) { say(BUSY); return; } if (l == undefined && looks.all.length >= SwlPadLooks.MOST) { say("There is room for " + SwlPadLooks.MOST + " looks. Delete one first.", true); return; } into = l; say("Looking at what you wear..."); looks.find(wearable(), known); }
    function known():Void { // what you wear, and over it what you try on, or did when you came to your looks
        if (!saved()) outfit(); var o:Array = []; var w:Array = wearable(); for (var i:Number = 0; i < w.length; i++) { var k:String = "k" + w[i]; o.push({kind:w[i], id:mine[k] > 0 ? mine[k] : looks.now[k] > 0 ? looks.now[k] : 0}); } if (into != undefined) { into.on_ = o; stored("Saved."); return; } into = {name:"", on_:o}; ask("Name of this look", "Look " + (looks.all.length + 1), titled);
    }
    function ask(what:String, start:String, then:Function):Void { host.write.ask(what, "Done", start, SwlPadLooks.LETTERS, ME, then, this); }
    function titled(s:String):Void { s = SwlPadLooks.clean(s); if (s == "") s = "Look " + (looks.all.length + 1); var is_:Boolean = into.name == ""; into.name = s; if (is_) looks.all.push(into); if (is_ && saved()) list.sel = looks.all.length; stored("Saved."); }
    function stored(s:String):Void { into = undefined; if (looks.write()) { say(s); SwlPadSound.play("done"); } else say(LOST, true); if (saved()) fill(); }
    function put():Void { var l:Object = list.current().look; if (l == undefined) { keep(undefined); return; } if (looks.working()) { say(BUSY); return; } into = l; say("Putting it on..."); looks.find(wearable(), putNow); }
    function putNow():Void { var l:Object = into; into = undefined; looks.wear(l.on_); SwlPadSound.game(host.character, "item_equip_clothing"); }
    function wearTried():Void { var o:Array = []; for (var k:String in tried) o.push({kind:Number(k.substr(1)), id:tried[k]}); looks.wear(o); }

    // ---- the small menu ----
    function more():Void {
        if (looks.working()) { say(BUSY); return; }
        if (pick_ == undefined) pick_ = new SwlPadPick(win, "menu", host, W - 12, H - 60); var o:Array = []; var p:Object = piece(); var n:Number = 0; for (var k:String in tried) n++; menu = "more";
        if (saved()) { if (list.current().look != undefined) o.push({id:"put", name:"Wear it"}, {id:"name", name:"Another name"}, {id:"over", name:some(mine) ? "Save what you tried on" : "Save what you wear"}, {id:"gone", name:"Delete"}); if (!o.length) return; }
        else { if (n > 1) o.push({id:"tried", name:"Wear all " + n + " you try on"}); if (p != undefined) o.push({id:"fav", name:looks.fav["i" + p.id] ? "Not a favourite any more" : "Make it a favourite"}); o.push({id:"show", name:"Show..."}, {id:"find", name:"Search..."}); if (words != "") o.push({id:"stop", name:"End the search"}); o.push({id:"keep", name:"Save this look..."}); }
        pick_.show(90, 150, saved() ? list.current().name : p == undefined ? "Dressing room" : p.name, o);
    }
    function chosen(id:String):Void {
        if (menu == "show") { filter_ = Number(id); menu = ""; if (ready) { filter(); pick(); } dirty |= EVERYTHING; return; } var l:Object = list.current().look; var p:Object = piece();
        if (id == "show") { var o:Array = []; for (var i:Number = 0; i < FILTERS.length; i++) o.push({id:String(i), name:FILTERS[i][1], mark:i == filter_}); menu = "show"; pick_.show(90, 150, "Show", o); pick_.list.sel = filter_; pick_.list.draw(); }
        else if (id == "fav") { var f:Boolean = looks.mark(p.id); if (looks.ok) say(f ? "Marked as a favourite." : "No longer a favourite."); else say(LOST, true); } else if (id == "find") ask("Words to search for", words, search); else if (id == "stop") search(""); else if (id == "keep") keep(undefined); else if (id == "tried") wearTried();
        else if (id == "put") put(); else if (id == "name") { into = l; ask("Name of this look", l.name, titled); } else if (id == "over" || id == "gone") sure.yes(id + list.sel + l.name); if (id == "fav" && filter_ == 3) { filter(); pick(); } dirty |= LIST | HELP;
    }
    function search(s:String):Void { words = SwlPadLooks.clean(s).toLowerCase(); if (ready && !saved()) { filter(); pick(); } dirty |= EVERYTHING; }
    function answered():Void { var l:Object = list.current().look; var over:Boolean = sure.key.substr(0, 4) == "over"; if (l == undefined) { sure.no(); return; } if (!sure.yes((over ? "over" : "gone") + list.sel + l.name)) return; if (over) { keep(l); return; } for (var i:Number = 0; i < looks.all.length; i++) if (looks.all[i] == l) looks.all.splice(i, 1); stored("Deleted."); }
    function deep():Boolean { return mirror.alone == true || pick_.open == true || (sure.key != undefined && sure.key != ""); }
    function back():Void { if (pick_.open) pick_.hide(); else if (sure.key != "") sure.no(); else mirror.hide(false); dirty |= HELP; }

    // ---- drawing ----
    function redraw():Void { dirty = EVERYTHING; }
    function draw():Boolean { // one part of the window
        if (dirty & LIST) { dirty &= ~LIST; if (list == undefined || !list.whole()) return true; rows(); } else if (dirty & PANE) { dirty &= ~PANE; if (low.name != undefined) low.pane(); } else if (dirty & PAINT) { dirty &= ~PAINT; if (low.dots.length == DOTS) low.paints(); } else if (dirty & HEAD) { dirty &= ~HEAD; if (sieve != undefined) heading(); } else if (dirty & HELP) { dirty &= ~HELP; if (help != undefined) low.hints(); dirty |= STRIP; } else if (dirty & STRIP) { dirty &= ~STRIP; mirror.draw(); } else return false; return true;
    }
    function rows():Void { // only what is on the screen, and a page around it
        if (!saved()) { var last:Number = Math.min(list.items.length, Math.max(list.top, list.sel) + ROWS + 1); for (var i:Number = Math.max(0, Math.min(list.top, list.sel) - ROWS); i < last; i++) { var e:Object = list.items[i]; var q:Object = e.p; var c:Number = price(q); e.name = q.name; e.mark = looks.fav["i" + q.id] == true; e.colour = q.own == 0 ? SwlPadArt.FAINT : undefined; e.value = q.worn ? "you wear it" : q.own == 0 ? c > 0 ? "to buy" : "not yours" : q.kids.length > 1 ? q.own + " of " + q.kids.length : ""; e.vcolour = q.worn ? SwlPadArt.GOOD : q.own ? SwlPadArt.COIN : SwlPadArt.FAINT; } } list.draw();
        SwlPadArt.words(none, !slots.length ? "The game does not show your clothes yet. Try again in a moment." : !ready || order != undefined ? "Looking..." : list.items.length ? "" : !all.length ? "There is nothing of this kind." : words != "" ? "Nothing here is called \"" + words + "\"." + (filter_ == YOURS ? " It shows only what is yours." : "") : SwlPadHint.words(filter_ == YOURS ? "Nothing of this kind is yours. {Square} and \"Show\": everything there is." : filter_ == 3 ? "No favourites of this kind. {Square} marks a piece." : filter_ == 4 ? "Nothing of this kind is sold here." : "You have everything of this kind."));
    }
    function heading():Void {
        var k:Boolean = named() && kinds.length > 1; SwlPadArt.short(title, !slots.length ? "" : saved() ? "Your looks" : SwlPadQuestData.plain(slots[slot].m_Name) + (named() && kinds.length ? "  -  " + SwlPadQuestData.plain(kinds[kind].m_Name) : ""), k ? (words == "" ? 235 : 170) : 195); title._width = k ? 240 : 200; title._x = k ? 50 : 18; sides._visible = k;
        SwlPadArt.short(sieve, saved() || !slots.length ? "" : words != "" ? "\"" + words + "\", " + FILTERS[filter_][0].toLowerCase() : FILTERS[filter_][0]); var mine:Number = 0; for (var i:Number = 0; i < all.length; i++) if (all[i].own > 0) mine++; SwlPadArt.label(count, saved() ? looks.all.length + " of " + SwlPadLooks.MOST : !ready || !all.length ? "" : mine + " of " + all.length + " are yours");
    }

    // ---- buttons ----
    function press(b:Number):Void {
        if (pick_.open) { var c:String = pick_.press(b); if (c != "") chosen(c); else if (!pick_.open) dirty |= HELP; return; } said = ""; dirty |= HELP; var n:Number = list.items.length; var p:Object = piece(); var s:Number = slots.length + 1; if (b != SwlPadMenu.CROSS && sure.key != "") sure.no();
        if (b == 7) { original(); return; } if (b == 11) { mirror.hide(!mirror.alone); return; } if (b == 6) { mirror.next(); return; } if (b == 16 || b == 17 || !slots.length) return; // L2 and R2 zoom, which the DLL does
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn((slot + s + (b == SwlPadMenu.L1 ? -1 : 1)) % s); return; } if (!ready || order != undefined) return;
        if (mirror.alone && (b == SwlPadMenu.SQUARE || b == SwlPadMenu.CROSS && (saved() || DressingRoom.NodeOwned(now().m_NodeId) != true))) mirror.hide(false); // a question has to be seen
        if (b == SwlPadMenu.TRIANGLE) { if (any() && !looks.working()) undo(); } else if (b == SwlPadMenu.SQUARE) more(); else if ((b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) && n) { list.sel = (list.sel + n + (b == SwlPadMenu.UP ? -1 : 1)) % n; pick(); }
        else if (saved()) { if (b == SwlPadMenu.CROSS) { if (sure.key != "") answered(); else put(); } }
        else if ((b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) && named()) { if (kinds.length > 1) { var way:Number = b == SwlPadMenu.LEFT ? -1 : 1; kind = (kind + kinds.length + way) % kinds.length; gather(things(way)); } }
        else if (p == undefined) {}
        else if (b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { var m:Number = p.kids.length; if (m > 1) { colour = (colour + m + (b == SwlPadMenu.LEFT ? -1 : 1)) % m; changed(); dirty |= PANE | PAINT | HELP; } }
        else if (b == SwlPadMenu.CROSS) main();
    }
    function spot(x:Number, y:Number):Object { return pick_.open || !dressing ? undefined : mirror.spot(x, y); } // the mouse beside the window
    function frame():Void { // the last to run in a frame, so what is put away here stays away. One of the larger things in each
        if (zoned) { zoned = false; leave(); return; } var n:Number = getTimer(); hideRest(); if (mirror.hand != (host.hand == true)) dirty |= STRIP; mirror.frame(); if (after.length) { putBack(); return; } var rows_:Boolean = list != undefined && list.whole(); if (rows_ && draw()) return; if ((!rows_ || ready && order == undefined || !slots.length && asks > 0) && build()) { while (getTimer() - n < 1 && build()) {} return; } // the list first, what belongs to a chosen piece after it
       
        if (!came && shownAt > 0 && n - shownAt > PATIENCE) { shownAt = 0; SwlPadBar.say("dressing room: the game's window did not come, allowed " + DistributedValue.GetDValue("DressingRoom_Allowed", "unknown")); say("The game does not show your character now.", true); }
        if (!slots.length) { if (host.tick % 30 == 0 || raw != undefined && asks == 0) { raw = undefined; strips(); asks = 1; } return; } if (tabs.length <= slots.length) { tab(); if (tabs.length <= slots.length && base != undefined && tabs.length) tab(); return; }
        if (asks > 0) { if (n - asks > FLIP) load(); return; } if (!ready) { read(); return; } if (order != undefined) { sort(); return; } if (said != "" && n - saidAt > 5000) { said = ""; dirty |= HELP; } if (!rested && n - restAt > REST && !looks.working()) { tryOn(); return; } if (looks.busy()) { looks.frame(); return; } if (host.tick % 5 == 0) follow();
        if (saved()) return; for (var i:Number = 0; i < 2 && all.length; i++) { turn_ = (turn_ + 1) % all.length; if (look(all[turn_])) dirty |= EVERYTHING; } // new pieces and changes made elsewhere, a few looked at in every frame
    }
}
