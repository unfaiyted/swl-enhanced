// The right side of the large map: the goals of your quests that have a marker here, one below the other, and what the chosen one is about. See docs/map.md.
// Which quest a marker belongs to is found out here too, from one look at the quests for each opening, and again only when the game says that a quest has changed.
import com.GameInterface.QuestsBase;
class SwlPadMapGoals {
    static var W:Number = 312; static var RH:Number = 28; static var LOW:Number = 206; static var TOP:Number = 34;
    var mc:MovieClip; var map:SwlPadMapWin; var host:SwlPadBar; var list:SwlPadList; var pick:SwlPadPick; var title:TextField; var none:TextField; var card:MovieClip; var pic:MovieClip; var name:TextField; var kind:TextField; var body:TextField; var high:Number; var was:String; var drawn:String; var open:Boolean;
    var missed:Object; var quests:Array; var index:Object; var found:Array; var rows:Array; var only:Number; var at:String; var stale:Boolean; var fresh:Boolean; var told:Boolean; var signals:Array; // found: the markers of this round; only: the one quest that is shown, 0 for all; at: the row the D-pad has chosen, until the cursor is moved
    function SwlPadMapGoals(m:MovieClip, w:SwlPadMapWin, b:SwlPadBar) { mc = m; map = w; host = b; mc._visible = open = fresh = told = false; stale = true; quests = []; index = {}; found = []; rows = []; only = 0; at = was = drawn = ""; high = 0; signals = []; missed = {}; }
    function start(h:Number):Void { // the map has become large
        open = mc._visible = true; only = 0; at = was = drawn = ""; told = false; if (!fresh) stale = true; fresh = false; if (h != high) build(h); list.items = []; list.sel = list.top = 0; pick.hide();
        if (signals.length) return; var Q:Object = QuestsBase; signals = [Q.SignalTaskAdded, Q.SignalGoalProgress, Q.SignalGoalFinished, Q.SignalMissionCompleted, Q.SignalMissionFailed, Q.SignalMissionRemoved]; for (var i:Number = 0; i < signals.length; i++) signals[i].Connect(onNews, this);
    }
    function end():Void { open = mc._visible = false; at = ""; only = 0; pick.hide(); for (var i:Number = 0; i < signals.length; i++) signals[i].Disconnect(onNews, this); signals = []; }
    function fit(h:Number):Void { if (open && h != high) { build(h); was = drawn = ""; list.set([]); done(); } } // another size of the screen
    function onNews():Void { stale = true; }
    function build(h:Number):Void {
        high = h; for (var c:String in mc) if (typeof(mc[c]) == "movieclip") mc[c].removeMovieClip(); else if (mc[c] instanceof TextField) mc[c].removeTextField(); mc.clear(); SwlPadArt.box(mc, 0, 0, W, h, 0, 0, 0); // so that it takes a click
        var n:Number = Math.max(3, Math.floor((h - TOP - LOW - 8) / RH)); title = SwlPadArt.heading(mc, "title", 8, 5, W - 16, ""); none = SwlPadArt.text(mc, "none", 14, TOP + 4, W - 28, 14, "left", false, SwlPadArt.SOFT); none.multiline = none.wordWrap = true; none._height = 66;
        list = new SwlPadList(mc, "list", host, 6, TOP, W - 22, n, RH, 74, 14); card = SwlPadArt.clip(mc, "card"); card._x = 6; card._y = h - LOW; SwlPadArt.group(card, 0, 0, W - 12, LOW - 6); pic = SwlPadArt.clip(card, "pic"); pic._x = 9; pic._y = 9;
        name = SwlPadArt.text(card, "name", 10, 8, W - 32, 15, "left", true, SwlPadArt.TEXT); name.multiline = name.wordWrap = true; name._height = 44; kind = SwlPadArt.text(card, "kind", 10, 50, W - 32, 13, "left", false, SwlPadArt.SOFT); body = SwlPadArt.text(card, "body", 10, 72, W - 32, 14, "left", false, SwlPadArt.SOFT); body.multiline = body.wordWrap = true; body._height = LOW - 84;
        pick = new SwlPadPick(mc, "pick", host, W - 8, h - 8);
    }

    // ---- which quest a marker belongs to ----
    // A marker does not say it. Its number is probably that of the quest, its tier or its goal; failing that, its name tells; failing that, there may be only one quest of its kind (a story quest); failing that, the game shows only the tracked quest's goals on the screen.
    // What fits two quests is given to the tracked one or to nobody.
    function learn():Void { // the only place that asks the game about quests
        if (!stale) return; stale = false; index = {}; quests = SwlPadQuestData.list(false, SwlPadCfg.num("Quests.Sort"));
        for (var i:Number = 0; i < quests.length; i++) { var q:Object = quests[i]; q.place = i; q.goals = SwlPadQuestData.goals(q.id); put("n" + q.id, q); q.sort = SwlPadMapSigns.ofType(q.quest.m_MissionType); put("k" + q.sort, q); put("n" + q.quest.m_CurrentTask.m_ID, q); if (q.name != "") put("s" + q.name, q); for (var g:Number = 0; g < q.goals.length; g++) { put("n" + q.goals[g].id, q, q.goals[g]); if (q.goals[g].name != "") put("s" + q.goals[g].name, q, q.goals[g]); } }
    }
    function put(k:String, q:Object, g:Object):Void { if (index[k] == undefined) index[k] = []; index[k].push({q:q, goal:g}); }
    function one(k:String):Object { var a:Array = index[k]; if (a.length == 1) return a[0]; var now:Number = SwlPadQuestData.tracked(); for (var i:Number = 0; i < a.length; i++) if (a[i].q.id == now) return a[i]; return undefined; }
    function hit(w:Object, goal:Boolean):Object { // {q, goal, how}; q undefined: not known. goal: it is the marker of a goal, not of a person
        learn(); var n:Number = w.m_Id.m_Instance; if (n == undefined) n = w.m_Id.GetInstance(); var h:Object = n > 0 ? one("n" + n) : undefined; if (h != undefined) return {q:h.q, goal:h.goal, how:0}; var s:String = SwlPadQuestData.plain(w.m_Label); h = s != "" ? one("s" + s) : undefined; if (h != undefined) return {q:h.q, goal:h.goal, how:1};
        var d:Array = SwlPadMapSigns.kindOf(w.m_WaypointType); if (goal && (s == "" || s.toLowerCase() == d[2].toLowerCase() || d[0] == "Quest_Story")) { var a:Array = index["k" + d[0]]; if (a.length == 1) return {q:a[0].q, how:4}; } // A name that fits nothing speaks against it, except that there is hardly ever a second story quest
        if (goal && w.m_IsScreenWaypoint == true && w.m_WaypointState != undefined && w.m_WaypointState == _global.Enums.QuestWaypointState.e_WPStateActive) { var now:Number = SwlPadQuestData.tracked(); for (var i:Number = 0; i < quests.length; i++) if (quests[i].id == now && (quests[i].sort == "" || quests[i].sort == d[0] || SwlPadMapSigns.HUES[d[0]] == undefined)) return {q:quests[i], how:2}; /* not one of another kind */ } return {how:3};
    }
    function here(id:Number, all:Object):Boolean { // has this quest a goal among these markers?
        stale = true; fresh = false; for (var n:String in all) { var w:Object = all[n]; if (map.shows(w) && SwlPadMapSigns.kindOf(w.m_WaypointType)[1] == "questlocation" && hit(w, true).q.id == id) { fresh = true; return true; } } return false;
    }

    // ---- the rows ----
    function begin():Void { found = []; }
    function add(id:String, w:Object):Object { var h:Object = hit(w, true); h.id = id; h.x = w.m_WorldPosition.x; h.z = w.m_WorldPosition.z; h.wide = w.m_Radius > 0 ? w.m_Radius : 0; h.label = SwlPadQuestData.plain(w.m_Label); h.sort = SwlPadMapSigns.kindOf(w.m_WaypointType)[0]; if (SwlPadMapSigns.HUES[h.sort] == undefined) h.sort = h.q.sort; found.push(h); return h; }
    function done():Void { // all markers are in. First the tracked quest, then as in the quest window, the nearest goal of each first; last what has no marker here
        learn(); var now:Number = SwlPadQuestData.tracked(); var o:Array = []; var has:Object = {}; var i:Number; var how:Array = [0, 0, 0, 0, 0]; var r:Object; var q:Object;
        for (i = 0; i < found.length; i++) { r = found[i]; q = r.q; how[r.how]++; if (q != undefined) has["q" + q.id] = has["q" + q.id] > 0 ? has["q" + q.id] + 1 : 1; }
        if (only && !(has["q" + only] > 0)) { only = 0; map.stale = true; }
        for (i = 0; i < found.length; i++) { r = found[i]; q = r.q; r.far = Math.round(Math.sqrt((r.x - map.px) * (r.x - map.px) + (r.z - map.pz) * (r.z - map.pz))); r.order = (q == undefined ? 900 : q.id == now ? 0 : q.place + 1) * 1e5 + Math.min(99999, r.far); if (!only || q.id == only) o.push(r); }
        var wells:Array = only || (map.filter && map.filter != 2) ? [] : map.wells.list; if (map.filter == 2 && wells.length) o = []; // "Services": the wells alone, the nearest first
        if (!only && (o.length || !wells.length || map.filter != 2)) for (i = 0; i < quests.length; i++) { q = quests[i]; if (!(has["q" + q.id] > 0)) o.push({id:"q" + q.id, q:q, none:true, sort:q.sort, order:1e9 + (q.id == now ? 0 : i + 1)}); } for (i = 0; i < wells.length; i++) { var u:Object = wells[i]; var far:Number = Math.round(Math.sqrt((u.x - map.px) * (u.x - map.px) + (u.z - map.pz) * (u.z - map.pz))); o.push({id:"a" + u.id, well:u, x:u.x, z:u.z, wide:0, far:far, label:u.name == "" ? "Anima well" : u.name, order:2e9 + far}); } o.sortOn("order", Array.NUMERIC); rows = o; if (at != "" && row(at) == undefined) at = "";
        var dyed:Boolean = SwlPadMapSigns.coloured(); var s:String = now + "/" + only + "/" + map.wells.can + map.wells.cost + dyed; var a:Array = []; for (i = 0; i < o.length; i++) { r = o[i]; q = r.q; s += "|" + r.id + r.far + q.name + r.sort; a.push({id:r.id, well:r.well != undefined, name:q == undefined ? r.label == "" ? "A quest goal" : r.label : q.name, pic:r.well != undefined ? undefined : SwlPadMapSigns.drawing(r.sort), colour:dyed && SwlPadMapSigns.HUES[r.sort] != undefined ? SwlPadMapSigns.letters(SwlPadMapSigns.HUES[r.sort]) : q.colour, mark:q != undefined && q.id == now, dim:r.none, value:r.none ? "not here" : r.far < r.wide ? "inside" : r.far + " m"}); }
        if (s != was) { was = s; list.set(a); drawn = ""; draw(); } if (!told && found.length) { told = true; SwlPadBar.say("map: " + found.length + " quest goals, known by number " + how[0] + ", by name " + how[1] + ", by kind " + how[4] + ", as the tracked one " + how[2] + ", not known " + how[3]); }
    }
    function row(id:String):Object { for (var i:Number = 0; i < rows.length; i++) if (rows[i].id == id) return rows[i]; return undefined; }
    function current():Object { return at != "" ? row(at) : map.sel != undefined ? row(map.sel.id) : undefined; } // under the cursor of the map, or chosen here
    static function canTrack(q:Object):Boolean { return q != undefined && !q.area && q.id != SwlPadQuestData.tracked(); }

    // ---- buttons ----
    function step(d:Number):Void { // to the next goal
        var n:Number = rows.length; if (!n) { SwlPadSound.play("refuse"); return; } var r:Object = current(); var i:Number = 0; if (r == undefined) i = d > 0 ? 0 : n - 1; else { while (i < n && rows[i] != r) i++; i = (i + d + n) % n; } go(rows[i]);
    }
    function go(r:Object):Void { at = r.id; if (!r.none && map.filter > 1 && !(r.well != undefined && map.filter == 2)) { map.filter = 0; map.read(); map.paint(); } if (r.none) { map.goal = undefined; map.follow = false; } else map.look(r.x, r.z); map.pick(); draw(); map.words(); }
    function narrow(d:Number):Void { // all quests, then one after the other of those with a goal here
        var ids:Array = [0]; var seen:Object = {}; var a:Array = found.slice(0); a.sortOn("order", Array.NUMERIC); for (var i:Number = 0; i < a.length; i++) { var q:Object = a[i].q; if (q == undefined || seen["q" + q.id]) continue; seen["q" + q.id] = true; ids.push(q.id); }
        var j:Number = 0; while (j < ids.length && ids[j] != only) j++; show(ids[(j + d + ids.length) % ids.length]);
    }
    function show(id:Number):Void { only = id; at = ""; map.filter = 0; map.read(); map.stale = true; if (id && rows.length) go(rows[0]); map.paint(); }
    function menu():Void {
        var r:Object = current(); var q:Object = r.q; var a:Array = []; if (q != undefined) { a.push({id:"open", name:"Open in the quest window"}); if (canTrack(q)) a.push({id:"track", name:"Track this quest"}); if (!r.none && only != q.id) a.push({id:"only", name:"Show only this quest"}); } if (only) a.push({id:"all", name:"Show all quests"}); if (q != undefined && q.map) a.push({id:"game", name:"Show on the game's map"});
        if (r.well != undefined && map.wells.verb(r.well) != "") a.push({id:"travel", name:"Travel here"}); if (!r.none) a.push({id:"flag", name:map.sel.flag ? "Take the flag away" : "Put a flag here"}); pick.show(-SwlPadPick.W - 10, high - LOW, q != undefined ? q.name : r.well != undefined ? r.label : map.sel != undefined ? map.sel.name : "This place", a); map.words();
    }
    function chosen(id:String):Void {
        var r:Object = current(); var q:Object = r.q; if (id == "open") map.quests(q.id); else if (id == "track") track(q); else if (id == "only") show(q.id); else if (id == "all") show(0); else if (id == "travel") { map.wells.go(r.well); return; } else if (id == "flag") map.flagHere(); else if (id == "game") { QuestsBase.ShowQuestOnMap(q.id); map.release(); return; } map.words();
    }
    function track(q:Object):Void { SwlPadQuestData.track(q.id); SwlPadSound.play("done"); map.read(); draw(); }

    // ---- drawing, only when something is different ----
    function draw():Void {
        if (!open) return; var r:Object = current(); var n:Number = 0; var a:Number = 0; for (var i:Number = 0; i < rows.length; i++) { if (rows[i].well != undefined) a++; else if (!rows[i].none) n++; if (rows[i] == r) list.sel = i; } list.cold = r == undefined; var s:String = was + "#" + r.id; if (s == drawn) return; drawn = s; list.draw();
        title.text = only ? "Only this quest" : a > 0 && a == rows.length ? (a == 1 ? "1 anima well" : a + " anima wells you know") : n == 0 ? "Quest goals" : n == 1 ? "1 quest goal on this map" : n + " quest goals on this map"; none.text = rows.length ? "" : "You have no active quests."; card._visible = rows.length > 0; if (!rows.length) return;
        var q:Object = r.q; var w:Number = SwlPadIcon.quest(pic, "i", r == undefined || r.well != undefined ? "" : SwlPadMapSigns.drawing(r.sort), "", 0, 0, 38); name._x = kind._x = w ? w + 18 : 10; name._width = kind._width = W - 22 - name._x; if (r == undefined) { name.text = "No goal chosen"; kind.text = ""; body.text = n ? "D-pad up and down go from goal to goal. The right stick moves the cursor." : "The game shows no goal of your quests on this map."; return; }
        name.text = q != undefined ? q.name : r.label == "" ? "A quest goal" : r.label; var one_:Boolean = name.textHeight < 24; kind._y = one_ ? 29 : 48; body._y = one_ ? 58 : 72; var l:Object = SwlPadQuestData.level(q.level); kind.text = q == undefined ? SwlPadMapSigns.word(r.sort) : SwlPadMapSigns.word(r.sort) + (l == undefined ? "" : ", level " + q.level) + (q.id == SwlPadQuestData.tracked() ? ", tracked" : "");
        if (r.well != undefined) { kind.text = "Anima well"; body.text = map.wells.about(r.well); } else body.text = q == undefined ? "The game does not say which quest it belongs to." : r.none ? "The game shows no goal of it on this map.\n" + open_(q) : task(r, r.label);
    }
    static function task(h:Object, label:String):String { return h.goal != undefined ? SwlPadQuestData.goalText(h.goal) : label != "" && label != h.q.name ? label : open_(h.q); } // what is to be done at a marker, h: from hit()
    function about(s:Object):Object { // the quest of a marker on the small map, from hit(); nothing for all others
        if (s == undefined || s.kind[3] != 1 || s.sign) return undefined; var h:Object = hit(s.w, s.kind[1] == "questlocation"); if (h.q == undefined && s.kind[1] == "questlocation" && !missed[s.id]) { missed[s.id] = true; var o:Array = []; for (var i:Number = 0; i < quests.length; i++) o.push(quests[i].id + "/" + quests[i].quest.m_CurrentTask.m_ID + "/" + quests[i].quest.m_MissionType); SwlPadBar.say("map: no quest for a marker: " + s.kind[0] + ", number " + s.w.m_Id.m_Instance + ", name \"" + s.name + "\"; quests: " + o.join(" ")); }
        if (h.q == undefined) return undefined; h.sort = SwlPadMapSigns.HUES[s.kind[0]] != undefined ? s.kind[0] : h.q.sort; return h;
    }
    static function brief(f:TextField, h:Object, label:String):Void { // the same in one line; several open goals and no word which one: the first, and how many more
        var to:Array = task(h, label).split("\r").join("\n").split("\n"); var more:String = to.length > 1 ? "   and " + (to.length - 1) + " more" : ""; SwlPadArt.short(f, to[0].substr(0, 3) == "-  " ? to[0].substr(3) : to[0], f._width - (more == "" ? 8 : 70)); f.text += more;
    }
    static function open_(q:Object):String { var o:Array = []; for (var i:Number = 0; i < q.goals.length; i++) if (!q.goals[i].done) o.push("-  " + SwlPadQuestData.goalText(q.goals[i])); return o.join("\n"); }
}
