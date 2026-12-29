// Looking at another player: comes instead of the game's "Inspection" window whenever somebody asks for that, from our menus or the game's. SwlPadInspectView draws it.
// The game's window stays open behind it, unseen, as opening and closing it tells the client that somebody is being looked at. What the other one wears is read from the client the way that window does. Nothing about them goes into a log or a file.
import com.GameInterface.Inventory;
import com.GameInterface.InventoryItem;
import com.GameInterface.Game.Character;
import com.GameInterface.Game.CharacterBase;
import com.Utils.ID32;
class SwlPadInspect {
    static var ME:Number = 30; static var CLIP:String = "inspectioncontroller"; static var PATIENCE:Number = 6000; static var AGAIN:Number = 700; static var FAR:Number = 1500; // how long to wait for anything to be there, between two looks for it, and without the player before they count as gone
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var clock:MovieClip; var view:SwlPadInspectView; var n:Number; var hears:Object; var mine:Boolean; var late:Object; // hears: the signal we listen to; mine: we send it ourselves; late: who was asked for since the last frame
    var who:Object; var places:Array; var items:Array; var sel:Number; var moved:Boolean; var gear:Inventory; var wear:Inventory; var gone_:Boolean; var left:Boolean; var farAt:Number; var since:Number; var madeAt:Number; var some:Boolean; var facts:Object; var owned:Object; var still:Number; // some: at least one thing has arrived
    var want:Boolean; var parked:Boolean; var tries:Number; var askedAt:Number; var idleAt:Number; var aimAt:Number; var aimed:Boolean; var backAt:Number; var said:String; var bad:Boolean;

    function SwlPadInspect(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = mine = moved = gone_ = left = some = want = parked = aimed = bad = false; n = getTimer(); tries = askedAt = idleAt = backAt = farAt = since = madeAt = still = 0; aimAt = -9999; sel = 3; said = ""; places = []; items = []; facts = {}; mc._visible = false;
        var self:SwlPadInspect = this; clock = b.root.createEmptyMovieClip("inspectclock", 70); clock.onEnterFrame = function() { if (!b.gone()) self.tick(); }; // runs while we are hidden too
    }
    var made:Boolean; // the parts of the window come when it is opened for the first time: the client goes through all there are, also hidden ones
    function stop():Void { clock.removeMovieClip(); hears.Disconnect(onAsk, this); hears = undefined; if (who != undefined) { shut(); drop(); } }

    // ---- when it comes ----
    function onAsk(id:ID32, name:String):Void { // only noted here: the game's window may be made before or after this
        if (mine || !SwlPadTarget.real(id) || SwlPadCfg.num("Settings.OurInspect") == 0) return; var menu:Boolean = host.shown == 17 || SwlPadPerson.menu() != undefined; if (!open) aimed = CharacterBase.IsInReticuleMode() || n - aimAt < 1500 || (menu && SwlPadPerson.game()["m_ReticuleMode"] == true); late = {id:id, name:name}; hide();
    }
    function tick():Void {
        n = getTimer(); if (CharacterBase.IsInReticuleMode()) aimAt = n; if (backAt > 0 && n > backAt) { backAt = 0; if (host.shown == 0 && !CharacterBase.IsInReticuleMode()) CharacterBase.SetReticuleMode(); } // their window ended aiming
        var s:Object = _global.com.Utils.GlobalSignal.SignalShowInspectWindow; if (s != hears) { hears.Disconnect(onAsk, this); hears = s; s.Connect(onAsk, this); }
        if (late != undefined) { var l:Object = late; late = undefined; take(l.id, l.name); } if (who == undefined) return; hide(); if (open) return;
        if (parked) { if (host.shown != 0) idleAt = n; else if (n - idleAt > 1000) { shut(); drop(); } return; } // a question of the game stands over it; it comes back unless everything was closed
        if (host.shown == 10 || host.shown == 14) return; if (tries > 0 && n - askedAt < 3000) return; if (tries > 2) { var w:Object = windows(); drop(); for (var k:String in w) w[k]._visible = true; return; } // the DLL gives us no pad: then rather the game's own
        tries++; askedAt = n; host.request(ME); // again if the DLL missed it
    }
    function take(id:ID32, name:String):Void {
        var c:Object = Character.GetCharacter(id); if (c == undefined || !(c.GetDistanceToPlayer() > 0)) { SwlPadPopup.message("This player is too far away to look at."); return; } // the game's window tells by the same that somebody is not here, and does nothing
        if (who != undefined && id.Equal(who.id) && !left) return; if (who != undefined) drop();
        who = {id:id, c:c, name:name == undefined || name == "" ? SwlPadTarget.named(id) : name, full:"", title:""}; c.SignalCharacterDestructed.Connect(onGone, this); places = SwlPadGear.places(); items = []; facts = {}; owned = undefined; sel = 3; moved = gone_ = left = some = parked = false; tries = farAt = 0; since = n; said = ""; still = 0; stores(); gather(); if (open) { view.drawn = ""; redraw(); }
    }
    function onGone():Void { gone_ = true; } // handled in frame(): the game's window ends its own things in the same signal
    function drop():Void { who.c.SignalCharacterDestructed.Disconnect(onGone, this); who = undefined; gear = wear = undefined; items = []; facts = {}; parked = false; }

    // ---- the game's window, one for each player looked at ----
    static function windows():Object { return _root[CLIP]["m_InspectionWindows"]; }
    static function hide():Void { var w:Object = windows(); for (var k:String in w) if (w[k]._visible) w[k]._visible = false; }
    static function shut():Void { // its own way of closing, so the client is told
        var g:MovieClip = _root[CLIP]; var w:Object = windows(); var a:Array = []; for (var k:String in w) if (w[k] != undefined) a.push(k); for (var i:Number = 0; i < a.length; i++) if (g["SlotCloseInspectionWindow"] != undefined) g["SlotCloseInspectionWindow"](a[i]); else w[a[i]].removeMovieClip();
    }
    function original():Void { // R3: only the game's window sells clothes
        var id:ID32 = who.id; var name:String = who.name; drop(); if (windows()[id.toString()] == undefined) { mine = true; hears.Emit(id, name); mine = false; } var w:Object = windows(); for (var k:String in w) w[k]._visible = k == id.toString(); w[id.toString()]._visible = true; leave();
    }
    function leave():Void { host.showScreen(0); SwlPadCfg.tap("NONE"); }
    function show(v:Boolean):Void {
        if (v == open) return; if (v && who == undefined) { leave(); return; } if (v && !made) { made = true; view = new SwlPadInspectView(mc, this); } open = v; mc._visible = v; if (v) { parked = false; tries = 0; still = 0; view.drawn = ""; SwlPadArt.place(mc, SwlPadInspectView.W, SwlPadInspectView.H); gather(); redraw(); return; }
        if (who == undefined) return; if (host.next == 10) { parked = true; idleAt = n; return; } shut(); drop(); if (aimed && host.next == 0) backAt = getTimer() + 250;
    }

    // ---- what there is to see ----
    // Asked for before the client has it, such a store stays empty for good (see SwlPadCells), so an empty one is asked for anew for a while.
    function stores():Void { madeAt = n; var T:Object = _global.Enums.InvType; if (!any(0, 10)) gear = new Inventory(new ID32(T.e_Type_GC_WeaponContainer, who.id.GetInstance())); if (!any(10, 20)) wear = new Inventory(new ID32(T.e_Type_GC_WearInventory, who.id.GetInstance())); }
    function any(a:Number, b:Number):Boolean { for (var i:Number = a; i < b; i++) if (items[i] != undefined) return true; return false; }
    function gather():Void {
        if (left) return; if (gone_) { away(); return; } if (!(who.c.GetDistanceToPlayer() > 0)) { if (farAt == 0) farAt = n; else if (n - farAt > FAR) away(); return; } farAt = 0; var i:Number; var E:Object = _global.Enums.ItemEquipLocation; var S:Object = _global.Enums.Stat;
        if (n - madeAt > AGAIN && n - since < 3 * PATIENCE) stores(); for (i = 0; i < 10; i++) items[i] = places[i] == undefined ? undefined : gear.GetItemAt(places[i].pos); for (i = 0; i < 10; i++) { var p:Number = E[SwlPadInspectView.CLOTHES[i][0]]; items[10 + i] = p == undefined ? undefined : wear.GetItemAt(p); }
        who.level = stat(S.e_Level); who.faction = stat(S.e_PlayerFaction); who.heal = stat(S.e_TriangleHealingRatio); who.tank = stat(S.e_TriangleHealthRatio); who.title = SwlPadQuestData.plain(who.c.GetTitle()); var a:String = word(who.c.GetFirstName()); var b:String = word(who.c.GetName()); var c:String = word(who.c.GetLastName()); if (b == "") b = who.name; who.full = a == "" && c == "" ? b : (a == "" ? "" : a + " ") + "\"" + b + "\"" + (c == "" ? "" : " " + c);
        if (some || !any(0, 20)) return; some = true; if (moved || items[sel] != undefined) return; var first:Array = [5, 4, 6, 2, 7, 8, 9, 0, 1]; for (i = 10; i < 20; i++) first.push(i); for (i = 0; i < first.length; i++) if (items[first[i]] != undefined) { sel = first[i]; return; } // begin where there is something
    }
    static function word(s:String):String { return s == undefined || s == null ? "" : String(s); }
    function stat(id:Number):Number { if (id == undefined) return undefined; var v:Number = who.c.GetStat(id, 2); return v == undefined || isNaN(v) ? undefined : v; }
    function away():Void { left = true; say("This player is no longer near you. This is what was seen last.", true); } // from here on the client is asked for nothing of theirs
    function waiting():Boolean { return !some && !left && n - since < PATIENCE; }
    static function item(it:Object):InventoryItem { var x = it; return x; }
    function label(i:Number):String { return i < 10 ? places[i] == undefined ? "" : places[i].label : SwlPadInspectView.CLOTHES[i - 10][1]; }
    function key():String { var it:Object = items[sel]; return sel + SwlPadCells.sig(it) + (sel < 10 && it != undefined ? "|" + SwlPadCells.sig(host.gadgets.GetItemAt(places[sel].pos)) : ""); }
    function known():Object { return facts[key()]; }

    // What the game's tooltip says about it, in lines. A tooltip is much work for the client, so it is asked for once a choice has stood for a moment, and kept.
    function learn():Void { var it:Object = items[sel]; var k:String = key(); if (it == undefined || left || facts[k] != undefined || farAt > 0) return; var f:Object = sel < 10 ? told(it, places[sel].pos) : cloth(it); if (f == undefined) return; facts[k] = f; redraw(); }
    static function clean(s):String { return s == undefined || s == null ? "" : SwlPadQuestData.plain(String(s)).split("&nbsp;").join(" ").split("\r\n").join("\n"); }
    static function put(o:Array, s, c:Number):Void { var t:String = clean(s); if (t != "") o.push({s:t, c:c}); }
    static function gap(o:Array):Void { if (o.length && o[o.length - 1].s != "") o.push({s:""}); }
    static function worth(d:Object):Number { return SwlPadGear.num(d.m_GearScore) + (d.m_EmptyPrefix ? 0 : SwlPadGear.num(d.m_PrefixData.m_GearScore)) + (d.m_EmptySuffix ? 0 : SwlPadGear.num(d.m_SuffixData.m_GearScore)); } // as the tooltip adds it up
    static function values(o:Array, d:Object):Void { // the bonuses, then the texts
        var i:Number; for (i = 0; i < d.m_Attributes.length; i++) if (d.m_Attributes[i].m_Mode == 2) gap(o); else if (d.m_Attributes[i].m_Mode == 0) put(o, d.m_Attributes[i].m_Right, SwlPadArt.TEXT); if (d.m_Descriptions.length > 0) gap(o); for (i = 0; i < d.m_Descriptions.length; i++) if (d.m_Descriptions[i] == "<hr>") gap(o); else put(o, d.m_Descriptions[i]);
    }
    static function part(o:Array, d:Object, empty:Boolean, token:String, other:String):Void { // glyph and signet
        if (!empty && d == undefined) return; gap(o); if (empty) { put(o, SwlPadGear.ldb("ItemInforelatedtext", token, other), SwlPadArt.FAINT); return; } put(o, d.m_Title, d.m_Color > 0 ? d.m_Color : SwlPadArt.TEXT); values(o, d);
    }
    function told(it:Object, pos:Number):Object {
        var P:Object = _global.com.GameInterface.Tooltip.TooltipDataProvider; var o:Array = []; if (P == undefined || gear.GetItemAt(pos) == undefined) return undefined; var d:Object = P.GetInventoryItemTooltip(gear.GetInventoryID(), pos); if (d == undefined) return undefined;
        if (d.m_WeaponType > 0) put(o, SwlPadGear.ldb("ItemTypeGUI", d.m_WeaponType, "")); values(o, d); part(o, d.m_PrefixData, d.m_EmptyPrefix == true, "Empty_Glyph", "No glyph"); part(o, d.m_SuffixData, d.m_EmptySuffix == true, "Empty_Signet", "No signet"); var v:Number = worth(d); var s:String = v ? "Item power " + v : "";
        var at:Number = pos; var W:Array = d.m_CurrentlyEquippedItems; if (W.length > 0) { at = W[0]; for (var w:Number = 0; w < W.length; w++) if (W[w] == pos) at = pos; } var own:Object = host.gadgets.GetItemAt(at); if (own == undefined) return {power:s, lines:o}; // the client ends if it has to compare with nothing
        var mineD:Object = P.GetInventoryItemTooltip(host.gadgets.GetInventoryID(), at); var m:Number = worth(mineD); if (v && m) s += "     {#" + (v > m ? SwlPadArt.GOOD : v < m ? SwlPadArt.BAD : SwlPadArt.SOFT).toString(16) + "}yours " + m + "{#}";
        var e:Object = P.GetInventoryItemTooltipCompareInventoryItem == undefined ? undefined : P.GetInventoryItemTooltipCompareInventoryItem(new ID32(_global.Enums.InvType.e_Type_GC_WeaponContainer, 0), at, gear.GetInventoryID(), pos); var C:Array = e.m_CompareAttributes; gap(o); put(o, "Yours: " + own.m_Name, SwlPadArt.COIN); // the same question the game's tooltips ask
        if (C.length > 0) { put(o, "If you wore theirs instead:"); for (var i:Number = 0; i < C.length; i++) if (C[i] != "<hr>") { var t:String = clean(C[i]); put(o, t, t.indexOf("-") >= 0 && t.indexOf("+") < 0 ? SwlPadArt.BAD : t.indexOf("+") >= 0 ? SwlPadArt.GOOD : undefined); } } return {power:s, lines:o};
    }
    function cloth(it:Object):Object { // the game's window offers what you could wear and do not have
        var o:Array = []; var p:Number = it.m_TokenCurrencyPrice1; var S:Object = _global.Enums.Stat; var me:Object = Character.GetClientCharacter(); if (!(p > 1) || S.e_Sex == undefined || stat(S.e_Sex) != me.GetStat(S.e_Sex, 2)) return {power:"", lines:o}; if (has(it)) { put(o, "You have this too."); return {power:"", lines:o}; }
        put(o, "You do not have this. The game's own window (R3) sells it."); return {power:SwlPadQuestData.number(p) + " " + SwlPadIcon.named(it.m_TokenCurrencyType1), lines:o};
    }
    function has(it:Object):Boolean { // looked through once: a wardrobe can be large
        if (owned == undefined) { owned = {}; var T:Object = _global.Enums.InvType; var K:Array = [T.e_Type_GC_WearInventory, T.e_Type_GC_StaticInventory]; for (var k:Number = 0; k < 2; k++) { if (K[k] == undefined) continue; var v:Inventory = new Inventory(new ID32(K[k], host.me.GetInstance())); var most:Number = v.GetMaxItems(); for (var i:Number = 0; i < most; i++) { var t:Number = v.GetItemAt(i).m_ACGItem.m_TemplateID0; if (t != undefined) owned["t" + t] = true; } } }
        return owned["t" + it.m_ACGItem.m_TemplateID0] == true;
    }

    // ---- buttons ----
    function say(s:String, no:Boolean):Void { said = s; bad = no == true; }
    function press(b:Number):Void {
        if (who == undefined) return; if (b == 7) { if (!left) original(); return; } if (b == SwlPadMenu.SQUARE) { if (!left) people(); return; } if (b != SwlPadMenu.UP && b != SwlPadMenu.DOWN && b != SwlPadMenu.LEFT && b != SwlPadMenu.RIGHT) return;
        var way:Number = b == SwlPadMenu.UP ? 0 : b == SwlPadMenu.DOWN ? 1 : b == SwlPadMenu.LEFT ? 2 : 3; for (var i:Number = 0; i < 12; i++) { sel = SwlPadInspectView.step(sel, way); if (sel > 9 || places[sel] != undefined) break; } moved = true; still = 0; redraw();
    }
    function people():Void { // whisper, invite, trade and so on: the game's menu for this player, or ours
        var id:ID32 = who.id; var name:String = who.name; var was:Boolean = aimed; shut(); drop(); if (SwlPadPerson.ready()) { _global.com.Utils.GlobalSignal.SignalShowFriendlyMenu.Emit(id, name, false); if (SwlPadPerson.menu() != undefined) { if (was) SwlPadPerson.game()["m_ReticuleMode"] = true; host.showScreen(17); return; } } // that menu brings the aiming back when it closes
        host.screens[12].whom = id; host.showScreen(12);
    }
    function deep():Boolean { return false; }
    function roll(d:Number):Boolean { return view.roll(d); }
    function redraw():Void {
        if (!open || who == undefined) return; view.draw(); var s:String = said != "" ? said : some ? "" : waiting() ? "Looking at what this player wears..." : "The game has sent nothing about what this player wears."; view.info.text = s; view.info.textColor = bad && said != "" ? SwlPadArt.BAD : SwlPadArt.SOFT;
        view.help.text = host.help([left ? "" : "Square: whisper, invite, trade", left ? "" : "R3: the game's window", view.long() ? "Right stick: read on" : ""]);
    }
    function frame():Void { still++; if (who == undefined) { leave(); return; } if (still == 6) learn(); if (gone_ && !left) { gather(); redraw(); } else if (host.tick % 12 == 0) { gather(); if (still > 6) learn(); redraw(); } }
}
