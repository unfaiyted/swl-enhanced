// Quest list on the right edge of the HUD. Selecting it with the controller (screen 5) lets you open or track a quest.
import com.GameInterface.QuestsBase;
class SwlPadTrack {
    static var W:Number = 308; static var COL:Number = 28; static var FRESH:Number = 6000; static var NOTE:Number = 8000; static var FEW:Number = 3; /* steps of a quest that is not tracked */ // how long news stays, in ms
    var mc:MovieClip; var host:SwlPadBar; var open:Boolean; var body:MovieClip; var sel:Number; var first:Number; var rows:Array; var was:String; var end:Number; var signals:Array;
    var known:Object; var born:Number; var notes:Array; var news:Object; var names:Object; var col:Number; var pulses:Array; var live:Array; var dirty:Boolean; var inset:Number; var barTop:Number; var broad:Number; var stale:Boolean; var calm:Number; var looked:Number; var step:Number; var seen:String; var whole:String; // known: quests seen so far; news: goals that just moved
    function SwlPadTrack(m:MovieClip, b:SwlPadBar) {
        mc = m; host = b; open = false; sel = 0; first = 0; rows = []; was = ""; known = {}; born = getTimer(); notes = []; news = {}; names = {}; pulses = []; live = []; tasks = []; strange = {}; dirty = more = false; fresh = 0; stale = true; calm = looked = step = 0; seen = whole = ""; learn();
        var Q:Object = QuestsBase; signals = [[Q.SignalTaskAdded, onTask], [Q.SignalGoalProgress, onGoal], [Q.SignalGoalFinished, onGoalDone], [Q.SignalMissionCompleted, onDone], [Q.SignalMissionFailed, onFailed], [Q.SignalMissionRemoved, onRemoved], [Q.SignalQuestRewardMakeChoice, onReward]];
        for (var i:Number = 0; i < signals.length; i++) signals[i][0].Connect(signals[i][1], this); SwlPadTurnIn.start(this, true);
        var more:Array = [Q.SignalTaskAdded, Q.SignalGoalProgress, Q.SignalGoalFinished, Q.SignalGoalPhaseUpdated, Q.SignalGoalTimeLimitChanged, Q.SignalQuestEvent, Q.SignalQuestChanged, Q.SignalPlayerTiersChanged, Q.SignalTierCompleted, Q.SignalTierFailed, Q.SignalMissionCompleted, Q.SignalMissionFailed, Q.SignalMissionRemoved, Q.SignalCompletedQuestsChanged, Q.SignalQuestRewardMakeChoice, Q.SignalQuestRewardAcceptAcknowledged];
        for (var j:Number = 0; j < more.length; j++) if (more[j] != undefined) { more[j].Connect(onQuests, this); signals.push([more[j], onQuests]); }
    }
    function stop():Void { SwlPadTurnIn.start(this, false); for (var i:Number = 0; i < signals.length; i++) signals[i][0].Disconnect(signals[i][1], this); }
    function rest(v:Boolean):Void { // while a scene hides us, see SwlPadRest: nothing is heard, and afterwards it is as after a new start
        SwlPadTurnIn.start(this, !v); for (var i:Number = 0; i < signals.length; i++) if (v) signals[i][0].Disconnect(signals[i][1], this); else signals[i][0].Connect(signals[i][1], this); if (v) return; known = {}; news = {}; names = {}; strange = {}; tasks = []; notes = []; born = getTimer(); learn(); wake();
    }
    function apply():Void { var v:Object = Stage["visibleRect"]; mc._x = v.x + v.width + SwlPadCfg.num("Quests.X"); mc._y = v.y + SwlPadCfg.num("Quests.Y"); mc._xscale = mc._yscale = SwlPadCfg.size("Quests"); SwlPadPlaces.inside(mc, -W, 0, W, 60); was = ""; var s:String = looks_(v) + "|" + mc._xscale + "|" + Math.round(side()) + "/" + Math.round(barTop); if (s === looks0) return; looks0 = s; anew = true; }
    var looks0:String; static function looks_(v:Object):String { var s:String = SwlPadHint.xbox + "|" + v.width + "|" + v.height + "|" + SwlPadCfg.num("HUD.TextSize"); var o:Object = SwlPadCfg.values; for (var k:String in o) { var p:String = k.substr(0, 7); if (p == "Quests." || p == "Buttons" || p == "Setting") s += "|" + k + o[k]; } return s; } // what the lines are made for. Each setting that is changed, also in the middle of moving a slider, takes all settings in again: only if one of these is another one is the list made anew
    function show(v:Boolean):Void { if (v == open) return; open = v; sel = 0; first = 0; was = ""; redraw(); }

    // ---- news ----
    function learn():Void { var a:Array = SwlPadQuestData.list(false); for (var i:Number = 0; i < a.length; i++) known["q" + a[i].id] = {tier:a[i].tier, name:a[i].name, area:a[i].area, pic:a[i].pic}; }
    function wake():Void { was = ""; dirty = true; host.map.signs.same = 0; } // the last: with a quest the signs of those who give them change, too, so the open map looks often again
    function tell(s:String, colour:Number, pic:String):Void { if (SwlPadCfg.num("Quests.Notices") != 0) note(s, colour, pic); }
    function note(s:String, colour:Number, pic:String, more:Array):Void { var t:Number = more.length > 0 ? NOTE + 4000 : NOTE; notes.push({text:s, colour:colour, pic:pic, more:more, at:getTimer(), until:getTimer() + t}); /* more: lines below it, {text, colour} */ if (notes.length > 3) notes.shift(); wake(); }
    var tasks:Array; var strange:Object; var unsure:Number; // steps the game has told of since our last step; goals that belong to none of the quests we may see, a challenge for instance: they were looked for once. Not right after a new step (unsure: until when), as the game may tell of a goal before its own list has it
    function onTask(id:Number):Void { for (var i:Number = 0; i < tasks.length; i++) if (tasks[i] == id) return; tasks.push(id); strange = {}; unsure = getTimer() + SETTLE; wake(); } // several come at once when a quest goes on, and each look at all quests takes the client 2 ms. So one look for all of them, in our next step
    function learnt():Void { var a:Array = tasks; tasks = []; var old:Object = {}; for (var i:Number = 0; i < a.length; i++) old["q" + a[i]] = known["q" + a[i]]; learn(); for (var j:Number = 0; j < a.length; j++) task(a[j], old["q" + a[j]]); }
    function task(id:Number, old:Object):Void { // also sent for quests you already had, for instance after entering the world
        var q:Object = known["q" + id]; if (q == undefined || getTimer() - born < 10000) return;
        if (old == undefined) { if (!(q.tier > 1)) tell((q.area ? "In this area: " : "New quest: ") + q.name, SwlPadArt.TEXT, q.pic); } else if (q.tier > old.tier) tell(q.name + ": tier " + q.tier, SwlPadArt.TEXT, q.pic); wake();
    }
    function onGoal(quest:Number, goal:Number, solved:Number, need:Number):Void { var g:Object = whose(goal); if (g == undefined) return; news["g" + goal] = {quest:g.quest, at:getTimer(), done:false}; wake(); }
    function onGoalDone(quest:Number, goal:Number):Void { var g:Object = whose(goal); if (g == undefined) return; news["g" + goal] = {quest:g.quest, at:getTimer(), done:true, name:g.name}; wake(); }
    function onDone(id:Number):Void { var q:Object = known["q" + id]; if (q != undefined) tell("Completed: " + q.name, SwlPadArt.GOOD, q.pic); forget(id); SwlPadQuestData.counted = undefined; } // challenges are not in known
    function onFailed(id:Number):Void { var q:Object = known["q" + id]; if (q != undefined) tell("Failed: " + q.name, SwlPadArt.BAD, q.pic); forget(id); }
    function onRemoved(id:Number):Void { forget(id); wake(); }
    function handed():Void { SwlPadTurnIn.done(); }
    function noRoom():Void { SwlPadTurnIn.full(); }
    function onReward():Void { SwlPadQuestData.counted = undefined; wake(); }
    function whose(goal:Number):Object { var k:String = "g" + goal; if (names[k] == undefined && strange[k] != true) { remember(); if (names[k] == undefined && !(getTimer() < unsure)) strange[k] = true; } return names[k]; }
    function forget(id:Number):Void { delete known["q" + id]; for (var i:Number = tasks.length - 1; i >= 0; i--) if (tasks[i] == id) tasks.splice(i, 1); for (var k:String in names) if (names[k].quest == id) delete names[k]; } // its news stay until they have been seen
    function remember():Void { // which quest a goal belongs to, and its name once it is gone from the quest
        names = {}; var a:Array = SwlPadQuestData.list(false); for (var i:Number = 0; i < a.length; i++) { var g:Array = SwlPadQuestData.goals(a[i].id); for (var j:Number = 0; j < g.length; j++) names["g" + g[j].id] = {quest:a[i].id, name:g[j].name}; }
    }

    // ---- when to look ----
    // Asking for all quests and their goals costs the client 2.4 ms, and nearly always nothing is new. So the list is made anew when the game says that something has changed, for a while after that (the game may say so before its own list is right), and when something else it shows has changed.
    // For whatever the game does not announce there is a slow look, one small piece at a time: first which quests there are, then the goals of one after the other. Distance and time go on as ever.
    static var SETTLE:Number = 2500; static var REST:Number = 4000; static var USED:Array = ["Show", "Sort", "Others", "Steps", "Max", "Distance", "HandIn"];
    function onQuests():Void { stale = true; calm = getTimer() + SETTLE; SwlPadQuestData.rev++; }
    var setOf:Object; var set_:String;
    function around():String { // everything else the list depends on, all of it cheap
        var s:String = SwlPadQuestData.tracked() + "|" + (covered(host.shown) && trying != true) + "|" + com.GameInterface.Game.Character.GetClientCharacter().GetPlayfieldID() + "|" + host.me.GetInstance(); var i:Number; if (setOf !== SwlPadCfg.nums) { setOf = SwlPadCfg.nums; set_ = ""; for (i = 0; i < USED.length; i++) set_ += "|" + SwlPadCfg.num("Quests." + USED[i]); } s += set_; // read again when a setting has changed
        var a:Array = SwlPadPost.rows().concat(SwlPadFound.rows()); for (i = 0; i < a.length; i++) s += "|" + a[i].id + a[i].name; var n:Number = SwlPadQuestData.waiting(); if (n > 0) { var r:Object = SwlPadTurnIn.row(); s += "|" + n + SwlPadTurnIn.busy + r.name + r.turn + r.pay; } return s;
    }
    function over():Boolean { if (notes.length > 0 && getTimer() > notes[0].until) return true; for (var k:String in news) if (getTimer() - news[k].at > FRESH) return true; return false; } // has news been there long enough?
    function look():Void { // three times a second
        var now:Number = getTimer(); var s:String = around(); if (s != seen) { seen = s; stale = true; } if (now < calm) late = true; if (stale || (late && (now >= calm || now - looked > 800)) || over()) { if (now >= calm) late = false; redraw(!due); return; } // news comes at the next look; whether the game's own list has followed is seen a little later if (!mc._visible) return;
        if (now - looked > REST) { if (step == 0) { step = 1; if (SwlPadQuestData.mark(QuestsBase.GetAllActiveQuests()) != whole) { redraw(!due); return; } } else { while (step <= rows.length && !rows[step - 1].full) step++; if (step > rows.length) { step = 0; looked = now; } else { var r:Object = rows[step - 1]; step++; if (sum(lines(r, true)) != r.sum) { redraw(!due); return; } } } }
        times();
    }
    static function sum(a:Array):String { var s:String = ""; for (var i:Number = 0; i < a.length; i++) s += "/" + a[i].text; return s; }

    // ---- what to list ----
    static var SAMPLE:Array = [{id:.1, fake:true, full:true, name:"Example quest", kind:"Main mission", tier:1, tiers:3, steps:["This is where a step stands 0 / 1", "And another one 2 / 5"]}, {id:.2, fake:true, full:true, name:"Another example", kind:"Side mission", tier:2, tiers:2, steps:["Its step stands here 0 / 3"]}]; // while the screen is being arranged and there is nothing to list. The numbers are none the client gives
    function samples():Array { for (var i:Number = 0; i < 2; i++) { var q:Object = SAMPLE[i]; q.colour = i ? SwlPadArt.SOFT : SwlPadArt.TEXT; if (q.list != undefined) continue; q.list = []; for (var j:Number = 0; j < q.steps.length; j++) q.list.push({text:q.steps[j], colour:SwlPadArt.SOFT}); } return SAMPLE; }
    function gather():Array { // the tracked quest first, then quests with news, then the rest
        var all:Array = SwlPadQuestData.list(false, SwlPadCfg.num("Quests.Sort")); var t:Number = SwlPadQuestData.tracked(); var out:Array = []; var others:Boolean = open || SwlPadCfg.num("Quests.Others") != 0; var n:Number = SwlPadQuestData.waiting(); var i:Number; var hot:Object = {}; out = SwlPadPost.rows().concat(SwlPadFound.rows());
        for (var k:String in news) { if (getTimer() - news[k].at > FRESH) delete news[k]; else hot["q" + news[k].quest] = true; }
        var turn:Object = n > 0 ? SwlPadTurnIn.row() : undefined; if (turn != undefined) out.push(turn); else if (n > 0 && !SwlPadTurnIn.busy && !(SwlPadTurnIn.itself() && QuestsBase.GetAllRewards().length > 0)) out.push({id:-1, name:n > 1 ? n + " mission reports ready" : "Mission report ready", colour:SwlPadArt.GOLD});
        for (i = 0; i < all.length; i++) if (all[i].id == t) out.push(all[i]); for (i = 0; i < all.length; i++) if (all[i].id != t && (all[i].area || hot["q" + all[i].id])) out.push(all[i]);
        if (others) for (i = 0; i < all.length; i++) if (all[i].id != t && !all[i].area && !hot["q" + all[i].id]) out.push(all[i]);
        return trying && !open && !out.length && !notes.length ? samples() : out;
    }
    function lines(q:Object, full:Boolean):Array { // goals under a quest: {text, colour, fresh}; without full only those that just moved
        if (q.fake) return q.list;
        var out:Array = []; var g:Array = SwlPadQuestData.goals(q.id); q.list = g; var here:Object = {};
        for (var i:Number = 0; i < g.length; i++) { var n:Object = news["g" + g[i].id]; names["g" + g[i].id] = {quest:q.id, name:g[i].name}; here["g" + g[i].id] = true; if (g[i].done ? n == undefined : !full && n == undefined) continue; out.push(g[i].done ? {text:"Done: " + SwlPadGuide.quest(g[i].name, true), colour:SwlPadArt.GOOD, fresh:n.at} : {text:SwlPadQuestData.goalText(g[i], true), colour:SwlPadArt.SOFT, fresh:n.at}); }
        for (var k:String in news) if (news[k].quest == q.id && news[k].done && !here[k]) out.unshift({text:"Done: " + SwlPadGuide.quest(news[k].name, true), colour:SwlPadArt.GOOD, fresh:news[k].at}); // the quest has moved on already
        return out;
    }
    function facts(q:Object, main:Boolean):String { // tier, timer, distance: changes all the time, so written into the existing text
        if (q.fake) return q.kind + "   Tier " + q.tier + " / " + q.tiers;
        var a:Array = q.area ? [q.kind] : [q.kind, "Tier " + q.tier + " / " + q.tiers]; if (q.night) a.push("Nightmare"); var left:String = SwlPadQuestData.timeLeft(q.quest, q.list); if (left != "") a.push(left);
        if (main && SwlPadCfg.num("Quests.Distance") != 0) { var d:String = SwlPadQuestData.distanceText(); if (d != "") a.push(d); } return a.join("   ");
    }

    static function covered(s:Number):Boolean { return !(!s || s == 5 || (s >= 10 && s <= 13) || s == 15 || s == 17 || s == 18 || s == 21 || s == SwlPadFrames.SCREEN || s == SwlPadNotes.SCREEN); } // by any window of ours but this list and the ones at the edges or in the game's own windows

    // ---- drawing ----
    var trying:Boolean; function preview(v:Boolean):Void { trying = v; redraw(); } // while its settings are being changed, see SwlPadTry
    var due:Boolean; var taught:Boolean; // due: the list is known anew and is drawn in the next step. Asking for quests and goals is one large job, writing them another, and looking up what a new step is a third: each in a step of its own, so news stands there one or two steps later. Not while the list is selected
    function redraw(soon:Boolean):Void {
        mc._visible = open || (SwlPadCfg.num("Quests.Show") != 0 && (trying == true || !covered(host.shown)) && !host.screens[10].bare);
        if (!mc._visible) return; stale = false; looked = getTimer(); step = 0;
        var keep:Number = rows[sel].id; var next:Array = gather(); whole = SwlPadQuestData.mark(SwlPadQuestData.raw); var t:Number = SwlPadQuestData.tracked(); var sign:String = open + "|" + t; var i:Number; while (notes.length && getTimer() > notes[0].until) notes.shift(); for (i = 0; i < notes.length; i++) sign += "|" + notes[i].text;
        if (open && keep != undefined && next[sel].id != keep) for (var s:Number = 0; s < next.length; s++) if (next[s].id == keep) { sel = s; break; }
        var all:Boolean = SwlPadCfg.num("Quests.Steps") != 0; rows = next; if (sel >= rows.length) sel = Math.max(0, rows.length - 1);
        for (i = 0; i < rows.length; i++) { var r:Object = rows[i]; if (r.id < 0) { sign += "|" + r.name + r.turn; continue; } r.full = r.id == t || r.area || all || r.fake == true; r.goals = r.full || hasNews(r.id) ? lines(r, r.full) : []; r.sum = sum(r.goals); if (r.id != t && !r.area && r.goals.length > FEW) { var left:Number = r.goals.length - FEW; r.goals = r.goals.slice(0, FEW); r.goals.push({text:"and " + left + " more", colour:SwlPadArt.SOFT}); } sign += "|" + r.id + r.name + r.tier + r.full; for (var g:Number = 0; g < r.goals.length; g++) sign += "/" + r.goals[g].text + (r.goals[g].fresh > 0 ? "!" : ""); }
        sign += "|" + sel; if (sign != was) { was = sign; if (sel < first || !open) first = open ? sel : 0; if (soon && !open && !opened && !anew && body != undefined) { due = more = true; return; } draw(t); while (open && sel >= end && first < sel) { first++; draw(t); } }
        times();
    }
    function times():Void { // distance and time left, into the texts that are there
        for (var i:Number = 0; i < live.length; i++) { var f:String = facts(live[i].q = newer(live[i].q), live[i].main); if (f != live[i].was) { live[i].was = f; var e:Object = live[i].e; if (e.s === f) continue; e.s = f; if (e.h != undefined) { e.h.text = f; continue; } e.wide = undefined; for (var j:Number = 0; j < e.f.length; j++) e.f[j].text = f; } }
    }
    function hasNews(id:Number):Boolean { for (var k:String in news) if (news[k].quest == id) return true; return false; }
    function newer(q:Object):Object { for (var i:Number = 0; i < rows.length; i++) if (rows[i].id == q.id) return rows[i]; return q; }
    static var EACH:Number = 2; var fresh:Number; var more:Boolean; // Each new line is nine fields. A quest that was handed in brings up to eight lines at once, in the same step in which the client does its own work for it. So a step makes this many new ones, and the others follow in the next steps, each at the place that was kept for it. Only while the list is not selected, and never for a line that was there in another look
    function draw(t:Number):Void { due = false; // sets end to the first row that did not fit. col: a column at the edge for the kinds of quest
        var other:Boolean = body == undefined || open || opened || anew; if (other) { body.removeMovieClip(); body = mc.createEmptyMovieClip("body", 1); body._x = -W; kept = {}; shown = {}; shaded = ""; for (var m:Number = 0; m < PLACES.length; m++) SwlPadArt.clip(body, PLACES[m]); host.mouse.take(body.hit); } fresh = open || other && looks > 0 ? 999 : EACH; more = false; looks++; opened = open; anew = false; round++;
        live = []; pulses = []; spans = []; var y:Number = 0; var v:Object = Stage["visibleRect"]; var room:Number = (v.y + v.height - mc._y - 30) / mc._yscale * 100 - 44; inset = side(); var most:Number = SwlPadCfg.num("Quests.Max"); // the same whether it is selected or not: selecting must not move or enlarge anything
        var dark:MovieClip = body.dark; broad = 0; var marks:MovieClip = body.marks; var pics:MovieClip = body.pics; col = SwlPadIcon.ok("Icon_Mission_Item") ? COL : 0; var words:MovieClip = body.words;
        for (var o:Number = 0; o < notes.length; o++) { picture(pics, "o" + o, notes[o].pic, y + 1, 19); y = line(words, "o" + o, y, notes[o].text, 14, true, notes[o].colour); pulse(words["o" + o], notes[o].colour, notes[o].at); for (var u:Number = 0; u < notes[o].more.length; u++) y = line(words, "o" + o + "_m" + u, y - 2, notes[o].more[u].text, 14, false, notes[o].more[u].colour); } if (notes.length) y += 8;
        if (open && !rows.length) y = line(words, "head", y, "No active quests", 13, false, SwlPadArt.SOFT);
        var n:Number; for (n = first; n < rows.length; n++) {
            var q:Object = rows[n]; var main:Boolean = q.id == t; var from:Number = y; var tall:Number = 21 + (q.full ? 20 : 0) + (q.id < 0 && q.turn == undefined ? 18 : 0) + (q.pay ? 18 : 0); for (var h:Number = 0; h < q.goals.length; h++) tall += q.goals[h].text.length > 38 ? 39 : 21;
            if (n > first && (y + tall > room || n >= most + first)) break; // the first one is always there
            picture(pics, "q" + n, q.pic, y, main ? 24 : 18); y = line(words, "q" + n, y, q.name, main ? 16 : 14, main || q.id < 0, main ? SwlPadArt.TEXT : q.colour);
            if (q.pay) y = line(words, "pay" + n, y - 2, q.pay, 13, false, SwlPadArt.COIN);
            if (q.turn != undefined) y += 0; // what Cross does stands below the list: this row is on the screen all the time and has to be low
            else if (q.id < 0) y = open ? hint("k" + n, y - 2, q.post || q.lore ? "Cross: read it" : "Cross: see and collect the rewards") : line(words, "k" + n, y - 2, q.post || q.lore ? "Select this list to read it" : "Select this list to collect the rewards", 13, false, SwlPadArt.SOFT);
            else {
                if (q.full) { y = line(words, "k" + n, y - 2, facts(q, main), 13, false, q.colour); live.push({e:kept["k" + n], q:q, main:main}); }
                for (var g:Number = 0; g < q.goals.length; g++) { var e:Object = q.goals[g]; y = line(words, "g" + n + "_" + g, y, e.text, e.fresh > 0 ? 15 : 14, e.fresh > 0, e.colour); if (e.fresh > 0) pulse(words["g" + n + "_" + g].hint != undefined ? words["g" + n + "_" + g].hint : words["g" + n + "_" + g], e.colour, e.fresh); }
            }
            if (open && n == sel) { SwlPadArt.box(marks, -10, from - 3, W + 18, y - from + 6, 3, SwlPadArt.GROUND, 85); SwlPadArt.box(marks, -10, from - 3, 3, y - from + 6, 0, SwlPadArt.GOLD, 100); } // dark, as the scenery may be bright
            if (!q.fake) spans.push({n:n, q:q, y0:from, y1:y}); y += main || q.full ? 10 : 4;
        }
        var hit:MovieClip = body.hit; SwlPadArt.wipe(hit); for (var z:Number = 0; z < spans.length; z++) SwlPadArt.target(hit, W - col - broad - 6, spans[z].y0, broad + col + 10, spans[z].y1 - spans[z].y0); // only the quests themselves: beside them a click still reaches the world
        end = n; if (first || n < rows.length) y = line(words, "more", y, (first ? first + " above   " : "") + (n < rows.length ? (rows.length - n) + " more" : ""), 13, false, SwlPadArt.SOFT);
        if (open) y = hint("help", y + 4, host.help(!rows.length ? [] : rows[sel].turn != undefined ? ["Cross: hand it in", "Triangle: read it first"] : rows[sel].id < 0 ? ["Cross: open"] : [canTrack(rows[sel]) ? "Cross: track" : "Cross: open", rows[sel].map ? "Square: map" : "", canTrack(rows[sel]) ? "Triangle: open" : pic_(rows[sel]) != undefined ? "Triangle: " + pic_(rows[sel]).label.toLowerCase() : ""]));
        if (open && !rows.length) SwlPadArt.target(hit, W - col - broad - 34, -24, broad + col + 68, y + 48); // with the darkness around it
        for (var k:String in kept) if (kept[k].round != round) drop(k); for (var c:String in shown) if (shown[c].round != round) { pics[c].removeMovieClip(); delete shown[c]; }
        var d:String = y > 0 ? broad + "|" + y + "|" + col + "|" + SwlPadCfg.num("Quests.Back") : ""; if (d != shaded && !more) { shaded = d; SwlPadArt.wipe(dark); if (y > 0) SwlPadArt.shade(dark, W - col - broad, 10, broad + col, Math.max(0, y - 20), 34, SwlPadCfg.num("Quests.Back")); } // one soft darkness behind all of it, selected or not: no box, and hardly there in dark places
    }
    function hint(n:String, y:Number, s:String):Number { var h:SwlPadHint = new SwlPadHint(body, n, 0, y, W - col, 13, "right", false, SwlPadArt.SOFT); h.edge = true; h.text = s; broad = Math.max(broad, h.wide()); return y + h.high; }
    function area():Object { // of the texts and pictures, without the soft darkness around them
        var a:Object = body.words.getBounds(_root); var p:Object = body.pics.getBounds(_root); if (!(p.xMax > p.xMin) || p.xMin > 1e5) return a; a.xMin = Math.min(a.xMin, p.xMin); a.xMax = Math.max(a.xMax, p.xMax); a.yMin = Math.min(a.yMin, p.yMin); a.yMax = Math.max(a.yMax, p.yMax); return a;
    }
    function side():Number { // how far the hotbar, the target and its cast bar reach into the list from the left, on narrow screens. The last two also while there is no target: the lines stay as they are
        barTop = 9999; var x:Number = host.bar._visible ? reach(host.bar, 290, -74, 40, 0) : 0; if (SwlPadCfg.num("Target.Show") != 0) x = reach(host.frames.foe.mc, 145, -69, 20, x); if (SwlPadCfg.num("CastTarget.Show") != 0) x = reach(host.cast.bars[1].mc, 145, -8, 17, x); return x;
    }
    function reach(b:MovieClip, right:Number, top:Number, bottom:Number, most:Number):Number { // in the measure of b; most: how far others do
        var z:Number = b._xscale / 100; var x:Number = (b._x + right * z + 8 - mc._x) / mc._xscale * 100 + W; if (!(x > 0 && x < W / 2) || b._y + bottom * z < mc._y) return most; barTop = Math.min(barTop, (b._y + top * z - mc._y) / mc._yscale * 100); return Math.max(most, x);
    }
    // ---- what is there already stays: a line is nine fields, and making all of them anew for one goal took up to 30 ms in a fight. So only what is different is written, moved, made or removed. As long as the list is selected, and when its size or place changes, all of it is made anew ----
    static var PLACES:Array = ["dark", "marks", "pics", "words", "hit"]; var kept:Object; var shown:Object; var shaded:String; var round:Number = 0; var opened:Boolean; var anew:Boolean; var late:Boolean; var looks:Number = 0; // kept: the lines, shown: the pictures, both by name; round: the drawing that last wanted them
    function drop(n:String):Void { var e:Object = kept[n]; if (e.h != undefined) e.h.mc.removeMovieClip(); else for (var i:Number = 0; i < e.f.length; i++) e.f[i].removeTextField(); delete kept[n]; }
    function picture(p:MovieClip, n:String, what:String, y:Number, h:Number):Void {
        var o:Object = shown[n]; if (o == undefined || o.what !== what || o.h != h) { var w:Number = SwlPadIcon.put(p, n, what, 0, y + 2, h); if (w) p[n]._x = W - COL / 2 + 2 - w / 2; o = shown[n] = {what:what, h:h, y:y}; } else if (o.y != y) { o.y = y; p[n]._y = y + 2; } o.round = round;
    }
    function line(p:MovieClip, n:String, y:Number, s:String, size:Number, bold:Boolean, tone:Number):Number { // black all around: readable over any scenery without a panel, and without a filter
        var l:Number = inset && y + size * 3 > barTop ? inset : 0; var e:Object = kept[n]; var i:Number; var k:Number = SwlPadEdge.X.length; var t:TextField; if (e == undefined && fresh-- < 1) { more = true; return y + (s.length > 38 ? 2 : 1) * Math.round(size * 1.25) + 4; } // its place is kept
        if (e != undefined && (e.size != size || e.bold != bold || e.tone != tone || e.l != l || e.col != col)) { if (fresh < 1 && e.h == undefined && e.l == l && e.col == col) more = true; /* only another look: it gets that in one of the next steps, and the new words now */ else { fresh--; drop(n); e = undefined; } }
        var key:Boolean = false; if (e == undefined || e.s !== s) { key = SwlPadHint.any(s); if (e != undefined && (key || e.h != undefined)) { drop(n); e = undefined; } } // the name of a button in it is drawn
        if (e == undefined) {
            e = kept[n] = {s:s, y:y, size:size, bold:bold, tone:tone, l:l, col:col};
            if (key) { var h:SwlPadHint = new SwlPadHint(p, n, l, y, W - col - l - 3, size, "right", bold, tone); h.edge = true; h.text = s; e.h = h; }
            else { e.f = []; for (i = 0; i <= k; i++) { t = SwlPadArt.text(p, i < k ? n + "_" + i : n, l + (i < k ? SwlPadEdge.X[i] : 0), y + (i < k ? SwlPadEdge.Y[i] : 0), W - col - l, size, "right", bold, i < k ? SwlPadArt.GROUND : tone); t.multiline = true; t.wordWrap = true; t.text = s; e.f.push(t); } e.paint = t.textColor; }
        } else {
            if (e.s !== s) { e.s = s; e.wide = undefined; for (i = 0; i <= k; i++) e.f[i].text = s; }
            if (e.y != y) { e.y = y; if (e.h != undefined) e.h.mc._y = y; else for (i = 0; i <= k; i++) e.f[i]._y = y + (i < k ? SwlPadEdge.Y[i] : 0); }
            if (e.h != undefined) e.h.textColor = tone; else if (e.f[k].textColor != e.paint) e.f[k].textColor = e.paint; // news that has beaten its three seconds, or not quite
        }
        e.round = round; if (e.h != undefined) { broad = Math.max(broad, e.h.wide()); return y + e.h.high + 4; }
        if (e.wide == undefined) { t = e.f[k]; e.wide = t.textWidth; e.high = t.textHeight; for (i = 0; i <= k; i++) e.f[i]._height = e.high + 6; } broad = Math.max(broad, e.wide); return y + e.high + 4;
    }
    function pulse(t:Object, tone:Number, at:Number):Void { if (getTimer() - at < 3000) pulses.push({t:t, colour:tone, at:at}); }
    function animate():Void { // from SwlPadBar.frame while there is something to do, not with a handler of its own: each time one is set or deleted the client goes through all its elements, 4 to 13 ms (docs/performance.md). News beats between its colour and white for three seconds
        if (tasks.length > 0 && !taught) { learnt(); taught = true; } else if (dirty) { taught = more = false; dirty = tasks.length > 0; /* told of meanwhile: looked up in the next step */ redraw(!due); } else if (more) draw(SwlPadQuestData.tracked()); var busy:Boolean = false;
        for (var i:Number = 0; i < pulses.length; i++) {
            var p:Object = pulses[i]; var s:Number = getTimer() - p.at; if (s > 3000) { p.t.textColor = p.colour; continue; } busy = true; var w:Number = (1 + Math.cos(s / 1000 * Math.PI * 2.4)) / 2; var c:Number = p.colour;
            var r:Number = c >> 16 & 255; var g:Number = c >> 8 & 255; var b:Number = c & 255; p.t.textColor = Math.round(r + (255 - r) * w) << 16 | Math.round(g + (255 - g) * w) << 8 | Math.round(b + (255 - b) * w);
        }
        if (!busy) pulses = [];
    }

    var spans:Array; // where each quest stands, for the mouse
    function click(n:Number):Void { // the mouse: like Cross. A quest that is tracked already opens
        var q:Object = rows[n]; if (due) for (var i:Number = 0; i < spans.length; i++) if (spans[i].n == n) q = spans[i].q; /* what stands there, not what will in the next step */ if (q == undefined) return; if (q.turn != undefined) { SwlPadTurnIn.give(q); redraw(); return; } if (SwlPadTurnIn.resting()) return; if (q.post) { SwlPadPost.read(q.post); return; } if (q.lore) { SwlPadFound.take(q.lore); if (open) host.showScreen(20); else host.request(20); return; } if (canTrack(q)) { SwlPadQuestData.track(q.id); redraw(); return; } host.quests.focus(q.id < 0 ? "reports" : q.id); if (open) host.showScreen(4); else host.request(4);
    }
    static function pic_(q:Object):Object { if (!(q.id > 0) || q.area || q.quest == undefined) return undefined; var m:Object = SwlPadQuestData.newest(q.quest, q.tier); return m.tier == q.tier ? m : undefined; } // only what belongs to the step you are at
    static function canTrack(q:Object):Boolean { return q.id > 0 && !q.area && q.id != SwlPadQuestData.tracked(); }
    function press(b:Number):Void {
        var n:Number = rows.length; var q:Object = rows[sel]; if (!n) return;
        if (b == SwlPadMenu.UP) sel = (sel + n - 1) % n; else if (b == SwlPadMenu.DOWN) sel = (sel + 1) % n;
        else if (b == SwlPadMenu.CROSS && q.turn != undefined) SwlPadTurnIn.give(q); else if (b == SwlPadMenu.CROSS && SwlPadTurnIn.resting()) return;
        else if (b == SwlPadMenu.CROSS && canTrack(q)) SwlPadQuestData.track(q.id); // the same buttons as in the quest window
        else if (q.post && (b == SwlPadMenu.CROSS || b == SwlPadMenu.TRIANGLE)) { SwlPadPost.read(q.post); return; }
        else if (q.lore && (b == SwlPadMenu.CROSS || b == SwlPadMenu.TRIANGLE)) { SwlPadFound.take(q.lore); host.showScreen(20); return; }
        else if (b == SwlPadMenu.TRIANGLE && !canTrack(q) && pic_(q) != undefined) { var m:Object = pic_(q); host.showScreen(0); SwlPadCfg.tap("NONE"); QuestsBase.ShowMedia(m.type, m.id); return; }
        else if (b == SwlPadMenu.CROSS || b == SwlPadMenu.TRIANGLE) { host.quests.focus(q.id < 0 ? "reports" : q.id); host.showScreen(4); return; }
        else if (b == SwlPadMenu.SQUARE && q.map) { SwlPadMapWin.quest(q.id); return; }
        redraw(); // follows the selected quest if tracking it moved it to the top
    }
    function frame():Void {}
}
