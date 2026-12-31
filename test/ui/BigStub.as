// Stand-ins for the game's three modules that make names, fight numbers and the sign of an object, for big.mjs: mode:big:<what>:...
class BigStub {
  static var n:Number = 0; static function part(k:String):MovieClip { if (_root[k] == undefined) _root.createEmptyMovieClip(k, _root.getNextHighestDepth()); return _root[k]; }
  static function box(p:MovieClip, k:String, w:Number, h:Number):MovieClip { var c:MovieClip = p.createEmptyMovieClip(k, p.getNextHighestDepth()); c.beginFill(0xCC3333, 60); c.moveTo(-w / 2, -h / 2); c.lineTo(w / 2, -h / 2); c.lineTo(w / 2, h / 2); c.lineTo(-w / 2, h / 2); c.endFill(); return c; }
  static function val(s:String):Number { return s == "nan" ? NaN : Number(s); }
  static function fire(a:Array):Void { // plate:<size>:<_z>  hit:<size>:<size of its holder>  sign:<size>:<_z>  module:<which>:<size>  clear  tell
    var w:String = a[2]; var c:MovieClip; var s:Number = val(a[3]); if (w == "plate") { var P:MovieClip = part("nametagcontroller"); if (P.m_NametagArray == undefined) P.m_NametagArray = []; c = box(P, "m_Nametag_50000_4711" + n++, 150, 30); c["_z"] = c.m_Distance = val(a[4]); P.m_NametagArray.push(c); c.secret = "Somebody"; }
    else if (w == "hit") { var h:MovieClip = part("damageinfo").createEmptyMovieClip("DamageHolder" + n++, part("damageinfo").getNextHighestDepth()); h._xscale = h._yscale = val(a[4]); c = box(h, "m_DamageClip", 80, 20); h._x = 600; h._y = 300; }
    else if (w == "sign") { var I:MovieClip = part("interactioncontroller"); I.m_ActiveDynelBubble.removeMovieClip(); c = box(I, "InteractionBubble51000_99", 200, 40); c["_z"] = val(a[4]); I.m_ActiveDynelBubble = c; }
    else if (w == "module") { var m:MovieClip = part(a[3]); m._xscale = m._yscale = Number(a[4]); return; } else if (w == "clear") { part("nametagcontroller").removeMovieClip(); part("damageinfo").removeMovieClip(); part("interactioncontroller").removeMovieClip(); return; }
    else if (w == "tell") { var o:Array = []; var K:Array = ["nametagcontroller", "damageinfo", "interactioncontroller"]; for (var i:Number = 0; i < 3; i++) { var q:MovieClip = _root[K[i]]; for (var k:String in q) if (typeof(q[k]) == "movieclip" && k != "m_ActiveDynelBubble") { var t:MovieClip = i == 1 ? q[k].m_DamageClip : q[k]; o.push([i, Math.round(t._xscale), Math.round(q[k]._xscale), q[k]["_z"], t._visible ? 1 : 0].join("/")); } } GameWindows.log("BIGS " + o.join(" ")); return; }
    if (w == "sign") { c._x = 610; c._y = 385; } else if (w == "plate") { c._x = 400; c._y = 200; } if (isNaN(s)) c["swlnan"] = true; c._xscale = c._yscale = s;
  }
}
