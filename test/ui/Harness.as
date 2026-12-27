class Harness { static function main(mc:MovieClip):Void {
  _global.Enums = {LoreNodeType:{e_HeaderTeleports:1}, MainQuestType:{e_Story:1, e_Action:2, e_Investigation:3, e_Item:5, e_AreaMission:9, e_PvP:10, e_Lair:11},UltimateAbilityShortcutSlots:{e_UltimateShortcutBarFirstSlot:1000}, InvType:{e_Type_GC_WeaponContainer:1, e_Type_GC_BackpackContainer:2}, ItemEquipLocation:{e_Aegis_Talisman_1:0, e_Wear_First_WeaponSlot:0, e_Wear_Second_WeaponSlot:1}, Stat:{e_PotionCount:1}, ItemType:{e_ItemType_Weapon:1, e_ItemType_Chakra:2, e_ItemType_Gadget:3},
    WeaponTypeFlag:{e_WeaponType_Death:1, e_WeaponType_Jinx:2, e_WeaponType_Fire:4, e_WeaponType_Sword:8, e_WeaponType_Fist:16, e_WeaponType_Club:32, e_WeaponType_AssaultRifle:64, e_WeaponType_Handgun:128, e_WeaponType_Shotgun:256},
    ResourceType:{e_BloodResourceType:1, e_ChaosResourceType:2, e_ElementalResourceType:3, e_CutResourceType:4, e_StrikeResourceType:5, e_SlamResourceType:6, e_ClipResourceType:7, e_BulletResourceType:8, e_ShellResourceType:9}};
  Stage.scaleMode = "noScale"; Stage.align = "TL"; Stage["visibleRect"] = {x:0, y:0, width:1200, height:750};
  _root.createEmptyMovieClip("abilitybar", 5000); setInterval(function() { flash.external.ExternalInterface.call("swllog", "stockbar visible=" + _root["abilitybar"]._visible); _root["abilitybar"]._visible = true; }, 400); // the client re-showing it
  GearStub.watch(); // does nothing until the gear scene asks for it
  var l = com.GameInterface.LogBase; SwlPadBar.run(mc == undefined ? _root : mc); } }
