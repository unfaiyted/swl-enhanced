// The side of the abilities window: what the chosen thing is, what it does, how it stands, and what Cross does with it now.
import com.GameInterface.FeatData;
class SwlPadSkillPanel {
    static var W:Number = 262; static var H:Number = 548; static var IN:Number = 14; // IN: from the edge to the texts
    var mc:MovieClip; var s:SwlPadSkills; var tone:MovieClip; var toned:Number; var big:SwlPadSkillNode; var name:TextField; var type:TextField; var about:TextField; var times:MovieClip; var cast:TextField; var again:TextField; var desc:TextField; var state:SwlPadHint; var ask:SwlPadSure; var act:MovieClip; var does:SwlPadHint; var shown:String; var cut:Boolean; var facts:Object; var all:MovieClip; // cut: the description did not fit
    function SwlPadSkillPanel(p:MovieClip, owner:SwlPadSkills, x:Number, y:Number) {
        mc = SwlPadArt.clip(p, "panel"); mc._x = x; mc._y = y; s = owner; shown = ""; cut = false; SwlPadArt.group(mc, 0, 0, W, H); all = SwlPadArt.clip(mc, "all"); tone = SwlPadArt.clip(all, "tone"); var w:Number = W - 2 * IN;
        big = new SwlPadSkillNode(all, "big"); name = lines("name", 82, 10, W - 82 - 8, 17, 3, true, SwlPadArt.TEXT);
        type = SwlPadArt.text(all, "type", IN, 84, w, 15, "left", false, SwlPadArt.TEXT); about = lines("about", IN, 106, w, 13, 2, false, SwlPadArt.SOFT);
        times = SwlPadArt.clip(all, "times"); cast = time(0, "CastTimeIcon", "Cast time"); again = time(1, "ReCastTimeIcon", "Recharge");
        SwlPadArt.rule(all, IN, 152, w, 1, 55); desc = lines("desc", IN, 160, w, 13, 11, false, SwlPadArt.SOFT); SwlPadArt.rule(all, IN, 368, w, 1, 55);
        state = new SwlPadHint(all, "state", IN, 376, w, 13, "left", false, SwlPadArt.TEXT); state.room = 122; ask = new SwlPadSure(all, "ask", 8, 374, W - 16, 122);
        act = SwlPadArt.clip(all, "act"); act._x = IN; act._y = H - 46; SwlPadArt.plate(act, 0, 0, w, 32, 3, 100); does = new SwlPadHint(act, "t", 4, 5, w - 8, 14, "center", false, SwlPadArt.TEXT);
    }
    function lines(n:String, x:Number, y:Number, w:Number, size:Number, count:Number, bold:Boolean, col:Number):TextField { var t:TextField = SwlPadArt.text(all, n, x, y, w, size, "left", bold, col); t.multiline = t.wordWrap = true; t._height = size * 1.33 * count + 6; return t; }
    function time(i:Number, pic:String, words:String):TextField { var y:Number = 104 + i * 22; var w:Number = SwlPadIcon.put(times, "pic" + i, pic, IN, y + 2, 17); var x:Number = w > 0 ? IN + 24 : IN - 2; SwlPadArt.label(SwlPadArt.text(times, "l" + i, x, y, 92, 13, "left", false, SwlPadArt.FAINT), words); return SwlPadArt.text(times, "v" + i, x + 92, y, 90, 13, "left", false, SwlPadArt.TEXT); }
    static function n(v:Number):String { return SwlPadQuestData.number(v); }
    function cost(v:Number):String { return "{#FFD98A}" + n(v) + "{#} " + SwlPadIcon.coin(SwlPadSkills.token(s.page)); }

    function draw(node:Object, f:FeatData):Void {
        all._visible = f != undefined; if (f == undefined) { ask.no(); return; } var top:Boolean = node.id == SwlPadSkillTree.CAP; var can:Boolean = s.canEquip(f); var k:Object = SwlPadSkillFacts.kind(f, top); var cap:Object = top ? s.capstones() : undefined; var at:Number = can ? s.slotOf(f.m_Spell) : -1;
        var key:String = f.m_Id + "/" + f.m_Trained + SwlPadArt.grown + s.weapon; if (key != shown) { shown = key; fill(node, f, k, top, can); }
        s.host.setIcon(big, SwlPadBar.path(f.m_IconID)); big.dress(node.shape, node.state == SwlPadSkillNode.ON ? SwlPadSkillNode.ON : SwlPadSkillNode.HAVE, f.m_ColorLine, SwlPadSkillFacts.elite(f), 0);
        var asks:Boolean = s.asking != undefined; if (!asks) ask.no(); state.visible = !asks; state.text = how(node, f, top, can, at, cap); var g:Number = node.state; state.textColor = g <= SwlPadSkillNode.HAVE || g == SwlPadSkillNode.CAN ? SwlPadArt.TEXT : SwlPadArt.SOFT;
        if (asks) ask.show("Cross again: learn " + (top ? "the next capstone" : f.m_Name) + "\nIt costs " + n(s.asking.cost) + " of your " + n(s.points()) + " " + SwlPadIcon.coin(SwlPadSkills.token(s.page)) + (can ? "" : "\nIt counts at once, without a slot."));
        var d:String = s.verb(node, f); act._visible = d != "" && !asks; does.text = d == "" ? "" : "Cross: " + (g == SwlPadSkillNode.CAN ? "learn for " + n(f.m_Cost) + " " + SwlPadIcon.coin(SwlPadSkills.token(s.page)) : d);
    }
    function fill(node:Object, f:FeatData, k:Object, top:Boolean, can:Boolean):Void { // what changes only with the choice
        if (toned != k.c) { toned = k.c; SwlPadArt.wipe(tone); var g:MovieClip = SwlPadArt.fade(tone, 1, 1, W - 2, 150, true, [k.c, k.c], [k.c == SwlPadArt.TEXT ? 12 : 24, 0], [0, 255]); SwlPadArt.path(g, 1, 1, W - 2, 150, 4); g.endFill(); } // a breath of the kind's colour, as the game does it
        big.put(IN + 28, 42, node.shape == SwlPadSkillNode.ROUND ? 48 : 54); SwlPadArt.words(name, f.m_Name); name._y = 42 - Math.min(name.textHeight, 66) / 2 - 3; SwlPadArt.label(type, k.n); type.textColor = k.c;
        facts = SwlPadSkillFacts.about(f, can); about._visible = k.about != undefined; if (about._visible) SwlPadArt.words(about, k.about); times._visible = !about._visible && (facts.cast != "" || facts.again != ""); SwlPadArt.label(cast, facts.cast); SwlPadArt.label(again, facts.again);
        var t:String = facts.text; if (top) { var c:Object = s.capstones(); t += "\n\n" + c.have + " of " + c.all + " capstones learned. They add up."; } desc["whole"] = undefined; SwlPadArt.words(desc, t); desc.scroll = 1; cut = desc.maxscroll > 1; var i:Number; for (i = 0; i < facts.marks.length; i++) tint(facts.marks[i][0], facts.marks[i][1], facts.marks[i][2]);
        if (cut) { var short:String = t; while (desc.maxscroll > 1 && short.length > 20) { short = short.substr(0, Math.max(20, short.length - 12)); desc.text = short + "..."; } desc["whole"] = t; for (i = 0; i < facts.marks.length; i++) if (facts.marks[i][1] <= short.length) tint(facts.marks[i][0], facts.marks[i][1], facts.marks[i][2]); }
    }
    function roll(d:Number):Boolean { var was:Boolean = desc["whole"] != undefined; if (!SwlPadScroll.field(desc, d)) return false; if (was) for (var i:Number = 0; i < facts.marks.length; i++) tint(facts.marks[i][0], facts.marks[i][1], facts.marks[i][2]); return true; }
    function tint(a:Number, b:Number, col:Number):Void { var f:TextFormat = new TextFormat(); f.color = col; if (desc.text.charAt(a - 1) == " ") a--; if (b > a) desc.setTextFormat(a, b, f); } // from the space before it: a run that begins a line lost its first word (seen off-screen)
    function how(node:Object, f:FeatData, top:Boolean, can:Boolean, at:Number, cap:Object):String { // how it stands, and why
        var N:Object = SwlPadSkillNode; var st:Number = node.state; var have:Number = s.points(); var lock:FeatData = s.unlock(); var good:String = "{#9BE3B0}"; var here:String = s.page == 0 && can && s.worn(s.weapon) == 0 ? "\n{#FFFFFF}You do not carry this weapon now, so it cannot be used." : "";
        if (st == N.ON) { var b:String = s.page ? "" : s.view.button(s.first() + at); return good + "Equipped in slot " + (at + 1) + "{#}" + (b == "" ? "" : "     " + b) + here; }
        if (st == N.HAVE) return can ? good + "Learned.{#} Not equipped, so it does nothing now." + here : top ? good + "All capstones learned.{#}" : good + "Learned and active.{#}\nThere is nothing to equip.";
        if (lock != undefined) return "{#FF8A7A}This weapon is still locked.{#}\nUnlocking it costs " + n(lock.m_Cost) + " " + SwlPadIcon.named(201, SwlPadSkills.marks()) + ", in the game's own window (R3).";
        if (st == N.CAN) return good + "You can learn this now.{#}\nCosts " + cost(f.m_Cost) + "     You have " + n(have) + "." + (can ? "\nThen equip it to use it." : "\nThen it counts at once, without a slot.");
        if (st == N.DEAR) return "{#FF8A7A}Not enough points.{#}\nCosts " + cost(f.m_Cost) + "     You have " + n(have) + ", " + n(f.m_Cost - have) + " more needed.";
        var need:FeatData = SwlPadSkills.feat(f.m_DependencyId1); var last:FeatData = s.tree().before(s.sel()); var why:String = need != undefined && !need.m_Trained ? "Learn " + need.m_Name + " first." : last != undefined && !last.m_Trained ? "The one before it, " + last.m_Name + ", is not learned yet." : "The game does not let you learn it yet.";
        if (top && !(need != undefined && !need.m_Trained)) { var a:Array = s.cluster(11); var c:Number = 0; for (var i:Number = 0; i < a.length; i++) if (SwlPadSkills.feat(a[i].id).m_Trained) c++; why = "The game does not let you learn it yet. " + c + " of the " + a.length + " abilities of this weapon are learned."; }
        return "{#FF8A7A}Locked.{#} " + why + "\nCosts " + cost(f.m_Cost);
    }
}
