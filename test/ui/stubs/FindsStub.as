// The game's list of achievements and lore (com.GameInterface.Lore) and its notice, as far as SwlPadFinds has to do with them, written anew from what they do: a list is read whole when it is first asked for, kept, and thrown away at every find. Tags are those of PetsStub and LoreStub.
import com.GameInterface.*;
class FindsStub {
  static var L:Object; static var kept:Object = {}; static var made:Number = 0; static var clip:MovieClip;
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function read(n:Object, only:Boolean):Object { // an entry with all below it, and each with the way back up
    made++; n.m_Type = LoreBase.GetTagType(n.m_Id); n.m_Locked = LoreBase.IsLocked(n.m_Id); n.m_Icon = LoreBase.GetIcon(n.m_Id); n.m_IsNew = LoreBase.IsNew(n.m_Id); n.m_Name = LoreBase.GetTagName(n.m_Id); if (n.m_Icon == 0 && n.m_Parent != undefined) n.m_Icon = n.m_Parent.m_Icon;
    n.m_Children = []; var a:Array = LoreBase.GetTagChildrenIdArray(n.m_Id, 0); for (var i:Number = 0; i < a.length; i++) if (!only || LoreBase.HasPlayerFaction(a[i])) n.m_Children.push(read({m_Id:a[i], m_Parent:n}, only)); return n; }
  static function list(h:Number, only:Boolean):Object { var id:Number = LoreBase.GetHeaderNodeId(h); var k:String = id + "|" + only; if (kept[k] == undefined) kept[k] = read({m_Id:id}, only); return kept[k]; }
  static function seek(id:Number, n:Object):Object { if (n.m_Id == id) return n; for (var i:Number = 0; i < n.m_Children.length; i++) { var o:Object = seek(id, n.m_Children[i]); if (o != null) return o; } return null; }
  static function start(a:Array):Void { var E:Object = _global.Enums.LoreNodeType; var i:Number; var k:String = a[0];
    if (k == "on") {
      PetsStub.tag(31000, 31090, E.e_Achievement, "Hidden", false, "", 0); PetsStub.kids["k31000"].pop(); PetsStub.tag(512, 39000, E.e_AchievementCategory, "Hidden heading", false, "", 0); PetsStub.kids["k512"].pop(); PetsStub.tag(39000, 39001, E.e_Achievement, "Under a hidden heading", false, "", 0); // the client leaves out what is not to be seen
      L = _global.com.GameInterface.Lore = {}; L.ClearCache = function() { FindsStub.kept = {}; }; L.GetLoreTree = function() { return FindsStub.list(E.e_HeaderLore, false); }; L.GetAchievementTree = function() { return FindsStub.list(E.e_HeaderAchievement, true); };
      L.GetDataNodeById = function(id) { var y:Number = LoreBase.GetTagType(id); return FindsStub.seek(id, y == E.e_Lore || y == E.e_LoreCategory ? FindsStub.L.GetLoreTree() : y == E.e_SeasonalAchievement ? FindsStub.list(E.e_HeaderSeasonalAchievement, false) : FindsStub.L.GetAchievementTree()); };
      L.ShouldShowGetAnimation = function(id) { var y:Number = LoreBase.GetTagType(id); return LoreBase.IsValidId(id) && (y == E.e_Pets || (y == E.e_Achievement || y == E.e_SubAchievement || y == E.e_SeasonalAchievement || y == E.e_Lore) && FindsStub.L.GetDataNodeById(id) != null); };
      clip = _root.createEmptyMovieClip("geteffectscontroller", 5021); clip.m_AnimationQueue = [];
      clip.GetAchievement = function(id) { FindsStub.log("NOTICE " + (this == FindsStub.clip) + " " + id + " " + FindsStub.L.GetDataNodeById(id, FindsStub.L.GetAchievementTree().m_Children).m_Icon); }; clip.GetLore = function(id) { FindsStub.log("NOTICE " + (this == FindsStub.clip) + " " + id + " " + FindsStub.L.GetDataNodeById(id, FindsStub.L.GetLoreTree().m_Children).m_Icon); };
      clip.next = function() { var q:Object = this.m_PlayingAnimation = this.m_AnimationQueue.shift(); q.callback.apply(this, q.argument); }; return; }
    if (k == "gain") { L.ClearCache(); var was:Number = made; for (i = 1; i < a.length; i++) { var id:Number = Number(a[i]); if (L.ShouldShowGetAnimation(id)) clip.m_AnimationQueue.push({callback:LoreBase.GetTagType(id) == E.e_Lore ? clip.GetLore : clip.GetAchievement, argument:[id]}); } if (clip.m_PlayingAnimation == undefined) clip.next(); log("GAINED " + (made - was)); return; }
    if (k == "next") { clip.next(); return; } if (k == "ours") { log("OURS " + (L.ShouldShowGetAnimation.was != undefined) + " " + (clip.GetAchievement.was != undefined) + " " + (clip.m_AnimationQueue[0].callback.was != undefined)); return; }
    if (k == "gone") { L.ShouldShowGetAnimation = L.ShouldShowGetAnimation.was; return; } // our other UI ended and gave the game back what it knew
    if (k == "window") { var w:Number = made; var n:Object = L.GetAchievementTree(); log("WINDOW " + (made - w) + " " + n.m_Children.length); return; }
    if (k == "all") { // every tag there is, asked both ways: the game's own answer and picture, and ours
      var bad:Array = []; var no:Number = 0; var yes:Number = 0; for (var t:String in PetsStub.tags) { var x:Number = Number(t.substr(1)); var o:Object = SwlPadFinds.tree(x); if (o == undefined) continue; var g:Object = L.GetDataNodeById(x); var u:Object = SwlPadFinds.node(x, o); if (g == null) no++; else yes++; if ((g == null) != (u == null) || g.m_Icon !== u.m_Icon) bad.push(x); }
      log("SAME " + yes + " " + no + " " + bad.slice(0, 9).join(",")); return; }
  }
}
