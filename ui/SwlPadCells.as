// The places of a bag or bank as a grid, the same in every window: cursor, scroll bar, things drawn by SwlPadSlot.
import com.GameInterface.Inventory;
import com.Utils.ID32;
class SwlPadCells {
    static var STEP:Number = 47;
    var mc:MovieClip; var host:SwlPadBar; var owner:Object; var cols:Number; var rows:Number; var sel:Number; var top:Number; var slots:Array; var bar:MovieClip; var inv:Inventory; var list:Array; var most:Number; var rolled:String; // rolled: as in SwlPadList
    function SwlPadCells(p:MovieClip, n:String, b:SwlPadBar, x:Number, y:Number, c:Number, r:Number, o:Object) { // o.shade(position, item, grid), if there is one, says how strongly a place is drawn, in percent
        mc = SwlPadArt.clip(p, n); mc.cells = this; mc._x = x; mc._y = y; host = b; owner = o; cols = c; rows = r; sel = top = most = 0; slots = []; for (var i:Number = 0; i < c * r; i++) slots.push(new SwlPadSlot(mc, "c" + i, (i % c) * STEP, Math.floor(i / c) * STEP)); bar = SwlPadArt.scroller(mc, "bar", c * STEP + 1, 0, r * STEP - 5);
    }
    // Two things that differ in any of this are not the same thing. The size of a stack is left out: it changes when you use one of it.
    static function kind(it:Object):String { var a:Object = it.m_ACGItem; return it == undefined ? "" : [it.m_Name, a.m_TemplateID0, a.m_TemplateID1, a.m_TemplateID2, a.m_Level, it.m_Rarity, it.m_Rank, it.m_XP, it.m_Pips, it.m_GlyphRank, it.m_SignetRank, it.m_IsBoundToPlayer].join(":"); }
    static function size(it:Object):Number { return it.m_StackSize > 0 ? it.m_StackSize : 1; }
    static function sig(it:Object):String { return it == undefined ? "" : kind(it) + "x" + size(it); }
    // Things kept elsewhere (bank, sales, workbench): what is asked for before the client has them stays empty for good, so their windows ask when they open, and again until something is there. theirs: what the game's own window uses, if known
    static function live(v:Object):Boolean { return v.GetMaxItems() > 0; }
    static function store(was:Inventory, type:Number, me:Object, theirs:Object):Inventory { if (was != undefined && live(was)) return was; var v = new Inventory(new ID32(type, me.GetInstance())); if (!live(v) && theirs != undefined && live(theirs)) v = theirs; return v; } // no cast: the game may have a class of its own by that name
    static function used(v:Object):Number { var c:Number = 0; var n:Number = v.GetMaxItems(); for (var i:Number = 0; i < n; i++) if (v.GetItemAt(i) != undefined) c++; return c; }
    static function free(v:Object):Number { var f:Number = v.GetFirstFreeItemSlot(); return f > -1 && f < v.GetMaxItems() && v.GetItemAt(f) == undefined ? f : -1; } // -1: full. Really empty, as putting something onto something swaps or merges the two
    static function room(v:Object):String { var n:Number = v.GetMaxItems(); return used(v) + " of " + (n > 0 ? n : 0) + " used"; }

    static function sorted(v:Object, places:Array, how:Number):Array { // 1 kind, 2 rarity, 3 name. The same places in another order; equal things keep theirs, so that nothing jumps from one look to the next
        var a:Array = []; for (var i:Number = 0; i < places.length; i++) { var it:Object = v.GetItemAt(places[i]); a.push({k:how == 1 ? group(it.m_ItemType) : 0, r:how == 3 ? 0 : -num(it.m_Rarity), l:how == 3 ? 0 : -num(it.m_Rank), n:String(it.m_Name).toLowerCase(), s:-size(it), p:places[i]}); }
        a.sort(function(x:Object, y:Object):Number { var K:Array = ["k", "r", "l", "n", "s", "p"]; for (var c:Number = 0; c < 6; c++) { if (x[K[c]] < y[K[c]]) return -1; if (x[K[c]] > y[K[c]]) return 1; } return 0; }); var o:Array = []; for (var j:Number = 0; j < a.length; j++) o.push(a[j].p); return o;
    }
    static function num(x:Number):Number { return x > 0 ? x : 0; }
    static var GROUPS:Array = ["Weapon", "Chakra", "Gadget", "AegisWeapon", "AegisShield", "AegisGeneric", "AegisSpecial", "CraftingItem", "Consumable", "MissionItem", "MissionItemConsumable"]; // about as the game's own bag sorts them
    static function group(type:Number):Number { var t:Object = _global.Enums.ItemType; for (var i:Number = 0; i < GROUPS.length; i++) { var e:Number = t["e_ItemType_" + GROUPS[i]]; if (e != undefined && e == type) return i; } return GROUPS.length; }

    function pulse(a:Number):Void { for (var c:Number = 0; c < slots.length; c++) { var h:MovieClip = slots[c].halo; if (h._visible) h.ring._alpha = a; } }
    function pos():Number { return list == undefined ? sel : list[sel]; } // the place in the bag
    function item():Object { return sel < most ? inv.GetItemAt(pos()) : undefined; }
    function key():String { return inv.GetInventoryID().GetType() + "/" + pos() + "/" + kind(item()); } // for SwlPadAsk.saw and steady
    function clip():MovieClip { return slots[sel - top * cols].mc; }
    function move(b:Number, stop:Boolean):Boolean { // true if the button was used; stop: left and right end at the edges, so that the caller can go elsewhere
        var c:Number = sel % cols; if (b == SwlPadMenu.LEFT) { if (stop && c == 0) return false; if (sel > 0) sel--; return true; } if (b == SwlPadMenu.RIGHT) { if (stop && (c == cols - 1 || sel > most - 2)) return false; if (sel < most - 1) sel++; return true; }
        if (b == SwlPadMenu.UP) { if (sel > cols - 1) sel -= cols; return true; } if (b != SwlPadMenu.DOWN) return false; if (sel + cols < most) sel += cols; else if (Math.floor(sel / cols) < Math.floor((most - 1) / cols)) sel = most - 1; return true;
    }
    function at():String { return SwlPadBar.presses_ + "|" + sel + "|" + most; }
    function roll(d:Number):Boolean { var t:Number = Math.max(0, Math.min(Math.ceil(most / cols) - rows, top + d)); if (t == top) return false; top = t; rolled = at(); return true; } // by the wheel; the window draws
    function draw(v:Inventory, here:Boolean, only:Array):Void { // only: show just these places, in this order
        inv = v; list = only; most = only == undefined ? v.GetMaxItems() : only.length; if (!(most > 0)) most = 0; if (sel > most - 1) sel = Math.max(0, most - 1);
        var row:Number = Math.floor(sel / cols); if (rolled != at()) { rolled = undefined; if (row < top) top = row; if (row > top + rows - 1) top = row - rows + 1; } var lines:Number = Math.ceil(most / cols); if (top > Math.max(0, lines - rows)) top = Math.max(0, lines - rows);
        for (var c:Number = 0; c < slots.length; c++) {
            var s:SwlPadSlot = slots[c]; var i:Number = top * cols + c; s.mc._visible = i < most; if (!s.mc._visible) continue; var p:Number = only == undefined ? i : only[i]; var it:Object = v.GetItemAt(p);
            s.item(host, it); s.glow(owner.marks.n > 0 && SwlPadFresh.has(owner.marks, p, it)); s.pick._visible = here && i == sel; s.mc._alpha = owner.shade == undefined ? 100 : owner.shade(p, it, this);
        }
        SwlPadArt.slide(bar, top, rows, lines);
    }
}
