package
{
   public class APRulesTest
   {
      private static var failures:int = 0;
      private static var checks:int = 0;

      public static function run():void
      {
         expectInt("default cost", 2, APRules.costFor("unknown_skill"));
         expectInt("Matt normal attack", 3, APRules.costFor("attack1"));
         expectInt("four-point Arrow Rain", 4, APRules.costFor("arrowrain"));
         expectString("all-point Tremor", "ALL", APRules.costFor("tremor"));
         expectInt("free Berserk", 0, APRules.costFor("berserk"));
         expectInt("turn transfer costs one", 1, APRules.costFor("swap"));
         expectInt("summons cost one", 1, APRules.costFor("scanbot"));
         expectString("skip spends all AP", "ALL", APRules.costFor("skip"));
         expectInt("Absolute Zero follows limit rule", 3, APRules.costFor("abzero"));
         expectInt("Tsunami exception", 2, APRules.costFor("tsunami"));
         expectInt("Power Blast exception", 2, APRules.costFor("criticalshot"));
         expectInt("Ragnarok exception", 2, APRules.costFor("ragnarok"));
         expectString("Cleaver exception", "ALL", APRules.costFor("cleaver"));
         expectInt("pending skill uses placeholder", 2, APRules.costFor("gust"));

         expectBoolean("ALL needs a point", false, APRules.canAfford(APRules.costFor("tremor"), 0));
         expectBoolean("ALL works with one point", true, APRules.canAfford(APRules.costFor("tremor"), 1));
         expectBoolean("fixed cost is enforced", false, APRules.canAfford(APRules.costFor("attack1"), 2));
         expectBoolean("fixed cost fits", true, APRules.canAfford(APRules.costFor("attack1"), 3));
         expectBoolean("zero cost is always usable", true, APRules.canAfford(APRules.costFor("berserk"), 0));

         expectInt("one-point payment", 2, APRules.spend(3, "1"));
         expectInt("two-point payment", 1, APRules.spend(3, "2"));
         expectInt("three-point payment", 0, APRules.spend(3, "3"));
         expectInt("fixed payment", 1, APRules.spend(3, APRules.costFor("attack2")));
         expectInt("ALL payment", 0, APRules.spend(3, APRules.costFor("tremor")));
         expectInt("payment never goes negative", 0, APRules.spend(0, "1"));
         expectInt("overpay drops turn to zero", 0, APRules.spend(1, "2"));

         var status:Object = {poison: 2, burn: 1, brave: 3};
         var buffs:Object = {attack: 120, defence: 80, evade: 100};
         APRules.cleanseOnCrit(status, buffs, ["poison", "burn", "brave"]);
         expectInt("crit removes exactly one status stack", 5, int(status.poison + status.burn + status.brave));
         expectInt("crit reduces a buff by ten percent", 118, int(buffs.attack));
         expectInt("crit reduces a debuff by ten percent", 82, int(buffs.defence));
         expectInt("crit leaves neutral stats alone", 100, int(buffs.evade));
         expectInt("debuff formula", 82, int(Math.ceil(100 + (80 - 100) * 0.9)));

         status = {poison: 0, burn: 0};
         buffs = {attack: 100};
         APRules.cleanseOnCrit(status, buffs, ["poison", "burn"]);
         expectInt("crit without statuses is safe", 0, int(status.poison + status.burn));

         trace("AP_RULES_TEST checks=" + checks + " failures=" + failures);
         if(failures > 0)
         {
            throw new Error("APRules tests failed: " + failures);
         }
      }

      private static function expectInt(label:String, expected:int, actual:int):void
      {
         checks++;
         if(expected != actual)
         {
            failures++;
            trace("FAIL " + label + ": expected=" + expected + " actual=" + actual);
         }
      }

      private static function expectString(label:String, expected:String, actual:String):void
      {
         checks++;
         if(expected != actual)
         {
            failures++;
            trace("FAIL " + label + ": expected=" + expected + " actual=" + actual);
         }
      }

      private static function expectBoolean(label:String, expected:Boolean, actual:Boolean):void
      {
         checks++;
         if(expected != actual)
         {
            failures++;
            trace("FAIL " + label + ": expected=" + expected + " actual=" + actual);
         }
      }
   }
}
