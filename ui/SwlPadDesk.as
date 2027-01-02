// Hotbars for mouse and keyboard, on trial (docs/styles.md): one to five of them, each with its own shape, place, size and keys. Either instead of the game's bar (way 1: Mode=1 with HotbarTrial=1, kept in [Style1]), or as extra ones beside it (way 2: Mode=2 with
// HotbarTrial=1 and [Style1] Extra=1, kept in [Style2]): those begin with one, empty and without keys, and nothing of the game's bar is hidden or moved. A clip of its own (SwlPadDesk.swf), loaded beside SwlPadSmall, which goes on doing
// all the rest. The DLL turns the keys into the game's own (src/keymap.h) and tells us in state.xml which slot it was; it does so only while we say that nobody is typing. The game's ability bar is hidden on the screen only and
// none of its settings is touched, so it is there again without us, whatever happened.
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.Character;
import com.GameInterface.Game.CharacterBase;
import com.GameInterface.Game.Shortcut;
import com.GameInterface.Utils;
class SwlPadDesk {
    static var inst:SwlPadDesk; static var left:Boolean; static var hidden:Boolean; static var was:Boolean; static var seq:Number = 0; static var BARS:Number = 5; static var WIDE:Number = 12; static var AT_ONCE:Number = 6;
    static var FIRST:Array = ["Q", "MOUSE1", "1", "MOUSE2", "2", "E", "Z", "C", "TAB", "SHIFT+1", "SHIFT+2", "SHIFT+3"]; // of the first hotbar: the twelve places the game has. As in src/mapper.h
    static var DEFS:Object = {OnA:1, OnB:1, KeysA:1, KeysB:4, Lock:1, Names:1, Hide:1, ClickWay:1}; /* and those of SwlPadDeskTarget.usual */ static var EXTRA:Object = {OnA:1, Lock:1, Names:1}; static var ROW:Array = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "="]; static var WITH:Array = ["", "", "SHIFT+", "CTRL+", "ALT+"];
    static var NAMES:Array = [["MOUSE1", "Ability 2", ""], ["MOUSE2", "Ability 4", ""], ["Q", "Ability 1", ""], ["1", "Ability 3", ""], ["2", "Ability 5", ""], ["E", "Ability 6", ""], ["Z", "Ultimate", ""], ["C", "Gadget", ""], ["TAB", "Potion", "POTION"], ["SHIFT+1", "Quick item 1", "QUICK 1"], ["SHIFT+2", "Quick item 2", "QUICK 2"], ["SHIFT+3", "Quick item 3", "QUICK 3"], ["SHIFT+R", "Swap weapons", "SWAP"], ["DODGE", "Dodge", "DODGE"], ["X", "Sprint", "SPRINT"],
        ["I", "Bags", "BAGS"], ["N", "Abilities and passives", "SKILLS"], ["J", "Journal", "QUESTS"], ["M", "Map", "MAP"], ["L", "Achievements and lore", "LORE"], ["Y", "Crafting", "CRAFT"], ["H", "Auction house", "TRADE"], ["SHIFT+P", "Pets and mounts", "PETS"], ["O", "Emotes", "EMOTES"], ["SHIFT+T", "Teleport", "TRAVEL"], ["SHIFT+V", "Group finder", "GROUPS"], ["GROUPSEARCH", "Group search", "SEARCH"], ["LOCKOUTS", "Lockouts", "LOCKED"], ["MEMBER1", "Yourself (group 1)", "YOU"], ["MEMBER2", "Group member 2", "GROUP 2"], ["MEMBER3", "Group member 3", "GROUP 3"], ["MEMBER4", "Group member 4", "GROUP 4"], ["MEMBER5", "Group member 5", "GROUP 5"], ["ASSIST", "Your friend's target", "ASSIST"], ["WEAPON", "Draw your weapon", "WEAPON"], ["WALK", "Walk or run", "WALK"], ["SCREENSHOT", "Screenshot", "PHOTO"], ["HIDEGUI", "Hide the interface", "HIDE"], ["SHIFT+J", "Challenges", "TASKS"], ["SHIFT+I", "Dressing room", "DRESS"], ["P", "Agents", "AGENTS"], ["SHIFT+F", "Friends", "FRIENDS"], ["SHIFT+G", "Cabal", "CABAL"], ["V", "Vanity camera", "CAMERA"], ["CMDSPRINT", "Sprint by itself: on / off", "AUTO"], ["CMDFOLLOW", "Follow: on / off", "FOLLOW"], ["FOLLOW", "Follow my target", "FOLLOW >"], ["CMDMARK", "Mark this moment", "MARK"], ["CMDPERF", "How the game runs", "PERF"]]; // what the game's own keys do, with a word for a slot without a picture
    static var SIGNS:Object = {EQUALS:"=", MINUS:"-", COMMA:",", PERIOD:".", SLASH:"/", GRAVE:"`", LBRACKET:"[", RBRACKET:"]", BACKSLASH:"\\", QUOTE:"'", SEMICOLON:";", OEM102:"<", MOUSE1:"LMB", MOUSE2:"RMB", MOUSE3:"MMB", MOUSE4:"M4", MOUSE5:"M5"};
    var root:MovieClip; var field:MovieClip; var acts:SwlPadAction; var slots:Array; var rows:Array; var values:Object; var ready:Boolean; var tick:Number; var busy:Number; var line:XML; var cfg:String; var waits:Number; var awake:Boolean; var restyle:Boolean; var lively:Array; var turn:Number; var tags:SwlPadDeskTags; var target:SwlPadDeskTarget; var talk:SwlPadDeskTalk; var away:SwlPadDeskAway; var keys_:Object; var page:SwlPadDeskPage; var game:SwlPadDeskGame; var order:DistributedValue;
    var hits:Number; var uses:Number; var focus:String; var focusAt:Number; var circle:Boolean; var stock:MovieClip; var bags:Object; var clicked:Number; var chosen:Boolean; var again:Number; var way:Number; var hides:Boolean; // way: 1 instead of the game's bar, 2 extra ones; hides: the game's bar is out of sight; chosen: the settings have said once that we are wanted; again: the step in which to look once more
    var live:Boolean; var said:String; var x:Number; var y:Number; var lefts:Number; var rights:Number; var held:Boolean; var grab:Object; var ghost:MovieClip; var arranging:Boolean; var over:Object; var mark:MovieClip; var tip:MovieClip; var seenX:Number; var seenY:Number; // live: the DLL tells where the mouse is, as the game keeps it to itself while it aims

    static function main(mc:MovieClip):Void {
        if (mc == undefined) mc = _root; left = false; mc.onLoad = function() { SwlPadDesk.boot(mc); }; mc.onUnload = function() { SwlPadDesk.inst.stop(); SwlPadDesk.inst = undefined; };
        hidden = was = false; mc.OnModuleDeactivated = function() { SwlPadDesk.hidden = true; }; mc.OnModuleActivated = function() { SwlPadDesk.hidden = false; }; mc.onEnterFrame = function() { if (SwlPadDesk.inst == undefined) SwlPadDesk.boot(mc); else SwlPadDesk.inst.frame(); };
    }
    static function boot(mc:MovieClip):Void { if (inst == undefined && !left) { inst = new SwlPadDesk(mc); inst.start(); } }
    static function say(s:String):Void { _global.com.GameInterface.LogBase.Warning("SwlPad", s); }
    static function send(what:String, s:String):Void { seq++; say(what + " " + seq + " " + s); }
    static function message(s:String):Void { _global.com.GameInterface.Chat.SignalShowFIFOMessage.Emit(s, 0); }

    function SwlPadDesk(mc:MovieClip) { root = mc; slots = []; rows = []; lively = []; values = {}; tick = busy = waits = turn = focusAt = clicked = way = 0; hides = false; cfg = said = ""; ready = awake = restyle = circle = live = held = arranging = false; x = y = 0; }
    function start():Void {
        say("hotbars: started, fonts: " + SwlPadArt.chooseFonts(root)); field = root.createEmptyMovieClip("field", 5); mark = root.createEmptyMovieClip("mark", 8); field.steady = mark.steady = true; /* their size is their own */ page = new SwlPadDeskPage(this); tags = new SwlPadDeskTags(this); target = new SwlPadDeskTarget(this); talk = new SwlPadDeskTalk(this); away = new SwlPadDeskAway(this); acts = new SwlPadAction(this); game = new SwlPadDeskGame(this);
        var self:SwlPadDesk = this; bags = {onDragEnd:function(e:Object) { self.dropped(e); }}; _global.gfx.managers.DragManager.instance.addEventListener("dragEnd", bags, "onDragEnd"); keys_ = {onSetFocus:function() { if (self.ready && !SwlPadDesk.was) self.typing(); }}; Selection.addListener(keys_); // something out of the game's own bags
        order = DistributedValue.Create("SwlPadDeskDo"); order.SignalChanged.Connect(ordered, this); read();
    }
    function stop():Void {
        order.SignalChanged.Disconnect(ordered, this); Selection.removeListener(keys_); _global.gfx.managers.DragManager.instance.removeEventListener("dragEnd", bags, "onDragEnd"); page.shut(); if (ready) { acts.hear(false); acts.belongings(false); acts.potions(false); } tags.stop(); target.stop(); talk.stop(); game.stop(); give(); slots = []; ready = false;
    }
    function give():Void { if (stock != undefined) stock._visible = DistributedValue.GetDValue("ability_bar_visibility", true) != false; stock = undefined; } // the game's bar as the game wants it
    function cover():Void { if (!hides) return; if (stock == undefined) stock = _root["abilitybar"]; if (stock._visible) stock._visible = false; } // in the frame in which ours appear, and whenever the game shows it again. Its place is looked up until it is there: it may be loaded after us
    function first():Boolean { // not before there is a character, see SwlPadSmall.tell
        var c:Character = Character.GetClientCharacter(); var lv:Number = _global.Enums.Stat.e_Level; if (c == undefined || (lv != undefined && !(c.GetStat(lv, 2) > 0))) return false; ready = true; acts.first(); acts.hear(true); apply(); return true;
    }
    function ordered():Void { var s:String = String(order.GetValue()); if (s != "page" || hidden) return; order.SetValue("none"); if (page.open) page.shut(); else page.show(); } // SwlPadSmall wants our window

    // ---- settings ----
    function read():Void { var o:XML = new XML(); o.ignoreWhite = true; var self:SwlPadDesk = this; o.onLoad = function(ok:Boolean) { if (SwlPadDesk.inst == self && ok) self.load(o); }; o.load("SwlPad/bar.xml"); }
    function load(o:XML):Void {
        var r:XMLNode = o.firstChild; while (r != null && r.nodeName != "Config") r = r.nextSibling; if (r == null) return; var v:Object = {}; for (var c:XMLNode = r.firstChild; c != null; c = c.nextSibling) if (c.attributes.k != undefined) v[c.attributes.k] = String(c.attributes.v); values = v; focus = undefined; SwlPadSizes.take(v); sizes();
        var w:Number = wayOf(v); if (w == 0) { if (!chosen && tick < 90) again = tick + 15; /* just started: the file may still say what was before */ else leave(); return; } chosen = true; way = w; if (ready) apply(); page.redraw();
    }
    var sized:String; function sizes():Void { // of our window here: "Size of all menus" and "Text size in menus", as the small UI has them
        var m:Number = SwlPadDeskRow.clamp(number("HUD.MenuSize"), 70, 170); var t:Number = SwlPadDeskRow.clamp(number("HUD.TextSize"), 90, 125); var s:String = m + " " + t; if (s == sized) return; sized = s; SwlPadArt.menus = m; if (SwlPadArt.grow(root, t / 100)) SwlPadArt.work(true); if (page.open) window_();
    }
    function number(k:String):Number { var n:Number = Number(values[k]); return values[k] == undefined || isNaN(n) ? 100 : n; }
    static function wayOf(v:Object):Number { var m:Number = Number(v["Settings.Mode"]); if (Number(v["Settings.HotbarTrial"]) != 1) return 0; if (m == 1) return 1; return m == 2 && Number(v["Style1.Extra"]) == 1 ? 2 : 0; } // as Config::hotbars in src/mapper.h, and hotbarWay in SwlPadSmall
    function go(w:Number):Void { // the other way, or 0: neither. The lines are read one by one, so after each of them it is one of the two ways, and nobody unloads us in between
        if (w == way) return; if (w == 1) { set("Settings.HotbarTrial", "1"); set("Settings.Mode", "1"); set("Style1.Extra", "0"); } else if (w == 2) { set("Settings.HotbarTrial", "1"); set("Style1.Extra", "1"); set("Settings.Mode", "2"); } else { set("Style1.Extra", "0"); set("Settings.Mode", "2"); page.shut(); leave(); return; } way = w; apply(); page.redraw();
    }
    function set(k:String, v:String):Void { values[k] = v; waits = getTimer() + 1500; send("set", k + "=" + v); }
    function own(k:String):String { return (way == 2 && k != "Lock" && k != "Names" ? "Style2." : "Style1.") + k; } // each way keeps its own hotbars; what counts for all of them is one setting for both
    function leave():Void { say("hotbars: not wanted any more"); left = true; stop(); inst = undefined; root._visible = false; DistributedValue.SetDValue("SwlPadDesk", false); }
    static function letter(b:Number):String { return "ABCDE".charAt(b); }
    static function place(n:Number):String { return letter(Math.floor(n / WIDE)) + (n % WIDE + 1); } // 14 is B3
    function num(k:String, b:Number):Number { if (b != undefined) k += letter(b); var s:String = values[own(k)]; var n:Number = Number(s); if (s != undefined && !isNaN(n)) return n; n = (way == 2 ? EXTRA : DEFS)[k]; if (n == undefined) n = target.usual(k); if (n != undefined) return n; return k.substr(0, 3) == "Pos" ? -1 : k.substr(0, 4) == "Size" ? 100 : k.substr(0, 4) == "Cols" || k.substr(0, 5) == "Count" ? WIDE : 0; }
    function change(k:String, v:Object):Void { set(own(k), String(v)); apply(); page.redraw(); }
    function act(n:Number):String { var s:String = values[own(place(n))]; return s == undefined || s == "" ? (n < WIDE && way != 2 ? FIRST[n] : "NONE") : s; }
    function keyOf(n:Number):String { var s:String = values[own("Key" + place(n))]; if (s == "NONE") return ""; if (s != undefined && s != "" && s != "USUAL") return s; var k:Number = num("Keys", Math.floor(n / WIDE)); return k > 0 && k < 5 ? WITH[k] + ROW[n % WIDE] : ""; }
    static function pretty(k:String):String { // SHIFT+EQUALS is "Shift ="
        var a:Array = k.split("+"); for (var i:Number = 0; i < a.length; i++) if (SIGNS[a[i]] != undefined) a[i] = SIGNS[a[i]]; else if (a[i].length > 1 && !(a[i].charAt(0) == "F" && a[i].length < 4)) a[i] = a[i].charAt(0) + a[i].substr(1).toLowerCase(); return a.join(" "); }
    static function spoken(k:String):String { var W:Object = {MOUSE1:"Left button", MOUSE2:"Right button", MOUSE3:"Middle button", MOUSE4:"4th mouse button", MOUSE5:"5th mouse button"}; var a:Array = k.split("+"); var b:String = W[a[a.length - 1]]; if (b == undefined) return pretty(k); a.pop(); return a.length ? pretty(a.join("+")) + " + " + b : b; } // for a sentence
    static function same(k:String):String { var a:Array = k.split("+"); for (var i:Number = 0; i < a.length; i++) if (SIGNS[a[i]] != undefined) a[i] = SIGNS[a[i]]; return a.join("+"); } // both ways to write one key are one
    function there(n:Number):Boolean { var b:Number = Math.floor(n / WIDE); return num("On", b) != 0 && n % WIDE < SwlPadDeskRow.clamp(num("Count", b), 1, WIDE); } // is that slot on the screen? Only then its key counts, as in keymap.h
    function taken(n:Number, k:String):Number { if (k == "") return -1; k = same(k); for (var i:Number = 0; i < BARS * WIDE; i++) if (i != n && there(i) && act(i) != "NONE" && same(keyOf(i)) == k) return i; return -1; } // another slot with that key. Of two the first one counts, as in keymap.h
    function apply():Void { // everything as the settings say
        var i:Number; var fresh:Boolean = false; for (i = 0; i < BARS; i++) { var on_:Boolean = num("On", i) != 0; if (!on_ && rows[i] != undefined) { rows[i].remove(); rows[i] = undefined; fresh = true; } else if (on_) { if (rows[i] == undefined) rows[i] = new SwlPadDeskRow(i, this); if (rows[i].config()) fresh = true; } }
        if (fresh) { slots = []; for (i = 0; i < BARS; i++) if (rows[i] != undefined) slots = slots.concat(rows[i].slots); acts.slots = slots; grab = over = undefined; } acts.bagNews = true; acts.count(false); for (i = 0; i < slots.length; i++) acts.assign(slots[i], act(slots[i].at)); settle(); if (fresh) hover(true); /* they stand where they belong now */ target.config(); away.config(); awake = true; hides = way == 1 && num("Hide") != 0; if (hides) cover(); else give();
    }
    function low():Number { // the lower end of those without a place of their own: the edge of the screen, or for the extra ones above the game's bar and what stands around it
        var v:Object = Stage["visibleRect"]; if (way != 2) return v.y + v.height - 8; var y:Number = v.y + v.height * .78; var b:Object = _root["abilitybar"].getBounds(_root); return b.yMin > v.y + v.height * .5 ? Math.min(y, b.yMin - 8) : y;
    }
    // The game's displays round the hotbars: prefix of their settings; where the game puts them, from the middle and the lower edge; what they need from there: left, top, right, bottom. Health and target with a line of effects. All times the size of the game's interface. Measured in its files, see docs/hud.md
    static var THEIRS:Array = [["LeftWeaponStatus", -320, -225, -75, -14, 235, 78], ["RightWeaponStatus", 115, -225, -75, -14, 235, 78], ["LeftEnergy", -251, -112, 0, 0, 152, 20], ["RightEnergy", 99, -112, 0, 0, 152, 20], ["PlayerInfo", -592, -85, 0, -58, 303, 13], ["TargetInfo", 308, -118, 0, -51, 303, 46], ["PlayerCastbar", -595, -30, 0, -23, 170, 8], ["TargetCastbar", 330, -30, 0, -23, 180, 9]];
    static function theirs():Array { // the room they take. Of one that was moved also its usual place: so ours stay where they are while it is moved, and do not go onto it either
        var v:Object = Stage["visibleRect"]; var g:Number = Math.max(Math.min(1600, v.width) / 1702, .8); var o:Array = []; for (var i:Number = 0; i < THEIRS.length; i++) { var t:Array = THEIRS[i]; var x0:Number = v.width / 2 + t[1] * g; var y0:Number = v.height + t[2] * g; var x1:Number = Number(DistributedValue.GetDValue(t[0] + "X")); var y1:Number = Number(DistributedValue.GetDValue(t[0] + "Y")); var z:Number = Number(DistributedValue.GetDValue(t[0] + "Scale")) / 100; if (isNaN(x1)) x1 = x0; if (isNaN(y1)) y1 = y0; if (!(z > .1)) z = 1;
            o.push(room(t, v.x + x0, v.y + y0, g)); if (Math.abs(x1 - x0) > 2 || Math.abs(y1 - y0) > 2 || z != 1) o.push(room(t, v.x + x1, v.y + y1, g * z)); } return o;
    }
    static function room(t:Array, px:Number, py:Number, z:Number):Object { return {l:px + t[3] * z, t:py + t[4] * z, r:px + t[5] * z, b:py + t[6] * z}; }
    static function lift(all:Array, px:Number, low_:Number, w:Number, h:Number):Number { // the lowest place from there upward for something as large, clear of all those: its lower end
        for (var i:Number = 0; i < all.length; i++) { var a:Object = all[i]; if (px - w / 2 < a.r && px + w / 2 > a.l && low_ - h < a.b && low_ > a.t) { low_ = a.t - 4; i = -1; } } return low_;
    }
    function settle():Void { // where they stand: their own place, or one above the other and clear of the game's displays; beside the others where the screen ends above
        var v:Object = Stage["visibleRect"]; var other:Boolean = page.open && (seenX != v.width || seenY != v.height); seenX = v.width; seenY = v.height; stack(v); if (other) window_(); /* the window too, on a screen of another size */
    }
    function window_():Void { // above the hotbars that have no place of their own, a little smaller if need be, so that their slots can be clicked beside it. Also when another page of it is chosen; not while they change, as it would slip away under the mouse
        var v:Object = Stage["visibleRect"]; var m:MovieClip = page.mc; SwlPadArt.fit(m, SwlPadDeskPage.W, SwlPadDeskPage.H); var end:Number = v.y + v.height; for (var i:Number = 0; i < BARS; i++) if (rows[i] != undefined && !(num("PosX", i) >= 0)) end = Math.min(end, rows[i].y - rows[i].tall() / 2 - 6);
        var k:Number = m._yscale / 100; var h:Number = SwlPadDeskPage.H * k; var z:Number = Math.min(1, (end - v.y - 62 * SwlPadArt.plain()) / h); if (m._y + h <= end || z < .7) return; m._xscale = m._yscale = 100 * k * z; m._x = v.x + (v.width - SwlPadDeskPage.W * k * z) / 2; m._y = end - h * z; // 62: below the game's menu line and our small button
    }
    function stack(v:Object):Void {
        var from:Number = low(); var up:Number = from; var i:Number; var all:Array; for (i = 0; i < BARS; i++) if (rows[i] != undefined) { rows[i].scale(); if (num("PosX", i) >= 0) rows[i].put(v.x + v.width * num("PosX", i) / 1000, v.y + v.height * num("PosY", i) / 1000); else all = theirs(); }
        if (all == undefined) return; for (i = 0; i < BARS; i++) if (rows[i] != undefined && num("PosX", i) >= 0) all.push(rows[i].room()); var mid:Number = v.x + v.width / 2;
        for (i = 0; i < BARS; i++) if (rows[i] != undefined && !(num("PosX", i) >= 0)) { var r:SwlPadDeskRow = rows[i]; var w:Number = r.width_() * r.k; var h:Number = r.tall(); var x_:Number = mid; var y_:Number = lift(all, mid, up, w, h);
            for (var n:Number = 1; y_ - h < v.y + 36 && Math.ceil(n / 2) * (w + 4) + w / 2 < v.width / 2; n++) { x_ = mid + (n % 2 ? 1 : -1) * Math.ceil(n / 2) * (w + 4); y_ = lift(all, x_, from, w, h); } if (y_ - h < v.y + 36) { x_ = mid; y_ = up; } /* 36: below the compass. No room at all: as far up as it goes */
            r.put(x_, y_ - h / 2); all.push(r.room()); if (x_ == mid) up = r.y - h / 2 - 4; }
    }

    // ---- what SwlPadAction asks of its owner ----
    function wake():Void { awake = true; }
    function named(k:String):Array { for (var i:Number = 0; i < NAMES.length; i++) if (NAMES[i][0] == k) return NAMES[i]; return undefined; }
    function tag(id:Number):Object { return {icon:SwlPadDeskTags.pictures(id), name:SwlPadDeskTags.title(id), caption:SwlPadDeskTags.caption(id)}; }

    // ---- lines of the DLL ----
    function poll():Void { // one object for all questions, see SwlPadBar.poll
        if (busy > 0 && tick - busy < 90) return; if (line == undefined || busy > 0) { var o:XML = new XML(); var self:SwlPadDesk = this; line = o; o.onLoad = function(ok:Boolean) { if (o != self.line || SwlPadDesk.inst != self) return; self.busy = 0; if (ok) self.heard(o.firstChild.attributes); }; } busy = tick; line.load("SwlPad/state.xml");
    }
    function heard(a:Object):Void {
        if (a.k == undefined || a.k.length != 16) return; if (a.c != cfg && getTimer() > waits) { if (cfg != "") read(); cfg = a.c; } circle = a.a == "1"; if (!ready) return;
        var p:Number = parseInt(a.p, 10); if (p == 0) { if (tick - focusAt > 30) { focus = undefined; if (game.due == 0) game.changed(); } } else if (hits > 0 && p > hits) pressed(p % 64); hits = p; // 0: the DLL does not know yet whether somebody types
        var u:Number = parseInt(a.u, 10); if (uses != undefined && u > uses) { if (u > uses + 1 && a.v != undefined) { var v:Array = a.v.split(" "); for (var q:Number = Math.max(0, 4 - u + uses); q < 3; q++) if (parseInt(v[q], 10) > 0) use(parseInt(v[q], 10)); } use(parseInt(a.i, 10)); } uses = u; /* v: the three before i, oldest first, 0 for none. Two quick presses can come between two looks. An older DLL does not write it */ told(a.f);
    }
    function typing():Void { var p:String = Selection.getFocus(); var f:Boolean = false; if (p != undefined && p != null && p != "") { var t = eval(p); f = t != undefined && t["type"] == "input"; for (; f && t != undefined; t = t._parent) if (t._visible == false) f = false; if (f) SwlPadDeskGame.typed(p); } if (!f && !CharacterBase.IsInReticuleMode()) f = SwlPadDeskGame.keyed(); var s:String = f || page.asks ? "1" : "0"; if (s != focus) { focus = s; focusAt = tick; send("chatfocus", s); } } // as SwlPadLog.field: a text field of the game has the keyboard. Asked four times less often than there are frames, and at once when the keyboard goes to another field
    function pressed(n:Number):Void { for (var i:Number = 0; i < slots.length; i++) if (slots[i].at == n) { slots[i].push = 1; awake = true; } }
    function use(id:Number):Void { // an item or a tag: one press, one use
        var i:Number; if (id == 47) { small().sprint.key(); return; } if (id == 40 || id == 41) { acts.command(id); return; } if (id == 9 || (id > 42 && id < 47)) { own_(id); return; } if (id > 12 && id < 19) { Shortcut.UseShortcut(acts.spellBase + id - 13); return; } /* an ability the game has no key for, or one of the mouse buttons while there is a pointer: as a click on the game's bar */ if (id == 19) { message("The game has no key for this. You can give it one in the game's options"); return; } if (id == 20) { message("This is too far away"); return; } if (id > 20 && id < 27) { page.keys.mouse(id - 20); return; } if (id <= SwlPadDeskTarget.CLICK) { target.use(id); return; } if (id >= SwlPadDeskTags.TAGS) { id -= SwlPadDeskTags.TAGS; if (acts.builds.use(id)) return; tags.use(id); for (i = 0; i < slots.length; i++) if (slots[i].kind == "tag" && slots[i].id == id) acts.flash(slots[i]); return; }
        acts.scanBag(); var e:Object = acts.items["i" + id]; if (e == undefined) { message("There is none of these in your bags"); return; } e.inv.UseItem(e.pos); for (i = 0; i < slots.length; i++) if (slots[i].kind == "item" && slots[i].id == id) acts.flash(slots[i]);
    }

    // Sprint by itself and following are in the small UI, in a clip of its own, which is always there beside us. All clips share one space for class names
    static function small():Object { return _global.SwlPadSmall.inst; }
    function own_(id:Number):Void { var S:Object = small(); if (id == 9 || id == 45) { S.trail.slot(id == 45); id = 45; } else if (id < 45 && S.sprints(id == 43) != true) return; acts.command(id); awake = true; } // as in SwlPadOwn
    function lit(k:String):Boolean { var S:Object = small(); return k == "CMDSPRINT" ? S.sprinting() == true : S.trail.going == true; }

    // ---- the mouse. While the game aims the DLL tells of it (f), with a pointer of the game Flash does (SwlPadDeskRow) ----
    function told(f:String):Void {
        if (f == said) return; var a:Array = f == undefined ? [] : f.split(","); if (a.length != 8) { said = ""; if (live) { live = false; if (held) let(true); hover(true); } return; }
        said = f; for (var i:Number = 0; i < 8; i++) a[i] = parseInt(a[i], 10); var v:Object = Stage["visibleRect"]; live = true; x = v.x + v.width * a[0] / 10000; y = v.y + v.height * a[1] / 10000; var l:Boolean = lefts != undefined && a[3] != lefts && a[3] > 0; var r:Boolean = rights != undefined && a[4] != rights && a[4] > 0; lefts = a[3]; rights = a[4];
        if (l) press(v.x + v.width * a[6] / 10000, v.y + v.height * a[7] / 10000, false); else if (r) press(v.x + v.width * a[6] / 10000, v.y + v.height * a[7] / 10000, true); if (held && live) { move(x, y); if (a[2] != 1) let(false); } hover(false);
    }
    function under(px:Number, py:Number):Object { if (page.covers(px, py)) return undefined; for (var i:Number = BARS - 1; i >= 0; i--) { var s:Object = rows[i] == undefined ? undefined : rows[i].under(px, py); if (s != undefined) return s; } return undefined; }
    function pointed():Boolean { return way == 1 && (num("ViewButton") != 0 || num("ClassicMouse") != 0); } // is the pointer there without Alt?
    function free():Boolean { return page.open || num("Lock") == 0 || Key.isDown(Key.SHIFT); }
    function press(px:Number, py:Number, right:Boolean):Void {
        if (circle && !right) return; /* that click sets down the ability that waits for its place */ x = px; y = py; if (page.asks && (right || !page.keys.run || under(px, py) == undefined)) page.answer(""); /* one slot after the other: a click on a slot goes on there */
        if (arranging) return;
        var s:Object = under(px, py); if (s == undefined) { if (live && !right) target.click(px, py); return; } if (right) { if (free()) page.fill(s.at); return; } grab = {slot:s, x:px, y:py}; held = true;
    }
    function move(px:Number, py:Number):Void {
        x = px; y = py; if (grab == undefined) return; var dx:Number = px - grab.x; var dy:Number = py - grab.y;
        if (ghost == undefined && Math.abs(dx) + Math.abs(dy) > 8 && grab.slot.kind != "empty" && free()) { ghost = root.createEmptyMovieClip("ghost", 9); var S:Number = SwlPadAction.SIZE; SwlPadArt.box(ghost, -S / 2, -S / 2, S, S, 6, 0x0D1016, 70); if (grab.slot.path != "") { var pic:MovieClip = ghost.createEmptyMovieClip("pic", 2); acts.loader.loadClip(grab.slot.path, pic); pic._x = pic._y = -S / 2; pic._xscale = pic._yscale = S; } ghost._xscale = ghost._yscale = grab.slot.mc._parent._xscale; ghost._alpha = 80; } if (ghost != undefined) { ghost._x = px; ghost._y = py; }
    }
    function let(gone:Boolean):Void { // gone: the pointer went away while the button was down, so nothing is meant
        held = false; var g:Object = grab; grab = undefined; var drag:Boolean = ghost != undefined; if (drag) { ghost.removeMovieClip(); ghost = undefined; } if (g == undefined) return;
        if (gone) return; var t:Object = under(x, y); if (!drag) { if (t == g.slot) { if (page.open) page.fill(t.at); else click(t); } return; }
        if (t == g.slot) return; if (t != undefined) { swap(g.slot.at, t.at); } else if (g.slot.kind == "item" || g.slot.kind == "tag" || g.slot.kind == "set" || g.slot.kind == "key") fill(g.slot.at, "NONE"); // beside the hotbars: what is ours goes; an ability of the game stays
    }
    function store():Void { // where they stand now is the place of each: one that is moved does not make the others fall down
        var v:Object = Stage["visibleRect"]; for (var i:Number = 0; i < BARS; i++) if (rows[i] != undefined) { keep("PosX" + letter(i), (rows[i].x - v.x) / v.width); keep("PosY" + letter(i), (rows[i].y - v.y) / v.height); }
    }
    function keep(k:String, part:Number):Void { var s:String = String(Math.round(part * 10000) / 10); if (values[own(k)] != s) set(own(k), s); } // in thousandths of the screen, so that it stays there on another one
    function fill(n:Number, k:String):Void { change(place(n), k == "" ? "NONE" : k); }
    function swap(a:Number, b:Number):Void { var x_:String = act(a); fill(a, act(b)); fill(b, x_); }
    function click(s:Object):Void { // one click, one use. With a pointer of the game the abilities go the way of its own bar, as in SwlPadMouse
        if (s.kind == "empty") return; if (s.key == "HIDEGUI" && keyOf(s.at) == "") { message("Give this slot a key first: with the interface hidden there is nothing to click"); return; } s.push = 1; awake = true; if (s.kind == "spell" && !CharacterBase.IsInReticuleMode()) Shortcut.UseShortcut(s.pos); else send("act", s.key);
    }
    function arrange(v:Boolean):Void { arranging = v; hover(true); } // while things are moved about (SwlPadMove): nothing here is pointed at or used
    function dropped(e:Object):Void { // from the game's bags: what lies over one of our slots goes in there. Otherwise nothing is touched, and the game goes on with it
        var d:Object = e.data; if (d == undefined) d = _global.com.Utils.DragObject.GetCurrentDragObject(); if (d.type != "item" || d.inventory_id == undefined || !root._visible) return; var s:Object = under(_root._xmouse, _root._ymouse); if (s == undefined) return;
        var v:Object = acts.bag; var ID:Object = d.inventory_id; var a:Object = acts.quest.GetInventoryID(); var b:Object = acts.bag.GetInventoryID(); if (a.Equal(ID)) v = acts.quest; else if (!b.Equal(ID)) return; var it:Object = v.GetItemAt(d.inventory_slot); var id:Number = it.m_ACGItem.m_TemplateID0; d.DragHandled(); // it stays in the bag: this only says that somebody took care of it, or the game would ask whether to throw it away
        if (!(id > 0) || id >= SwlPadDeskTags.TAGS || !v["CanAddItemToShortcuts"](d.inventory_slot)) { message("The game does not let this one onto a hotbar"); return; } if (!free() && act(s.at) != "NONE") { message("The hotbars are locked. Hold Shift to replace what is there"); return; } fill(s.at, "ITEM" + id);
    }
    function hover(all:Boolean):Void { // a light line, and what it is
        var s:Object = (live || (root._visible && !CharacterBase.IsInReticuleMode())) && ghost == undefined && !arranging ? under(x, y) : undefined; if (s == over && !all) return; over = s; SwlPadArt.wipe(mark); if (tip != undefined) { tip.removeMovieClip(); tip = undefined; } if (s == undefined) return;
        var b:Object = s.back.getBounds(root); SwlPadArt.ring(mark, b.xMin, b.yMin, b.xMax - b.xMin, b.yMax - b.yMin, 4, 2, SwlPadArt.LINE, 80); if (s.kind == "empty") return; var k:String = keyOf(s.at); tip = root.createEmptyMovieClip("tip", 11); tip.steady = true; var t:TextField = SwlPadArt.text(tip, "t", 8, 3, 340, 13, "left", false, SwlPadArt.TEXT); t.text = acts.title(s.key) + (k == "" ? "" : "   " + pretty(k)); var w:Number = t.textWidth + 22; var ground:MovieClip = tip.createEmptyMovieClip("ground", -5); SwlPadArt.glass(ground, 0, 0, w, 26, 4, 92);
        var v:Object = Stage["visibleRect"]; var x_:Number = Math.max(v.x, Math.min(v.x + v.width - w, (b.xMin + b.xMax - w) / 2)); var r:SwlPadDeskRow = rows[Math.floor(s.at / WIDE)]; var y_:Number = beside(x_, b.yMin - 32, w, -1); if (isNaN(y_) || (r.lines > r.cols && r.lines > 2)) { // a column: at its side, not far away at its end
            var right:Number = r.x + r.width_() * r.k / 2 + 6; var side:Number = right + w > v.x + v.width ? right - 12 - r.width_() * r.k - w : right; var at:Number = (b.yMin + b.yMax) / 2 - 13; if (clear(side, at, w) == undefined) { x_ = side; y_ = at; } else if (isNaN(y_)) y_ = beside(x_, b.yMax + 6, w, 1); } if (isNaN(y_)) y_ = b.yMin - 32 < v.y ? b.yMax + 6 : b.yMin - 32; tip._x = x_; tip._y = y_;
    }
    function clear(px:Number, py:Number, w:Number):SwlPadDeskRow { for (var i:Number = 0; i < BARS; i++) { var r:SwlPadDeskRow = rows[i]; if (r != undefined && Math.abs(px + w / 2 - r.x) < w / 2 + r.width_() * r.k / 2 && Math.abs(py + 13 - r.y) < 13 + r.tall() / 2) return r; } return undefined; } // the hotbar in the way of a line there, 26 high
    function beside(px:Number, py:Number, w:Number, d:Number):Number { // the nearest height above (d -1) or below at which the line covers no hotbar; NaN: none on the screen
        var v:Object = Stage["visibleRect"]; for (var i:Number = 0; i <= BARS; i++) { if (py < v.y || py + 26 > v.y + v.height) return NaN; var r:SwlPadDeskRow = clear(px, py, w); if (r == undefined) return py; py = d < 0 ? r.y - r.tall() / 2 - 32 : r.y + r.tall() / 2 + 6; } return NaN;
    }

    // ---- every frame ----
    function frame():Void {
        if (again == tick) { again = undefined; read(); }
        if (SwlPadArt.fades.length > 0) SwlPadArt.fade_(); if (hidden != was) { was = hidden; if (was) { page.shut(); let(true); live = false; root._visible = false; give(); } else { root._visible = true; busy = 0; line = undefined; hits = uses = undefined; focus = undefined; said = ""; if (ready) { acts.alive(); acts.bagNews = true; awake = true; } } }
        if (was) return; tick++; if (tick % 2 == 0) poll(); if (!ready) { if (tick % 10 == 1 && cfg != "" && values["Settings.Mode"] != undefined) first(); return; } if (tick % 4 == 1) typing();
        if (!live && (tick & 1) && (held || over != undefined || !CharacterBase.IsInReticuleMode())) { var nx:Number = _root._xmouse; var ny:Number = _root._ymouse; if (nx != x || ny != y) { if (held) move(nx, ny); x = nx; y = ny; hover(false); } }
        cover(); page.frame(tick); game.frame(tick);
        if (tick % 30 == 2) { var v:Object = Stage["visibleRect"]; if (v.width != seenX || v.height != seenY) { if (SwlPadSizes.put(values)) sizes(); settle(); } if (acts.bagNews || tick % 240 == 2) { acts.count(tick % 240 == 2); awake = true; } } tags.frame(tick); target.frame(tick); talk.frame(tick); if (away.on_) away.frame(tick); work();
    }
    function work():Void { // the same few slots a frame, however many there are: six of them are looked at in turn, and only those in which something moves are drawn
        var all:Array = slots; if (awake) { awake = false; acts.faces(); lively = []; var now:Number = Utils.GetGameTime(); for (var i:Number = 0; i < all.length; i++) { var s:Object = all[i]; if (s.t1 > now || s.cooling || s.push > 0 || s.lit || s.glow > 0) lively.push(s); } }
        else if (tick % 3 == 0 && all.length) { if (turn >= all.length) turn = 0; acts.slots = all.slice(turn, turn + AT_ONCE); acts.faces(); acts.slots = all; turn += AT_ONCE; }
        if (lively.length) { acts.slots = lively; if (!acts.run(Utils.GetGameTime())) lively = []; acts.slots = all; }
    }
}
