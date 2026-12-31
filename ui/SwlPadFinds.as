// Perf's switch "Notices": an achievement, a step of one or a piece of lore without the hitch. The client throws the game's list of all of them away at every find (com.GameInterface.Lore.ClearCache), and the game's notice at once reads the whole list anew,
// thousands of entries with every name, only to learn whether this one may be shown and which picture it has. Here both come from the entry and the headings above it. Measured from the outside in docs/client/uicode.md, "A find reads everything".
// The answers are the same: an entry is in the game's list if it and every heading above it are among what the one above has to show (and, for achievements, belong to the player's faction), and its picture is its own or that of the nearest heading that has one.
// Nobody else is answered differently: while the notice is being built, and only then, the list it asks for is an empty one. The game's achievement window reads the whole list when it opens, as ever after a find.
import com.GameInterface.LoreBase;
class SwlPadFinds {
    static var CLIP:String = "geteffectscontroller"; static var DEEP:Number = 30; // the game's clip with the notices; more headings than there ever are above one another
    static var wish:Boolean = false; static var was:Object; static var lines:Number = 0; // was: the game's own functions while ours stand in for them
    static function want(v:Boolean):Void { wish = v; if (v) look(); else back(); }
    static function look():Void { // the class comes with the first of the game's clips that has it, which may be later than we are
        if (!wish) return; var L:Object = _global.com.GameInterface.Lore; if (L.ShouldShowGetAnimation["was"] != undefined) return; /* ours, or that of our other UI; when that one ends it takes its own away, and we come again */ if (typeof(L.ShouldShowGetAnimation) != "function" || typeof(L.GetDataNodeById) != "function" || typeof(L.GetAchievementTree) != "function" || typeof(L.GetLoreTree) != "function") return;
        var own:Function = L.ShouldShowGetAnimation; if (own["was"] != undefined) own = own["was"]; was = {show:own}; var f:Function = function(id:Number) { return SwlPadFinds.shown(id); }; f["was"] = own; L.ShouldShowGetAnimation = f; SwlPadFinds.say("finds: the notices look for one entry, not at all of them");
    }
    static function back():Void { if (was == undefined) return; var L:Object = _global.com.GameInterface.Lore; L.ShouldShowGetAnimation = was.show; bare(); was = undefined; }
    static function say(s:String):Void { if (lines++ < 40) _global.com.GameInterface.LogBase.Warning("SwlPad", s); }

    // the heading over everything of this kind, and whether what belongs to another faction is left out. undefined: none of these, the game answers itself
    static function tree(id:Number):Object {
        var E:Object = _global.Enums.LoreNodeType; var y:Number = LoreBase.GetTagType(id); if (y == undefined) return undefined; var h:Number; var other:Boolean = false;
        if (y == E.e_Achievement || y == E.e_SubAchievement) { h = E.e_HeaderAchievement; other = true; } else if (y == E.e_Lore) h = E.e_HeaderLore; else if (y == E.e_SeasonalAchievement || y == E.e_SeasonalSubAchievement) h = E.e_HeaderSeasonalAchievement; else if (y == E.e_Title) h = E.e_HeaderTitle;
        if (h == undefined) return undefined; var top:Number = LoreBase.GetHeaderNodeId(h); return top > 0 ? {top:top, faction:other} : undefined;
    }
    static function node(id:Number, t:Object):Object { // as the game's GetDataNodeById, with what a notice asks for. null: not in the list
        var B:Object = LoreBase; var n:Number = id; var pic:Number = 0; for (var i:Number = 0; i < DEEP; i++) {
            if (!(pic > 0)) pic = B.GetIcon(n); if (n == t.top) return {m_Id:id, m_Icon:pic}; var up:Number = B.GetTagParent(n); if (!(up > 0) || (t.faction && !B.HasPlayerFaction(n))) return null;
            var a:Array = B.GetTagChildrenIdArray(up, 0); var k:Number = a.length; while (k > 0 && a[k - 1] != n) k--; if (!(k > 0)) return null; n = up; }
        return null;
    }
    static function shown(id:Number):Boolean {
        var L:Object = _global.com.GameInterface.Lore; if (LoreBase.IsValidId(id) != true) return was.show.call(L, id); var t:Object = tree(id); if (t == undefined) return was.show.call(L, id);
        dress(); var o:Boolean = node(id, t) != null; say("finds: " + id + (o ? " is shown" : " is hidden")); return o;
    }

    // ---- the notice itself ----
    static function dress():Void { // before the game puts its function into the queue, which it does right after asking
        var c:Object = _root[CLIP]; if (c == undefined) return; var N:Array = ["GetAchievement", "GetLore"]; for (var i:Number = 0; i < 2; i++) if (typeof(c[N[i]]) == "function" && c[N[i]].was == undefined) c[N[i]] = lean(c[N[i]]); }
    static function lean(own:Function):Function {
        var f:Function = function() {
            var L:Object = _global.com.GameInterface.Lore; var a:Function = L.GetAchievementTree; var b:Function = L.GetLoreTree; var d:Function = L.GetDataNodeById; L.GetAchievementTree = L.GetLoreTree = function() { return {m_Children:[]}; };
            L.GetDataNodeById = function(id:Number) { var t:Object = SwlPadFinds.tree(id); return t == undefined ? d.apply(L, arguments) : SwlPadFinds.node(id, t); }; own.apply(this, arguments); L.GetAchievementTree = a; L.GetLoreTree = b; L.GetDataNodeById = d;
        }; f["was"] = own; return f;
    }
    static function bare():Void { // everything as it was, also what waits in the queue: a function of ours must not outlive us there
        var c:Object = _root[CLIP]; if (c == undefined) return; var N:Array = ["GetAchievement", "GetLore"]; var i:Number; for (i = 0; i < 2; i++) if (c[N[i]].was != undefined) c[N[i]] = c[N[i]].was;
        var Q:Array = c.m_AnimationQueue; for (i = 0; i < Q.length; i++) if (Q[i].callback.was != undefined) Q[i].callback = Q[i].callback.was; if (c.m_PlayingAnimation.callback.was != undefined) c.m_PlayingAnimation.callback = c.m_PlayingAnimation.callback.was;
    }
}
