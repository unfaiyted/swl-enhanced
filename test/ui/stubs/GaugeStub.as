// The game's own displays round the hotbar where its HUDController really puts them, for the scenes places and placesdesk. What they measure is in test/ui/gauges.mjs.
// gauges:start, then gauges:tell: "GAUGES name,x,y,size in thousandths;...|our hotbars for keys and the small dodge bar as name:left,top,right,bottom ...". gauges:restore: as the game does it when the screen has another size. gauges:draw:name:left:top:right:bottom:...: boxes to look at, in the measure of the display
import com.GameInterface.DistributedValue;
class GaugeStub {
  static var on_:Boolean = false; // name, prefix of its settings, place across from the middle: with its own size, and without; above the lower edge: with its own size, and without
  static var ALL:Array = [["LeftWeaponStatus", "LeftWeaponStatus", -220, -100, -225, 0], ["RightWeaponStatus", "RightWeaponStatus", 0, 115, -225, 0], ["LeftEnergy", "LeftEnergy", 0, -251, 0, -112], ["RightEnergy", "RightEnergy", 0, 99, 0, -112], ["PlayerInfo", "PlayerInfo", -592, 0, -85, 0], ["TargetInfo", "TargetInfo", 308, 0, -118, 0], ["PlayerCastBar", "PlayerCastbar", -595, 0, -30, 0], ["TargetCastBar", "TargetCastbar", 340, 0, -30, 0]];
  static function start():Void { if (_root["modules"] != "1") HudStub.low = 4600; HudStub.start(); for (var i:Number = 0; i < HudStub.ALL.length; i++) HudStub.clips[HudStub.ALL[i][0]]._visible = false; on_ = true; restore(); }
  static function restore():Void { var D:Object = DistributedValue; for (var i:Number = 0; i < ALL.length; i++) { D.v[ALL[i][1] + "X"] = D.v[ALL[i][1] + "Y"] = "undefined"; DistributedValue.SetDValue(ALL[i][1] + "Scale", 100); } layout(); }
  static function layout():Void {
    var v:Object = Stage["visibleRect"]; var D:Object = DistributedValue; var g:Number = D.v.GUIResolutionScale = Math.max(Math.min(1600, v.width) / 1702, .8);
    for (var i:Number = 0; i < ALL.length; i++) { var p:Array = ALL[i]; var m:MovieClip = HudStub.clips[p[0]]; var k:Number = g * D.v[p[1] + "Scale"] / 100; m._xscale = m._yscale = 100 * k; if (D.v[p[1] + "X"] == "undefined") D.v[p[1] + "X"] = v.width / 2 + p[2] * k + p[3] * g; if (D.v[p[1] + "Y"] == "undefined") D.v[p[1] + "Y"] = v.height + p[4] * k + p[5] * g; m._x = v.x + Number(D.v[p[1] + "X"]); m._y = v.y + Number(D.v[p[1] + "Y"]); } }
  static function box(o:Array, n:String, a:Object):Void { o.push(n + ":" + [Math.round(a.xMin), Math.round(a.yMin), Math.round(a.xMax), Math.round(a.yMax)].join(",")); }
  static function tell():Void {
    var o:Array = []; var r:Array = []; for (var i:Number = 0; i < ALL.length; i++) { var m:MovieClip = HudStub.clips[ALL[i][0]]; o.push([ALL[i][0], Math.round(10 * m._x) / 10, Math.round(10 * m._y) / 10, Math.round(10 * m._xscale)].join(",")); }
    var D:SwlPadDesk = SwlPadDesk.inst; for (var n:Number = 0; n < 5; n++) { var R:SwlPadDeskRow = D.rows[n]; if (R != undefined) box(r, "row" + (n + 1), {xMin:R.x - R.width_() * R.k / 2, xMax:R.x + R.width_() * R.k / 2, yMin:R.y - R.tall() / 2, yMax:R.y + R.tall() / 2}); }
    var d:SwlPadSmallDodge = SwlPadSmall.inst.dodge; if (d != undefined && d.mc._visible) box(r, "dodge", d.area()); GameWindows.log("GAUGES " + o.join(";") + "|" + r.join(" ")); }
  static function draw(a:Array):Void { var m:MovieClip = HudStub.clips[a[2]]; m._visible = true; m.body._visible = false; var b:MovieClip = m.createEmptyMovieClip("drawn", 5); for (var i:Number = 3; i + 3 < a.length; i += 4) SwlPadArt.box(b.createEmptyMovieClip("b" + i, i), Number(a[i]), Number(a[i + 1]), Number(a[i + 2]) - a[i], Number(a[i + 3]) - a[i + 1], 0, 0xC060C0, 45); }
  static function fire(a:Array):Void { if (a[1] == "start") start(); else if (a[1] == "restore") restore(); else if (a[1] == "layout") layout(); else if (a[1] == "draw") draw(a); else if (a[1] == "tell") tell(); }
}
