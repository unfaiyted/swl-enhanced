// What our interface costs while Perf records a whole run ("/perf record", docs/performance.md, "A whole run"). Nothing of this exists until Perf asks for it, with a line "[meter] on" among those for the chat, which nobody sees.
// It is "/pad cost" for hours instead of a minute: fewer parts, lighter functions in front of them, and nothing that grows. Every second one line goes to the DLL, every minute the sums of the parts, one line a step at most; Perf writes them down with its own.
// While nobody records, Perf keeps the last seconds for "Mark this moment" and asks for "[meter] light": then only the step and a few parts that do much at once are measured, the last slow steps are kept in places that are there from the start, and nothing is said. After a mark comes "[meter] tell": it names its parts, tells the slow steps, and says for 12 seconds what each second cost.
// Perf says every minute that it still wants it. If it does not for two and a half, all of this takes itself away. The large interface and the small one use it, each with a list of its own.
import com.GameInterface.Game.Character; import com.GameInterface.VicinitySystem;
class SwlPadRecord {
    static var STAYS:Number = 150000; static var SLOW:Number = 6; static var WEIGHS:Number = 20; // ms without a word from Perf; ms from which a step is told by itself; steps in which it is found out what this costs
    static var way:Object; static var P:Object; static var N:Array; static var W:Array; static var S:Array; static var Q:Array; static var seq:Number = 0; static var ear:Object = {}; // P: parts by name, N: by number {id, n, ms, most, kind}; W: what stands before what {o, k, f, own, turn}; S: signals {s, h, id, n}; Q: lines that wait for their turn
    static var TELLS:Number = 12000; static var KEEPS:Number = 24; static var light:Boolean = false; static var later:Object; static var kept:Array; static var keptAt:Number; static var telling:Number; // light: of the way for a mark. later: whom to go on with after "/pad cost". kept: {at, ms, id, own} of the last slow steps. telling: until then each second is said
    static var until:Number; static var inner:Number; static var calls:Number; static var sum:Number; static var top:Number; static var topOf:Number; static var turn:Number; // inner: ms of the parts the present one has called; sum: of this step; top, topOf: its slowest part
    static var secAt:Number; static var minAt:Number; static var nearAt:Number; static var steps:Number; static var ms:Number; static var worst:Number; static var worstOf:Number; static var signals:Number; static var drawn:Number; static var opened:Number; static var made:Number; static var slow:Array; // since the last second
    static var ids:Array; static var players:Number; static var enemies:Number; static var P2:Number; static var E2:Number; static var seen:Object; static var who:Array; // who is near: looked at five in a step, every five seconds
    static var weighed:Number; static var plain:Number; static var with_:Number; static var probe:Object;

    static function heard(w:Object, s:String):Boolean { // a line for the chat: true if it was for us
        if (s.substr(0, 8) != "[meter] ") return false; var c:String = s.substr(8); if (c == "off") { stop(); later = undefined; return true; } if (c == "light") { rest(w); return true; } if (c == "tell") { tell(); return true; } if (light) stop(); if (W == undefined) begin(w, false); else if (c == "on names") names(); until = getTimer() + STAYS; return true;
    }
    static function rest(w:Object):Void { if (w != undefined) later = w; if (later == undefined || later.taken() || (W != undefined && !light)) return; if (W == undefined) begin(later, true); say("b " + getTimer()); }
    static function tell():Void { // the oldest first, as far as they are young enough
        if (!light) return; var n:Number = getTimer(); Q = []; names(); var o:String = ""; var many:Number = 0; for (var i:Number = 0; i < KEEPS; i++) { var e:Object = kept[(keptAt + i) % KEEPS]; if (!(n - e.at < 30000)) continue; o += " " + e.at + ":" + e.ms + ":" + e.id + ":" + e.own; if (++many == 6) { Q.push("o " + n + " |" + o); o = ""; many = 0; } } if (many > 0) Q.push("o " + n + " |" + o);
        telling = n + TELLS; secAt = n; made = way.made(); steps = ms = calls = worst = drawn = opened = 0; worstOf = -1; slow = [];
    }
    static function begin(w:Object, few:Boolean):Void {
        light = few; way = w; P = {}; N = []; W = []; S = []; Q = []; who = []; ids = []; slow = []; inner = calls = sum = top = steps = ms = worst = signals = drawn = opened = weighed = plain = with_ = turn = 0; topOf = worstOf = -1; players = enemies = -1; made = w.made(); secAt = nearAt = getTimer(); minAt = secAt; if (few) { telling = keptAt = 0; kept = []; for (var i:Number = 0; i < KEEPS; i++) kept.push({at:-1000000, ms:0, id:-1, own:0}); weighed = WEIGHS; wrap(); return; } w.clear();
        if (w.near() == undefined) { seen = {}; VicinitySystem.SignalDynelEnterVicinity.Connect(comes, ear); VicinitySystem.SignalDynelLeaveVicinity.Connect(goes, ear); } wrap(); hear(); names();
        probe = {f:function() {}}; probe.g = around({o:probe, f:probe.f}, {id:-1, n:0, ms:0, most:0, kind:0});
    }
    static function comes(id:Object):Void { seen[id.toString()] = id; }
    static function goes(id:Object):Void { delete seen[id.toString()]; }
    static function say(s:String):Void { seq++; _global.com.GameInterface.LogBase.Warning("SwlPad", "meter " + seq + " " + s); }
    static function names():Void { Q.push("b " + getTimer()); for (var i:Number = 0; i < N.length; i++) Q.push("n p " + i + " " + N[i].name); if (light) return; var G:Array = way.signals(); for (var j:Number = 0; j < G.length; j++) Q.push("n g " + j + " " + G[j][2]); }
    static function wrap():Void { // also once a minute: windows are made anew when they were closed for long
        turn++; var T:Array = light ? way.few() : way.parts(); for (var i:Number = 0; i < T.length; i++) before(T[i][0], T[i][1], T[i][2], T[i][3] == undefined ? 0 : T[i][3]); for (var j:Number = W.length - 1; j >= 0; j--) if (W[j].turn != turn) { back(W[j]); W.splice(j, 1); }
    }
    static function before(name:String, o:Object, k:String, kind:Number):Void { // kind 0: a part; 2: the step; 3: opens windows; 4: draws the chat
        if (o == undefined || typeof(o[k]) != "function") return; var f:Object = o[k]; if (f.meter != undefined) { f.meter.turn = turn; return; } var p:Object = P[name]; if (p == undefined) { p = P[name] = {id:N.length, name:name, n:0, ms:0, most:0, kind:kind}; N.push(p); if (turn > 1 && !light) Q.push("n p " + p.id + " " + name); }
        var w:Object = {o:o, k:k, f:f, own:o.hasOwnProperty(k), turn:turn}; W.push(w); var g:Object = around(w, p); g.meter = w; o[k] = g;
    }
    static function around(w:Object, p:Object):Function {
        return function(a, b, c, d) {
            var M:Object = SwlPadRecord; var was:Number = M.inner; M.inner = 0; var t:Number = getTimer(); var r = w.f.call(w.o, a, b, c, d); t = getTimer() - t; M.calls++; p.n++;
            if (t > 0) { var own:Number = t - M.inner; if (own > 0) { p.ms += own; if (own > p.most) p.most = own; M.sum += own; if (own > M.top) { M.top = own; M.topOf = p.id; } } M.inner = was + t; } else M.inner = was; if (p.kind > 0) M.after(p.kind, a); return r;
        };
    }
    static function after(kind:Number, a):Void { if (kind == 2) { inner = 0; step(); } else if (kind == 4) drawn++; else if (kind == 3 && a > 0) opened++; }
    static function back(w:Object):Void { if (w.o[w.k].meter != w) return; if (w.own) w.o[w.k] = w.f; else delete w.o[w.k]; }
    static function hear():Void { // you and your target change, the rest stays
        var G:Array = way.signals(); for (var i:Number = 0; i < G.length; i++) { var o:Object = G[i][0]; if (o === who[i]) continue; if (S[i] != undefined) { S[i].s.Disconnect(S[i].h, ear); S[i].s = undefined; } who[i] = o; var s:Object = o[G[i][1]]; if (s == undefined || s.Connect == undefined) continue; if (S[i] == undefined) S[i] = listen(); S[i].s = s; s.Connect(S[i].h, ear); }
    }
    static function listen():Object { var e:Object = {n:0, now:0, most:0}; e.h = function() { e.n++; e.now++; SwlPadRecord.signals++; }; return e; }

    static function lightly(n:Number):Void { // the same for a mark
        if (sum >= SLOW) { var e:Object = kept[keptAt]; e.at = n; e.ms = sum; e.id = topOf; e.own = top; if (++keptAt == KEEPS) keptAt = 0; if (telling > 0 && slow.length < 6) slow.push({at:n, ms:sum, id:topOf, own:top}); } if (telling > 0) { steps++; ms += sum; if (sum > worst) { worst = sum; worstOf = topOf; } if (n - secAt >= 1000) { secAt = n; second(n); if (n >= telling) telling = 0; } else if (Q.length > 0) say(String(Q.shift())); }
        sum = top = 0; topOf = -1;
    }
    static function step():Void { // after each step of ours
        var n:Number = getTimer(); if (light) { lightly(n); return; } steps++; ms += sum; if (sum > worst) { worst = sum; worstOf = topOf; } if (sum >= SLOW) { if (slow.length == 6) { slow.sortOn("ms", Array.NUMERIC | Array.DESCENDING); if (slow[5].ms < sum) slow.pop(); } if (slow.length < 6) slow.push({at:n, ms:sum, id:topOf, own:top}); } sum = top = 0; topOf = -1; if (weighed < WEIGHS) weigh(); if (ids.length > 0) look();
        if (n - secAt >= 1000) { secAt = n - secAt > 2000 ? n : secAt + 1000; second(n); if (n > until) { stop(); return; } if (n - minAt >= 60000) { minAt = n; minute(n); wrap(); } else if (n - nearAt >= 5000) { nearAt = n; hear(); var L:Object = seen == undefined ? way.near() : seen; for (var k:String in L) if (ids.length < 200) ids.push(L[k]); P2 = E2 = 0; if (ids.length == 0) players = enemies = 0; } }
        else if (Q.length > 0) say(String(Q.shift()));
    }
    static function second(n:Number):Void {
        var c:Number = way.made(); var o:String = "s " + n + " " + steps + " " + ms + " " + calls + " " + worst + " " + worstOf + " " + signals + " " + drawn + " " + players + " " + enemies + " " + way.window() + " " + opened + " " + (c >= made ? c - made : 0); if (slow.length > 0) { o += " |"; for (var i:Number = 0; i < slow.length; i++) { var e:Object = slow[i]; o += " " + e.at + ":" + e.ms + ":" + e.id + ":" + e.own; } slow = []; }
        say(o); made = c; steps = ms = calls = worst = signals = drawn = opened = 0; worstOf = -1;
    }
    static function minute(n:Number):Void { sums(n, "p", N); sums(n, "g", S); }
    static function sums(n:Number, kind:String, L:Array):Void { // of a signal: calls, 0, 0
        var o:String = ""; var many:Number = 0; for (var i:Number = 0; i < L.length; i++) { var e:Object = L[i]; if (e == undefined || !(e.n > 0)) continue; o += " " + i + ":" + e.n + ":" + (e.ms > 0 ? e.ms : 0) + ":" + (e.most > 0 ? e.most : 0); e.n = e.ms = e.most = 0; if (++many == 12) { Q.push("m " + n + " " + kind + o); o = ""; many = 0; } } if (many > 0) Q.push("m " + n + " " + kind + o);
    }
    static function look():Void {
        for (var i:Number = 0; i < 5 && ids.length > 0; i++) { var id:Object = ids.pop(); var c:Object = Character.GetCharacter(com.Utils.ID32(id)); if (c == undefined || c.IsDead() || c.IsClientChar()) continue; if (id.IsPlayer()) P2++; else if (c.IsEnemy()) E2++; } if (ids.length == 0) { players = P2; enemies = E2; }
    }
    static function weigh():Void { // a little in each of the first steps: the clock knows only whole ms, but over many the differences are right
        var a:Number = calls; var s:Number = sum; var i:Number; var p:Object = probe; var t:Number = getTimer(); for (i = 0; i < 100; i++) p.f(); var u:Number = getTimer(); for (i = 0; i < 100; i++) p.g(); var v:Number = getTimer(); plain += u - t; with_ += v - u; calls = a; sum = s; top = 0; topOf = -1; inner = 0; if (++weighed == WEIGHS) { Q.push("e " + v + " " + Math.max(0, Math.round((with_ - plain) * 10000 / WEIGHS / 100) / 10)); probe = undefined; }
    }
    static function stop():Void { // everything as it was
        if (W == undefined) return; for (var i:Number = W.length - 1; i >= 0; i--) back(W[i]); for (var j:Number = 0; j < S.length; j++) if (S[j].s != undefined) S[j].s.Disconnect(S[j].h, ear); if (seen != undefined) { VicinitySystem.SignalDynelEnterVicinity.Disconnect(comes, ear); VicinitySystem.SignalDynelLeaveVicinity.Disconnect(goes, ear); } W = S = N = Q = who = ids = slow = undefined; P = way = probe = seen = kept = undefined; light = false;
    }
}
