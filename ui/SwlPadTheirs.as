// Which window of the game is open, by any of the ways the game keeps them: a variable, a controller that holds them, or a clip of its own. "" if none. Only asked for tools/dev, whose reload of the interface would close it.
import com.GameInterface.DistributedValue;
class SwlPadTheirs {
    static var VARS:Array = ["bank_window", "ItemUpgradeWindow", "claim_window", "pvp_spoils_window", "tradepost_window", "compose_mail_window", "dressingRoom_window", "guild_window", "groupFinder_window", "friends_window", "achievement_lore_window", "dailyLogin_window", "challengeJournal_window", "agentSystem_window", "inventory_module", "character_sheet", "skillhive_window", "mission_journal_window", "petInventory_window", "regionTeleport_window", "scenarioInterface_window", "scenarioReport_window", "lootBox_window", "itemshop_window", "topbarShop_window", "lockoutTimers_window", "emotes_window", "CraftingWindow", "pvp_minigame_window", "pvp_scoreboard", "worldmap_window", "fullscreen_map", "optionpanel_window", "wallet_window", "web_browser", "mainmenu_window"];
    static var HOLD:Array = [["tradecontroller", "m_TradeWindow"], ["shopcontroller", "m_Window"], ["shopcontroller", "m_InstantWindow"], ["shopcontroller", "m_ConfirmWindow"], ["deathwindowcontroller", "m_CurrentWindow"], ["teamgui", "m_VoteKickPrompt"]]; static var MANY:Array = [["dialoguecontroller", "m_DialogueWindows"], ["inspectioncontroller", "m_InspectionWindows"], ["missionrewardcontroller", "m_RewardWindows"], ["lootcontroller", "m_LootBags"]];
    static var NAMES:Array = ["dialog_", "mediaplayer", "computer", "keypad", "agentunlock", "scenario", "joinminigame", "groupfinder"]; // loaded while they are open, some with a number behind the name; and whatever is called a window
    // A window for a conversation is there, and visible, for everybody near you who has something to say: it is their sign. Only IsLocked() says that you are talking.
    static function up(c:Object):Boolean { return c != undefined && c._parent != undefined && c._visible != false; }
    static function open():String {
        var i:Number; for (i = 0; i < VARS.length; i++) if (DistributedValue.GetDValue(VARS[i], false) == true) return VARS[i];
        for (i = 0; i < HOLD.length; i++) if (up(_root[HOLD[i][0]][HOLD[i][1]])) return HOLD[i][0]; for (i = 0; i < MANY.length; i++) { var o:Object = _root[MANY[i][0]][MANY[i][1]]; for (var w:String in o) if (up(i == 3 ? o[w].m_LootBag.m_LootBagMC : o[w]) && (i > 0 || o[w].IsLocked() == true)) return MANY[i][0]; }
        // "dialogwindow" only makes the game's questions and is there from the start; each question is a clip of its own
        for (var k:String in _root) { var c:Object = _root[k]; if (typeof(c) != "movieclip" || c._parent != _root || c._visible == false) continue; var s:String = k.toLowerCase(); if (s.indexOf("window") >= 0 && s.indexOf("mainmenuwindow") < 0 && s.indexOf("dialogwindow") < 0 && s.indexOf("tooltip") < 0 && s.indexOf("controller") < 0) return k; for (i = 0; i < NAMES.length; i++) if (s.indexOf(NAMES[i]) == 0) return k; }
        return "";
    }
}
