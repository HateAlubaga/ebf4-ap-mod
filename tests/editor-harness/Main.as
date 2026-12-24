// Standalone Ruffle harness: real SkillEditor + real SkillRegistry + stub game world.
package
{
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.events.Event;
   import flash.text.TextField;
   import flash.text.TextFormat;

   public class Main extends Sprite
   {
      public static var instance:Main;

      public function Main()
      {
         instance = this;
         Game.root = this;
         addEventListener(Event.ADDED_TO_STAGE, onAdded);
      }

      private function onAdded(e:Event):void
      {
         removeEventListener(Event.ADDED_TO_STAGE, onAdded);
         var bg:Shape = new Shape();
         bg.graphics.beginFill(0x3d6b4a);
         bg.graphics.drawRect(0, 0, 894, 500);
         bg.graphics.endFill();
         addChild(bg);
         var tf:TextField = new TextField();
         tf.x = 20;
         tf.y = 20;
         tf.width = 500;
         tf.height = 30;
         var fmt:TextFormat = new TextFormat("_sans", 18, 0xffffff, true);
         tf.defaultTextFormat = fmt;
         tf.text = "HARNESS: map background";
         tf.setTextFormat(fmt);
         tf.mouseEnabled = false;
         addChild(tf);

         Spells.init();
         SkillEditor.init();
         SkillEditor.open();
      }
   }
}
