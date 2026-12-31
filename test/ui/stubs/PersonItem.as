// An entry of the game's menu for a player: made with new, by the game and by whoever adds one.
class PersonItem {
  var m_Label:String; var m_IsSeparator:Boolean; var m_IsHeadline:Boolean; var m_Alignment:String; var SignalItemClicked:Object;
  function PersonItem(s:String, head:Boolean, align:String) { m_Label = s; m_IsSeparator = s == ""; m_IsHeadline = head; m_Alignment = align; SignalItemClicked = {l:[], Connect:function(f, o) { this.l.push([f, o]); }, Emit:function(v) { for (var i:Number = 0; i < this.l.length; i++) this.l[i][0].call(this.l[i][1], v); }}; }
  function IsEnabled():Boolean { return true; }
}
