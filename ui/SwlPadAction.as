// What stands in the slots of a hotbar and what they can do: pictures, words, counts, cooldowns, range. For any number of slots and any order of them; where they are, how they are lit and what is
// pressed is a matter of their owner: SwlPadBar with its crosses, SwlPadDesk with its rows. That one gives us: slots, awake and restyle (something moves; something looks different),
// wake(), and what only it knows: named(key) with [key, name, caption], lit(key) whether that command is on, tag(id) with {icon, name, caption} of a mount, pet or emote.
import com.GameInterface.Game.Shortcut;
import com.GameInterface.Game.ShortcutData;
import com.GameInterface.Game.Character;
import com.GameInterface.Inventory;
import com.GameInterface.InventoryItem;
import com.GameInterface.ProjectUtils;
import com.GameInterface.Utils;
import com.Utils.ID32;

class SwlPadAction {
    static var SIZE:Number = 42; static var POTION:Number = 9269472;
    var host:Object; var slots:Array; var spellBase:Number; var pocketBase:Number; var ultBase:Number; var loader:MovieClipLoader; var gadgets:Inventory; var bag:Inventory; var quest:Inventory; var character:Character; var me:ID32;
    var cds:Object; var items:Object; var potionIcon:ID32; var bagNews:Boolean; var signals:Array; var pockets:Object; var builds:SwlPadSetKey; var moving:Array; var next:Object; var at:Number; var hurry:Boolean; // moving: the slots in which something runs down or fades, see run(); next, at: the bags as they are being counted, and how far that is; hurry: they have just been counted

    function SwlPadAction(h:Object) { host = h; slots = h.slots; cds = {}; items = {}; pockets = {}; moving = []; hurry = false; bagNews = true; signals = []; builds = new SwlPadSetKey(this); }
    function first():Void { // where the places of the ability bar begin, and whose bags they are
        spellBase = ProjectUtils.GetUint32TweakValue("PlayerStartSlotSpells"); pocketBase = ProjectUtils.GetUint32TweakValue("PlayerStartSlotPocket");
        ultBase = _global.Enums.UltimateAbilityShortcutSlots.e_UltimateShortcutBarFirstSlot;
        loader = new MovieClipLoader(); belongings(true);
        potionIcon = com.GameInterface.Spell.GetSpellData(POTION).m_Icon; if (potionIcon == undefined) potionIcon = com.GameInterface.Spell.GetBuffData(POTION).m_Icon;
    }
    function hear(v:Boolean):Void { // what the game says of its ability bar
        if (v) { Shortcut.SignalCooldownTime.Connect(onCooldown, this); Shortcut.SignalShortcutEnabled.Connect(onEnabled, this); Shortcut.SignalShortcutRangeEnabled.Connect(onRange, this); Shortcut.SignalShortcutUsed.Connect(onUsed, this); }
        else { Shortcut.SignalCooldownTime.Disconnect(onCooldown, this); Shortcut.SignalShortcutEnabled.Disconnect(onEnabled, this); Shortcut.SignalShortcutRangeEnabled.Disconnect(onRange, this); Shortcut.SignalShortcutUsed.Disconnect(onUsed, this); }
    }

    // ---- the character's things ----
    function belongings(v:Boolean):Void { // the character's bags and slots, and what we want to hear of them
        var q:Number; pockets = {}; if (!v) { builds.stop();
            gadgets.SignalItemCooldown.Disconnect(onGadgetCd, this); gadgets.SignalItemCooldownRemoved.Disconnect(onGadgetCdEnd, this); bag.SignalItemCooldown.Disconnect(onBagCd, this); quest.SignalItemCooldown.Disconnect(onQuestCd, this);
            for (q = 0; q < signals.length; q++) signals[q].Disconnect(onBag, this); signals = []; return;
        }
        character = Character.GetClientCharacter(); me = Character.GetClientCharID();
        gadgets = new Inventory(new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, me.GetInstance()));
        bag = new Inventory(new ID32(_global.Enums.InvType.e_Type_GC_BackpackContainer, me.GetInstance())); quest = new Inventory(new ID32(_global.Enums.InvType.e_Type_GC_QuestContainer, me.GetInstance())); // mission items have a bag of their own
        gadgets.SignalItemCooldown.Connect(onGadgetCd, this); gadgets.SignalItemCooldownRemoved.Connect(onGadgetCdEnd, this); bag.SignalItemCooldown.Connect(onBagCd, this); quest.SignalItemCooldown.Connect(onQuestCd, this);
        potions(true); var news:Array = ["Added", "Removed", "Moved", "Changed", "Loaded", "StatChanged"]; for (q = 0; q < 2 * news.length; q++) { var sig:Object = (q < news.length ? bag : quest)["SignalItem" + news[q % news.length]]; if (sig != undefined) { signals.push(sig); sig.Connect(onBag, this); } }
    }
    function potions(v:Boolean):Void { if (v) { character.SignalPotionCooldown.Connect(onPotionCd, this); character.SignalEndPotionCooldown.Connect(onPotionCdEnd, this); } else { character.SignalPotionCooldown.Disconnect(onPotionCd, this); character.SignalEndPotionCooldown.Disconnect(onPotionCdEnd, this); } }
    function alive():Void { potions(false); character = Character.GetClientCharacter(); potions(true); } // the game may have made a new one

    // ---- a slot ----
    function make(p:MovieClip, n:Number, x:Number, y:Number):Object { // x, y: its middle. The owner puts a sign on its badge
        var m:MovieClip = SwlPadArt.clip(p, "s" + n); m._x = x - SIZE / 2; m._y = y - SIZE / 2; var S:Number = SIZE;
        var back:MovieClip = m.createEmptyMovieClip("back", 1); SwlPadArt.box(back, 0, 0, S, S, 6, 0x0D1016, 82); SwlPadArt.ring(back, .5, .5, S - 1, S - 1, 6, 1, 0xFFFFFF, 22);
        var art:MovieClip = m.createEmptyMovieClip("art", 2); var icon:MovieClip = art.createEmptyMovieClip("icon", 1);
        var dim:MovieClip = art.createEmptyMovieClip("dim", 2); SwlPadArt.box(dim, 0, 0, S, S, 0, 0x05070A, 62); dim._visible = false;
        var cd:MovieClip = art.createEmptyMovieClip("cd", 3); SwlPadArt.box(cd, 0, 0, S, S, 0, 0x05070A, 68); cd._visible = false;
        var fl:MovieClip = art.createEmptyMovieClip("flash", 4); SwlPadArt.box(fl, 0, 0, S, S, 0, 0xFFFFFF, 100); fl._alpha = 0;
        var mask:MovieClip = m.createEmptyMovieClip("mask", 3); SwlPadArt.box(mask, 0, 0, S, S, 6, 0xFFFFFF, 100); art.setMask(mask);
        var edge:MovieClip = m.createEmptyMovieClip("edge", 4); SwlPadArt.ring(edge, 0, 0, S, S, 6, 2, 0xC9D3E0, 80);
        var pick:MovieClip = m.createEmptyMovieClip("pick", 5); SwlPadArt.ring(pick, -3, -3, S + 6, S + 6, 8, 3, 0xFFD24A, 100); pick._visible = false;
        var badge:MovieClip = m.createEmptyMovieClip("badge", 6); badge._x = S - 5; badge._y = S - 5;
        var hit:MovieClip = m.createEmptyMovieClip("hit", 8); SwlPadArt.box(hit, 0, 0, S, S, 6, 0xBFE6FF, 35); SwlPadArt.ring(hit, -1, -1, S + 2, S + 2, 7, 3, 0xFFFFFF, 100); hit._visible = false; // the button was pressed, whatever the game makes of it
        var top:MovieClip = m.createEmptyMovieClip("top", 7);
        return {n:n, mc:m, x:x, y:y, icon:icon, art:art, dim:dim, cd:cd, flash:fl, back:back, edge:edge, pick:pick, badge:badge, hit:hit, push:0, left:m._x, top:m._y,
            name:SwlPadArt.text(top, "name", -4, 12, S + 8, 11, "center", true, 0xF4F7FC), time:new SwlPadEdge(top, "time", -4, 9, S + 8, 16, "center", true, 0xFFFFFF), count:new SwlPadEdge(top, "count", 2, -2, 36, 13, "left", true, 0xFFFFFF),
            key:"", kind:"", pos:-1, id:0, path:"", t0:0, t1:0, ena:true, range:true};
    }
    // What a binding shows: {kind, pos, id}
    static var PAUSE:Object = {CMDMARK:3, CMDPERF:10, CMDCOST:300, CMDSPRINT:2, CMDFOLLOW:2, FOLLOW:2}; // seconds until one of our commands can be used again (src/mapper.h, Pause); the last one measures so long
    static var FIRST:Number = 40; function command(id:Number):Void { // it has run: the slot rests
        var k:String = ["CMDMARK", "CMDPERF", "CMDCOST", "CMDSPRINT", "CMDSPRINT", "CMDFOLLOW", "CMDFOLLOW"][id - FIRST]; var too:String = k == "CMDFOLLOW" ? "FOLLOW" : k; cool(k, PAUSE[k]); if (too != k) cool(too, PAUSE[too]); // both ways to follow rest together
        for (var i:Number = 0; i < slots.length; i++) if (slots[i].key == k || slots[i].key == too) { flash(slots[i]); lamp(slots[i]); } // its light as well, at once
    }
    static var SWITCHES:Object = {CMDSPRINT:true, CMDFOLLOW:true, FOLLOW:true}; // commands that are on or off. On: the slot has a lit edge, also in a fight and while it rests
    function lamp(s:Object):Void {
        var v:Boolean = s.kind == "key" && SWITCHES[s.key] == true && host.lit(s.key) == true; if (v == (s.lamp == true)) return; s.lamp = v; if (!v) { s.shine.removeMovieClip(); s.shine = undefined; return; }
        s.shine = s.mc.createEmptyMovieClip("shine", 9); SwlPadArt.ring(s.shine, -1, -1, SIZE + 2, SIZE + 2, 7, 3, 0x7FE3FF, 100); SwlPadArt.ring(s.shine, 3, 3, SIZE - 6, SIZE - 6, 4, 2, 0x7FE3FF, 35);
    }
    function describe(key:String):Object {
        var ab:Object = {Q:0, MOUSE1:1, MOUSE2:3, E:5}; ab["1"] = 2; ab["2"] = 4;
        if (ab[key] != undefined) return {kind:"spell", pos:spellBase + ab[key]};
        if (key == "Z") return {kind:"spell", pos:ultBase};
        if (key == "C") return {kind:"gadget"};
        if (key == "TAB") return {kind:"potion"};
        if (key.length == 7 && key.substr(0, 6) == "SHIFT+" && "123".indexOf(key.charAt(6)) > -1) return {kind:"pocket", pos:pocketBase + Number(key.charAt(6)) - 1};
        if (key.substr(0, 4) == "ITEM") return {kind:"item", id:Number(key.substr(4))};
        if (key.substr(0, 3) == "TAG" && Number(key.substr(3)) > 0) return {kind:SwlPadSetKey.mine(Number(key.substr(3))) ? "set" : "tag", id:Number(key.substr(3))}; // a saved build; a mount, pet or emote
        if (key == "RECALL") return {kind:"key"}; return {kind:(key == "NONE" || key == "") ? "empty" : "key"};
    }
    // Live {icon, count, name} for a described binding
    function look(d:Object):Object {
        var r:Object = {}; var it:InventoryItem;
        if (d.kind == "spell" || d.kind == "pocket") {
            var s:ShortcutData = Shortcut.m_ShortcutList[d.pos]; if (s == undefined) return r;
            r.icon = s.m_Icon; r.name = s.m_Name;
            if (d.kind == "pocket") { it = pocket(s.m_InventoryId).GetItemAt(s.m_InventoryPos); if (it != undefined) { r.icon = it.m_Icon; r.name = it.m_Name; r.count = it.m_StackSize; } }
        } else if (d.kind == "gadget") { it = gadgets.GetItemAt(_global.Enums.ItemEquipLocation.e_Aegis_Talisman_1); if (it != undefined) { r.icon = it.m_Icon; r.name = it.m_Name; } }
        else if (d.kind == "potion") { r.icon = potionIcon; r.count = character.GetStat(_global.Enums.Stat.e_PotionCount); }
        else if (d.kind == "item") { var b:Object = items["i" + d.id]; if (b != undefined) { r.icon = b.item.m_Icon; r.name = b.item.m_Name; r.count = b.count; } else { r.name = "Item not in your bag"; r.count = 0; } }
        else if (d.kind == "set") return builds.look(d.id);
        else if (d.kind == "tag") { var g:Object = host.tag(d.id); r.icon = g.icon; r.name = g.name; r.caption = g.caption; }
        return r;
    }
    function pocket(id:ID32):Inventory { if (id.GetInstance() == me.GetInstance()) { var t:Number = id.GetType(); if (t == _global.Enums.InvType.e_Type_GC_BackpackContainer) return bag; if (t == _global.Enums.InvType.e_Type_GC_QuestContainer) return quest; } var n:String = id.GetType() + "_" + id.GetInstance(); var v:Inventory = pockets[n]; if (v == undefined) v = pockets[n] = new Inventory(id); return v; } // what a quick item points into: the two we listen to anyway, and one for each other bag, until the character is another one
    function title(key:String):String {
        var a:Array = host.named(key); var d:Object = describe(key); if (d.kind == "empty") return "Empty";
        var n:String = look(d).name; if (n == undefined || n == "") n = undefined;
        if (d.kind == "item" || d.kind == "set") return n;
        if (d.kind == "tag") return n == undefined ? "Mount, pet or emote" : n;
        var base:String = a == undefined ? "Key " + key : a[1]; return n == undefined || a == undefined ? base : base + ": " + n;
    }
    static function path(id:ID32):String { return id == undefined ? "" : Utils.CreateResourceString(id); }
    function setIcon(s:Object, p:String):Void { // s needs icon, art, path
        if (p == s.path) return; s.path = p; s.icon.removeMovieClip(); s.icon = s.art.createEmptyMovieClip("icon", 1);
        if (p != "") { loader.loadClip(p, s.icon); s.icon._xscale = s.icon._yscale = SIZE; }
    }
    function assign(s:Object, key:String):Void {
        if (s.key == key) return;
        bind(s, key); s.t0 = s.t1 = 0; s.ena = s.range = true; s.dim._visible = false; s.cooling = s.cd._visible = false; set_(s, "time", ""); host.wake();
        if (s.kind == "spell" || s.kind == "pocket") Shortcut.RefreshShortcuts(s.pos, 1); // have the game announce cooldown and range again
    }
    function bind(s:Object, key:String):Void { var d:Object = describe(key); var a:Array = host.named(key); s.key = key; s.kind = d.kind; s.pos = d.pos == undefined ? -1 : d.pos; s.id = d.id; s.caption = a == undefined ? (d.kind == "key" ? key : "") : a[2]; }
    function scanBag():Void { // stacks of the same item count together
        bagNews = false; next = undefined; items = {}; scan(bag); scan(quest);
    }
    function scan(v:Inventory):Void { var most:Number = v.GetMaxItems(); for (var i:Number = 0; i < most; i++) add(items, v, i); }
    static var PART:Number = 24; // places in the bags that are counted in one step
    function counts(slow:Boolean):Void { if (!bagNews && !slow) return; for (var j:Number = 0; j < slots.length; j++) if (slots[j].kind == "item") { bagNews = false; next = {}; at = 0; return; } } // as count(), but a part in each step: full bags at once are the longest single thing of the hotbar
    function counting():Void {
        if (bagNews) { next = undefined; return; } // something changed meanwhile: begun anew with the next look, until then the old numbers stay
        var a:Number = bag.GetMaxItems(); var all:Number = a + quest.GetMaxItems(); for (var i:Number = 0; i < PART && at < all; i++) { if (at < a) add(next, bag, at); else add(next, quest, at - a); at++; } if (at < all) return; items = next; next = undefined; hurry = true;
    }
    function add(o:Object, v:Inventory, i:Number):Void {
            var it:InventoryItem = v.GetItemAt(i); if (it == undefined || !v["CanAddItemToShortcuts"](i)) return;
            var id:Number = it.m_ACGItem.m_TemplateID0; if (!(id > 0) || id >= 1073741824) return;
            var e:Object = o["i" + id]; if (e == undefined) o["i" + id] = {id:id, item:it, inv:v, pos:i, count:it.m_StackSize > 0 ? it.m_StackSize : 1}; else e.count += it.m_StackSize > 0 ? it.m_StackSize : 1;
    }
    static function shade(s:Object):Void { s.dim._visible = !(s.ena && s.range); }
    function onBag():Void { bagNews = true; }
    static function set_(s:Object, field:String, v:String):Void { if (s["is" + field] === v) return; s["is" + field] = v; s[field].text = v; } // setting a text costs, even the same one
    function flash(s:Object):Void { s.flash._alpha = s.glow = 70; host.awake = true; }
    function onCooldown(pos:Number, a:Number, b:Number, flags:Number):Void { host.awake = true; for (var i:Number = 0; i < slots.length; i++) { var s:Object = slots[i]; if (s.pos != pos) continue; if (flags > 0 && b > a) { s.t0 = a; s.t1 = b; } else if (flags == 0 && b <= a) s.t0 = s.t1 = 0; } } // these four come many times a second in a fight, so nothing is made here, no function either. The same ability may sit in two slots
    function onEnabled(pos:Number, v:Boolean):Void { for (var i:Number = 0; i < slots.length; i++) { var s:Object = slots[i]; if (s.pos == pos && s.ena !== v) { s.ena = v; shade(s); } } }
    function onRange(pos:Number, v:Boolean):Void { for (var i:Number = 0; i < slots.length; i++) { var s:Object = slots[i]; if (s.pos == pos && s.range !== v) { s.range = v; shade(s); } } }
    function onUsed(pos:Number):Void { host.awake = true; for (var i:Number = 0; i < slots.length; i++) if (slots[i].pos == pos) slots[i].flash._alpha = slots[i].glow = 70; }
    function cool(k:String, sec:Number):Void { var n:Number = Utils.GetGameTime(); cds[k] = {a:n, b:n + sec}; host.awake = true; for (var i:Number = 0; i < slots.length; i++) cooled(slots[i]); } // seen in the next step, not when the turn of the slot comes
    function onGadgetCd(inv:ID32, pos:Number, sec:Number):Void { if (pos == _global.Enums.ItemEquipLocation.e_Aegis_Talisman_1) cool("gadget", sec); }
    function onGadgetCdEnd(inv:ID32, pos:Number):Void { if (pos == _global.Enums.ItemEquipLocation.e_Aegis_Talisman_1) cool("gadget", 0); }
    function onQuestCd(inv:ID32, pos:Number, sec:Number):Void { var id:Number = quest.GetItemAt(pos).m_ACGItem.m_TemplateID0; if (id > 0) cool("i" + id, sec); }
    function onBagCd(inv:ID32, pos:Number, sec:Number):Void { var id:Number = bag.GetItemAt(pos).m_ACGItem.m_TemplateID0; if (id > 0) cool("i" + id, sec); }
    function onPotionCd(sec:Number):Void { if (sec > 0) cool("potion", sec); }
    function onPotionCdEnd():Void { cool("potion", 0); }
    function face(s:Object):Object { // picture, number and word of a slot. true in its "news": it looks different now
        var l:Object = look(s); if (s.kind == "tag" || s.kind == "set") s.caption = l.caption; var c:Object = l.icon; if (c == undefined ? s.path != "" : c.m_Type == undefined || c.m_Type !== s.itype || c.m_Instance !== s.inst || s.path !== s.ipath) { setIcon(s, path(l.icon)); s.itype = c.m_Type; s.inst = c.m_Instance; s.ipath = s.path; } // the name of the file is only asked for when it is another picture. The names may arrive after the bindings
        set_(s, "count", l.count == undefined || (l.count == 1 && s.kind != "potion") ? "" : String(l.count)); var cap:String = (s.path == "" || s.kind == "set") && s.caption != undefined ? s.caption : ""; if (s.isname !== cap) { set_(s, "name", cap); l.news = true; var nk:Number = Math.min(1, 35 / Math.max(1, s.name.textWidth)); s.name._xscale = 100 * nk; s.name._x = (SIZE - (SIZE + 8) * nk) / 2; }
        band(s, l); if (s.kind == "set") s.dim._visible = l.off == true; if (s.kind == "item" || s.kind == "potion") s.dim._visible = !(l.count > 0); var full:Boolean = s.path != "" || (cap != "" && s.kind != "pocket"); /* an empty quick item is an empty slot that says what it is */ if (full != s.filled) { s.filled = full; l.news = true; } return l;
    }

    static function band(s:Object, l:Object):Void { // a build has its name above its picture, and a line below while you wear it: builds may have the same picture
        var w:String = s.kind != "set" ? "" : (s.path == "" ? "a" : "b") + (l.worn == true); if (s.band === w || s.band == undefined && w == "") return; s.band = w; s.strip.removeMovieClip(); s.name._y = w.charAt(0) == "b" ? -1 : 12; if (w == "") return;
        s.strip = s.art.createEmptyMovieClip("strip", 5); if (w.charAt(0) == "b") SwlPadArt.box(s.strip, 0, 0, SIZE, 14, 0, 0x05070A, 78); if (l.worn == true) SwlPadArt.box(s.strip, 0, SIZE - 5, SIZE, 5, 0, 0xFFD24A, 100);
    }

    // ---- all of them ----
    function count(slow:Boolean):Void { if (!bagNews && !slow) return; for (var j:Number = 0; j < slots.length; j++) if (slots[j].kind == "item") { scanBag(); return; } } // slow: for whatever the game does not announce
    static var TURNS:Number = 15;
    function faces(k:Number):Void { // all, or only those whose turn is k, of TURNS. So each is looked at four times a second, but never all in one step
        if (next != undefined && k != undefined) counting(); if (!(k > 0)) builds.frame(); var i:Number; if (hurry) { hurry = false; for (i = 0; i < slots.length; i++) if (slots[i].kind == "item" || slots[i].kind == "pocket") show(slots[i]); }
        for (i = k > 0 ? k : 0; i < slots.length; i += k == undefined ? 1 : TURNS) show(slots[i]);
    }
    function show(s:Object):Void { if (face(s).news) host.wake(); lamp(s); cooled(s); }
    function cooled(s:Object):Void { // a cooldown that the game tells of things, not of places
            var c:Object = s.kind == "gadget" ? cds.gadget : s.kind == "potion" ? cds.potion : s.kind == "item" ? cds["i" + s.id] : s.kind == "key" && PAUSE[s.key] != undefined ? cds[s.key] : s.kind == "set" ? cds[s.id == SwlPadSetKey.SAVE ? "save" : "set"] : undefined; if (c != undefined && s.t1 != c.b) { s.t0 = c.a; s.t1 = c.b; host.awake = true; }
    }
    function run(now:Number, all:Boolean):Boolean { // cooldowns, a press, a flash; true while one of them goes on. all: true looks at every slot and remembers those in which something goes on, false goes on with these, which is enough until the next news; left out: every slot, and nothing is remembered
        var more:Boolean = false; var L:Array = all === false ? moving : slots; var M:Number = 0; for (var i:Number = 0; i < L.length; i++) {
            var s:Object = L[i]; var left:Number = s.t1 - now;
            if (left > 0) {
                more = true; var f:Number = Math.round(200 * left / (s.t1 - s.t0)) / 2; if (f > 100) f = 100; if (!s.cooling) { s.cooling = s.cd._visible = true; s.name._visible = s.path != "" || s.t1 - s.t0 < 1.6; /* a word would lie under the number */ } if (f != s.part) s.cd._yscale = s.part = f; // steps of a fifth of a pixel
                set_(s, "time", (s.t1 - s.t0 < 1.6) ? "" : (left >= 60) ? Math.ceil(left / 60) + "m" : (left >= 10) ? String(Math.ceil(left)) : String(Math.ceil(left * 10) / 10));
            } else if (s.cooling) { s.cooling = s.cd._visible = false; s.name._visible = true; set_(s, "time", ""); }
            if (s.push > 0 || s.lit) { more = true; if (!(s.push > 0)) host.restyle = true; s.lit = s.hit._visible = s.push > 0; s.hit._alpha = 100 * s.push; var k:Number = 1 - .2 * s.push; s.mc._xscale = s.mc._yscale = 100 * k; s.mc._x = s.left + SIZE * (1 - k) / 2; s.mc._y = s.top + SIZE * (1 - k) / 2; if (s.push > 0) { s.mc._visible = true; s.push = Math.max(0, s.push - .06); } }
            if (s.glow > 0) { more = true; s.flash._alpha = s.glow = s.glow < 8 ? 0 : s.glow - 7; }
            if (all != undefined && (left > 0 || s.push > 0 || s.lit || s.glow > 0)) moving[M++] = s;
        }
        if (all != undefined) moving.length = M; return more;
    }
}
