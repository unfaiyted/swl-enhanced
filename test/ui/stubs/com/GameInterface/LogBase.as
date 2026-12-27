class com.GameInterface.LogBase { static function Warning(c:String, m:Object):Void { flash.external.ExternalInterface.call("swllog", String(m)); } }
