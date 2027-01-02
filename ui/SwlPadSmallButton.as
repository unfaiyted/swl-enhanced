// The way to our settings for somebody with a mouse: a small dark button under the game's own bar, which opens a short list. It can be dragged to another place, and switched off (HUD.MouseButton). The game shows its pointer for it with Alt.
import com.GameInterface.Game.CharacterBase;
class SwlPadSmallButton {
    static var W:Number = 30; static var H:Number = 26; static var LW:Number = 236; static var RH:Number = 30; static var REST:Number = 65;
    var mc:MovieClip; var host:SwlPadSmall; var face:MovieClip; var hot:MovieClip; var menu:MovieClip; var rows:Array; var open:Boolean; var held:Object; var moved:Boolean; var node:Object; var away:Object; var pull:Object; var wide:Number; var high:Number;
    function SwlPadSmallButton(m:MovieClip, h:SwlPadSmall) {
        mc = m; host = h; open = moved = false; mc._visible = false; face = SwlPadArt.clip(mc, "face"); SwlPadArt.glass(face, 0, 0, W, H, 4, 85); hot = SwlPadArt.clip(face, "hot"); SwlPadArt.chosen(hot, 1, 1, W - 2, H - 2, 80); hot._visible = false; var sign:MovieClip = SwlPadArt.clip(face, "sign"); for (var i:Number = 0; i < 3; i++) { SwlPadArt.box(sign, 8, 7.2 + i * 5, 14, 1.6, 0, SwlPadArt.TEXT, 100); SwlPadArt.box(sign, [10, 16, 12][i], 5.8 + i * 5, 4, 4.4, 1, SwlPadArt.TEXT, 100); }
        face._alpha = REST; var self:SwlPadSmallButton = this; pull = {onMouseMove:function() { self.drag(); }}; face.onRollOver = function() { self.light(true); }; face.onRollOut = function() { self.light(false); };
        face.onPress = function() { self.held = {x:_root._xmouse, y:_root._ymouse, ox:self.mc._x, oy:self.mc._y}; self.moved = false; _global.Mouse.addListener(self.pull); };
        face.onRelease = face.onReleaseOutside = function() { self.drop(); };
    }
    function light(v:Boolean):Void { hot._visible = v || open; face._alpha = v || open ? 100 : REST; }
    function config():Void { /* not behind a window of ours, which one can see through */ mc._visible = host.num("HUD.MouseButton", 1) != 0 && host.top.near != false && (host.pad.win == undefined || host.move != undefined); if (!mc._visible) shut(); if (held == undefined) place(); }
    function place():Void { // kept in thousandths of the screen, so that it stays where it was on another one
        var v:Object = Stage["visibleRect"]; var k:Number = SwlPadArt.scale(); mc._xscale = mc._yscale = k * 100; put(v.x + v.width * host.num("HUD.MouseButtonX", 717) / 1000, v.y + (host.num("HUD.MouseButtonY", -1) < 0 ? 32 * k : v.height * host.num("HUD.MouseButtonY", 0) / 1000));
    }
    function put(x:Number, y:Number):Void { var v:Object = Stage["visibleRect"]; var k:Number = mc._xscale / 100; mc._x = Math.max(v.x, Math.min(v.x + v.width - W * k, x)); mc._y = Math.max(v.y, Math.min(v.y + v.height - H * k, y)); }
    function drag():Void { if (held == undefined) return; var dx:Number = _root._xmouse - held.x; var dy:Number = _root._ymouse - held.y; if (!moved && Math.abs(dx) + Math.abs(dy) < 6) return; moved = true; shut(); put(held.ox + dx, held.oy + dy); }
    function drop():Void {
        if (held == undefined) return; drag(); _global.Mouse.removeListener(pull); held = undefined; if (!moved) { if (open) shut(); else show(); return; } light(face.hitTest(_root._xmouse, _root._ymouse, false)); store();
    }
    function area():Object { var k:Number = mc._xscale / 100; return {xMin:mc._x, xMax:mc._x + W * k, yMin:mc._y, yMax:mc._y + H * k}; }
    function store():Void {
        var v:Object = Stage["visibleRect"]; host.change("HUD.MouseButtonX", String(Math.round((mc._x - v.x) / v.width * 1000))); host.change("HUD.MouseButtonY", String(Math.round((mc._y - v.y) / v.height * 1000)));
    }
    function make():Void {
        var L:Array = host.entries(); menu = SwlPadArt.clip(mc, "menu"); var tall:Number = L.length * RH + 48; SwlPadArt.glass(menu, 0, 0, LW, tall, 5, 96, 20); SwlPadArt.rule(menu, 12, tall - 36, LW - 24, 1, 55); SwlPadArt.label(SwlPadArt.text(menu, "foot", 18, tall - 29, LW - 30, 12, "left", false, SwlPadArt.FAINT), "Drag the button to move it"); menu.tall = tall;
        var ground:MovieClip = SwlPadArt.clip(menu, "ground"); SwlPadArt.target(ground, 0, 0, LW, tall); ground.onPress = function() {}; ground.useHandCursor = false; for (var i:Number = 0; i < L.length; i++) row(L[i], i);
    }
    function row(e:Object, i:Number):Void {
        var self:SwlPadSmallButton = this; var r:MovieClip = SwlPadArt.clip(menu, "row" + i); r._x = 6; r._y = 8 + i * RH; SwlPadArt.target(r, 0, 0, LW - 12, RH); var h:MovieClip = SwlPadArt.clip(r, "hot"); SwlPadArt.chosen(h, 0, 0, LW - 12, RH - 2, 100); h._visible = false; SwlPadArt.text(r, "t", 12, 3, 200, 14, "left", false, SwlPadArt.TEXT); SwlPadArt.label(r["t"], e.name);
        r.onRollOver = function() { h._visible = true; }; r.onRollOut = r.onReleaseOutside = r.onDragOut = function() { h._visible = false; }; r.onPress = function() { self.shut(); e.go(); };
    }
    function show():Void {
        if (open) return; host.pad.win.shut(); open = true; make(); var v:Object = Stage["visibleRect"]; var k:Number = mc._xscale / 100; menu._x = Math.min(0, (v.x + v.width - mc._x) / k - LW - 6); menu._y = mc._y + (H + 4 + menu.tall) * k > v.y + v.height ? -menu.tall - 4 : H + 4; light(true); var self:SwlPadSmallButton = this; node = SwlPadOffer.escape(function() { self.shut(); });
        away = {onMouseDown:function() { if (!self.mc.hitTest(_root._xmouse, _root._ymouse, false)) self.shut(); }}; _global.Mouse.addListener(away);
    }
    function shut():Void { if (!open) return; open = false; menu.removeMovieClip(); menu = undefined; _global.Mouse.removeListener(away); SwlPadOffer.unescape_(node); node = undefined; light(false); }
    function frame():Void { if (host.tick % 30 != 0) return; var v:Object = Stage["visibleRect"]; if (held == undefined && (v.width != wide || v.height != high)) { wide = v.width; high = v.height; place(); host.fits(); } /* only here: place() runs at other times, too, and then nobody would hear of another screen */ if (open && CharacterBase.IsInReticuleMode()) shut(); }
}
