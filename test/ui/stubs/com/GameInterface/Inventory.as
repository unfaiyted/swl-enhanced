import com.GameInterface.InventoryItem; import com.Utils.*;
class com.GameInterface.Inventory { var t:Number; var SignalItemCooldown:Signal; var SignalItemCooldownRemoved:Signal;
  function Inventory(i:ID32) { t = i.a; SignalItemCooldown = new Signal(); SignalItemCooldownRemoved = new Signal(); }
  function GetMaxItems():Number { return t == 2 ? 75 : 40; } function GetInventoryID():ID32 { return new ID32(t, 0); } function AddItem(i:ID32, a:Number, b:Number):Number { flash.external.ExternalInterface.call("swllog", "MOVE " + a + " to " + b); return 0; } function CanAddItemToShortcuts(p:Number):Boolean { return p != 3; }
  function UseItem(p:Number):Void { flash.external.ExternalInterface.call("swllog", "USED bag position " + p); }
  function GetItemAt(p:Number):InventoryItem { var n:Array = ["Elixir of Alacrity", "Anima Burst", "Wellness Kit", "Old Sword", "Elixir of Alacrity"]; if (t == 1 ? p > 2 : p >= n.length) return undefined;
    var i = new InventoryItem(); i.m_Name = t == 1 ? "Mechanical Rose" : n[p]; i.m_Icon = new ID32(1, t == 1 ? 7 : 9 + p % 4); i.m_StackSize = t == 1 ? 1 : 5 + p; i.m_Type = p + 1; i.m_ItemType = p == 3 ? 1 : 9; i.m_ACGItem = {m_TemplateID0:7000000 + (p % 4)}; return i; } }
