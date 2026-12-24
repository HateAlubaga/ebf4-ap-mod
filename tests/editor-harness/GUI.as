// Minimal stubs for compiling the real SkillEditor in a standalone Ruffle harness.
package
{
   import flash.display.MovieClip;

   public class GUI
   {
      public static function createIcon(parent:MovieClip, data:Object, onClick:Function, enabled:Boolean = true, mode:String = "skill", x:Number = 0, y:Number = 0, p8:Number = 0, p9:int = -1, p10:int = 0, p11:Boolean = false):Icon
      {
         var ic:Icon = new Icon(data, mode, p8, p9, p10);
         parent.addChild(ic);
         ic.x = x;
         ic.y = y;
         return ic;
      }
   }
}
