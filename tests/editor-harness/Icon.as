// Colored-square stand-in for the game's Icon movie clip, used only by the Ruffle harness.
package
{
   import flash.display.Sprite;
   import flash.text.TextField;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;

   public class Icon extends Sprite
   {
      public static const SKILL:String = "skill";
      public static const SUMMON:String = "summon";

      private static const COLORS:Array = [0xd9534f, 0x5bc0de, 0xf0ad4e, 0x5cb85c, 0x9b59b6, 0xe67e22, 0x1abc9c, 0x7f8c8d];

      public function Icon(data:Object, mode:String = "skill", p8:int = 0, p9:int = -1, p10:int = 0)
      {
         var num:int = 0;
         var label:String = "?";
         if (data is Spell)
         {
            num = int(data.icon);
            if (data.name != null && data.name.length > 0)
            {
               label = String(data.name[0]).substr(0, 3).toUpperCase();
            }
         }
         graphics.beginFill(COLORS[num % COLORS.length]);
         graphics.lineStyle(2, 0xffffff, 0.8);
         graphics.drawRoundRect(0, 0, 42, 42, 6, 6);
         graphics.endFill();
         var tf:TextField = new TextField();
         tf.width = 42;
         tf.height = 18;
         tf.y = 12;
         tf.mouseEnabled = false;
         tf.selectable = false;
         var fmt:TextFormat = new TextFormat("_sans", 10, 0xffffff, true);
         fmt.align = TextFormatAlign.CENTER;
         tf.defaultTextFormat = fmt;
         tf.text = label;
         tf.setTextFormat(fmt);
         addChild(tf);
      }
   }
}
