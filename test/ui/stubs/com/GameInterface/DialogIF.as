import com.Utils.*;
class com.GameInterface.DialogIF { static var SignalShowDialog:Signal = new Signal(); var m_Message:String; var m_Buttons:Number; var m_Window:MovieClip; var Close:Function; function DialogIF(m:String, b:Number, c:String) { m_Message = m; m_Buttons = b; }
  function Respond(id:Number) { flash.external.ExternalInterface.call("swllog", "ANSWER " + id); } function Go(u) { SignalShowDialog.Emit(this); } }
