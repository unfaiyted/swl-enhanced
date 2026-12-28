// Draws the abilities window; what it shows and what the buttons do is in SwlPadSkills.
import com.GameInterface.FeatData;
import com.GameInterface.SpellBase;
class SwlPadSkillsView {
    static var W:Number = 760; static var H:Number = 486; static var RX:Number = 476; static var RW:Number = 260;
    static var FACES:Array = ["D-pad up", "D-pad right", "D-pad down", "D-pad left", "Triangle", "Circle", "Cross", "Square"]; // same order as SwlPadCfg.SLOTS
    var mc:MovieClip; var s:SwlPadSkills; var list:SwlPadList; var pages:Array; var tabs:Array; var dots:Array; var cells:Array; var big:SwlPadSlot; var shownText:String;
    var pts:SwlPadHint; var name:TextField; var type:TextField; var state:SwlPadHint; var desc:TextField; var ask:SwlPadSure; var info:TextField; var help:SwlPadHint;
    function SwlPadSkillsView(m:MovieClip, owner:SwlPadSkills) {
        mc = m; s = owner; pages = []; tabs = []; dots = []; cells = []; SwlPadArt.panel(mc, W, H, "Abilities"); var S:Number = SwlPadBar.SIZE;
        pages = SwlPadArt.strip(mc, "page", 140, 11, 246, 5, ["Active", "Passive"]); pts = new SwlPadHint(mc, "points", W - 322, 13, 300, 14, "right", false, SwlPadArt.COIN);
        var arms:Array = []; for (var a:Number = 0; a < SwlPadSkills.WEAPONS.length; a++) arms.push(SwlPadSkills.WEAPONS[a][0]); tabs = SwlPadArt.strip(mc, "w", 16, 46, W - 32, 2, arms, "D-pad left", "D-pad right"); // 9 weapons
        var each:Number = (W - 32 - 66 + 2) / 9 - 2; for (var w:Number = 0; w < tabs.length; w++) { var t:MovieClip = tabs[w]; var d:MovieClip = SwlPadArt.clip(t, "dot"); SwlPadArt.box(d, 8, 23, each - 16, 3, 0, SwlPadArt.GOLD, 100); dots.push(d); } // the mark: a weapon you carry
        list = new SwlPadList(mc, "list", s.host, 24, 84, 426, 10, 27, 76); SwlPadArt.group(mc, RX - 12, 78, RW + 24, 280);
        big = new SwlPadSlot(mc, "big", RX, 86);
        name = lines("name", RX + 52, 83, RW - 52, 16, 2, true, SwlPadArt.TEXT); type = SwlPadArt.text(mc, "type", RX, 134, RW, 13, "left", false, SwlPadArt.TEXT);
        state = new SwlPadHint(mc, "state", RX, 156, RW, 13, "left", false, SwlPadArt.TEXT); desc = lines("desc", RX, 230, RW, 13, 7, false, SwlPadArt.SOFT);
        ask = new SwlPadSure(mc, "ask", RX - 4, 230, RW + 8, 78);
        for (var c:Number = 0; c < SwlPadSkills.ACTIVE_SLOTS; c++) {
            var e:Object = {slot:new SwlPadSlot(mc, "slot" + c, 26 + c * 119, 368)}; var k:MovieClip = e.slot.mc;
            e.name = SwlPadArt.text(k, "label", S + 4, -5, 74, 13, "left", false, SwlPadArt.TEXT); e.name.multiline = e.name.wordWrap = true; e.name._height = 38; e.key = new SwlPadHint(k, "k", S + 6, 30, 74, 13, "left", false, SwlPadArt.FAINT); cells.push(e);
        }
        info = SwlPadArt.text(mc, "info", 24, 424, W - 48, 14, "center", false, SwlPadArt.COIN); help = new SwlPadHint(mc, "help", 14, H - 32, W - 28, 13, "center", false, SwlPadArt.SOFT);
    }
    function lines(n:String, x:Number, y:Number, w:Number, size:Number, count:Number, bold:Boolean, col:Number):TextField { var t:TextField = SwlPadArt.text(mc, n, x, y, w, size, "left", bold, col); t.multiline = t.wordWrap = true; t._height = size * 1.33 * count + 5; return t; }
    static function kind(f:FeatData):Object { // label and the colour the game gives this type
        var t:Object = _global.Enums.SpellItemType; switch (f.m_SpellType) {
            case t.eBuilderAbility: return {n:"Basic", c:SwlPadArt.TEXT}; case t.eConsumerAbility: return {n:"Power", c:0xE88080}; case t.eMagicSpell: return {n:"Special", c:0xA9A9F2}; case t.eEliteActiveAbility: return {n:"Elite", c:0xF7E770};
            case t.ePassiveAbility: return {n:"Passive", c:0xE99DE5}; case t.eElitePassiveAbility: return {n:"Elite passive", c:0xF7E770}; }
        return {n:"Permanent bonus", c:SwlPadArt.GOOD};
    }
    function button(pos:Number):String { for (var i:Number = 0; i < 16; i++) if (s.host.slots[i].kind == "spell" && s.host.slots[i].pos == pos) return (i < 8 ? "L2 + " : "R2 + ") + FACES[i % 8]; return ""; }
    function unit():String { return SwlPadIcon.coin(SwlPadSkills.token(s.page)); }
    function row(f:FeatData, cap:Object):Object {
        var at:Number = cap == undefined && s.canEquip(f) ? s.slotOf(f.m_Spell) : -1; var open:Boolean = !f.m_Trained && f.m_CanTrain && s.unlock() == undefined;
        return {id:f.m_Id, name:cap == undefined ? f.m_Name : "Capstone " + (cap.have < cap.all ? cap.have + 1 : cap.all) + " of " + cap.all, icon:SwlPadBar.path(f.m_IconID), edge:0x666666, line:f.m_ColorLine, colour:cap == undefined ? kind(f).c : SwlPadArt.GOOD, dim:!f.m_Trained && !open, mark:at >= 0, faded:!f.m_Trained,
            coins:!f.m_Trained && open ? SwlPadQuestData.number(f.m_Cost) + " " + unit() : "", value:at >= 0 ? "slot " + (at + 1) : f.m_Trained ? "learned" : "locked"};
    }
    function draw():Void {
        var i:Number; for (i = 0; i < 2; i++) SwlPadArt.lit(pages[i], i == s.page); for (i = 0; i < tabs.length; i++) { SwlPadArt.lit(tabs[i], i == s.weapon); dots[i]._visible = s.worn(i) > 0; }
        var unit:String = this.unit(); var have:Number = s.points(); pts.text = SwlPadQuestData.number(have) + " " + unit + " to spend"; var cap:Object = s.capstones();
        var a:Array = []; for (i = 0; i < s.ids.length; i++) { var g:FeatData = SwlPadSkills.feat(s.ids[i]); if (g != undefined) a.push(row(g)); } if (!s.page && cap.feat != undefined) a.push(row(cap.feat, cap));
        list.set(a); for (i = 0; i < list.rows; i++) list.lines[i].art._alpha = list.items[list.top + i].faded ? 45 : 100; list.mc._alpha = s.placing ? 45 : 100;
        for (i = 0; i < cells.length; i++) { var c:Object = cells[i]; c.slot.mc._visible = i < s.slots(); if (!c.slot.mc._visible) continue; var l:Object = s.slotLook(i); s.host.setIcon(c.slot, l == undefined ? "" : SwlPadBar.path(l.icon)); c.slot.dress(l == undefined ? -1 : 0xE1E1E1, l.line, 0); c.name.text = l == undefined ? "Empty" : l.name; var w2:String = c.name.text; while (c.name.maxscroll > 1 && w2.length > 3) { w2 = w2.substr(0, w2.length - 1); c.name.text = w2 + "..."; } c.name.textColor = l == undefined ? SwlPadArt.OFF : SwlPadArt.TEXT;
            var b:String = s.page ? "" : button(s.first() + i); c.key.text = b == "" ? "Slot " + (i + 1) : b; c.slot.pick._visible = s.placing && i == s.slot; }
        detail(s.current(), cap, have, unit);
        SwlPadArt.label(info, s.wait != undefined ? "Waiting for the game..." : s.placing ? "Choose a slot for " + s.current().m_Name + ". " + (s.slotOf(s.current().m_Spell) < 0 ? "What is there is replaced." : "The two slots trade places.") : s.said != "" ? s.said : s.closed()); info.textColor = s.wait != undefined || s.placing ? SwlPadArt.TEXT : s.said != "" && !s.bad ? SwlPadArt.GOOD : SwlPadArt.BAD;
    }
    function detail(f:FeatData, cap:Object, have:Number, unit:String):Void {
        big.mc._visible = f != undefined; var asks:Boolean = s.asking != undefined; if (!asks) ask.no(); desc._visible = !asks;
        if (f == undefined) { name.text = type.text = desc.text = ""; state.textColor = SwlPadArt.FAINT; state.text = "Waiting for the game..."; help.text = s.host.help([]); return; }
        s.host.setIcon(big, SwlPadBar.path(f.m_IconID)); big.dress(0xE1E1E1, f.m_ColorLine, 0); var top:Boolean = s.capstone(f); SwlPadArt.words(name, f.m_Name); var k:Object = top ? {n:"Capstone, " + cap.have + " of " + cap.all + " learned", c:SwlPadArt.GOOD} : kind(f); SwlPadArt.label(type, SwlPadSkills.WEAPONS[s.weapon][0] + "   " + k.n); type.textColor = k.c;
        var can:Boolean = s.canEquip(f); var at:Number = can ? s.slotOf(f.m_Spell) : -1; var lock:FeatData = s.unlock(); var t:String; var act:Array = [];
        if (f.m_Trained) { t = !can ? (top ? "All capstones learned." : "Learned, always active.") : at < 0 ? "Learned, not equipped." : "Equipped in slot " + (at + 1) + "."; if (can) act = at < 0 ? ["Cross: equip"] : ["Cross: move", "Triangle: unequip"];
            if (!s.page && can && s.worn(s.weapon) == 0) t += "\nYou do not carry this weapon now, so it will not work."; }
        else if (lock != undefined) { t = "This weapon is still locked. Unlocking it costs " + SwlPadQuestData.number(lock.m_Cost) + " " + SwlPadIcon.named(201, SwlPadSkills.marks()) + ", in the game's own window."; }
        else if (!f.m_CanTrain) { var need:FeatData = SwlPadSkills.feat(f.m_DependencyId1); t = "Locked. " + (need != undefined && !need.m_Trained ? "Needs " + need.m_Name + " first." : "The game does not let you learn it yet.") + "\nIt costs " + SwlPadQuestData.number(f.m_Cost) + " " + unit; }
        else { t = "You can learn this for " + SwlPadQuestData.number(f.m_Cost) + " " + unit + (have < f.m_Cost ? "\nYou have " + SwlPadQuestData.number(have) + ", so " + SwlPadQuestData.number(f.m_Cost - have) + " more needed." : ""); if (have >= f.m_Cost) act = ["Cross: learn"]; }
        state.text = t; state.textColor = f.m_Trained ? SwlPadArt.GOOD : f.m_CanTrain && lock == undefined ? SwlPadArt.COIN : SwlPadArt.SOFT;
        var d:String = isNaN(f.m_Spell) || !can ? "" : SwlPadQuestData.plain(SpellBase.GetSpellDescription(f.m_Spell)); if (d != shownText) { shownText = d; SwlPadArt.words(desc, d); }
        if (asks) ask.show("Cross again: learn " + (top ? "the next capstone" : f.m_Name) + "\nCosts " + SwlPadQuestData.number(s.asking.cost) + " of your " + SwlPadQuestData.number(have) + " " + unit);
        help.text = asks ? s.host.helpAsk("learn") : s.host.help(s.placing ? ["Cross: put here", s.spellAt(s.slot) ? "Triangle: empty this slot" : "", "Left / Right: slot"] : act.concat(["R3: the game's window"]));
    }
}
