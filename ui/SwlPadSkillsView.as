// Draws the abilities window; what it shows and what the buttons do is in SwlPadSkills.
import com.GameInterface.FeatData;
import com.GameInterface.SpellBase;
class SwlPadSkillsView {
    static var W:Number = 760; static var H:Number = 486; static var RX:Number = 476; static var RW:Number = 260;
    static var FACES:Array = ["D-pad up", "D-pad right", "D-pad down", "D-pad left", "Triangle", "Circle", "Cross", "Square"]; // same order as SwlPadCfg.SLOTS
    var mc:MovieClip; var s:SwlPadSkills; var list:SwlPadList; var pages:Array; var tabs:Array; var dots:Array; var cells:Array; var big:Object; var shownText:String;
    var pts:SwlPadHint; var name:TextField; var type:TextField; var state:SwlPadHint; var desc:TextField; var ask:MovieClip; var words:SwlPadHint; var info:TextField; var help:SwlPadHint;
    function SwlPadSkillsView(m:MovieClip, owner:SwlPadSkills) {
        mc = m; s = owner; pages = []; tabs = []; dots = []; cells = []; SwlPadArt.panel(mc, W, H, "Abilities"); var S:Number = SwlPadBar.SIZE;
        pages = SwlPadArt.strip(mc, "page", 140, 11, 246, 5, ["Active", "Passive"]); pts = new SwlPadHint(mc, "points", W - 322, 13, 300, 14, "right", false, 0xFFD98A);
        var arms:Array = []; for (var a:Number = 0; a < SwlPadSkills.WEAPONS.length; a++) arms.push(SwlPadSkills.WEAPONS[a][0]); tabs = SwlPadArt.strip(mc, "w", 16, 46, W - 32, 2, arms, "D-pad left", "D-pad right"); // 9 weapons
        for (var w:Number = 0; w < tabs.length; w++) { var t:MovieClip = tabs[w]; var d:MovieClip = SwlPadArt.clip(t, "dot"); SwlPadArt.box(d, 35, 26, 7, 3, 1, 0xFFD24A, 100); dots.push(d); } // the mark: a weapon you carry
        list = new SwlPadList(mc, "list", s.host, 24, 84, 426, 10, 27, 76);
        big = cell(SwlPadArt.clip(mc, "big"), RX, 86); big.pick._visible = false;
        name = lines("name", RX + 52, 83, RW - 52, 16, 2, true, 0xFFFFFF); type = SwlPadArt.text(mc, "type", RX, 134, RW, 13, "left", false, 0xFFFFFF);
        state = new SwlPadHint(mc, "state", RX, 156, RW, 13, "left", false, 0xE6EDF7); desc = lines("desc", RX, 234, RW, 12, 7, false, 0x9FB2CC);
        ask = SwlPadArt.clip(mc, "ask"); ask._x = RX - 4; ask._y = 230; SwlPadArt.box(ask, 0, 0, RW + 8, 122, 8, 0x2A2412, 100); SwlPadArt.ring(ask, 0, 0, RW + 8, 122, 8, 2, 0xFFD24A, 100);
        words = new SwlPadHint(ask, "t", 12, 10, RW - 16, 14, "left", false, 0xFFFFFF);
        for (var c:Number = 0; c < SwlPadSkills.ACTIVE_SLOTS; c++) {
            var k:MovieClip = SwlPadArt.clip(mc, "slot" + c); var e:Object = cell(k, 26 + c * 119, 368);
            e.name = SwlPadArt.text(k, "n", S + 5, -2, 70, 11, "left", false, 0xE6EDF7); e.name.multiline = e.name.wordWrap = true; e.name._height = 32; e.key = new SwlPadHint(k, "k", S + 5, 25, 74, 11, "left", false, 0x8FC1FF); cells.push(e);
        }
        info = SwlPadArt.text(mc, "info", 24, 424, W - 48, 13, "center", false, 0xFFD98A); help = new SwlPadHint(mc, "help", 14, H - 32, W - 28, 12, "center", false, 0x9FB2CC);
    }
    function lines(n:String, x:Number, y:Number, w:Number, size:Number, count:Number, bold:Boolean, col:Number):TextField { var t:TextField = SwlPadArt.text(mc, n, x, y, w, size, "left", bold, col); t.multiline = t.wordWrap = true; t._height = size * 1.33 * count + 5; return t; }
    function cell(k:MovieClip, x:Number, y:Number):Object {
        k._x = x; k._y = y; var S:Number = SwlPadBar.SIZE; SwlPadArt.box(k, 0, 0, S, S, 5, 0x1A212D, 80); var art:MovieClip = SwlPadArt.clip(k, "art"); var edge:MovieClip = SwlPadArt.clip(k, "edge"); SwlPadArt.ring(edge, 0, 0, S, S, 5, 1, 0xFFFFFF, 25);
        var pick:MovieClip = SwlPadArt.clip(k, "pick"); SwlPadArt.ring(pick, -2, -2, S + 4, S + 4, 7, 3, 0xFFD24A, 100); return {mc:k, art:art, pick:pick, icon:undefined, path:""};
    }
    static function kind(f:FeatData):Object { // label and the colour the game gives this type
        var t:Object = _global.Enums.SpellItemType; switch (f.m_SpellType) {
            case t.eBuilderAbility: return {n:"Basic", c:0xFFFFFF}; case t.eConsumerAbility: return {n:"Power", c:0xE88080}; case t.eMagicSpell: return {n:"Special", c:0xA9A9F2}; case t.eEliteActiveAbility: return {n:"Elite", c:0xF7E770};
            case t.ePassiveAbility: return {n:"Passive", c:0xE99DE5}; case t.eElitePassiveAbility: return {n:"Elite passive", c:0xF7E770}; }
        return {n:"Permanent bonus", c:0x8FD6C0};
    }
    function button(pos:Number):String { for (var i:Number = 0; i < 16; i++) if (s.host.slots[i].kind == "spell" && s.host.slots[i].pos == pos) return (i < 8 ? "L2 + " : "R2 + ") + FACES[i % 8]; return ""; }
    function unit():String { return SwlPadIcon.coin(SwlPadSkills.token(s.page)); }
    function row(f:FeatData, cap:Object):Object {
        var at:Number = cap == undefined && s.canEquip(f) ? s.slotOf(f.m_Spell) : -1; var open:Boolean = !f.m_Trained && f.m_CanTrain && s.unlock() == undefined;
        return {id:f.m_Id, name:cap == undefined ? f.m_Name : "Capstone " + (cap.have < cap.all ? cap.have + 1 : cap.all) + " of " + cap.all, icon:SwlPadBar.path(f.m_IconID), colour:cap == undefined ? kind(f).c : 0x8FD6C0, dim:!f.m_Trained && !open, mark:at >= 0, faded:!f.m_Trained,
            coins:!f.m_Trained && open ? f.m_Cost + " " + unit() : "", value:at >= 0 ? "slot " + (at + 1) : f.m_Trained ? "learned" : "locked"};
    }
    function draw():Void {
        var i:Number; for (i = 0; i < 2; i++) SwlPadArt.lit(pages[i], i == s.page); for (i = 0; i < tabs.length; i++) { SwlPadArt.lit(tabs[i], i == s.weapon); dots[i]._visible = s.worn(i) > 0; }
        var unit:String = this.unit(); var have:Number = s.points(); pts.text = have + " " + unit + " to spend"; var cap:Object = s.capstones();
        var a:Array = []; for (i = 0; i < s.ids.length; i++) { var g:FeatData = SwlPadSkills.feat(s.ids[i]); if (g != undefined) a.push(row(g)); } if (!s.page && cap.feat != undefined) a.push(row(cap.feat, cap));
        list.set(a); for (i = 0; i < list.rows; i++) list.lines[i].art._alpha = list.items[list.top + i].faded ? 45 : 100; list.mc._alpha = s.placing ? 45 : 100;
        for (i = 0; i < cells.length; i++) { var c:Object = cells[i]; c.mc._visible = i < s.slots(); if (!c.mc._visible) continue; var l:Object = s.slotLook(i); s.host.setIcon(c, l == undefined ? "" : SwlPadBar.path(l.icon)); c.name.text = l == undefined ? "Empty" : l.name; c.name.textColor = l == undefined ? 0x76839A : 0xE6EDF7;
            var b:String = s.page ? "" : button(s.first() + i); c.key.text = b == "" ? "Slot " + (i + 1) : b; c.pick._visible = s.placing && i == s.slot; }
        detail(s.current(), cap, have, unit);
        info.text = s.wait != undefined ? "Waiting for the game..." : s.placing ? "Choose a slot for " + s.current().m_Name + ". " + (s.slotOf(s.current().m_Spell) < 0 ? "What is there is replaced." : "The two slots trade places.") : s.said != "" ? s.said : s.closed();
    }
    function detail(f:FeatData, cap:Object, have:Number, unit:String):Void {
        big.mc._visible = f != undefined; ask._visible = s.asking != undefined; desc._visible = !ask._visible;
        if (f == undefined) { name.text = type.text = desc.text = ""; state.text = "The game lists nothing here yet."; help.text = "Circle: close"; return; }
        s.host.setIcon(big, SwlPadBar.path(f.m_IconID)); var top:Boolean = s.capstone(f); name.text = f.m_Name; var k:Object = top ? {n:"Capstone, " + cap.have + " of " + cap.all + " learned", c:0x8FD6C0} : kind(f); type.text = SwlPadSkills.WEAPONS[s.weapon][0] + "   " + k.n; type.textColor = k.c;
        var can:Boolean = s.canEquip(f); var at:Number = can ? s.slotOf(f.m_Spell) : -1; var lock:FeatData = s.unlock(); var t:String; var act:String = "";
        if (f.m_Trained) { t = !can ? (top ? "All capstones learned." : "Learned, always active.") : at < 0 ? "Learned, not equipped." : "Equipped in slot " + (at + 1) + "."; if (can) act = at < 0 ? "Cross: equip     " : "Cross: move     Triangle: unequip     ";
            if (!s.page && can && s.worn(s.weapon) == 0) t += "\nYou do not carry this weapon now, so it will not work."; }
        else if (lock != undefined) { t = "This weapon is still locked. Unlocking it costs " + lock.m_Cost + " " + SwlPadIcon.named(201, SwlPadSkills.marks()) + ", in the game's own window."; act = "Cross: open the game's window     "; }
        else if (!f.m_CanTrain) { var need:FeatData = SwlPadSkills.feat(f.m_DependencyId1); t = "Locked. " + (need != undefined && !need.m_Trained ? "Needs " + need.m_Name + " first." : "The game does not let you learn it yet.") + "\nIt costs " + f.m_Cost + " " + unit + "."; }
        else { t = "You can learn this for " + f.m_Cost + " " + unit + "." + (have < f.m_Cost ? "\nYou have " + have + ", so " + (f.m_Cost - have) + " more needed." : ""); if (have >= f.m_Cost) act = "Cross: learn     "; }
        state.text = t; state.textColor = f.m_Trained ? 0x9BE3B0 : f.m_CanTrain && lock == undefined ? 0xFFD98A : 0xB4C2D6;
        var d:String = isNaN(f.m_Spell) || !can ? "" : SwlPadQuestData.plain(SpellBase.GetSpellDescription(f.m_Spell)); if (d != shownText) { shownText = d; desc.text = d; }
        if (ask._visible) words.text = "Learn " + (top ? "the next capstone" : f.m_Name) + "?\nIt costs " + s.asking.cost + " " + unit + ". You have " + have + " and keep " + (have - s.asking.cost) + ".\n\nCross: learn it     Square: no";
        help.text = ask._visible ? "Cross: spend " + s.asking.cost + " " + unit + "     Square: do not spend" : s.placing ? "Left / Right: slot     Cross: put here     " + (s.spellAt(s.slot) ? "Triangle: empty this slot     " : "") + "Square: back" : act + "Circle: close";
    }
}
