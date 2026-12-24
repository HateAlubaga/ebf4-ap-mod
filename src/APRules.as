package
{
   public class APRules
   {
      public static const ACTION_POINTS_PER_TURN:int = 3;
      public static const ALL:String = "ALL";
      public static const PLACEHOLDER_COST:String = "2";
      public static var BUFF_KEYS:Array = ["HP", "attack", "magicAttack", "accuracy", "defence", "magicDefence", "evade", "MP"];

      public function APRules()
      {
      }

      public static function costFor(skillId:String):String
      {
         var value:Object = APConfig.COSTS[skillId];
         if(value == null)
         {
            return PLACEHOLDER_COST;
         }
         var raw:String = String(value);
         if(raw == "1..3" || raw == "1/2/3")
         {
            return PLACEHOLDER_COST;
         }
         return raw;
      }

      public static function costLabel(cost:String):String
      {
         if(cost == ALL)
         {
            return "ALL";
         }
         return cost;
      }

      public static function resolveCost(cost:String):int
      {
         if(cost == ALL)
         {
            return 0;
         }
         var value:Number = Number(cost);
         if(isNaN(value))
         {
            return int(PLACEHOLDER_COST);
         }
         return int(value);
      }

      public static function canAfford(cost:String, points:int):Boolean
      {
         if(points <= 0)
         {
            return cost == "0";
         }
         if(cost == ALL)
         {
            return true;
         }
         return points >= resolveCost(cost);
      }

      public static function spend(points:int, cost:String):int
      {
         if(points <= 0)
         {
            return 0;
         }
         if(cost == ALL)
         {
            return 0;
         }
         var price:int = resolveCost(cost);
         if(price >= points)
         {
            return 0;
         }
         return points - price;
      }

      public static function cleanseOnCrit(status:Object, buffs:Object, statusKeys:Array):void
      {
         var active:Array = [];
         var statusKey:String;
         var buffKey:String;
         var value:Number;
         var delta:int;
         for each(statusKey in statusKeys)
         {
            if(status[statusKey] > 0)
            {
               active.push(statusKey);
            }
         }
         if(active.length > 0)
         {
            statusKey = active[Math.floor(Math.random() * active.length)];
            status[statusKey] = Math.max(0, int(status[statusKey]) - 1);
         }
         for each(buffKey in BUFF_KEYS)
         {
            value = Number(buffs[buffKey]);
            if(!isNaN(value))
            {
               delta = int(value) - 100;
               if(delta > 0)
               {
                  buffs[buffKey] = 100 + Math.floor(delta * 0.9);
               }
               else if(delta < 0)
               {
                  buffs[buffKey] = 100 - Math.floor(-delta * 0.9);
               }
            }
         }
      }
   }
}
