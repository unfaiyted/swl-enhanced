// Lore and achievements as the game keeps them: a tree of tags. Read piece by piece: only what is on the screen at once, the counting a little in every frame.
import com.GameInterface.LoreBase;
import com.Utils.ID32;
class SwlPadLoreData {
    static var LORE:Number = 0; static var DEEDS:Number = 1; static var SEASON:Number = 2; static var NAMES:Array = ["Lore", "Achievements", "Seasonal"];
    static var BUDGET:Number = 3; static var MOST:Number = 150; // counting: milliseconds and tags for one frame
    static var all:Object = {}; static var roots:Array = []; static var work:Array = []; static var queued:Array = []; static var news:Array = []; static var recent:Array = []; static var latest:Number; static var version:Number = 0; // news: found but not read, the last one found first; recent: found since the UI started, or read since then
    // A node: id, page, up, kids (undefined until asked for), type, locked, isNew, have and need (single ones below it), fresh (new ones below it), counted

    static function reset():Void { all = {}; roots = []; work = []; queued = []; news = []; recent = []; version++; SwlPadLoreNear.best = []; }
    static var ear:Object = new Object(); // whom the signals belong to; never a class, see SwlPadGroupData
    static function start():Void { var L:Object = LoreBase; L.SignalTagAdded.Connect(onTag, ear); L.SignalTagsReceived.Connect(reset, ear); }
    static function stop():Void { var L:Object = LoreBase; L.SignalTagAdded.Disconnect(onTag, ear); L.SignalTagsReceived.Disconnect(reset, ear); reset(); }

    // ---- the tree ----
    static function E():Object { return _global.Enums.LoreNodeType; }
    static function pageOf(id:Number):Number {
        var y:Number = LoreBase.GetTagType(id); if (y == undefined) return -1; var e:Object = E(); if (y == e.e_Lore || y == e.e_LoreCategory || y == e.e_HeaderLore) return LORE;
        if (y == e.e_Achievement || y == e.e_SubAchievement || y == e.e_AchievementCategory || y == e.e_HeaderAchievement) return DEEDS; return y == e.e_SeasonalAchievement || y == e.e_SeasonalSubAchievement || y == e.e_SeasonalAchievementCategory || y == e.e_HeaderSeasonalAchievement ? SEASON : -1;
    }
    static function node(id:Number, up:Object, page:Number):Object { var n:Object = {id:id, up:up, page:page, have:0, need:0, fresh:0, counted:false}; all["t" + id] = n; return n; }
    static function read(n:Object):Object { if (n.type == undefined) { n.type = LoreBase.GetTagType(n.id); if (n.type == undefined) n.type = -1; n.locked = LoreBase.IsLocked(n.id) != false; var L:Object = LoreBase; n.isNew = !n.locked && L.IsNew(n.id) == true; } return n; }
    static function root(page:Number):Object {
        if (roots[page] != undefined) return roots[page]; var e:Object = E(); var L:Object = LoreBase; var id:Number = L.GetHeaderNodeId(page == LORE ? e.e_HeaderLore : page == DEEDS ? e.e_HeaderAchievement : e.e_HeaderSeasonalAchievement); if (!(id > 0)) return undefined;
        roots[page] = node(id, undefined, page); return roots[page];
    }
    static function kids(n:Object):Array {
        if (n.kids != undefined) return n.kids; var a:Array = LoreBase.GetTagChildrenIdArray(n.id, 0); n.kids = []; if (a == undefined) return n.kids;
        for (var i:Number = 0; i < a.length; i++) if (a[i] > 0 && a[i] != n.id && (n.page != DEEDS || LoreBase.HasPlayerFaction(a[i]))) n.kids.push(node(a[i], n, n.page)); return n.kids;
    }
    static function title(n:Object):String { if (n.name == undefined) n.name = SwlPadQuestData.plain(LoreBase.GetTagName(n.id)); return n.name; }
    static function deed(n:Object):Boolean { var y:Number = read(n).type; return y == E().e_Achievement || y == E().e_SeasonalAchievement; } // one achievement; what is below it are its steps
    static function single(n:Object):Boolean { return deed(n) || (n.type == E().e_Lore && !kids(n).length); } // counts as one thing to find
    static function entry(n:Object):Boolean { return deed(n) || (n.page == LORE && kids(n).length > 0 && !kids(kids(n)[0]).length); } // a page to read: an achievement, or a piece of lore with its parts
    static function shows(n:Object):Boolean { // is there anything to see in it?
        if (n.page == SEASON && !(n.have > 0) && read(n).locked && !season(n)) return false; return deed(n) || kids(n).length > 0;
    }
    static function season(n:Object):Boolean { var T:Object = SwlPadCfg.lib("Utils", "GetGameTweak"); for (var p:Object = n; p != undefined; p = p.up) { var v:Number = T.GetGameTweak("ShowAchievement_" + p.id); if (v != undefined && v != 0) return true; } return false; } // the game hides the holidays that are not on
    static function pages():Array { // the seasonal one only while the game shows it
        var o:Array = [LORE, DEEDS]; var r:Object = root(SEASON); var T:Object = SwlPadCfg.lib("Utils", "GetGameTweak"); if (r != undefined && kids(r).length && (r.have > 0 || T.GetGameTweak("SeasonalAchievementsActive") > 0)) o.push(SEASON); return o;
    }
    static function find(id:Number):Object { // the page for a tag, with everything above it read on the way; undefined if there is none
        var page:Number = pageOf(id); var n:Object = page < 0 ? undefined : root(page); if (n == undefined) return undefined; var way:Array = []; var at:Number = id; var i:Number; for (i = 0; i < 12 && at > 0 && at != n.id; i++) { way.unshift(at); at = LoreBase.GetTagParent(at); }
        if (at != n.id) return undefined; for (i = 0; i < way.length; i++) { var k:Array = kids(n); var next:Object = undefined; for (var j:Number = 0; j < k.length; j++) if (k[j].id == way[i]) next = k[j]; if (next == undefined) return undefined; n = next; if (entry(n)) return n; } return n;
    }

    // ---- counting ----
    static function count(page:Number):Boolean { // a little of it; true when this page is done. The page looked at comes first, the others after it, as new entries may be anywhere
        if (!queued.length) { queued = [page]; for (var p:Number = 0; p < NAMES.length; p++) if (p != page) queued.push(p); }
        if (!root(page).counted && queued[0] != page && !work.length) for (var q:Number = 1; q < queued.length; q++) if (queued[q] == page) { queued.splice(q, 1); queued.unshift(page); break; }
        var t:Number = getTimer(); for (var i:Number = 0; i < MOST && getTimer() - t < BUDGET; i++) {
            if (!work.length) { while (queued.length && (root(queued[0]) == undefined || root(queued[0]).counted)) queued.shift(); if (!queued.length) { queued = [page]; break; } work = [{n:root(queued[0]), i:0}]; }
            var f:Object = work[work.length - 1]; var n:Object = read(f.n); var one:Boolean = single(n); if (!one && f.i < kids(n).length) { work.push({n:kids(n)[f.i++], i:0}); continue; }
            if (one) { n.have = n.locked ? 0 : 1; n.need = n.locked && n.page == SEASON && !season(n) ? 0 : 1; if (n.isNew) { n.fresh = 1; if (!listed(n)) news.push(n); } } n.counted = true; work.pop(); if (n.up != undefined) { n.up.have += n.have; n.up.need += n.need; n.up.fresh += n.fresh; }
        }
        return root(page).counted == true;
    }
    static function listed(n:Object):Boolean { for (var i:Number = 0; i < news.length; i++) if (news[i] == n) return true; return false; }
    static function add(n:Object, have:Number, fresh:Number):Void { for (var p:Object = n; p != undefined; p = p.counted ? p.up : undefined) { p.have += have; p.fresh += fresh; } } // what is not counted yet will be, with the new state
    static function onTag(id:Number, who:ID32):Void {
        if (who != undefined && !who.Equal(com.GameInterface.Game.Character.GetClientCharID())) return; if (pageOf(id) < 0) return; latest = id; version++;
        var n:Object = all["t" + id]; if (n == undefined) { var up:Object = all["t" + LoreBase.GetTagParent(id)]; if (up.kids != undefined && !deed(up)) reset(); return; } // one the game had kept from us until now
        if (n.type == undefined || !n.locked) return; n.locked = false; if (!single(n)) return; n.isNew = true; if (n.counted && !n.need) for (var u:Object = n; u != undefined; u = u.counted ? u.up : undefined) u.need++; if (n.counted) add(n, 1, 1); if (!listed(n)) news.unshift(n); remember(n, true);
    }
    static function remember(n:Object, first:Boolean):Void { for (var i:Number = 0; i < recent.length; i++) if (recent[i] == n) { if (!first) return; recent.splice(i, 1); break; } if (first) recent.unshift(n); else recent.push(n); if (recent.length > 12) recent.pop(); }
    static function seen(n:Object):Void { // it has been on the screen
        for (var i:Number = news.length - 1; i >= 0; i--) if (news[i] == n) news.splice(i, 1); if (!n.isNew) return; n.isNew = false; remember(n, false); var L:Object = LoreBase; L.MarkAsOld(n.id); if (n.counted && n.fresh > 0 && single(n)) add(n, 0, -1);
    }

    // ---- what a page says ----
    static function views(n:Object):Array { var o:Array = []; var k:Array = kids(n); var L:Object = LoreBase; if (n.page != LORE) return o; for (var i:Number = 0; i < k.length; i++) { var v:Number = L.GetTagViewpoint(k[i].id); var had:Boolean = false; for (var j:Number = 0; j < o.length; j++) if (o[j] == v) had = true; if (!had) o.push(v); } return o; } // some lore is told from two sides
    static function viewName(v:Number):String { return SwlPadGear.ldb("AchievementGUI", "Viewpoint_" + v, v == 1 ? "The Filth" : "The Buzzing"); }
    static function parts(n:Object, view:Number):Array { // of a piece of lore: {from, to, id, text, isNew}; the ones not found yet stand together
        var o:Array = []; var k:Array = kids(n); var L:Object = LoreBase; var no:Number = 0; for (var i:Number = 0; i < k.length; i++) { if (L.GetTagViewpoint(k[i].id) != view) continue; no++; var c:Object = read(k[i]); var last:Object = o[o.length - 1];
            if (!c.locked) o.push({from:no, to:no, id:c.id, text:SwlPadQuestData.plain(LoreBase.GetTagText(c.id)), isNew:c.isNew}); else if (last != undefined && last.text == undefined) last.to = no; else o.push({from:no, to:no, id:c.id}); }
        o["total"] = no; return o;
    }
    static function steps(n:Object):Array { var o:Array = []; var a:Array = kids(n); for (var i:Number = 0; i < a.length; i++) o.push({name:title(a[i]), done:!read(a[i]).locked}); return o; }
    static function counter(n:Object):Object { var L:Object = LoreBase; if (L.HasCounter(n.id) != true) return undefined; var need:Number = L.GetCounterTargetValue(n.id); var have:Number = L.GetCounterCurrentValue(n.id); if (!(need > 0)) return undefined; return {have:!(have > 0) ? 0 : have > need ? need : have, need:need}; }
    static function progress(n:Object):Object { // of an achievement: {have, need} from its counter or its steps, undefined if it has neither. Kept for a while, as every step is a question to the client
        var t:Number = getTimer(); if (n.went != undefined && n.went.version == version && t - n.went.at < 10000) return n.went.need > 0 ? n.went : undefined; var c:Object = counter(n); if (c == undefined) { var a:Array = kids(n); c = {have:0, need:a.length, steps:true}; for (var i:Number = 0; i < a.length; i++) if (LoreBase.IsLocked(a[i].id) == false) c.have++; } c.version = version; c.at = t; n.went = c; return c.need > 0 ? c : undefined;
    }
    static function gifted(n:Object):Boolean { if (n.gift == undefined) { var L:Object = LoreBase; var a:Array = L.GetRewardIdArray(n.id, _global.Enums.LoreRewardType.e_Item); n.gift = a != undefined && a.length > 0; } return n.gift; }
    static function points_(n:Object):Number { if (n.worth == undefined) { var v:Number = LoreBase["GetPointsValue"](n.id); n.worth = v > 0 ? v : 0; } return n.worth; }
    static function face(n:Object):String { if (n.face == undefined) n.face = icon(n); return n.face; }
    static function rewards(n:Object):Array { var L:Object = LoreBase; var a:Array = L.GetRewardIdArray(n.id, _global.Enums.LoreRewardType.e_Item); var o:Array = []; if (a == undefined) return o; for (var i:Number = 0; i < a.length; i++) { var it:Object = SwlPadDailyData.make(a[i]); if (it != undefined && it.m_Name != undefined) o.push(it); } return o; }
    static function picture(n:Object):String { // of the tag itself or of the one above it
        var L:Object = LoreBase; var kind:Number = _global.Enums.LoreMediaType.e_Image; var m:Number = L.GetMediaId(n.id, kind); if (!(m > 0) && n.up != undefined) m = L.GetMediaId(n.up.id, kind); return m > 0 ? SwlPadBar.path(new ID32(_global.Enums.RDBID.e_RDB_GUI_Image, m)) : "";
    }
    static function icon(n:Object):String { for (var p:Object = n; p != undefined; p = p.up) { var i:Number = LoreBase.GetIcon(p.id); if (i > 0) return SwlPadBar.path(new ID32(_global.Enums.RDBID.e_RDB_FlashFile, i)); } return ""; }
    static function points():Number { var c:Object = com.GameInterface.Game.Character.GetClientCharacter(); var s:Number = c.GetStat(_global.Enums.Stat.e_AchievementPoints); return s > 0 ? s : 0; }
}
