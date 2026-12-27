// Character screen: what you wear and the bag items that fit each slot. The Stats and Sets pages are SwlPadGearStats and SwlPadGearSets.
import com.GameInterface.Game.Character;
import com.Utils.ID32;
class SwlPadGear {
    static var W:Number = 680; static var H:Number = 500; static var RH:Number = 36; static var LW:Number = 306; static var TABS:Array = ["Equipment", "Stats", "Sets"];
    // enum name, our label, the game's hint for an empty slot (GenericGUI). The game's own sheet shows these ten; it leaves the auxiliary weapon out too.
    static var PLACES:Array = [["e_Wear_First_WeaponSlot", "Primary weapon", ""], ["e_Wear_Second_WeaponSlot", "Secondary weapon", ""], ["e_Aegis_Talisman_1", "Gadget", "Gadget_shorttext"], ["e_Chakra_7", "Head talisman", "AstralChakra_shorttext"],
        ["e_Chakra_4", "Major talisman 1", "HeartChakra_shorttext"], ["e_Chakra_5", "Major talisman 2", "CreationChakra_shorttext"], ["e_Chakra_6", "Major talisman 3", "ProphecyChakra_shorttext"],
        ["e_Chakra_1", "Minor talisman 1", "BodyChakra_shorttext"], ["e_Chakra_2", "Minor talisman 2", "InstinctChakra_shorttext"], ["e_Chakra_3", "Minor talisman 3", "MightChakra_shorttext"]];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var page:Number; var tabs:Array; var body:MovieClip; var rows:Array; var slots:Array; var sel:Number; var inside:Boolean; var list:SwlPadList; var stats:SwlPadGearStats; var sets:SwlPadGearSets;
    var who:TextField; var room:TextField; var info:SwlPadHint; var help:SwlPadHint; var gauge:TextField; var cut:Object; var said:String; var sure:String; var wait:Object; var acted:Number; var tip:Object; var tipKey:String; var still:Number; var pow:Object; var todo:Array; var told:Boolean;

    function SwlPadGear(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; page = 0; sel = 0; inside = false; tabs = []; rows = []; slots = []; cut = {}; pow = {}; todo = []; said = sure = tipKey = ""; still = 0; acted = -1000; told = false; mc._visible = false;
        SwlPadArt.panel(mc, W, H, "Character"); who = SwlPadArt.text(mc, "who", W - 422, 16, 400, 12, "right", false, 0x8FA3BD); gauge = SwlPadArt.text(mc, "gauge", 20, 20, 600, 13, "left", false, 0); gauge._visible = false;
        for (var i:Number = 0; i < 3; i++) tabs.push(SwlPadArt.tab(mc, "tab" + i, 20 + i * 110, 44, 105, TABS[i]));
        body = SwlPadArt.clip(mc, "wear");
        for (var r:Number = 0; r < PLACES.length; r++) {
            var l:MovieClip = SwlPadArt.clip(body, "slot" + r); l._x = 20; l._y = 78 + r * RH; SwlPadArt.box(l, 0, 0, LW, RH - 3, 6, 0x1A212D, 70); var hot:MovieClip = SwlPadArt.clip(l, "hot"); SwlPadArt.box(hot, 0, 0, LW, RH - 3, 6, 0x27415F, 100); var pick:MovieClip = SwlPadArt.clip(l, "pick"); SwlPadArt.ring(pick, 0, 0, LW, RH - 3, 6, 2, 0xFFD24A, 100);
            var ic:MovieClip = SwlPadArt.clip(l, "ic"); ic._x = 4; ic._y = 2; ic._xscale = ic._yscale = 29 / SwlPadBar.SIZE * 100; SwlPadArt.box(ic, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, 0x0D1016, 80);
            var art:MovieClip = SwlPadArt.clip(ic, "art"); rows.push({mc:l, hot:hot, pick:pick, art:art, edge:SwlPadArt.clip(ic, "edge"), pips:SwlPadArt.clip(ic, "pips"), icon:undefined, path:"", look:"", label:SwlPadArt.text(l, "label", 40, 0, 190, 10, "left", false, 0x8FA3BD),
                name:SwlPadArt.text(l, "n", 40, 12, 212, 13, "left", false, 0xE6EDF7), level:SwlPadArt.text(l, "lv", LW - 66, 0, 60, 10, "right", false, 0x8FA3BD), power:SwlPadArt.text(l, "p", LW - 56, 12, 50, 13, "right", false, 0xFFD98A)});
        }
        room = SwlPadArt.text(body, "room", 346, 78, W - 370, 13, "left", true, 0xB4C2D6); list = new SwlPadList(body, "fits", b, 340, 104, W - 370, 11, 30, 92);
        stats = new SwlPadGearStats(SwlPadArt.clip(mc, "stats"), this); sets = new SwlPadGearSets(SwlPadArt.clip(mc, "sets"), this);
        info = new SwlPadHint(mc, "info", 24, 444, W - 48, 13, "left", false, 0xFFD98A); help = new SwlPadHint(mc, "help", 14, H - 30, W - 28, 12, "center", false, 0x9FB2CC);
    }
    function show(v:Boolean):Void {
        if (v == open) return; open = v; mc._visible = v; hideTip(); said = sure = ""; wait = undefined; todo = []; pow = {}; sets.listen(false); watchDialogs(v); if (!v) return;
        SwlPadArt.place(mc, W, H); mc._x = Stage["visibleRect"].x + 24; // on the left, so the game's two tooltips fit beside it
        slots = places(); inside = false; list.sel = 0; turn(0); if (!told) { told = true; report(); }
    }
    function stop():Void { hideTip(); sets.listen(false); watchDialogs(false); }
    function turn(n:Number):Void { page = n; inside = false; said = sure = ""; wait = undefined; body._visible = n == 0; stats.mc._visible = n == 1; sets.mc._visible = n == 2; sets.listen(n == 2); if (n == 1) stats.enter(); if (n == 2) sets.enter(); redraw(); }
    // If the game asks something because of what we just did, its window needs the pad: get out of the way.
    function watchDialogs(v:Boolean):Void { var s:Object = _global.com.GameInterface.DialogIF.SignalShowDialog; if (s == undefined) return; s.Disconnect(onDialog, this); if (v) s.Connect(onDialog, this); }
    function onDialog():Void { if (!open || host.tick - acted > 90) return; host.showScreen(0); SwlPadCfg.tap("NONE"); }

    // ---- facts about items ----
    static function ldb(cat:String, token, other:String):String { var t:String = _global.com.Utils.LDBFormat.LDBGetText(cat, token); t = SwlPadQuestData.plain(t); return t == "" ? other : t; }
    static function places():Array { var E:Object = _global.Enums.ItemEquipLocation; var out:Array = []; for (var i:Number = 0; i < PLACES.length; i++) { var p:Array = PLACES[i]; if (E[p[0]] != undefined) out.push({pos:E[p[0]], label:p[1], hint:p[2] == "" ? "" : ldb("GenericGUI", p[2], ""), direct:i < 3}); } return out; }
    // The rule the game's sheet uses to light up slots: the item's own position, and any primary weapon also fits the second slot.
    static function fits(it:Object, pos:Number):Boolean { var E:Object = _global.Enums.ItemEquipLocation; var d:Number = it.m_DefaultPosition; return d != undefined && (d == pos || (d == E.e_Wear_First_WeaponSlot && pos == E.e_Wear_Second_WeaponSlot)); }
    static function sig(it:Object):String { return it == undefined ? "" : [it.m_Name, it.m_Rank, it.m_Rarity, it.m_Pips, it.m_XP, it.m_GlyphRank, it.m_SignetRank, it.m_ACGItem.m_TemplateID0].join("|"); }
    static function colour(it:Object):Number { return SwlPadBag["rarity"](it); }
    static function num(n:Number):Number { return n > 0 ? n : 0; }
    static function wear(it:Object):Number { return !(it.m_MaxDurability > 0) ? 0 : it.IsBroken() ? 2 : it.IsBreaking() ? 1 : 0; }
    function worn(i:Number):Object { return slots[i] == undefined ? undefined : host.gadgets.GetItemAt(slots[i].pos); }
    function short(s:String, w:Number):String { // cut to fit, with dots
        if (s == undefined) return ""; var k:String = w + s; if (cut[k] != undefined) return cut[k]; var t:String = s; gauge.text = t;
        while (gauge.textWidth > w && t.length > 1) { t = t.substr(0, t.length - 1); gauge.text = t + "..."; } cut[k] = t == s ? s : t + "..."; return cut[k];
    }
    // Item power as the tooltip adds it up: item, glyph and signet. Worked out a few per frame, because every one builds a whole tooltip.
    function power(bag:Boolean, pos:Number, it:Object):Number { if (it == undefined) return 0; var k:String = (bag ? "b" : "w") + pos + sig(it); if (pow[k] == undefined) { pow[k] = 0; todo.push({k:k, bag:bag, pos:pos}); } return pow[k]; }
    function work():Void {
        if (!todo.length) return; var P:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider; if (P == undefined) { todo = []; return; }
        for (var i:Number = 0; i < 2 && todo.length; i++) {
            var t:Object = todo.shift(); var inv:Object = t.bag ? host.bag : host.gadgets; if ((t.bag ? "b" : "w") + t.pos + sig(inv.GetItemAt(t.pos)) != t.k) continue; // moved in the meantime
            var d:Object = P.GetInventoryItemTooltip(inv.GetInventoryID(), t.pos); pow[t.k] = num(d.m_GearScore) + (d.m_EmptyPrefix ? 0 : num(d.m_PrefixData.m_GearScore)) + (d.m_EmptySuffix ? 0 : num(d.m_SuffixData.m_GearScore));
        }
        if (!todo.length) redraw();
    }

    // ---- buttons ----
    function press(b:Number):Void {
        var asked:String = sure; sure = ""; said = "";
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn((page + (b == SwlPadMenu.L1 ? 2 : 1)) % 3); return; }
        if (page == 1) stats.press(b); else if (page == 2) sets.press(b, asked);
        else if (inside) {
            if (b == SwlPadMenu.SQUARE || b == SwlPadMenu.LEFT) inside = false; else if (b == SwlPadMenu.CROSS) equip(asked); else list.move(b);
        } else if (slots.length) {
            var n:Number = slots.length; if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN) { sel = (sel + (b == SwlPadMenu.UP ? n - 1 : 1)) % n; list.sel = list.top = 0; list.items = []; }
            else if (b == SwlPadMenu.CROSS || b == SwlPadMenu.RIGHT) { if (list.items.length) inside = true; else said = "Nothing in your bag fits here."; }
            else if (b == SwlPadMenu.TRIANGLE) takeOff();
        }
        redraw();
    }
    function begin():Void { acted = host.tick; wait = {pos:slots[sel].pos, was:sig(worn(sel)), end:host.tick + 60}; said = "..."; }
    function equip(asked:String):Void {
        if (wait != undefined) { said = "..."; return; } // the server has not answered yet; a second press would swap it back
        var s:Object = slots[sel]; var pos:Number = list.current().id; var it:Object = pos == undefined ? undefined : host.bag.GetItemAt(pos); if (it == undefined || !fits(it, s.pos)) return;
        var key:String = pos + sig(it); if (!it.m_IsBoundToPlayer && asked != key) { sure = key; said = binding(pos) + "Cross again: equip it, which may bind it to you."; return; }
        begin(); // before the call: the game may answer, or ask, at once
        if (s.direct) SwlPadBar.say("gear: AddItem to " + s.pos + " gave " + host.gadgets.AddItem(host.bag.GetInventoryID(), pos, s.pos)); else host.bag.UseItem(pos); // the same split as the game's sheet: these slots are named, talismans find their own
    }
    function takeOff():Void {
        if (wait != undefined) { said = "..."; return; } var s:Object = slots[sel]; if (worn(sel) == undefined) { said = "This slot is empty."; return; } var free:Number = host.bag["GetFirstFreeItemSlot"](); if (!(free >= 0)) { said = "Your bag is full."; return; }
        begin(); if (s.pos == _global.Enums.ItemEquipLocation.e_Aegis_Talisman_1) host.bag.AddItem(host.gadgets.GetInventoryID(), s.pos, free); else host.gadgets.UseItem(s.pos); // using a worn item takes it off, but using a gadget would fire it
    }
    function binding(pos:Number):String { var d:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider.GetInventoryItemTooltip(host.bag.GetInventoryID(), pos); var t:String = SwlPadQuestData.plain(d.m_ItemBindingDesc); return t == "" ? "" : t + ". "; }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; for (var t:Number = 0; t < 3; t++) SwlPadArt.lit(tabs[t], t == page);
        var c:Object = Character.GetClientCharacter(); var S:Object = _global.Enums.Stat; var nick:String = c.GetName(); who.text = (nick == undefined ? "" : nick + "     ") + "Level " + num(c.GetStat(S.e_Level, 2)) + "     Item power " + num(c.GetStat(S.e_ZebraFactor, 2));
        if (page == 0) drawWear(); else if (page == 1) stats.redraw(); else sets.redraw();
        var k:String = page != 0 ? "" : inside ? "b" + list.current().id + sig(host.bag.GetItemAt(list.current().id)) : "w" + sel + sig(worn(sel)); if (k != tipKey) { tipKey = k; hideTip(); still = 0; }
    }
    function drawWear():Void {
        if (wait != undefined) { var now:String = sig(host.gadgets.GetItemAt(wait.pos)); if (now != wait.was) { said = now == "" ? "Taken off." : "Equipped."; wait = undefined; } else if (host.tick > wait.end) { said = "Nothing changed. The game may refuse this, for example in combat."; wait = undefined; } }
        gather(); var it:Object;
        for (var r:Number = 0; r < rows.length; r++) {
            var l:Object = rows[r]; var s:Object = slots[r]; l.mc._visible = s != undefined; if (s == undefined) continue; it = worn(r); l.hot._visible = r == sel; l.pick._visible = r == sel && !inside; var w:Number = it == undefined ? 0 : wear(it);
            host.setIcon(l, it == undefined ? "" : SwlPadBar.path(it.m_Icon)); l.label.text = s.label + (w == 2 ? " - BROKEN" : w == 1 ? " - nearly broken" : ""); l.label.textColor = w == 2 ? 0xFF7A6B : w == 1 ? 0xFFB347 : 0x8FA3BD;
            l.name.text = it == undefined ? "Empty" : short(it.m_Name, 204); l.name.textColor = it == undefined ? 0x76839A : colour(it); l.level.text = it.m_Rank > 1 ? "Level " + it.m_Rank : ""; var p:Number = power(false, s.pos, it); l.power.text = p ? String(p) : "";
            var look:String = it == undefined ? "" : colour(it) + "/" + num(it.m_Pips); if (look != l.look) { l.look = look; l.edge.clear(); l.pips.clear(); if (it != undefined) { SwlPadArt.ring(l.edge, 0, 0, SwlPadBar.SIZE, SwlPadBar.SIZE, 5, 2, colour(it), 90); dots(l.pips, num(it.m_Pips)); } }
        }
        it = inside ? host.bag.GetItemAt(list.current().id) : worn(sel); var place:Object = slots[sel]; info.text = said != "" ? said : it != undefined ? about(it) : place.hint;
        info.textColor = said != "" ? 0xFFD98A : 0xB4C2D6;
        help.text = inside ? "Cross: equip     Square: back to the slots     L1 / R1: page     Circle: close" : (list.items.length ? "Cross: choose from your bag     " : "") + (worn(sel) != undefined ? "Triangle: take off     " : "") + "L1 / R1: page     Circle: close";
    }
    static function about(it:Object):String {
        var a:Array = []; if (it.m_Rank > 0) a.push("Level " + it.m_Rank); if (it.m_Pips > 0) a.push(it.m_Pips + (it.m_Pips == 1 ? " pip" : " pips")); if (it.m_GlyphRank > 0) a.push("Glyph level " + it.m_GlyphRank); if (it.m_SignetRank > 0) a.push("Signet level " + it.m_SignetRank);
        var w:Number = wear(it); if (w) a.push((w == 2 ? "Broken" : "Nearly broken") + ": " + it.m_Durability + " / " + it.m_MaxDurability); return a.join("     ");
    }
    static function dots(m:MovieClip, n:Number):Void { if (n > 5) n = 5; var S:Number = SwlPadBar.SIZE; if (n > 0) SwlPadArt.box(m, S / 2 - n * 4.5 - 2, S - 11, n * 9 + 4, 10, 5, 0x0A0C10, 85); for (var i:Number = 0; i < n; i++) SwlPadArt.box(m, S / 2 - n * 4.5 + i * 9 + 1.5, S - 9, 6, 6, 3, 0xFFFFFF, 95); }
    function gather():Void { // best first: rarity, then level, then pips
        var s:Object = slots[sel]; var out:Array = []; var mine:Number = power(false, s.pos, worn(sel)); var n:Number = host.bag.GetMaxItems();
        for (var i:Number = 0; i < n; i++) {
            var it:Object = host.bag.GetItemAt(i); if (it == undefined || !fits(it, s.pos)) continue; var p:Number = power(true, i, it); var d:Number = p - mine;
            out.push({id:i, name:short(it.m_Name, 150), icon:SwlPadBar.path(it.m_Icon), colour:colour(it), order:num(it.m_Rarity) * 100000 + num(it.m_Rank) * 100 + num(it.m_Pips), value:!p ? "" : p + (mine && d ? (d > 0 ? "  +" : "  ") + d : "")});
        }
        out.sort(function(a:Object, b:Object):Number { return a.order != b.order ? b.order - a.order : a.name < b.name ? -1 : a.name > b.name ? 1 : a.id - b.id; });
        list.set(out); if (!out.length) inside = false; if (!inside) for (var r:Number = 0; r < list.lines.length; r++) list.lines[r].hot._visible = false;
        room.text = s == undefined ? "" : out.length ? s.label + ": " + out.length + " in your bag" : "Nothing in your bag fits here";
    }

    // The game's own tooltip; for a bag item with the worn one beside it, each showing the differences.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || slots[sel] == undefined) return;
        var pos:Number = inside ? list.current().id : slots[sel].pos; var inv:Object = inside ? host.bag : host.gadgets; if (inv.GetItemAt(pos) == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(inv.GetInventoryID(), pos); if (d == undefined) return; var other:Array = [];
        if (inside && worn(sel) != undefined) { var e:Object = T.TooltipDataProvider.GetInventoryItemTooltipCompareInventoryItem(new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, 0), slots[sel].pos, host.bag.GetInventoryID(), pos); if (e != undefined) { e.m_IsEquipped = true; other.push(e); } }
        tip = T.TooltipManager.GetInstance().ShowTooltip(mc, T.TooltipInterface.e_OrientationHorizontal, 0, d, other);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void { still++; work(); if (still == 9 && page == 0) showTip(); if (host.tick % 12 == 0) redraw(); }
    function report():Void { // one look at the real values in ClientLog.txt, since the tests only have stand-ins
        var a:Array = []; for (var i:Number = 0; i < slots.length; i++) { var it:Object = worn(i); a.push(slots[i].pos + (it == undefined ? " empty" : " fits " + it.m_DefaultPosition + " level " + it.m_Rank + " pips " + it.m_Pips + " rarity " + it.m_Rarity + " bound " + it.m_IsBoundToPlayer + " wear " + it.m_Durability + "/" + it.m_MaxDurability)); } SwlPadBar.say("gear: " + a.join("; "));
    }
}
