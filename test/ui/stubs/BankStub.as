// Bags, bank and cabal bank that really hold things: moving, merging, and a server that may say no.
import com.GameInterface.*; import com.Utils.*;
class BankStub {
  static var box:Object; static var deny:Boolean = false; static function log(s:String):Void { flash.external.ExternalInterface.call("swllog", s); }
  static function thing(n:String, id:Number, count:Number, most:Number, bound:Boolean, rare:Number):Object { var i:Object = new InventoryItem(); i.m_Name = n; i.m_Icon = new ID32(1, id); i.m_StackSize = count; i.m_MaxStackSize = most; i.m_IsBoundToPlayer = bound; i.m_Rarity = rare; i.m_ItemType = 9; i.m_ACGItem = {m_TemplateID0:7000000 + id}; return i; }
  static function start(how:String):Void {
    var E:Object = _global.Enums.InvType; box = {}; box["i" + E.e_Type_GC_BackpackContainer] = [thing("Anima Shard", 1, 30, 100, false, 1), thing("Old Sword", 2, 1, 1, true, 3), undefined, thing("Anima Shard", 1, 20, 100, false, 1), thing("Anima Shard", 1, 5, 100, true, 1)];
    box["i5"] = [thing("Signet", 3, 1, 1, false, 4), thing("Anima Shard", 1, 40, 100, false, 1)]; box["i6"] = [undefined, thing("Cabal Flag", 4, 1, 1, false, 2)]; deny = false;
    var P:Object = Inventory.prototype; P.IsInitialized = function() { return true; }; P.GetMaxItems = function() { return this.t == 5 ? 80 : this.t == 6 ? 60 : this.t == 1 ? 40 : 65; }; P.GetItemAt = function(p) { return BankStub.box["i" + this.t][p]; };
    P.GetFirstFreeItemSlot = function() { for (var i:Number = 0; i < this.GetMaxItems(); i++) if (this.GetItemAt(i) == undefined) return i; return -1; };
    P.AddItem = function(from, a, b) { var t = this.t; BankStub.log("MOVE " + from.a + ":" + a + " to " + t + ":" + b); if (BankStub.deny) return 1; setTimeout(function() { BankStub.move(from.a, a, t, b); }, 200); return 0; };
    P.SplitItem = function(from, a, b, c) { BankStub.log("SPLIT " + from.a + ":" + a + " to " + this.t + ":" + b + " " + c); if (BankStub.deny) return false; var t = this.t; setTimeout(function() { var x:Object = BankStub.box["i" + from.a][a]; x.m_StackSize -= c; BankStub.box["i" + t][b] = BankStub.thing(x.m_Name, x.m_Icon.b, c, x.m_MaxStackSize, x.m_IsBoundToPlayer, x.m_Rarity); }, 200); return true; };
    P.UseItem = function(p) { BankStub.log("USED " + this.t + ":" + p + " " + this.GetItemAt(p).m_Name); };
    _global.com.GameInterface.Guild = {GuildBase:{HasGuild:function() { return how != "alone"; }}}; _global.com.GameInterface.Friends = {CanWithdrawFromBank:function() { return how != "newbie"; }}; _global.com.GameInterface.Tradepost = {IsItemInComposeMail:function(p) { return p == 7 && BankStub.box["i5"][7] != undefined; }};
    var w:MovieClip = _root.createEmptyMovieClip("bank", 5003); w.m_Window = GameWindows.box(w, "win", 300, 0x5A2020); DistributedValue.SetDValue("bank_window", true);
    w.onEnterFrame = function() { if (!DistributedValue.GetDValue("bank_window")) { BankStub.log("BANKWINDOW gone"); w.removeMovieClip(); } };
  }
  static function move(f:Number, a:Number, t:Number, b:Number):Void { var A:Array = box["i" + f]; var B:Array = box["i" + t]; var x:Object = A[a]; var y:Object = B[b]; if (y != undefined && y.m_Name == x.m_Name && y.m_MaxStackSize > 1) { y.m_StackSize += x.m_StackSize; A[a] = undefined; } else { A[a] = y; B[b] = x; } }
  static function tell(how:String, x:String, y:String):Void { var b:Array = box.i2; if (how == "put") { b[Number(x)] = y == undefined ? undefined : thing(y, 2 + y.length % 6, 30, 100, y == "Loose Blade" ? false : true, 3); if (y == "Loose Blade") { b[Number(x)].m_ItemType = 1; b[Number(x)].m_StackSize = 1; } } if (how == "size") b[Number(x)].m_StackSize = Number(y); if (how == "fill") for (var i:Number = 0; i < 65; i++) if (b[i] == undefined) b[i] = thing("Junk", 9, 1, 1, true, 1);
    if (how == "deny") deny = true; if (how == "close") DistributedValue.SetDValue("bank_window", false); log("BANK shown=" + _root.bank.m_Window._visible + " open=" + DistributedValue.GetDValue("bank_window") + " " + how); }
}
