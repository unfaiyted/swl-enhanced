// Character screen: what you wear, in the places where you wear it, and the bag items that fit each. SwlPadGearFigure draws the first page; the other two are SwlPadGearStats and SwlPadBuilds.
import com.GameInterface.Game.Character;
import com.GameInterface.LoreBase;
import com.GameInterface.DistributedValue;
import com.Utils.ID32;
class SwlPadGear {
    static var W:Number = 582; static var H:Number = 654; static var TABS:Array = ["Equipment", "All stats", "Builds"]; static var FITS:Number = 1; static var MENU:Number = 2; static var TITLES:Number = 3; // what the left side shows instead of the values
    // enum name, our label, the game's hint for an empty slot (GenericGUI). The game's own sheet shows these ten; it leaves the auxiliary weapon out too.
    static var PLACES:Array = [["e_Wear_First_WeaponSlot", "Primary weapon", ""], ["e_Wear_Second_WeaponSlot", "Secondary weapon", ""], ["e_Aegis_Talisman_1", "Gadget", "Gadget_shorttext"], ["e_Chakra_7", "Head", "AstralChakra_shorttext"],
        ["e_Chakra_4", "Finger", "HeartChakra_shorttext"], ["e_Chakra_5", "Neck", "CreationChakra_shorttext"], ["e_Chakra_6", "Wrist", "ProphecyChakra_shorttext"],
        ["e_Chakra_1", "Luck", "BodyChakra_shorttext"], ["e_Chakra_2", "Waist", "InstinctChakra_shorttext"], ["e_Chakra_3", "Occult", "MightChakra_shorttext"]];
    static var ABOUT:Array = ["Make an item better, in the game's own window.", "Try on and change clothes, in the game's own window.", "Your sprints, mounts and pets.", "Everything your character can act out.", "Abilities and passives of your weapons.", "The title others see below your name."];
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var page:Number; var tabs:Array; var body:MovieClip; var slots:Array; var sel:Number; var mode:Number; var list:SwlPadList; var more:SwlPadList; var figure:SwlPadGearFigure; var stats:SwlPadGearStats; var sets:SwlPadBuilds;
    var foot:MovieClip; var name:TextField; var worth:TextField; var info:SwlPadHint; var help:SwlPadHint; var ask:SwlPadAsk; var edge:MovieClip; var said:String; var bad:Boolean; var calm:Boolean; var wait:Object; var acted:Number; var tip:Object; var tipKey:String; var still:Number; var pow:Object; var todo:Array; var told:Boolean; static var sending:Number;

    function SwlPadGear(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; page = 0; sel = 3; mode = 0; tabs = []; slots = []; pow = {}; todo = []; said = ""; still = 0; acted = -1000; told = bad = false; mc._visible = false;
    }
    var made:Boolean; function make():Void { // the parts of the window, when it is opened for the first time: the client goes through all there are, also hidden ones
        made = true; var b:SwlPadBar = host; SwlPadArt.panel(mc, W, H, "Character");
        edge = SwlPadArt.clip(mc, "edge"); SwlPadArt.box(edge, 0, 0, W, H, 0, 0, 0); // the game puts its tooltips beside this, so it must be exactly the window
        tabs = SwlPadArt.strip(mc, "tab", 200, 10, W - 214, 5, TABS);
        body = SwlPadArt.clip(mc, "wear"); figure = new SwlPadGearFigure(body, this); var x:Number = SwlPadGearFigure.LEFT; var w:Number = SwlPadGearFigure.LW;
        list = new SwlPadList(figure.side, "fits", b, x + 4, 152, w - 12, 13, 32, 44, 14); more = new SwlPadList(figure.side, "more", b, x + 4, 152, w - 12, 13, 32, 34, 14);
        stats = new SwlPadGearStats(SwlPadArt.clip(mc, "stats"), this); 
        foot = SwlPadArt.clip(mc, "foot"); SwlPadArt.rule(foot, 14, 578, W - 28, 1, 55); name = SwlPadArt.text(mc, "name", 20, 580, W - 170, 17, "left", true, SwlPadArt.TEXT); worth = SwlPadArt.text(mc, "worth", W - 150, 582, 130, 14, "right", false, SwlPadArt.COIN);
        info = new SwlPadHint(mc, "info", 22, 604, W - 44, 14, "left", false, SwlPadArt.SOFT); ask = new SwlPadAsk(mc, "ask", 14, 604, W - 28); help = new SwlPadHint(mc, "help", 10, H - 25, W - 20, 13, "center", false, SwlPadArt.SOFT);
    }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && !made) make(); open = v; mc._visible = v; hideTip(); say(""); ask.no(); ask.touch(); mode = 0; wait = undefined; todo = []; pow = {}; watchDialogs(v); if (!v) { sets.show(false); return; }
        SwlPadArt.place(mc, W, H); mc._x = Math.min(mc._x, Stage["visibleRect"].x + 24); // on the left, so the game's two tooltips fit beside it
        slots = places(); if (sel < slots.length && slots[sel] == undefined) step(SwlPadMenu.DOWN); list.sel = 0; figure.enter(); turn(sets.comes() ? 2 : 0); if (!told) { told = true; report(); }
    }
    function stop():Void { clearInterval(sending); hideTip(); sets.stop(); watchDialogs(false); }
    function turn(n:Number):Void {
        page = n; mode = 0; hideTip(); still = 0; say(""); ask.no(); name.text = worth.text = ""; wait = undefined; body._visible = n == 0; stats.mc._visible = n == 1; foot._visible = n != 2; if (n == 2 && sets == undefined) { var m:MovieClip = SwlPadArt.clip(mc, "sets"); m._y = 46; m._visible = false; sets = new SwlPadBuilds(m, host, 7, false, edge, W, H); } sets.show(n == 2); if (n == 1) stats.enter(); else if (n == 0) fresh(); redraw();
    }
    static function fresh():Void { _global.com.GameInterface.SkillsBase.UpdateAllSkills(); } // the game's sheet asks for fresh values too
    // If the game asks something because of what we just did, its window needs the pad: get out of the way.
    function watchDialogs(v:Boolean):Void { var s:Object = _global.com.GameInterface.DialogIF.SignalShowDialog; if (s == undefined) return; s.Disconnect(onDialog, this); if (v) s.Connect(onDialog, this); }
    function onDialog():Void { if (SwlPadCfg.num("Settings.OurPrompts") != 0) return; /* then our screen for questions comes over this one and goes back to it */ if (!open || host.tick - acted > 90) return; host.showScreen(0); SwlPadCfg.tap("NONE"); }

    // ---- facts about items ----
    static function ldb(cat:String, token, other:String):String { var t:String = _global.com.Utils.LDBFormat.LDBGetText(cat, token); t = SwlPadQuestData.plain(t); return t == "" ? other : t; }
    static function places():Array { var E:Object = _global.Enums.ItemEquipLocation; var out:Array = []; for (var i:Number = 0; i < PLACES.length; i++) { var p:Array = PLACES[i]; out.push(E[p[0]] == undefined ? undefined : {pos:E[p[0]], label:p[1], hint:p[2] == "" ? "" : ldb("GenericGUI", p[2], ""), direct:i < 3}); } return out; } // the order is that of SwlPadGearFigure.CELLS
    // The rule the game's sheet uses to light up slots: the item's own position, and any primary weapon also fits the second slot.
    static function fits(it:Object, pos:Number):Boolean { var E:Object = _global.Enums.ItemEquipLocation; var d:Number = it.m_DefaultPosition; return d != undefined && (d == pos || (d == E.e_Wear_First_WeaponSlot && pos == E.e_Wear_Second_WeaponSlot)); }
    static function sig(it:Object):String { return SwlPadCells.sig(it); }
    static function colour(it:Object):Number { return SwlPadSlot.frameOf(it); }
    static function num(n:Number):Number { return n > 0 ? n : 0; }
    static function wear(it:Object):Number { return !(it.m_MaxDurability > 0) ? 0 : it.IsBroken() ? 2 : it.IsBreaking() ? 1 : 0; }
    function worn(i:Number):Object { return slots[i] == undefined ? undefined : host.gadgets.GetItemAt(slots[i].pos); }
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

    function say(s:String, no:Boolean):Void { said = s; bad = no == true; calm = false; if (bad) SwlPadSound.play("refuse"); }
    function remark(s:String):Void { say(s); calm = true; } // nothing was done and nothing refused
    function tell(s:String):Void { info.text = ask.open() ? "" : said != "" ? said : s; info.textColor = said == "" ? SwlPadArt.SOFT : SwlPadDetail.tone(bad, calm); } // the line below the name: a message, or s
    function key():String { if (page) return ""; var p:Number = list.current().id; return mode == FITS ? "b" + p + sig(host.bag.GetItemAt(p)) : "w" + sel + sig(worn(sel)); } // what is under the cursor

    // ---- one step back ----
    function deep():Boolean { return open && (page == 2 ? sets.deep() : ask.open() || (page == 0 && mode > 0)); }
    function back():Void { if (page == 2) { sets.back(); redraw(); return; } say(""); if (ask.open()) ask.no(); else mode = 0; redraw(); }

    // ---- buttons ----
    function step(b:Number):Void { // the way the figure is laid out, past places this client does not have
        var way:Number = b == SwlPadMenu.UP ? 0 : b == SwlPadMenu.DOWN ? 1 : b == SwlPadMenu.LEFT ? 2 : 3; for (var i:Number = 0; i < 16; i++) { sel = SwlPadGearFigure.NEXT[sel][way]; if (sel >= PLACES.length || slots[sel] != undefined) return; }
    }
    function press(b:Number):Void {
        if (page == 2 && b != SwlPadMenu.L1 && b != SwlPadMenu.R1) { sets.press(b); redraw(); return; } ask.touch(); if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); return; } if (ask.press(b)) { redraw(); return; } say("");
        if (b == SwlPadMenu.L1 || b == SwlPadMenu.R1) { turn((page + (b == SwlPadMenu.L1 ? 2 : 1)) % 3); return; }
        if (page == 1) stats.press(b);
        else if ((b == SwlPadMenu.CROSS || b == SwlPadMenu.TRIANGLE) && sel < PLACES.length && !ask.steady(key())) say(SwlPadAsk.CHANGED, true); // titles and links cannot change
        else if (mode) {
            var l:SwlPadList = mode == FITS ? list : more; if (b == SwlPadMenu.SQUARE || b == SwlPadMenu.LEFT) mode = 0; else if (b != SwlPadMenu.CROSS) l.move(b);
            else if (mode == FITS) equip(); else if (mode == MENU) choose(more.current().id); else { LoreBase.SetSelectedTag(more.current().id); say("Title changed."); SwlPadSound.play("done"); mode = 0; }
        }
        else if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN || b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) step(b);
        else if (sel == SwlPadGearFigure.TITLE) { if (b == SwlPadMenu.CROSS) titles(); }
        else if (sel >= PLACES.length) { if (b == SwlPadMenu.CROSS) { leave(sel - PLACES.length); return; } }
        else if (b == SwlPadMenu.CROSS) choose("fits"); else if (b == SwlPadMenu.SQUARE) offer(); else if (b == SwlPadMenu.TRIANGLE) takeOff();
        redraw();
    }
    function titles():Void { var a:Array = SwlPadGearFigure.titles(); var now:Number = SwlPadGearFigure.current(); more.items = []; more.sel = more.top = 0; for (var i:Number = 0; i < a.length; i++) { a[i].mark = a[i].id == now; if (a[i].mark) more.sel = i; } mode = TITLES; more.set(a); }
    function offer():Void { // the menu of a place
        var it:Object = worn(sel); var a:Array = []; var n:Number = fitting(); if (n) a.push({id:"fits", name:"Choose from your bags", value:String(n)}); var G:Object = _global.com.GameInterface.GearManager;
        if (it != undefined) { a.push({id:"off", name:"Take off"}); if (sel != 2) a.push({id:"upgrade", name:"Upgrade"}); if (sel < 2) { if (G != undefined) a.push({id:"look", name:hidden() ? "Show it on your character" : "Hide it on your character"}); a.push({id:"active", name:"Values with this weapon"}); } }
        if (!a.length) { say("Empty, and nothing in your bags fits here.", true); return; } mode = MENU; more.items = []; more.sel = more.top = 0; more.set(a);
    }
    function hidden():Boolean { var G:Object = _global.com.GameInterface.GearManager; return sel == 0 ? G.IsPrimaryWeaponHidden() == true : G.IsSecondaryWeaponHidden() == true; }
    function choose(what:String):Void {
        mode = 0; if (what == "fits") { list.sel = list.top = 0; list.items = []; mode = FITS; gather(); if (!list.items.length) { mode = 0; say("Nothing in your bags fits here.", true); } }
        else if (what == "off") takeOff(); else if (what == "upgrade") upgrade(slots[sel].pos);
        else if (what == "look") { var G:Object = _global.com.GameInterface.GearManager; var v:Boolean = !hidden(); if (sel == 0) G.SetPrimaryWeaponHidden(v); else G.SetSecondaryWeaponHidden(v); say(v ? "Hidden on your character." : "Shown on your character."); }
        else if (what == "active") { var C:Object = Character; C.SetNextWeaponActive(slots[sel].pos); fresh(); say("The values on the left are now those with this weapon."); } // what the two small buttons above the values of the game's sheet do
    }
    function leave(n:Number):Void {
        if (n == 0) upgrade(); else if (n == 1) { if (SwlPadCfg.num("Settings.OurWardrobe") != 0) host.showScreen(29); else window("dressingRoom_window"); } else if (n == 4) host.showScreen(8); else { host.screens[22].tab = n == 2 ? SwlPadPets.MOUNTS : SwlPadPets.EMOTES; host.showScreen(22); }
    }
    function window(name:String):Void { DistributedValue.SetDValue(name, true); host.showScreen(0); SwlPadCfg.tap("NONE"); }
    // The only place that knows how upgrading is opened, with or without an item that is worn: our crafting screen, or the game's window if ours is off.
    function upgrade(pos:Number):Void {
        if (DistributedValue.GetDValue("Crafting_Allowed", true) == false) { say("The game does not allow upgrading yet.", true); redraw(); return; } if (SwlPadCraft.ours()) { if (pos == undefined) SwlPadCraft.start(); else SwlPadCraft.start(host.gadgets, pos); return; } window("ItemUpgradeWindow"); clearInterval(sending); if (pos == undefined) return;
        var inv:ID32 = host.gadgets.GetInventoryID(); var tries:Number = 0; sending = setInterval(function():Void { // the window needs a moment; then it takes the item as from a right click on the game's sheet
            var up:Boolean = _global.com.GameInterface.GUIModuleIF.FindModuleIF("ItemUpgradeGUI").IsActive() == true; if (!up && ++tries < 30) return; clearInterval(SwlPadGear.sending); if (up) _global.com.Utils.GlobalSignal.SignalSendItemToUpgrade.Emit(inv, pos); else SwlPadBar.say("gear: the upgrade window did not open");
        }, 100);
    }
    function begin():Void { acted = host.tick; wait = {pos:slots[sel].pos, was:sig(worn(sel)), end:getTimer() + 2000}; remark("One moment..."); }
    function equip():Void {
        if (wait != undefined) { remark("One moment..."); return; } // the server has not answered yet; a second press would swap it back
        var s:Object = slots[sel]; var pos:Number = list.current().id; var it:Object = pos == undefined ? undefined : host.bag.GetItemAt(pos); if (it == undefined || !fits(it, s.pos)) return; if (it.m_IsBoundToPlayer) { wear_(s, pos); return; } var self:SwlPadGear = this;
        ask.ask("Cross again: equip this, which may bind it to you" + binding(pos), function():String { return self.page + "/" + self.mode + "/" + self.sel + self.key(); }, function():Void { self.wear_(s, pos); });
    }
    function wear_(s:Object, pos:Number):Void {
        begin(); // before the call: the game may answer, or ask, at once
        if (s.direct) SwlPadBar.say("gear: AddItem to " + s.pos + " gave " + host.gadgets.AddItem(host.bag.GetInventoryID(), pos, s.pos)); else host.bag.UseItem(pos); // the same split as the game's sheet: these slots are named, talismans find their own
    }
    function takeOff():Void {
        if (wait != undefined) { remark("One moment..."); return; } var s:Object = slots[sel]; if (worn(sel) == undefined) { say("There is nothing here to take off.", true); return; } var free:Number = SwlPadCells.free(host.bag); if (free < 0) { say("Your bags are full.", true); return; }
        begin(); if (s.pos == _global.Enums.ItemEquipLocation.e_Aegis_Talisman_1) host.bag.AddItem(host.gadgets.GetInventoryID(), s.pos, free); else host.gadgets.UseItem(s.pos); // using a worn item takes it off, but using a gadget would fire it
    }
    function binding(pos:Number):String { var d:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider.GetInventoryItemTooltip(host.bag.GetInventoryID(), pos); var t:String = SwlPadQuestData.plain(d.m_ItemBindingDesc); return t == "" ? "" : " (" + t + ")"; }

    // ---- drawing ----
    function redraw():Void {
        if (!open) return; for (var t:Number = 0; t < 3; t++) SwlPadArt.lit(tabs[t], t == page);
        if (page == 0) drawWear(); else if (page == 1) stats.redraw(); else { sets.redraw(); info.text = ""; help.text = sets.help(); } ask.saw(key());
    }
    function drawWear():Void {
        if (wait != undefined) { var now:String = sig(host.gadgets.GetItemAt(wait.pos)); if (now != wait.was) { say(now == "" ? "Taken off." : "Equipped."); SwlPadSound.play("done"); wait = undefined; } else if (getTimer() > wait.end) { say("Nothing changed. The game may refuse this, for example in combat.", true); wait = undefined; } }
        if (mode == FITS) gather(); figure.draw(); list.mc._visible = mode == FITS; more.mc._visible = mode > FITS; var s:Object = slots[sel]; var it:Object = mode == FITS ? host.bag.GetItemAt(list.current().id) : worn(sel); var word:String = "";
        if (s == undefined) { SwlPadArt.label(name, sel == SwlPadGearFigure.TITLE ? "Your title" : sel == SwlPadGearFigure.UPGRADE ? "Upgrade" : SwlPadGearFigure.NAMES[sel - SwlPadGearFigure.LINKS]); name.textColor = SwlPadArt.TEXT; worth.text = ""; word = ABOUT[sel - PLACES.length]; }
        else {
            var p:Number = power(mode == FITS, mode == FITS ? list.current().id : s.pos, it); SwlPadArt.short(name, it == undefined ? s.label + ": empty" : it.m_Name); name.textColor = it == undefined ? SwlPadArt.FAINT : colour(it); SwlPadArt.label(worth, p ? "Item power " + p : "");
            var a:String = it == undefined ? s.hint : about(it); word = it == undefined ? a : s.label + (a == "" ? "" : "     " + a) + (sel < 2 && mode != FITS && hidden() ? "     Hidden on your character" : "");
        }
        SwlPadArt.label(figure.head, mode == TITLES ? "Titles" : s.label + (mode == FITS ? ": " + list.items.length + " in your bags" : "")); tell(word);
        help.text = ask.open() ? host.helpAsk("equip") : host.help(mode ? ["Cross: " + (mode == FITS ? "equip" : "choose")] : s == undefined ? ["Cross: " + (sel == SwlPadGearFigure.TITLE ? "change" : "open")] : [fitting() ? "Cross: change" : "", "Square: more", it != undefined ? "Triangle: take off" : ""]);
    }
    static function about(it:Object):String {
        var a:Array = []; if (it.m_Rank > 0) a.push("Level " + it.m_Rank); if (it.m_Pips > 0) a.push(it.m_Pips + (it.m_Pips == 1 ? " pip" : " pips")); if (it.m_GlyphRank > 0) a.push("Glyph level " + it.m_GlyphRank); if (it.m_SignetRank > 0) a.push("Signet level " + it.m_SignetRank);
        var w:Number = wear(it); if (w) a.push((w == 2 ? "Broken" : "Nearly broken") + ": " + it.m_Durability + " / " + it.m_MaxDurability); return a.join("     ");
    }
    function fitting():Number { var c:Number = 0; var n:Number = host.bag.GetMaxItems(); for (var i:Number = 0; i < n; i++) { var it:Object = host.bag.GetItemAt(i); if (it != undefined && fits(it, slots[sel].pos)) c++; } return c; }
    function gather():Void { // best first: rarity, then level, then pips
        var s:Object = slots[sel]; var out:Array = []; var mine:Number = power(false, s.pos, worn(sel)); var n:Number = host.bag.GetMaxItems();
        for (var i:Number = 0; i < n; i++) {
            var it:Object = host.bag.GetItemAt(i); if (it == undefined || !fits(it, s.pos)) continue; var p:Number = power(true, i, it); var d:Number = p - mine;
            out.push({id:i, name:it.m_Name, icon:SwlPadBar.path(it.m_Icon), edge:colour(it), line:it.m_ColorLine, colour:colour(it), order:num(it.m_Rarity) * 100000 + num(it.m_Rank) * 100 + num(it.m_Pips), value:!p ? "" : !mine ? String(p) : (d > 0 ? "+" : "") + d, vcolour:!mine || !d ? SwlPadArt.COIN : d > 0 ? SwlPadArt.GOOD : SwlPadArt.BAD}); // how much item power you win or lose
        }
        out.sort(function(a:Object, b:Object):Number { return a.order != b.order ? b.order - a.order : a.name < b.name ? -1 : a.name > b.name ? 1 : a.id - b.id; });
        list.set(out); if (!out.length) { mode = 0; ask.lost(); }
    }

    // The game's own tooltip; for a bag item with the worn one beside it, each showing the differences.
    function showTip():Void {
        var T:Object = _global.com.GameInterface.Tooltip; if (T.TooltipManager == undefined || T.TooltipDataProvider == undefined || slots[sel] == undefined) return;
        var inside:Boolean = mode == FITS; var pos:Number = inside ? list.current().id : slots[sel].pos; var inv:Object = inside ? host.bag : host.gadgets; if (inv.GetItemAt(pos) == undefined) return;
        var d:Object = T.TooltipDataProvider.GetInventoryItemTooltip(inv.GetInventoryID(), pos); if (d == undefined) return; var other:Array = [];
        if (inside && worn(sel) != undefined) { var e:Object = T.TooltipDataProvider.GetInventoryItemTooltipCompareInventoryItem(new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, 0), slots[sel].pos, host.bag.GetInventoryID(), pos); if (e != undefined) { e.m_IsEquipped = true; other.push(e); } }
        tip = SwlPadTipAt.beside(SwlPadLinks.stay(T.TooltipManager.GetInstance().ShowTooltip(edge, T.TooltipInterface.e_OrientationHorizontal, 0, SwlPadGuide.item(d), other)), edge, W, H);
    }
    function hideTip():Void { if (tip != undefined) tip.Close(); tip = undefined; }
    function frame():Void {
        if (page == 2) { if (sets.frame() || host.tick % 12 == 0) help.text = sets.help(); return; } still++; work(); if (ask.look()) { say(SwlPadAsk.CHANGED, true); redraw(); } if (still == 9 && page == 0) showTip(); if (host.tick % 12 == 0) redraw(); 
        if (tipKey != ask.seen) { tipKey = ask.seen; hideTip(); still = 0; } // another thing is chosen, or has come to this place
    }
    function report():Void { // one look at the real values in ClientLog.txt, since the tests only have stand-ins
        var a:Array = []; for (var i:Number = 0; i < slots.length; i++) { if (slots[i] == undefined) { a.push("missing " + PLACES[i][0]); continue; } var it:Object = worn(i); a.push(slots[i].pos + (it == undefined ? " empty" : " fits " + it.m_DefaultPosition + " level " + it.m_Rank + " pips " + it.m_Pips + " rarity " + it.m_Rarity + " ground " + it.m_ColorLine + " bound " + it.m_IsBoundToPlayer + " wear " + it.m_Durability + "/" + it.m_MaxDurability)); } SwlPadBar.say("gear: " + a.join("; "));
    }
}
