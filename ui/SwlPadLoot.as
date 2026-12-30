// The game's loot window. Items are asked for the way the game does it, but stay in the window until they have arrived: the game's own double click removes them at once, even if they did not fit.
import com.GameInterface.InventoryItem;
import com.GameInterface.Game.CharacterBase;
import com.GameInterface.Game.Character;
class SwlPadLoot {
    var pop:SwlPadPopup; var w:Object; var sel:Number; var since:Number; var shownAt:Number; var mark:MovieClip; var marked:Object; var still:Number; var tip:Object; var note:String; var noteAt:Number; var asked:Array; var auto:Boolean; var all:Boolean; var told:Boolean; var from:Object; var held:Boolean; var hits:Number; var far:Number; var place:Number;
    function SwlPadLoot(p:SwlPadPopup) { pop = p; asked = []; from = p.host.bag; since = shownAt = noteAt = sel = still = 0; note = ""; auto = all = told = held = false; from.SignalItemAdded.Connect(onGot, this); from.SignalItemChanged.Connect(onGot, this); }
    function stop():Void { from.SignalItemAdded.Disconnect(onGot, this); from.SignalItemChanged.Disconnect(onGot, this); }
    static function bag():Object { var a:Array = _root["lootcontroller"]["m_LootBags"]; if (!(a.length > 0)) return undefined; for (var i:Number = a.length - 1; i >= 0; i--) if (a[i].m_LootBag != undefined) return a[i].m_LootBag; return undefined; }
    static function whole(b:Object):Boolean { return b.m_ItemSlots != undefined && b.m_LootBagMC != undefined && b.m_LootBag != undefined && b.m_Inventory != undefined; }
    function item(i:Number):InventoryItem { var s:Object = w.m_ItemSlots[i]; return s == undefined ? undefined : s.GetData(); }
    function left():Number { var c:Number = 0; for (var i:Number = 0; i < w.m_ItemSlots.length; i++) if (item(i) != undefined) c++; return c; }

    // ---- what SwlPadPopup asks ----
    function find():Boolean {
        if (SwlPadCfg.num("Settings.OurLoot") == 0 && SwlPadCfg.num("Settings.AutoLoot") == 0) return false; var b:Object = bag(); if (b == undefined) { told = false; return false; }
        if (!whole(b)) { if (!told) SwlPadBar.say("loot: the game's window is not as expected, leaving it alone"); told = true; return false; } w = b; if (!left()) return false; return true;
    }
    function alive():Boolean { return w != undefined && w == bag() && w.m_LootBagMC._parent != undefined && left() > 0; }
    function begin():Void { since = pop.n; sel = 0; asked = []; note = ""; auto = all = false; marked = undefined; near(); held = false; far = away(); place = Character.GetClientCharacter().GetPlayfieldID();
        var e:Object = CharacterBase.SignalCharacterEnteredReticuleMode; if (pop.aimed && SwlPadCfg.num("Settings.OurLoot") != 0) held = e.Disconnect(w.CloseLootbag, w) == true; // aiming would close the window; from here on we do that
        SwlPadBar.say("loot: " + left() + " items, " + (pop.aimed ? "aiming before" : "pointer before") + ", " + (CharacterBase.IsInReticuleMode() ? "aiming" : "pointer") + " now" + (held ? "" : ", window as the game has it")); }
    function away():Number { return Number(_global.com.GameInterface.Game.Dynel.GetDynel(w.GetID()).GetDistanceToPlayer()); }
    function gone():Boolean { var me:Character = Character.GetClientCharacter(); return me.IsDead() || me.GetPlayfieldID() != place || away() > Math.max(3, isNaN(far) ? 3 : far) + 4; }
    function ready():Boolean { return SwlPadCfg.num("Settings.OurLoot") != 0 && (SwlPadCfg.num("Settings.AutoLoot") == 0 || (auto && !asked.length)); } // with everything being taken, the pad is needed only for what is left
    function ours():Boolean { return auto; }
    function shown():Void { shownAt = pop.n; still = pop.n; hits = pop.host.hits; w.m_LootHelpText._visible = false; look(); }
    function end(shut:Boolean):Void { hideTip(); unmark(); if (w.m_LootHelpText != undefined) w.m_LootHelpText._visible = true; if (shut && w == bag()) w.CloseLootbag(); else if (held && w != undefined && w == bag()) CharacterBase.SignalCharacterEnteredReticuleMode.Connect(w.CloseLootbag, w); held = false; if (shut || w != bag()) w = undefined; }
    function box(m:MovieClip):Object { return w.m_LootbagBackground.getBounds(m); }
    function side():String { return "Cross: take\nTriangle: take all\nCircle: close"; } // the item's tooltip opens below and to the right, so the buttons go to the left
    function title():String { return note != "" ? note : item(sel).m_Name; }
    function colour():Number { return note != "" ? SwlPadArt.BAD : SwlPadBag.rarity(item(sel)); }
    function tick(open:Boolean):Void {
        if (held && gone()) { SwlPadBar.say("loot: left behind"); w.CloseLootbag(); return; } if (open && pop.light && pop.host.hits != hits) { hits = pop.host.hits; if (pop.host.slots[hits % 16].kind == "spell") { pop.leave(); return; } } // the first ability closes it: a fight needs all buttons, and the loot stays where it is
        if (!auto && SwlPadCfg.num("Settings.AutoLoot") != 0 && pop.n - since > 250) { auto = true; takeAll(); } // the game's own option should have done it; this is for when it only opened the window
        if (asked.length) check(); if (note != "" && pop.n - noteAt > 4000) note = ""; if (!alive() || !open) return;
        if (item(sel) == undefined) near(); look(); if (tip == undefined && pop.n - still > 350) showTip();
    }

    // ---- choosing ----
    function near():Void { for (var d:Number = 0; d < w.m_ItemSlots.length; d++) { if (item(sel + d) != undefined) { sel += d; break; } if (item(sel - d) != undefined) { sel -= d; break; } } still = pop.n; hideTip(); }
    function go(b:Number):Void { // rows of four; taken items leave gaps
        var row:Number = w.m_NumLootItemsPerLine > 0 ? w.m_NumLootItemsPerLine : 4; var c:Number = w.m_ItemSlots.length; var best:Number = -1; var score:Number = 1e9; var x:Number = sel % row; var y:Number = Math.floor(sel / row);
        for (var i:Number = 0; i < c; i++) { if (i == sel || item(i) == undefined) continue; var dx:Number = i % row - x; var dy:Number = Math.floor(i / row) - y; var a:Number = b == SwlPadMenu.UP ? -dy : b == SwlPadMenu.DOWN ? dy : b == SwlPadMenu.LEFT ? -dx : dx; if (a <= 0) continue; var o:Number = Math.abs(b == SwlPadMenu.UP || b == SwlPadMenu.DOWN ? dx : dy); if (a + o * 5 < score) { score = a + o * 5; best = i; } }
        if (best >= 0) { sel = best; still = pop.n; hideTip(); look(); }
    }
    function press(b:Number):Void {
        if (pop.n - shownAt < 300 || !alive()) return; // not the press that opened it
        if (b == SwlPadMenu.UP || b == SwlPadMenu.DOWN || b == SwlPadMenu.LEFT || b == SwlPadMenu.RIGHT) { note = ""; go(b); } else if (b == SwlPadMenu.CROSS) take(sel); else if (b == SwlPadMenu.TRIANGLE) takeAll();
    }

    // ---- taking ----
    function say(s:String):Void { note = s; noteAt = pop.n; SwlPadPopup.message(s); SwlPadBar.say("loot: " + s); }
    // A row goes only when it is certain that its thing was taken: once hidden, nobody can take it any more. What looks alike may have come from somewhere else.
    static function like(a:Object, b:Object):Boolean { return a != undefined && b != undefined && a.m_Name == b.m_Name && a.m_Rarity == b.m_Rarity; }
    static function off(a, b):Boolean { return a != undefined && b != undefined && a != b; }
    static function same(a:Object, b:Object):Boolean { // what the game leaves unsaid on one side does not count against it
        if (!like(a, b)) return false; var c:Object = a.m_ACGItem; var d:Object = b.m_ACGItem;
        return !(off(c.m_TemplateID0, d.m_TemplateID0) || off(c.m_TemplateID1, d.m_TemplateID1) || off(c.m_TemplateID2, d.m_TemplateID2) || off(c.m_Level, d.m_Level) || off(a.m_Rank, b.m_Rank) || off(a.m_Pips, b.m_Pips));
    }
    function total(it:Object):Number { var c:Number = 0; for (var i:Number = 0; i < from.GetMaxItems(); i++) { var h:Object = from.GetItemAt(i); if (same(h, it)) c += SwlPadCells.size(h); } return c; }
    function fits(it:InventoryItem):Boolean { // a free space, or a stack with room
        for (var i:Number = 0; i < from.GetMaxItems(); i++) { var h:InventoryItem = from.GetItemAt(i); if (h == undefined || (like(h, it) && h["m_MaxStackSize"] > 1 && h.m_StackSize + Math.max(1, it.m_StackSize) <= h["m_MaxStackSize"])) return true; } return false;
    }
    function has(it:InventoryItem):Boolean { for (var i:Number = 0; i < from.GetMaxItems(); i++) if (like(from.GetItemAt(i), it)) return true; return false; }
    function waits(slot:Object):Boolean { for (var i:Number = 0; i < asked.length; i++) if (asked[i].slot == slot) return true; return false; }
    function expect(i:Number):Void { var s:Object = w.m_ItemSlots[i]; if (!waits(s)) asked.push({slot:s, pos:s.GetSlotID(), it:item(i), had:has(item(i)), base:total(item(i)), at:pop.n, got:0, doubt:false}); }
    function take(i:Number):Void {
        if (waits(w.m_ItemSlots[i])) return; all = false; note = ""; expect(i); w.m_LootBag.TryLootItem(w.m_ItemSlots[i].GetSlotID(), w.m_Client.GetID(), 0); // what the game does on a double click
    }
    function takeAll():Void { for (var i:Number = 0; i < w.m_ItemSlots.length; i++) if (item(i) != undefined) expect(i); all = true; note = ""; w.m_LootBag.TryLootAll(); }
    function onGot(inv:Object, pos:Number):Void { // more of it than before, and by just as much as was asked for? A change of what you have, or a move, adds nothing
        if (!asked.length) return; var it:InventoryItem = from.GetItemAt(pos); if (it == undefined) return; var a:Object; var i:Number; var alike:Boolean = false;
        for (i = 0; i < asked.length; i++) { a = asked[i]; if (a.got > 0 || !like(it, a.it)) continue; if (same(it, a.it)) break; alike = true; } if (i >= asked.length) { if (alike) SwlPadBar.say("loot: something similar came, but not this"); return; }
        var first:Object = a.it; var more:Number = total(first) - a.base; if (!(more > 0)) return; var k:Array = []; var sum:Number = 0;
        for (i = 0; i < asked.length && sum < more; i++) if (asked[i].got == 0 && same(asked[i].it, first)) { k.push(asked[i]); sum += SwlPadCells.size(asked[i].it); } if (sum != more) return;
        for (i = 0; i < k.length; i++) k[i].got = pop.n; for (i = 0; i < asked.length; i++) if (same(asked[i].it, first)) asked[i].base += more;
    }
    function twin(a:Object):Boolean { for (var i:Number = 0; i < asked.length; i++) if (asked[i].got == 0 && same(asked[i].it, a.it)) return true; return false; } // another of the same has not come: which of the two did?
    function went(a:Object):Void { // it is gone, so what came or comes is this one, not its twin
        if (a.got > 0) return; var i:Number; for (i = 0; i < asked.length; i++) if (asked[i].got > 0 && same(asked[i].it, a.it)) { asked[i].got = 0; return; } for (i = 0; i < asked.length; i++) if (same(asked[i].it, a.it)) asked[i].base += SwlPadCells.size(a.it);
    }
    static function sure(a:Object):Boolean { return !a.doubt && a.it.m_ACGItem != undefined; } // your own loot has this (the game's window asks the same); everything else the game takes out of its window itself
    function check():Void {
        var why:String = ""; var n:Number = pop.n;
        for (var i:Number = 0; i < asked.length; i++) {
            var a:Object = asked[i]; var s:Object = a.slot; var here:Boolean = false; for (var k:Number = 0; k < w.m_ItemSlots.length; k++) if (w.m_ItemSlots[k] == s && s.GetData() != undefined) here = true;
            if (!here) { asked.splice(i--, 1); went(a); continue; }
            if ((a.got > 0 && n - a.got > 400 && sure(a) && !twin(a)) || (n - a.at > 400 && w.m_Inventory.GetItemAt(a.pos) == undefined)) { asked.splice(i--, 1); went(a); w.SlotItemRemoved(w.m_Inventory.GetInventoryID(), a.pos, false); if (!whole(w)) return; continue; } // it is gone from the bag or has arrived, but the game leaves some items of your own to its window to remove
            if (n - a.at < 1500 || (a.got > 0 && n - a.got <= 400)) continue; asked.splice(i--, 1); for (var t:Number = 0; t < asked.length; t++) if (same(asked[t].it, a.it)) asked[t].doubt = true; var y:String = s.IsLocked() == true ? "roll" : !fits(a.it) ? "full" : a.had && a.it["m_Unique"] ? "one" : "no"; if (why == "" || y == "full") why = y;
        }
        if (why != "") say(why == "full" ? (all ? "Your bags are full, not everything fits" : "Your bags are full") : why == "one" ? "You can only carry one of these" : why == "roll" ? "This one is waiting for a roll" : all ? "Not everything could be taken" : "The game did not hand it over, try again");
    }

    // ---- drawing, in the game's window ----
    function look():Void {
        var s:Object = w.m_ItemSlots[sel]; if (s == undefined || (marked == s && mark._parent != undefined)) return; unmark(); marked = s; var m:MovieClip = w.m_LootBagMC; var c:MovieClip = m["slot_" + sel]; var b:Object = c.getBounds(m); if (b == undefined || b.xMin > 100000) return;
        mark = m.createEmptyMovieClip("swlpadmark", m.getNextHighestDepth()); var wide:Number = b.xMax - b.xMin; var tall:Number = b.yMax - b.yMin; mark._x = b.xMin; mark._y = b.yMin; SwlPadArt.ring(mark, -1, -1, wide + 2, tall + 2, 5, 2.5, SwlPadArt.GOLD, 100); var g:MovieClip = mark.createEmptyMovieClip("g", 1); g._x = wide - 4; g._y = tall - 4; SwlPadArt.box(g, -9, -9, 18, 18, 9, SwlPadArt.GROUND, 92); SwlPadArt.glyph(g.createEmptyMovieClip("x", 1), true, 2, 1.2);
    }
    function unmark():Void { mark.removeMovieClip(); mark = undefined; marked = undefined; }
    function showTip():Void { var s:Object = w.m_ItemSlots[sel]; if (s == undefined) return; tip = s; s.OpenTooltip(); SwlPadLinks.stay(s["m_Tooltip"]); } // the game's own, with what you wear beside it
    function hideTip():Void { if (tip != undefined) tip.CloseTooltip(); tip = undefined; }
}
