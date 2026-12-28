// Like the real one: BuyItem takes positions, CloseShop makes the game announce SignalCloseShop, and undefined fields stay undefined.
import com.Utils.*; import com.GameInterface.*;
class com.GameInterface.ShopInterface { static var SignalOpenShop:Signal = new Signal(); var SignalCloseShop:Signal; var SignalShopItemsUpdated:Signal; var m_Items:Array; var only:Boolean; var closed:Boolean;
  static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  function ShopInterface(id:ID32) { SignalCloseShop = new Signal(); SignalShopItemsUpdated = new Signal(); m_Items = []; only = false; closed = false; var N:Array = ["Third Age Fragment", "Fine Hammer of the Drowned", "Anima Leech", "Cloth of the Lost", "Relic of a Very Long Forgotten Civilisation", "Event Mask", "Old Boots"];
    for (var i:Number = 0; i < 16; i++) { var t:Object = new InventoryItem(); t.m_Name = i < N.length ? N[i] : "Supplies " + i; t.m_Icon = new ID32(1, i); t.m_InventoryPos = i + 3; t.m_StackSize = i == 0 ? 10 : 1; t.m_Rarity = i % 6; t.m_ColorLine = i % 4; t.m_CanUse = i != 3; t.m_Rank = i; t.m_ACGItem = {m_TemplateID0:8000000 + i};
      t.m_TokenCurrencyType1 = i == 1 ? 201 : 10; t.m_TokenCurrencyPrice1 = i == 2 ? 9000000 : i == 1 ? 25 : i == 4 ? 60000 : 100 * (i + 1); if (i == 4) { t.m_TokenCurrencyType2 = 201; t.m_TokenCurrencyPrice2 = 5; } if (i == 5) t.m_CanBuy = false; if (i == 6) { t.m_BuyLimit = 1; t.m_MaxBuyLimit = 2; } m_Items.push(t); } m_Items[7] = undefined; }
  static function GetTagPriceInfo(id:Number):Object { return TravelStub.price(id); }
  function IsVendorSellOnly():Boolean { return only; } function BuyItem(p:Number) { log("BUY " + p); } function SellItem(i:ID32, p:Number) { log("SELL " + i.a + ":" + p); Inventory.sold["p" + p] = true; } function UndoSell() { log("UNDO " + arguments[0]); }
  function CloseShop() { log("CLOSESHOP"); if (closed) return; closed = true; SignalCloseShop.Emit(); } }
