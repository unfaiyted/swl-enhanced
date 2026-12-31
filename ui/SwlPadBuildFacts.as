// What is in a saved build (GearManager.GetBuild and GetCurrentCharacterBuild), and how it differs from what you wear and use now. Only reads.
// A build keeps a likeness of each item, not the item: so it is looked for on you and in your bags, by its number. The bank is not looked into.
import com.GameInterface.AgentSystem;
class SwlPadBuildFacts {
    static var SPOTS:Number = 25; static var ACTS:Number = 10; static var PASSES:Number = 16; static var AGENTS:Number = 21; static var ANIMA:Number = 24; // places: ten things you wear (as SwlPadGear.PLACES), six abilities, five passives, three agents, the anima
    static var SAME:Number = 0; static var OTHER:Number = 1; static var GONE:Number = 2; // as it is now; something else is there now; not with you
    static function num(n:Number):Number { return n > 0 ? n : 0; }

    // ---- items ----
    static function id(it:Object):Number { return num(Number(it.m_ACGItem.m_TemplateID0)); }
    static function like(a:Object, b:Object):Boolean { return a != undefined && b != undefined && (id(a) > 0 && id(a) == id(b) || a.m_Name == b.m_Name); }
    static function same(a:Object, b:Object):Boolean { return like(a, b) && a.m_Name == b.m_Name && num(a.m_Rank) == num(b.m_Rank); } // the name has glyph and signet in it. Experience is left out: it grows while you play
    static function place(e:Object, taken:Array):Number { // which of our ten places; -1: none of them
        var it:Object = e.m_InventoryItem; var E:Object = _global.Enums.ItemEquipLocation; var T:Object = _global.Enums.ItemType; if (it == undefined) return -1;
        if (it.m_ItemType == T.e_ItemType_Weapon) { var first:Boolean = e.m_Position == 600 || e.m_Position == E.e_Wear_First_WeaponSlot; return first ? 0 : taken[1] == undefined ? 1 : 0; } // 600: as the game's own window tells them apart
        if (it.m_ItemType == T.e_ItemType_Gadget) return 2; var P:Array = SwlPadGear.PLACES; var i:Number; for (i = 3; i < P.length; i++) if (E[P[i][0]] != undefined && E[P[i][0]] == e.m_Position) return i; for (i = 3; i < P.length; i++) if (E[P[i][0]] != undefined && E[P[i][0]] == it.m_DefaultPosition) return i;
        for (i = 3; i < P.length; i++) if (it.m_Placement != undefined && (it.m_Placement | 0) == (1 << (24 + Number(P[i][0].substr(9))))) return i; return -1; // a bit for each talisman, from 1 << 25 on
    }

    // ---- a build ----
    static function read(b:Object):Array { // what stands in each of the places: an item, the data of an ability, the number of an agent, [damage, survivability, healing]
        var o:Array = []; if (b == undefined) return o; var i:Number; var a:Array = b.m_ItemArray; for (i = 0; i < a.length; i++) { var p:Number = place(a[i], o); if (p >= 0) o[p] = a[i].m_InventoryItem; }
        var A:Number = _global.Enums.ActiveAbilityShortcutSlots.e_PrimaryShortcutBarFirstSlot; if (A == undefined) A = SwlPadBar.inst.spellBase; var P:Number = _global.Enums.PassiveAbilityShortcutSlots.e_PassiveShortcutBarFirstSlot; a = b.m_AbilityArray;
        for (i = 0; i < a.length; i++) { var s:Object = a[i].m_SpellData; if (!(s.m_Id > 0)) continue; var n:Number = a[i].m_Position; if (n >= A && n < A + SwlPadSkills.ACTIVE_SLOTS) o[ACTS + n - A] = s; else if (n >= P && n < P + SwlPadSkills.PASSIVE_SLOTS) o[PASSES + n - P] = s; }
        a = b.m_SupportingAgents; for (i = 0; i < 3; i++) if (a[i] > 0) o[AGENTS + i] = a[i]; var h:Number = b.m_TriangleHealingRatio; var t:Number = b.m_TriangleHealthRatio; if (h >= 0 && t >= 0 && h + t <= 100) o[ANIMA] = [100 - h - t, t, h]; return o;
    }
    static function keep(o:Object, k:String, e:Object):Void { if (o[k] == undefined) o[k] = []; o[k].push(e); }
    static function carried():Object { // all you wear and carry, by number and by name
        var o:Object = {}; var B:SwlPadBar = SwlPadBar.inst; for (var v:Number = 0; v < 2; v++) { var from:Object = v ? B.gadgets : B.bag; var n:Number = from.GetMaxItems(); for (var i:Number = 0; i < n; i++) { var it:Object = from.GetItemAt(i); if (it == undefined) continue; var e:Object = {it:it, inv:from, at:i, worn:v == 1}; if (id(it)) keep(o, "t" + id(it), e); keep(o, "n" + it.m_Name, e); } } return o;
    }
    static function find(it:Object, all:Object):Object { var a:Array = all["t" + id(it)]; if (a == undefined) a = all["n" + it.m_Name]; for (var i:Number = 0; i < a.length; i++) if (same(it, a[i].it)) return a[i]; return a[a.length - 1]; } // {it, inv, at, worn}: the same, or else one that has another level or glyph by now
    static function agent(n:Number):Object { return n > 0 && AgentSystem.HasAgent(n) ? AgentSystem.GetAgentById(n) : undefined; }
    static function state(i:Number, w:Object, n:Object, all:Object):Number { // w: in the build, n: now. What a build has nothing for it leaves alone
        if (w == undefined) return SAME; if (i < ACTS) return same(w, n) ? SAME : find(w, all) == undefined ? GONE : like(w, n) ? SAME : OTHER;
        if (i < AGENTS) return w.m_Id == n.m_Id ? SAME : OTHER; if (i < ANIMA) return Number(w) == Number(n) ? SAME : agent(Number(w)) == undefined ? GONE : OTHER; return w.join() == n.join() ? SAME : OTHER;
    }
    static function compare(b:Array, now:Array, all:Object):Object { // {each, other, gone, any}: how it stands in each place, and how many of them
        var o:Object = {each:[], other:0, gone:0, any:false}; for (var i:Number = 0; i < SPOTS; i++) { var s:Number = state(i, b[i], now[i], all); o.each.push(s); if (s == OTHER) o.other++; if (s == GONE) o.gone++; if (b[i] != undefined) o.any = true; } return o;
    }
    static function print(b:Array):String { var a:Array = []; for (var i:Number = 0; i < SPOTS; i++) { var x:Object = b[i]; a.push(x == undefined ? "" : i < ACTS ? x.m_Name + ":" + num(x.m_Rank) : i < AGENTS ? x.m_Id : String(x)); } return a.join(";"); }
    static function worn():String { var a:Array = []; var p:Array = SwlPadGear.places(); for (var i:Number = 0; i < p.length; i++) a.push(SwlPadCells.kind(SwlPadBar.inst.gadgets.GetItemAt(p[i].pos))); return a.join("|"); } // quick enough to be asked in every frame while a question stands

    // ---- words ----
    static function place_(i:Number):String { return i < ACTS ? SwlPadGear.PLACES[i][1] : i < PASSES ? "Ability " + (i - ACTS + 1) : i < AGENTS ? "Passive skill " + (i - PASSES + 1) : i < ANIMA ? "Agent " + (i - AGENTS + 1) : "Anima"; }
    static function name(i:Number, w:Object):String { if (w == undefined) return "Empty"; if (i < AGENTS) return w.m_Name; if (i == ANIMA) return w.join(" / "); var g:Object = agent(Number(w)); return g == undefined ? "An agent you do not have" : SwlPadQuestData.plain(g.m_Name); }
    static function level(it:Object):String { return it.m_Rank > 1 ? ", level " + it.m_Rank : ""; }
    static function about(i:Number, w:Object, n:Object, s:Number, all:Object):String { // how this place stands
        if (w == undefined) return n == undefined ? "" : "The build has nothing here, so what you have now should stay."; if (s == GONE) return i < ACTS ? "Not worn and not in your bags." : "You do not have this agent.";
        if (i < ACTS) { var f:Object = find(w, all).it; if (!same(w, f)) return "Yours has changed since: it is " + f.m_Name + level(f) + " now. If the game does not find it, save the build again."; }
        if (s == SAME) return i < ACTS ? "You wear this now." : i < AGENTS ? "You use this now." : "The same as now."; return "Now: " + name(i, n) + (i < ACTS ? level(n) : "") + ".";
    }
}
