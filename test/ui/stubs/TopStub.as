// Stand-ins for the game's menu line, its compass and what it says of mail, for topmenu.mjs and topsmall.mjs. fire("top:start") puts them there, as a client that loads them: visible.
import com.GameInterface.DistributedValue; import com.GameInterface.Game.CharacterBase; import com.Utils.Signal;
class TopStub {
  static var bar:Boolean; static var unread:Boolean = false; static var asked:Number = 0; static var aims:Boolean;
  static function make():Void {
    var v:Object = Stage["visibleRect"]; var open:Boolean = _root.mainmenuwindow.m_IsMenuOpen == true; var m:MovieClip = _root.createEmptyMovieClip("mainmenuwindow", 4901); m._x = v.x; m._y = v.y; m.m_BackgroundBar = m.createEmptyMovieClip("m_BackgroundBar", m.getNextHighestDepth()); SwlPadArt.box(m.m_BackgroundBar, 0, 0, v.width, 31, 0, 0x0A0C10, 85); SwlPadArt.text(m, "left", 12, 2, 300, 13, "left", true, 0xE0E0E0).text = "MENU"; SwlPadArt.text(m, "right", v.width - 412, 2, 400, 13, "right", false, 0xE0E0E0).text = "AP 3   SP 1   12,345   21:07"; m.m_IsMenuOpen = open; m.m_MinimapEditModeMask = m.createEmptyMovieClip("m_MinimapEditModeMask", 50); m.m_MinimapEditModeMask._visible = false;
    var c:MovieClip = _root.createEmptyMovieClip("compass", 4801); c._x = v.x + v.width / 2 - 170; c._y = v.y + 2.5; SwlPadArt.box(c, 0, 0, 340, 18, 0, 0x305070, 90); SwlPadArt.text(c, "t", 0, 0, 340, 12, "center", true, 0xFFFFFF).text = "W     -     NW     -     N     -     NE     -     E"; }
  static function fire(a:Array):Void { var k:String = a[0];
    if (k == "start") { make(); var U:Object = _global.com.Utils; if (U.GlobalSignal == undefined) U.GlobalSignal = {}; U.GlobalSignal.SignalSetGUIEditMode = new Signal(); SwlPadTop.clips.hear(true); SwlPadSmall.inst.top.clips.hear(true); }
    else if (k == "mailbox") { var G:Object = _global.com.GameInterface; if (G.Tradepost == undefined) G.Tradepost = {}; var T:Object = G.Tradepost; T.SignalNewMailNotification = new Signal(); T.SignalAllMailRead = new Signal(); T.SignalMailUpdated = new Signal(); T.SignalMailDeleted = new Signal(); T.HasUnreadMail = function() { TopStub.asked++; return TopStub.unread; }; unread = a[1] == "1"; var M:Object = mail(); M.stop(); M.hear(); } // with something in it, or not
    else if (k == "mail") { unread = a[1] == "1"; var B:Object = _global.com.GameInterface.Tradepost; if (a[2] == "quiet") B.SignalMailDeleted.Emit(7); else if (unread) B.SignalNewMailNotification.Emit(); else B.SignalAllMailRead.Emit(); } // quiet: only that one was deleted
    else if (k == "sign") { var m:MovieClip = mail().mc; var r:Object = m.getBounds(_root); GameWindows.log("SIGNMAIL " + [m._visible ? 1 : 0, asked, Math.round(r.xMin), Math.round(r.yMin), Math.round(r.xMax), Math.round(r.yMax)].join(" ")); }
    else if (k == "again") make(); // a scene or another place is over
    else if (k == "list") _root.mainmenuwindow.m_IsMenuOpen = a[1] == "1"; // the list of the game's own menu
    else if (k == "gap") { CharacterBase.aiming = false; setTimeout(function() { CharacterBase.aiming = true; }, Number(a[1])); } // the pointer for a moment only
    else if (k == "watch") { bar = aims = undefined; var w:MovieClip = _root.createEmptyMovieClip("topwatch", 9989); w.onEnterFrame = look; } // TOPAT bar|aims, 0 or 1, and when
    else if (k == "tell") GameWindows.log("TOP " + seen("mainmenuwindow") + " " + seen("compass") + " " + DistributedValue.GetDValue("main_menu")); }
  static function mail():Object { return SwlPadBar.inst != undefined ? SwlPadTop.mail : SwlPadSmall.inst.top.mail; }
  static function seen(n:String):Number { return _root[n]._visible ? 1 : 0; }
  static function look():Void { var b:Boolean = _root.mainmenuwindow._visible; if (b !== bar) { bar = b; GameWindows.log("TOPAT bar " + (b ? 1 : 0) + " " + getTimer()); } var g:Boolean = CharacterBase.aiming; if (g !== aims) { aims = g; GameWindows.log("TOPAT aims " + (g ? 1 : 0) + " " + getTimer()); } }
}
