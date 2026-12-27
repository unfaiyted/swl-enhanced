// Stand-ins for the game's own shop, conversation and question windows, as far as our screens rely on them. fire() is called by the scenes.
import com.GameInterface.*; import com.GameInterface.Game.*; import com.Utils.*;
class GameWindows {
  static var shop:ShopInterface; static var npc:ID32 = new ID32(50000, 9); static var queue:Array = []; static var ids:Number = 0; static var dialog:DialogIF;
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function init():Void {
    var E:Object = _global.Enums; E.InvType.e_Type_GC_BuybackInventory = 3; E.Token = {e_Cash:10, e_Premium_Token:201}; E.ItemPowerLevel = {e_Superior:1, e_Enchanted:2, e_Rare:3, e_Epic:4, e_Legendary:5, e_Red:6}; E.Stat.e_Level = 5; E.StandardButtonID = {e_ButtonIDYes:3, e_ButtonIDNo:4};
    E.StandardButtons = {e_ButtonsOk:1, e_ButtonsCancel:2, e_ButtonsYesNo:3, e_ButtonsOkCancel:4, e_ButtonsAcceptDecline:5}; flash.external.ExternalInterface.addCallback("swlfire", null, fire); }
  static function start():Void { // after our UI, so our handlers run first: the harder order
    var s:MovieClip = _root.createEmptyMovieClip("shopcontroller", 5001);
    ShopInterface.SignalOpenShop.Connect(function(i) { var w:MovieClip = GameWindows.box(s, "shopwindow", 60, 0x5A2020); s.m_Window = w; w.shop = i; w.SlotClose = function() { if (!w.closing) { w.closing = true; w.shop.CloseShop(); } if (s.m_Window == w) { s.m_Window = undefined; w.removeMovieClip(); GameWindows.log("SHOPWINDOW gone"); } }; i.SignalCloseShop.Connect(w.SlotClose, w); }, s);
    s.SlotCloseShop = function() { s.m_Window.SlotClose(); };
    var d:MovieClip = _root.createEmptyMovieClip("dialoguecontroller", 5002); var t:MovieClip = box(d, "DialogueWindow1", 170, 0x205A20); t.locked = false; t._visible = true; t.IsLocked = function() { return this.locked; }; t.SlotEnteredReticuleMode = function() { if (t.locked) { t.locked = false; GameWindows.log("TALKWINDOW closed"); } };
    CharacterBase.SignalCharacterEnteredReticuleMode.Connect(t.SlotEnteredReticuleMode, t); d.m_DialogueWindows = {}; d.m_DialogueWindows[String(npc)] = t; QuestsBase.SignalOpenMissionWindow.Connect(function(i) { t.locked = !t.locked; }, d);
    DialogIF.SignalShowDialog.Connect(ask, GameWindows); }
  static function box(p:MovieClip, n:String, y:Number, c:Number):MovieClip { var m:MovieClip = p.createEmptyMovieClip(n, p.getNextHighestDepth()); SwlPadArt.box(m, 10, y, 200, 100, 4, c, 90); return m; } // small and out of the way, so screenshots show both
  static function ask(d:DialogIF):Void {
    if (dialog != undefined) { queue.push(d); return; } dialog = d; var w:MovieClip = box(_root, "Dialog_" + (ids++), 280, 0x000000); d.m_Window = w; var f:MovieClip = w.createEmptyMovieClip("m_Frame", 1); f.createTextField("m_Label", 1, 0, 0, 300, 60); f.m_Label.html = true; f.m_Label.htmlText = d.m_Message;
    w.SlotButtonSelected = function(i) { d.Respond(i); d.Close(); }; w.SlotESCPressed = function() { d.Respond(-1); d.Close(); }; d.Close = function() { w.removeMovieClip(); GameWindows.dialog = undefined; if (GameWindows.queue.length) GameWindows.ask(DialogIF(GameWindows.queue.shift())); }; }
  static function fire(what:String):Void {
    var C = CharacterBase; var a:Array = what.split(":");
    if (a[0] == "shop" || a[0] == "sellonly") { C.aiming = false; shop = new ShopInterface(npc); shop.only = a[0] == "sellonly"; ShopInterface.SignalOpenShop.Emit(shop); }
    else if (a[0] == "walkaway") shop.CloseShop(); else if (a[0] == "use") { C.aiming = false; QuestsBase.SignalOpenMissionWindow.Emit(npc); }
    else if (a[0] == "near") { DialogueBase.SignalNPCChatQuestionListReceived.Emit(npc, ["The Fog", "About this town", "Himself"]); DialogueBase.SignalConversationInfoReceived.Emit(npc, [2, 1, 3]); }
    else if (a[0] == "quiet") DialogueBase.SignalVoiceFinished.Emit(7); else if (a[0] == "cursor") C.aiming = false; else if (a[0] == "aim") C.SetReticuleMode();
    else if (a[0] == "ask") { var q:DialogIF = new DialogIF(a[2], Number(a[1]), ""); q.Go(4); } else if (a[0] == "asktext") dialog.m_Window.m_Frame.m_Label.htmlText = a[1]; else if (a[0] == "askgone") dialog.Close();
    else if (a[0] == "team") com.GameInterface.Game.TeamInterface.grouped = true; else if (a[0] == "chat") { DistributedValue.SetDValue("SwlPadArgs", a[2] + " %2 %3 %4"); DistributedValue.SetDValue("SwlPadCommand", Number(a[1])); }
    else if (a[0] == "hud") { var P:MovieClip = box(_root, "playerinfo", 0, 0x207020); P._x = 100; P._y = 500; _global.com.Utils.HUDController = {GetModule:function(n) { return n == "PlayerInfo" ? P : null; }, Layout:function() { GameWindows.log("LAYOUT"); }}; _global.com.Utils.GlobalSignal = {SignalSetGUIEditMode:{Emit:function(v) { GameWindows.log("EDITMODE " + v); }}, SignalShowInspectWindow:{Emit:function(i, n) { GameWindows.log("INSPECT " + n); }}};
      _global.com.GameInterface.WaypointInterface = {MoveMinimap:function(t, r) { GameWindows.log("MINIMAP " + t + "," + r); }}; _global.com.GameInterface.UtilsBase = {PrintChatText:function(s) { GameWindows.log("CHAT " + s); }}; DistributedValue.v.MinimapScale = 100; DistributedValue.v.MinimapTopOffset = 25; DistributedValue.v.MinimapRightOffset = 0; }
    else if (a[0] == "comes") VicinitySystem.SignalDynelEnterVicinity.Emit(new ID32(50000, Number(a[1]))); else if (a[0] == "goes") VicinitySystem.SignalDynelLeaveVicinity.Emit(new ID32(50000, Number(a[1])));
    else if (a[0] == "chatwindow") { _global.com.GameInterface.UtilsBase = {PrintChatText:function(s) { GameWindows.log("CHAT " + s); }}; _global.com.GameInterface.Chat = {SetChatInput:function(s) { GameWindows.log("CHATINPUT " + s); }}; }
    else if (a[0] == "tips") _global.com.GameInterface.Tooltip = {TooltipInterface:{e_OrientationHorizontal:1}, TooltipDataProvider:{GetACGItemTooltip:function(i, r) { return "acg " + i.m_TemplateID0 + " rank " + r; }, GetInventoryItemTooltip:function(i, p) { return "inv " + i.a + ":" + p; }}, TooltipManager:{GetInstance:function() { return {ShowTooltip:function(m, o, d, t) { GameWindows.log("TIP " + t); return {Close:function() { GameWindows.log("TIPCLOSE"); }}; }}; }}};
    else if (a[0] == "state") log("STATE shop=" + (_root.shopcontroller.m_Window == undefined ? "none" : _root.shopcontroller.m_Window._visible) + " talk=" + _root.dialoguecontroller.m_DialogueWindows[String(npc)].locked + "," + _root.dialoguecontroller.m_DialogueWindows[String(npc)]._visible + " ask=" + (dialog == undefined ? "none" : dialog.m_Window._visible) + " #" + a[1]); } }
