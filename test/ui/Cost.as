// How much our UI does: counts every call of our functions and of the drawing functions of the player; and runs the parts of a frame many times in a row, to be timed. For the scene "cost".
class Cost {
  static var n:Object; static var on1:Boolean = false; static var done:Object = {};
  static function wrap(o:Object, k:String, name:String):Void { var f = o[k]; if (typeof(f) != "function" || f.counted) return; var g = function() { if (Cost.on1) { Cost.ours_++; var c = Cost.n[name]; Cost.n[name] = c == undefined ? 1 : c + 1; } return f.apply(this, arguments); }; g.counted = true; g.prototype = f.prototype; o[k] = g; }
  static var deep:Boolean = false; static function ask(o:Object, k:String, name:String):Void { var f = o[k]; if (typeof(f) != "function" || f.counted) return; var g = function() { if (!Cost.on1 || Cost.deep) return f.apply(this, arguments); Cost.deep = true; var c = Cost.n["g:" + name]; Cost.n["g:" + name] = c == undefined ? 1 : c + 1; Cost.game_++; var r = f.apply(this, arguments); Cost.deep = false; return r; }; g.counted = true; g.prototype = f.prototype; o[k] = g; } // a question to the game. What the stand-ins ask each other does not count
  static function built(name:String):Void { if (on1 && !deep) { var c = n["g:new " + name]; n["g:new " + name] = c == undefined ? 1 : c + 1; game_++; } } // something of the game's that is made for us
  static var game_:Number = 0; static var ours_:Number = 0; static var made_:Number = 0; static var most:Object; static function steps():Void { // the largest step: questions to the game, calls of our functions, things made
    var c:MovieClip = _root.createEmptyMovieClip("coststeps", 5998); c.onEnterFrame = function() { if (Cost.on1 && Cost.most != undefined) { Cost.most.game = Math.max(Cost.most.game, Cost.game_); Cost.most.ours = Math.max(Cost.most.ours, Cost.ours_); Cost.most.made = Math.max(Cost.most.made, Cost.made_); } Cost.game_ = Cost.ours_ = Cost.made_ = 0; };
  }
  static function all(names:Array):Void {
    for (var i:Number = 0; i < names.length; i++) { var c:Object = _global[names[i]]; if (c == undefined || done[names[i]]) continue; done[names[i]] = true; _global.ASSetPropFlags(c.prototype, null, 0, 1); var L:Array = []; var k:String; var j:Number; for (k in c.prototype) if (k != "constructor" && k != "__constructor__" && k.substr(0, 7) != "__get__" && k.substr(0, 7) != "__set__") L.push(k); for (j = 0; j < L.length; j++) wrap(c.prototype, L[j], names[i] + "." + L[j]);
      L = []; for (k in c) if (typeof(c[k]) == "function" && k != "main" && k != "run") L.push(k); for (j = 0; j < L.length; j++) wrap(c, L[j], names[i] + "." + L[j]); }
    if (done.native) return; done.native = true; var P:Object = MovieClip.prototype; var D:Array = ["clear", "beginFill", "lineTo", "curveTo", "createEmptyMovieClip", "createTextField", "removeMovieClip"]; for (var d:Number = 0; d < D.length; d++) wrap(P, D[d], "native." + D[d]); wrap(XML.prototype, "load", "native.XML.load");
  }
  static function game():Void { // what we ask of the game, and the two calls that show work with texts. For the scene "asks"
    var G:Object = _global.com.GameInterface; var L:Array = [[G.QuestsBase, "GetAllActiveQuests"], [G.QuestsBase, "GetQuest"], [G.QuestsBase, "GetAllRewards"], [G.Game.Character, "GetClientCharacter"], [_global.com.Utils.LDBFormat, "LDBGetText"], [String.prototype, "substr"], [_global, "parseInt"]];
    for (var i:Number = 0; i < L.length; i++) wrap(L[i][0], L[i][1], "asks." + L[i][1]); wrap(XML.prototype, "load", "asks.load");
  }
  static function dress():Void { // what the dressing room asks of the game. For the scene "dressopen"
    var D:Object = _global.com.GameInterface.DressingRoom; var L:Array = ["GetChildren", "GetParent", "NodeOwned", "NodeEquipped", "PreviewNodeItem", "ClearPreview"]; for (var i:Number = 0; i < L.length; i++) wrap(D, L[i], "asks." + L[i]);
  }
  static function m(where:String) { if (on1) { made_++; var c = n["m:" + where]; n["m:" + where] = c == undefined ? 1 : c + 1; } return undefined; } // MAKES=1 of test/ui.sh, see makes.mjs
  static function k(where:String, name:String):String { if (on1) { var c = n["w:" + where]; n["w:" + where] = c == undefined ? 1 : c + 1; } return name; } // WRITES=1 of test/ui.sh puts it in front of whatever sets something, see there
  static function bar(B:SwlPadBar):String {
    var o:Array = []; for (var h:Number = 0; h < 2; h++) { var m:MovieClip = B.halves[h]; o.push("half" + h, Math.round(m._alpha), Math.round(m._xscale), Math.round(m._x), Math.round(m._y), Math.round(m.glow._alpha)); }
    for (var i:Number = 0; i < 16; i++) { var s:Object = B.slots[i]; o.push("slot" + i, s.mc._visible, Math.round(s.mc._alpha), Math.round(s.mc._xscale), s.edge._visible, Math.round(s.back._alpha), Math.round(s.badge._alpha), s.pick._visible, s.cd._visible, s.time.text, s.hit._visible, Math.round(s.flash._alpha)); } return o.join(" ");
  }
  static function parts(B:SwlPadBar):Object {
    var L:Object = {frame:[B, "frame"], keepHidden:[B, "keepHidden"], refresh:[B, "refresh"], target:[B.target, "frame"], cast:[B.cast, "frame"], party:[B.party, "frame"], tracker:[B.tracker, "redraw"], log:[B.log, "always"], map:[B.map, "always"], frames:[B.frames, "always"], pets:[B.screens[22], "always"], data:[SwlPadData, "frame"]};
    if (B["hotbar"] != undefined) L.hotbar = [B, "hotbar"]; for (var c:String in B.root) if (typeof(B.root[c]) == "movieclip" && typeof(B.root[c].onEnterFrame) == "function" && c != "beat") L[c] = [B.root[c], "onEnterFrame"]; for (var r:Number = 0; r < SwlPadRota.L.length; r++) { var e:Object = SwlPadRota.L[r]; L[e.name] = [e.o, e.what]; } return L;
  }
  static function many(m:MovieClip):Number { var n:Number = 1; for (var k:String in m) { var c:Object = m[k]; if (c._parent != m) continue; if (typeof(c) == "movieclip") n += many(MovieClip(c)); else if (c instanceof TextField) n++; } return n; }
  static function run(what:String):String {
    var a:Array = what.split(":"); var o:Array = []; var B:SwlPadBar = SwlPadBar.inst;
    if (a[0] == "idle") { SwlPadIdle.STEP = 100; SwlPadIdle.LONG = Number(a[1]); SwlPadIdle.USED = Number(a[2]); return ""; } // so that a test need not wait minutes
    if (a[0] == "count") { for (var w:String in B.root) if (typeof(B.root[w]) == "movieclip") o.push(w + " " + many(B.root[w])); return o.join(","); } // how many elements every window keeps, shown or not: the client walks over all of them now and then
    if (a[0] == "run") { com.GameInterface.Game.Character.vx = Number(a[1]); return ""; } if (a[0] == "battle") { com.GameInterface.Game.Character.fighting = a[1] == "1"; return ""; }
    if (a[0] == "clip") { var C:Object = _global.GUIFramework.SFClipLoader; if (a[2] == "gone") { for (var z:Number = C.s_TopLevelClips.length - 1; z >= 0; z--) if (C.s_TopLevelClips[z].m_ObjectName == a[1]) C.s_TopLevelClips.splice(z, 1); } else { C.m_NextClipID++; C.s_TopLevelClips.push({m_ObjectName:a[1], m_Movie:_root, m_DepthLayer:3, m_ModalLevel:0}); } return ""; } // the client opens or closes a window
    if (a[0] == "rests") return SwlPadRota.resting() ? "1" : "0";
    if (a[0] == "wrap") { all(a[1].split(",")); return ""; }
    if (a[0] == "game") { game(); return ""; } if (a[0] == "dress") { dress(); return ""; } if (a[0] == "facts") { for (var f:Number = 0; f < B.tracker.rows.length; f++) if (B.tracker.rows[f].quest) o.push(B.tracker.rows[f].name + ": " + B.tracker.facts(B.tracker.rows[f], false)); return o.join(" | "); } if (a[0] == "rows") { for (var r:Number = 0; r < B.tracker.rows.length; r++) { var q:Object = B.tracker.rows[r]; o.push(q.name); for (var g:Number = 0; g < q.goals.length; g++) o.push(q.goals[g].text); } return o.join(" | "); }
    if (a[0] == "quest") { var Q:Object = com.GameInterface.QuestsBase; if (a[1] == "new") Q.extra["q" + a[2]] = true; if (a[1] == "gone") Q.gone["q" + a[2]] = true; if (a[1] == "done") { Q.gone.q106 = true; Q.rewards.push(703); Q.SignalMissionCompleted.Emit(106); Q.SignalMissionRemoved.Emit(106); } if (a[1] == "strange") { var sg:Number = 0; for (var sk:String in B.tracker.strange) sg++; return String(sg); } if (a[1] == "goal") Q.solved = Number(a[2]); if (a[1] == "ends") Q.ends = Number(a[2]); if (a[1] == "say") Q[a[2]].Emit(102); if (a[1] == "track") com.GameInterface.DistributedValue.v.ActiveQuestID = Number(a[2]); if (a[1] == "zone") com.GameInterface.Game.Character.pf = Number(a[2]); return ""; }
    if (a[0] == "state") return B.side + " " + B.presses;
    if (a[0] == "make") { var mk:Object = B.screens[Number(a[1])]; if (mk.made == true || mk.make == undefined) return "0"; mk.make(); return String(many(mk.mc)); } // the parts of one window, to be timed from outside
    if (a[0] == "tick") return String(B.tick);
    if (a[0] == "own") { var T:Array = [["bar", B], ["cast", B.cast], ["rota", SwlPadRota], ["data", SwlPadData]]; for (var y:Number = 0; y < T.length; y++) for (var z1:String in T[y][1]) if (typeof(T[y][1][z1]) == "function" && T[y][1].hasOwnProperty(z1) && y < 2) o.push(T[y][0] + "." + z1); return o.join(" "); } // functions that stand before those of the class: none, except while SwlPadMeter measures
    if (a[0] == "start") { n = {}; most = {game:0, ours:0, made:0}; game_ = ours_ = made_ = 0; on1 = true; return ""; } if (a[0] == "steps") { steps(); return ""; } if (a[0] == "most") return "{\"game\":" + most.game + ",\"ours\":" + most.ours + ",\"made\":" + most.made + "}";
    if (a[0] == "peak") { var pk:MovieClip = _root.createEmptyMovieClip("costpeak", 5990); if (a[1] == "0") { pk.removeMovieClip(); return ""; } var of:Array = a[1].split(","); var was:Object = {}; pk.onEnterFrame = function() { if (!Cost.on1) { was = {}; return; } for (var q:Number = 0; q < of.length; q++) { var v:Number = Cost.n[of[q]]; if (v == undefined) continue; var d:Number = v - (was[of[q]] == undefined ? 0 : was[of[q]]); was[of[q]] = v; var top = Cost.n["peak:" + of[q]]; if (top == undefined || d > top) Cost.n["peak:" + of[q]] = d; } }; return ""; } // the most of these in one frame
    if (a[0] == "stop") { on1 = false; for (var k:String in n) o.push("\"" + k + "\":" + n[k]); return "{" + o.join(",") + "}"; }
    if (a[0] == "bar") { var one:String = bar(B); for (var z:Number = 0; z < 60; z++) { B.wake(); B.hotbar(); } var two:String = bar(B); return one == two ? "same" : one + " / " + two; } // the hotbar asleep must look like one that works every frame
    var L:Object = parts(B); if (a[0] == "parts") { for (var q:String in L) o.push(q); return o.join(","); }
    if (a[0] == "part") { var f:Array = L[a[1]]; var many:Number = Number(a[2]); for (var i:Number = 0; i < many; i++) f[0][f[1]](B); } // timed from outside: in here the clock stands still
    return "";
  }
}
