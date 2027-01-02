// Mounts, pets and emotes in the slots of the hotbars for mouse and keyboard: what there is, its name and picture, and using one. The same rules as in SwlPadPets, which leans on the windows of the large UI and is not loaded here.
import com.GameInterface.LoreBase;
import com.GameInterface.SpellBase;
import com.GameInterface.DistributedValue;
import com.GameInterface.Game.Character;
import com.Utils.ID32;
class SwlPadDeskTags {
    static var MOUNTS:Number = 0; static var PETS:Number = 1; static var EMOTES:Number = 2; static var TAGS:Number = 1073741824; static var SPRINT:Number = 7913; static var RUNNING:Array = [7481588, 7758936, 7758937, 7758938, 9114480, 9115262]; // see SwlPadPets
    var host:SwlPadDesk; var last:Number; var wait:Object;
    function SwlPadDeskTags(h:SwlPadDesk) { host = h; } function stop():Void { wait = undefined; }
    static function module(t:Number):Object { return _global.com.GameInterface.GUIModuleIF.FindModuleIF(t == EMOTES ? "Emotes" : "PetInventory"); }
    static function favourites(t:Number):Array { var a:Array = module(t).LoadConfig().FindEntryArray("Favorites"); return a == undefined ? [] : a; }
    static function children(id:Number):Array { var a:Array = LoreBase.GetTagChildrenIdArray(id, 0); return a == undefined ? [] : a; }
    static function header(t:Number):Number { var E:Object = _global.Enums.LoreNodeType; var L:Object = LoreBase; return L.GetHeaderNodeId(t == MOUNTS ? E.e_HeaderMounts : t == PETS ? E.e_HeaderPets : E.e_HeaderEmotes); }
    static function kindOf(id:Number):Number { if (id < 3) return id - 1; var E:Object = _global.Enums.LoreNodeType; var y:Number = LoreBase.GetTagType(id); return y == E.e_Mounts ? MOUNTS : y == E.e_Pets ? PETS : y == E.e_Emotes ? EMOTES : -1; }
    static function gather(t:Number):Array { // what is yours, favourites first: [{id, name, fav}]
        var o:Array = []; var a:Array = children(header(t)); var G:Object = _global.com.GameInterface; var T:Object = G.Utils.GetGameTweak != undefined ? G.Utils : G.UtilsBase; var f:Object = {}; var F:Array = favourites(t); var i:Number; for (i = 0; i < F.length; i++) f["i" + F[i]] = true;
        for (i = 0; i < a.length; i++) { if (t != EMOTES) { if (!(T.GetGameTweak((t == PETS ? "HidePet_" : "HideMount_") + a[i]) > 0)) add(o, a[i], f); continue; } var c:Array = children(a[i]); for (var j:Number = 0; j < c.length; j++) { var need:Number = LoreBase.GetTagMountType(c[j]); if (!(need > 0 && LoreBase.IsLocked(need))) add(o, c[j], f); } }
        o.sort(function(p:Object, q:Object):Number { return p.fav != q.fav ? (p.fav ? -1 : 1) : p.name < q.name ? -1 : p.name > q.name ? 1 : p.id - q.id; }); return o;
    }
    static function add(o:Array, id:Number, f:Object):Void { if (!LoreBase.IsLocked(id)) o.push({id:id, name:LoreBase.GetTagName(id), fav:f["i" + id] == true}); }
    static function pictures(id:Number):ID32 { if (id < 3 || kindOf(id) == EMOTES) return undefined; var n:Number = LoreBase.GetIcon(id); if (!(n > 0)) n = LoreBase.GetIcon(LoreBase.GetTagParent(id)); return n > 0 ? new ID32(_global.Enums.RDBID.e_RDB_FlashFile, n) : undefined; }
    static function title(id:Number):String { return id == 1 ? "Random mount" : id == 2 ? "Random pet" : LoreBase.GetTagName(id); }
    static function caption(id:Number):String { return id == 1 ? "MOUNT ?" : id == 2 ? "PET ?" : title(id).split(" ")[0].toUpperCase().substr(0, 8); }
    static function refuse(s:String):Void { SwlPadDesk.message(s); }
    function running():Boolean { var b:Object = Character.GetClientCharacter().m_InvisibleBuffList; for (var i:Number = 0; i < RUNNING.length; i++) if (b[RUNNING[i]] != undefined) return true; return false; }
    function any(t:Number):Number { var a:Array = gather(t); var f:Array = []; for (var i:Number = 0; i < a.length; i++) if (a[i].fav) f.push(a[i]); if (f.length > 1) a = f; for (var k:Number = a.length - 1; k >= 0 && a.length > 1; k--) if (a[k].id == last) a.splice(k, 1); return a[Math.floor(Math.random() * a.length)].id; }
    function use(id:Number):Void {
        var me:Character = Character.GetClientCharacter(); var t:Number = kindOf(id); var chosen:Boolean = id > 2; if (me.IsDead() == true) { refuse("Not while you are dead"); return; } if (t < 0) { refuse("The game does not know this one any more"); return; }
        if (DistributedValue.GetDValue(t == EMOTES ? "Emotes_Allowed" : "PetsSprints_Allowed", true) == false) { refuse(t == EMOTES ? "The game does not allow emotes now" : "The game does not allow mounts and pets now"); return; }
        if (!chosen) { id = any(t); if (id == undefined) { refuse(t == PETS ? "You have no pet yet" : "You have no mount yet"); return; } } if (LoreBase.IsLocked(id)) { refuse(LoreBase.GetTagName(id) + " is not yours yet"); return; } if (t == EMOTES) { SpellBase.CastEmoteFromTag(id); return; }
        if (t == PETS) { var r = SpellBase.SummonPetFromTag(id); if (r === false) refuse(me.IsInCombat() ? "No pets in a fight" : "You cannot summon a pet here or now"); else last = id; return; }
        SwlPadDesk.small().sprint.key(); var S:Object = SpellBase; var m:Object = module(MOUNTS); var c:Object = m.LoadConfig(); var up:Boolean = running(); if (up && chosen && id == Number(c.FindEntry("SelectedMount", 0))) { S.SummonMountFromTag(); wait = undefined; return; } // get off
        if (chosen && c != undefined) { c.DeleteEntry("SelectedMount"); c.AddEntry("SelectedMount", id); m.StoreConfig(c); } last = id; S.SummonMountFromTag(id); wait = up ? undefined : {at:getTimer()};
    }
    function frame(tick:Number):Void { if (wait == undefined || tick % 10 != 0) return; if (running()) { wait = undefined; return; } if (getTimer() - wait.at < 3500) return; wait = undefined; refuse(Character.GetClientCharacter().IsInCombat() ? "You cannot mount in a fight" : "You cannot mount here or now"); } // the game does not say whether it worked
}
