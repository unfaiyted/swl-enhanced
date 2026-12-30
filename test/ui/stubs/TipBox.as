// The game's tooltip as a box, put where the game puts it: from ProjectTooltipInterface, only the horizontal way. "tipbox:<width>:<height>", then every tooltip has that size; "tipbox:tell" says where it and our window are.
class TipBox {
  static var now:Object; static var w:Number; static var h:Number; static var n:Number = 0;
  static function fire(a:Array):Void {
    if (a[0] == "tell") { var m:MovieClip = SwlPadBar.inst.screens[SwlPadBar.inst.shown].mc; var b:Object = {x:0, y:0}; var e:Object = {x:Number(a[1]), y:Number(a[2])}; m.localToGlobal(b); m.localToGlobal(e); GameWindows.log("TIPBOX " + [now.c._x, now.c._y, now.c._x + w, now.c._y + h, b.x, b.y, e.x, e.y, now.back, now.bare].join("|")); return; }
    w = Number(a[0]); h = Number(a[1]); var T:Object = _global.com.GameInterface.Tooltip; var was:Function = T.TooltipManager.GetInstance; if (T.boxed) return; T.boxed = true;
    T.TooltipManager.GetInstance = function() { return {ShowTooltip:function(m, o, d, t, more) { return TipBox.open(was().ShowTooltip(m, o, d, t, more), m); }}; };
  }
  static function open(t:Object, m:MovieClip):Object {
    var end:Function = t.Close; var o:Object = {m_IsClosing:false, target:m, GetSize:function() { return {x:TipBox.w, y:TipBox.h}; }, IsDoneLoading:function() { return this.c != undefined; }};
    o.Close = function() { this.c.removeMovieClip(); if (TipBox.now == this) TipBox.now = undefined; end.call(t); };
    var C:Object = TipBox.P.prototype; for (var k:String in C) if (o[k] == undefined) o[k] = C[k]; now = o; n++;
    var c:MovieClip = _root.createEmptyMovieClip("tipbox", 90000); var wait:Number = 0; c.onEnterFrame = function() { if (++wait < 2) return; delete this.onEnterFrame; if (o != TipBox.now) return; this.beginFill(0x202830, 94); this.lineStyle(2, 0xCCCCCC); this.moveTo(0, 0); this.lineTo(TipBox.w, 0); this.lineTo(TipBox.w, TipBox.h); this.lineTo(0, TipBox.h); this.lineTo(0, 0); this.endFill(); o.c = this; o.UpdatePosition(); }; // it comes a little later, as a movie of its own
    return o;
  }
  static var P:Object = made();
  static function made():Object { var F:Function = function() {}; F.prototype = {
    SetGlobalPosition:function(p) { this.c._x = p.x; this.c._y = p.y; }, Layout:function(edge, back, bare) { this.back = back; this.bare = bare; },
    UpdatePosition:function() { var b:Object = this.target.getBounds(_root); var s:Object = this.GetSize(); var p:Object = {x:(b.xMin + b.xMax) / 2, y:(b.yMin + b.yMax) / 2}; var half:Number = (b.xMax - b.xMin) / 2; var back:Boolean = false; var bare:Boolean = false;
      if (p.x + s.x + half < Stage.width) p.x += half; else if (p.x - s.x - half >= 0) { p.x -= s.x + half; back = true; } else { p.x = (Stage.width - s.x) / 2; bare = true; } p.y = Math.max(0, Math.min(p.y, Stage.height - s.y)); this.SetGlobalPosition(p); this.Layout(0, back, bare); }}; return F; }
}
