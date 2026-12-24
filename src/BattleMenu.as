// swf-toolkit: abc=0 class=301
package
{
   import flash.display.MovieClip;
   import flash.display.SimpleButton;
   import flash.events.MouseEvent;
   import flash.text.TextField;
   import flash.text.TextFormat;

   public class BattleMenu extends MovieClip
   {

      public static var adCount:int = 2;

      public var playerBars:MovieClip;
      public var awardDisplay:MovieClip;
      public var commandMenu:MovieClip;
      public var skillMenu:MovieClip;
      public var equipMenu:MovieClip;
      public var equipMenu2:MovieClip;
      public var equipMenu3:MovieClip;
      public var transitions:MovieClip;
      public var speechBox:MovieClip;
      public var stats:MovieClip;
      public var foeStats:MovieClip;
      public var pointer:MovieClip;
      public var pointer2:MovieClip;
      public var foeBars:MovieClip;
      public var playerArrow:MovieClip;
      public var debugButton:SimpleButton;
      public var adScreen:MovieClip;
      public var crosshairs:Array;
      public var bubbles:Array;
      public var selectedSkill:Object;
      public var apDisplay:TextField;
      private var pendingEquipCost:int = 0;
      public var currentMenu:String = "";
      public var turnStarted:Boolean = false;
      public var cursor:Icon;
      internal var selectedIcon:MovieClip;
      public var newEquips:Array;
      public var equipPos:int;
      private var equipFlag:Boolean = false;

      {
         adCount = 2;
      }

      public function BattleMenu()
      {
         this.crosshairs = [];
         this.bubbles = [];
         this.newEquips = [];
         super();
         addFrameScript(0, this.frame1);
      }

      public function showMochiAd():*
      {
      }

      public function init():*
      {
         Game.root.addEventListener(MouseEvent.RIGHT_MOUSE_DOWN, this.onRightClick);
         this.cursor = GUI.createIcon(this, null, null, true, Icon.CURSOR);
         Game.root.mouseFunction = this.moveCursor;
         this.cursor.visible = false;
         Game.mode = Game.BATTLE;
         this.commandMenu.visible = false;
         this.playerArrow.mouseEnabled = false;
         this.awardDisplay.visible = false;
         this.updatePlayerBars();
         this.updateFoeBars();
         this.hideSkillMenus();
         this.pointer2.y = 1000;
         AspectRatios.positionBattleMenu(this);
         this.apDisplay = new TextField();
         this.apDisplay.defaultTextFormat = new TextFormat("_sans", 14, 0xffffff, true);
         this.apDisplay.background = true;
         this.apDisplay.backgroundColor = 0x182033;
         this.apDisplay.border = true;
         this.apDisplay.borderColor = 0x8fa7c7;
         this.apDisplay.width = 104;
         this.apDisplay.height = 24;
         this.apDisplay.x = 395;
         this.apDisplay.y = 6;
         this.apDisplay.mouseEnabled = false;
         this.apDisplay.visible = false;
         addChild(this.apDisplay);
      }

      public function tearDown():*
      {
         Game.root.removeEventListener(MouseEvent.RIGHT_MOUSE_DOWN, this.onRightClick);
      }

      public function onRightClick(param1:MouseEvent = null):*
      {
         if(this.stats.visible)
         {
            this.stats.visible = false;
         }
         if(this.equipMenu3.visible || this.equipMenu2.visible)
         {
            this.cancelEquipSelection();
         }
         else if(this.currentMenu && this.commandMenu.visible && this.commandMenu.currentFrame == 1)
         {
            this.hideSkillMenus();
            this.currentMenu = "";
            this.openRecentMenu();
         }
         if(this.commandMenu.currentFrame != 2 ? this.commandMenu.currentFrame == 2 : this.commandMenu.visible)
         {
            this.cancelSelection();
         }
         if(this.speechBox.visible)
         {
            this.speechBox.nextText();
         }
      }

      public function moveCursor():*
      {
         if(this.cursor)
         {
            this.cursor.x = mouseX;
            this.cursor.y = mouseY;
         }
      }

      public function showSwapCrosshairs():*
      {
         var _loc1_:Player = null;
         var _loc2_:MovieClip = null;
         for each(_loc1_ in Battle.players)
         {
            if(_loc1_.canTakeTurn() && Battle.currentPlayer != _loc1_)
            {
               _loc2_ = new Crosshair3();
               addChild(_loc2_);
               _loc2_.x += _loc1_.graphic.getX(3) - 5;
               _loc2_.y += _loc1_.graphic.getY(3) + 15;
               this.crosshairs.push(_loc2_);
               _loc2_.scaleX = 1.2;
               _loc2_.scaleY = 1.2;
               _loc2_.target = _loc1_;
               this.setChildIndex(_loc2_, 0);
            }
         }
      }

      public function startTurn():*
      {
         if(Debug.trailerMode)
         {
            this.visible = true;
         }
         this.showSwapCrosshairs();
         this.selectedSkill = null;
         this.newEquips = [null, null, null, null, null, null];
         this.equipFlag = false;
         this.showInfoBubbles();
         this.commandMenu.visible = true;
         this.commandMenu.gotoAndStop(1);
         if(Battle.currentPlayer.limit != 100 || !Battle.currentPlayer.hasLimitSkill())
         {
            this.commandMenu.limit.visible = false;
         }
         else
         {
            this.commandMenu.limit.visible = true;
         }
         Skills.user = Battle.currentPlayer;
         Battle.currentPlayer.startTurn();
         if(this.apDisplay)
         {
            this.apDisplay.visible = true;
            this.apDisplay.text = this.getApText(Battle.currentPlayer.actionPoints);
         }
         this.openRecentMenu();
         if(this.commandMenu && this.commandMenu.icons2)
         {
            this.commandMenu.icons2.gotoAndStop(Battle.currentPlayer.playerNo + 1);
         }
         if(!Battle.currentPlayer.slime)
         {
            this.setPlayerArrow();
         }
         this.pointer2.x = 166;
         if(Battle.currentPlayer == Battle.players[0])
         {
            this.pointer2.y = 360;
         }
         if(Battle.currentPlayer == Battle.players[1])
         {
            this.pointer2.y = 395;
         }
         if(Battle.currentPlayer == Battle.players[2])
         {
            this.pointer2.y = 430;
         }
      }

      public function showInfoBubbles():*
      {
         var _loc1_:Target = null;
         var _loc2_:MovieClip = null;
         for each(_loc1_ in Battle.foes)
         {
            if(_loc1_ && !_loc1_.dead && (Foes.isScanned(_loc1_) || Debug.bestiary || Options.autoScan))
            {
               _loc2_ = new Bubble(_loc1_, this.showFoeStats);
               addChild(_loc2_);
               _loc2_.x = _loc1_.graphic.getX(4) + 35;
               _loc2_.y = _loc1_.graphic.getY(4) + 25;
               this.bubbles.push(_loc2_);
               this.setChildIndex(_loc2_, 0);
            }
         }
      }

      public function hideInfoBubbles():*
      {
         var _loc1_:MovieClip = null;
         for each(_loc1_ in this.bubbles)
         {
            if(_loc1_ && _loc1_.parent)
            {
               _loc1_.parent.removeChild(_loc1_);
            }
         }
      }

      public function setPlayerArrow():*
      {
         this.playerArrow.gotoAndPlay("intro");
         this.playerArrow.x = Battle.currentPlayer.graphic.getX(4) - 5;
         this.playerArrow.y = Battle.currentPlayer.graphic.getY(4) - 40;
      }

      public function selectSkill(param1:Object):*
      {
         var _loc2_:String = null;
         var _loc3_:Spell = null;
         this.removeCrosshairs();
         this.cursor.newIconHolder(param1.icon);
         this.cursor.visible = true;
         var _loc4_ = GUI.iconScale;
         this.cursor.scaleY = _loc4_;
         this.cursor.scaleX = _loc4_;
         if(Options.stylus)
         {
            this.commandMenu.gotoAndStop(3);
         }
         else
         {
            this.commandMenu.gotoAndStop(2);
         }
         if(!Options.stylus)
         {
            this.cursor.visible = false;
            _loc2_ = Icon.SKILL;
            if(param1 is Item)
            {
               _loc2_ = Icon.ITEM;
            }
            else
            {
               for each(_loc3_ in Spells.ALL_TACTICS)
               {
                  if(param1 == _loc3_)
                  {
                     _loc2_ = Icon.TACTIC;
                     break;
                  }
               }
            }
            this.selectedIcon = GUI.createIcon(this.commandMenu, param1, GUI.nullFunction, true, _loc2_);
            _loc4_ = GUI.iconScale;
            this.selectedIcon.scaleY = _loc4_;
            this.selectedIcon.scaleX = _loc4_;
            this.selectedIcon.x = 0 - 4;
            this.selectedIcon.y = -22;
         }
         else
         {
            this.cursor.visible = true;
         }
         this.hideSkillMenus();
         this.selectedSkill = param1;
         this.showCrosshairs(param1.target);
         setChildIndex(this.cursor, numChildren - 1);
      }

      public function selectTarget(param1:Target):*
      {
         if(this.selectedSkill is Spell)
         {
            var costCheck:String = (this.selectedSkill as Spell).getApCost();
            if(!APRules.canAfford(costCheck, Battle.currentPlayer.actionPoints))
            {
               this.cancelSelection();
               return;
            }
         }
         if(Debug.trailerMode)
         {
            this.visible = false;
         }
         if(this.selectedIcon)
         {
            this.selectedIcon.parent.removeChild(this.selectedIcon);
         }
         this.selectedIcon = null;
         this.cursor.icon.gotoAndStop(140);
         this.cursor.visible = false;
         Global.element = Battle.currentPlayer.weapon.element;
         this.hideInfoBubbles();
         Battle.selectedTarget = param1;
         Battle.currentPlayer.turnTaken = true;
         if(this.selectedSkill == Spells.defend)
         {
            Battle.currentPlayer.graphic.animate("defend");
            var _loc2_ = Battle.currentPlayer.status;
            var _loc3_ = Status.DEFEND;
            var _loc4_ = _loc2_[_loc3_] + 1;
            _loc2_[_loc3_] = _loc4_;
            DamageNumber.displayStatus(Status.DEFEND, Battle.currentPlayer);
            this.addToRecent(Spells.defend);
            this.payActionPoints(Spells.defend);
         }
         else if(this.selectedSkill == Spells.skip)
         {
            this.addToRecent(Spells.skip);
            this.payActionPoints(Spells.skip);
         }
         else if(this.selectedSkill == Spells.swap)
         {
            Battle.swapPlayer = Battle.selectedTarget;
            this.payActionPoints(Spells.swap);
         }
         else if(this.selectedSkill == Spells.standby)
         {
            Battle.currentPlayer.turnTaken = false;
            Battle.standbySwitch = true;
            if(!Battle.selectedTarget.dead)
            {
               Battle.selectedTarget.graphic.animate("hide");
            }
            else
            {
               Battle.selectedTarget.graphic.animate("dragout");
            }
         }
         else if(this.selectedSkill == Spells.flee)
         {
            Battle.flee();
         }
         else if(this.currentMenu == "item")
         {
            Battle.currentPlayer.useItem(this.selectedSkill);
            _loc2_ = this.selectedSkill as Item;
            _loc3_ = _loc2_.quantity - 1;
            _loc2_.quantity = _loc3_;
            Battle.currentPlayer.actionPoints = APRules.spend(Battle.currentPlayer.actionPoints, "2");
            Battle.currentPlayer.turnTaken = true;
         }
         else if(this.currentMenu == "equip")
         {
            Battle.currentPlayer.graphic.animate("equip");
            if(this.pendingEquipCost > 0)
            {
               Battle.currentPlayer.actionPoints = APRules.spend(Battle.currentPlayer.actionPoints, String(this.pendingEquipCost));
               Battle.currentPlayer.turnTaken = Battle.currentPlayer.actionPoints <= 0;
               this.pendingEquipCost = 0;
            }
         }
         else if(this.currentMenu == "summon")
         {
            Battle.currentPlayer.useSkill(this.selectedSkill);
            if(!Debug.infiniteSPMPLimit)
            {
               Battle.SP -= this.selectedSkill.getStats().MP;
            }
            this.payActionPoints(this.selectedSkill as Spell);
         }
         else
         {
            Battle.currentPlayer.useSkill(this.selectedSkill);
            if(!Debug.infiniteSPMPLimit)
            {
               Battle.currentPlayer.realMP -= this.selectedSkill.getStats().MP;
            }
            this.payActionPoints(this.selectedSkill as Spell);
            this.addToRecent(this.selectedSkill);
         }
         this.removeCrosshairs();
         this.commandMenu.visible = false;
         this.turnStarted = false;
         this.playerArrow.gotoAndPlay("outro");
         this.pointer2.y = 1000;
         this.apDisplay.visible = false;
         this.updatePlayerBars();
      }

      private function canUseSkill(skill:Spell):Boolean
      {
         var cost:String = skill.getApCost();
         return Battle.currentPlayer.realMP >= skill.getStats().MP && !Battle.currentPlayer.status[Status.SYPHON] && APRules.canAfford(cost, Battle.currentPlayer.actionPoints);
      }

      private function getApText(points:int):String
      {
         return ["AP: ", "PA: ", "PA: ", "AP: ", "PA: ", "ОД: "][Options.language] + points;
      }

      private function payActionPoints(skill:Spell):void
      {
         var cost:String = skill.getApCost();
         Battle.currentPlayer.actionPoints = APRules.spend(Battle.currentPlayer.actionPoints, cost);
         Battle.currentPlayer.turnTaken = Battle.currentPlayer.actionPoints <= 0;
         this.updatePlayerBars();
      }

      public function quickSwapPlayer(param1:Player):*
      {
         this.cursor.icon.gotoAndStop(140);
         this.cursor.visible = false;
         Battle.currentPlayer.turnTaken = false;
         Battle.selectedTarget = param1;
         Battle.swapPlayer = Battle.selectedTarget;
         this.removeCrosshairs();
         this.hideSkillMenus();
         this.hideInfoBubbles();
         this.commandMenu.visible = false;
         this.turnStarted = false;
         this.playerArrow.gotoAndPlay("outro");
         this.pointer2.y = 1000;
         this.commandMenu.icons2.gotoAndStop(Battle.selectedTarget.playerNo + 1);
         this.updatePlayerBars();
      }

      public function addToRecent(param1:Object):*
      {
         var _loc3_:Object = null;
         if(param1.MP[0] != 0 ? param1.MP[0] == 0 : param1.name != "Normal Attack")
         {
            return;
         }
         var _loc2_:Array = Battle.currentPlayer.recentSkills;
         for each(_loc3_ in _loc2_)
         {
            if(_loc3_ == param1)
            {
               _loc2_.splice(_loc2_.indexOf(_loc3_), 1);
            }
         }
         _loc2_.unshift(param1);
         if(Battle.currentPlayer.recentSkills.length > 6)
         {
            Battle.currentPlayer.recentSkills.pop();
         }
         return;
      }

      public function showCrosshairs(param1:String):*
      {
         var _loc2_:MovieClip = null;
         var _loc3_:Target = null;
         if(param1 == Target.AUTO)
         {
            this.selectTarget(Battle.currentPlayer);
         }
         if(param1 == Target.ONE_ENEMY || param1 == Target.CENTER_ENEMY || param1 == Target.ONE_ANY)
         {
            for each(_loc3_ in Battle.foes)
            {
               this.showCrosshair(_loc3_);
            }
         }
         if(param1 == Target.ALL_ENEMY)
         {
            _loc2_ = new Crosshair();
            addChild(_loc2_);
            _loc2_.x = 550;
            _loc2_.y = 230;
            _loc2_.scaleX = 3;
            _loc2_.scaleY = 3;
            if(!AspectRatios.disabled)
            {
               _loc2_.x += AspectRatios.extraBattlePixels / 2 * 1.25;
            }
            this.crosshairs.push(_loc2_);
            this.setChildIndex(_loc2_, 0);
         }
         if(param1 == Target.ONE_ALLY || param1 == Target.ONE_ANY || param1 == Target.ANY_ALLY)
         {
            for each(_loc3_ in Battle.players)
            {
               if(!_loc3_.dead)
               {
                  this.showCrosshair(_loc3_);
               }
            }
         }
         if(param1 == Target.READY_ALLY)
         {
            for each(_loc3_ in Battle.players)
            {
               if(_loc3_.canTakeTurn())
               {
                  this.showCrosshair(_loc3_);
               }
            }
         }
         if(param1 == Target.SWAPABLE_ALLY)
         {
            for each(_loc3_ in Battle.players)
            {
               if(!_loc3_.turnTaken && !_loc3_.status[Status.FREEZE] && !_loc3_.status[Status.SLIME])
               {
                  this.showCrosshair(_loc3_, true);
               }
            }
         }
         if(param1 == Target.DEAD_ALLY || param1 == Target.ANY_ALLY)
         {
            for each(_loc3_ in Battle.players)
            {
               if(_loc3_.dead)
               {
                  this.showCrosshair(_loc3_, true);
               }
            }
         }
         if(param1 == Target.ALL_ALLY)
         {
            _loc2_ = new Crosshair();
            addChild(_loc2_);
            _loc2_.x = 150;
            _loc2_.y = 200;
            _loc2_.scaleX = 3;
            _loc2_.scaleY = 3;
            if(!AspectRatios.disabled)
            {
               _loc2_.x -= AspectRatios.extraBattlePixels / 2;
            }
            this.crosshairs.push(_loc2_);
            this.setChildIndex(_loc2_, 0);
         }
         if(param1 == Target.ALL)
         {
            _loc2_ = new Crosshair();
            addChild(_loc2_);
            _loc2_.x = 350;
            _loc2_.y = 240;
            _loc2_.scaleX = 4.5;
            _loc2_.scaleY = 4.5;
            this.crosshairs.push(_loc2_);
            this.setChildIndex(_loc2_, 0);
         }
      }

      public function showCrosshair(param1:Target, param2:Boolean = false):*
      {
         var _loc3_:MovieClip = null;
         if(!param1.dead || param2)
         {
            _loc3_ = new Crosshair();
            addChild(_loc3_);
            _loc3_.x += param1.graphic.getX(3);
            _loc3_.y += param1.graphic.getY(3);
            this.crosshairs.push(_loc3_);
            _loc3_.scaleX = 1.2;
            _loc3_.scaleY = 1.2;
            _loc3_.target = param1;
         }
      }

      public function removeCrosshairs():*
      {
         var _loc1_:MovieClip = null;
         for each(_loc1_ in this.crosshairs)
         {
            if(_loc1_ && _loc1_.parent)
            {
               _loc1_.parent.removeChild(_loc1_);
            }
         }
      }

      public function hideSkillMenus():*
      {
         if(this.currentMenu != "equip")
         {
            this.newEquips = [null, null, null, null, null, null];
            this.equipFlag = false;
         }
         this.skillMenu.visible = false;
         this.equipMenu.visible = false;
         this.equipMenu2.visible = false;
         this.equipMenu3.visible = false;
         GUI.removeIcons();
         this.pointer.y = 1000;
      }

      public function cancelSelection():*
      {
         if(this.selectedIcon)
         {
            this.selectedIcon.parent.removeChild(this.selectedIcon);
         }
         this.selectedIcon = null;
         Spell.SUMMON = false;
         this.cursor.icon.gotoAndStop(140);
         this.cursor.visible = false;
         this.commandMenu.gotoAndStop(1);
         this.removeCrosshairs();
         this.showSwapCrosshairs();
         this.openRecentMenu();
      }

      public function stretchSkillMenu(param1:MovieClip, param2:int):*
      {
         param1.visible = true;
         var _loc3_:Number = GUI.iconScale;
         if(this.currentMenu == "summon")
         {
            _loc3_ = 1.2;
         }
         param1.window.height = Math.ceil(GUI.activeIcons.length / param2) * 51 * _loc3_ + (this.currentMenu != "summon" ? 17 : 19);
         param1.window.width = param2 * 51 * _loc3_ + 17;
         param1.window.x = param1.window.width / 2 - 8;
         param1.window.y = param1.window.height / 2 - 12;
         var _loc4_:int = Math.floor((GUI.activeIcons.length - 1) / param2) * 1 + 1;
         param1.recent.visible = false;
         param1.recent2.visible = false;
         param1.y = this.pointer.y + 7 + 10 - param1.height / 2 + 17;
         if(param1.recent && this.currentMenu == "recent")
         {
            param1.recent.visible = true;
            param1.recent2.visible = true;
            param1.y = 240;
         }
         if(param1.getBounds(this).bottom > 500)
         {
            param1.y -= param1.getBounds(this).bottom - 500;
         }
      }

      public function openRecentMenu():*
      {
         this.hideSkillMenus();
         this.currentMenu = "recent";
         var _loc1_:Array = [];
         for(var _loc2_ = 0; _loc2_ < Battle.currentPlayer.recentSkills.length; _loc2_++)
         {
            _loc1_.push(GUI.createIcon(this.skillMenu, Battle.currentPlayer.recentSkills[_loc2_], this.selectSkill, this.canUseSkill(Battle.currentPlayer.recentSkills[_loc2_]), Icon.SKILL));
         }
         if(_loc1_.length != 0)
         {
            GUI.createIconMatrix(_loc1_, 3, 0, 0, 1, 0, GUI.iconScale);
            this.stretchSkillMenu(this.skillMenu, 3);
            this.pointer.y = 900;
         }
      }

      public function openAttackMenu():*
      {
         var _loc1_:Array = null;
         var _loc2_ = 0;
         this.hideSkillMenus();
         if(this.currentMenu == "attack")
         {
            this.openRecentMenu();
            return;
         }
         this.currentMenu = "attack";
         this.pointer.y = 170;
         if(Battle.currentPlayer.limit != 100 ? Battle.currentPlayer.limit == 100 : Battle.currentPlayer.hasLimitSkill())
         {
            _loc1_ = [];
            for(_loc2_ = 0; _loc2_ < Battle.currentPlayer.skillsLimit.length; _loc2_++)
            {
               if(Battle.currentPlayer.skillsLimit[_loc2_] && Battle.currentPlayer.skillsLimit[_loc2_].level != 0 && Battle.currentPlayer.skillsLimit[_loc2_].owned)
               {
                  _loc1_.push(GUI.createIcon(this.skillMenu, Battle.currentPlayer.skillsLimit[_loc2_], this.selectSkill, this.canUseSkill(Battle.currentPlayer.skillsLimit[_loc2_]), Icon.SKILL));
               }
            }
            GUI.createIconMatrix(_loc1_, 2, 0, 0, 1, 0, GUI.iconScale);
            this.stretchSkillMenu(this.skillMenu, 2);
         }
         else if(this.canUseSkill(Battle.currentPlayer.skillsLimit[0]))
         {
            this.selectSkill(Battle.currentPlayer.skillsLimit[0]);
         }
         else
         {
            this.openRecentMenu();
         }
         return;
      }

      public function openTacticsMenu():*
      {
         this.hideSkillMenus();
         if(this.currentMenu == "tactics")
         {
            this.openRecentMenu();
            return;
         }
         this.currentMenu = "tactics";
         this.pointer.y = 215;
         var _loc1_:Array = [];
         var _loc2_:Array = [Spells.defend, Spells.skip, Spells.swap, Spells.standby, Spells.flee];
         var _loc3_:Array = [true, true, true, true, true];
         if(!Battle.standbyPlayer)
         {
            _loc3_[3] = false;
         }
         if(Battle.players.length == 1)
         {
            _loc3_[3] = false;
         }
         if(!Game.fleeable)
         {
            _loc3_[4] = false;
         }
         _loc3_[0] = this.canUseSkill(Spells.defend);
         _loc3_[1] = true;
         for(var _loc4_ = 0; _loc4_ < _loc2_.length; _loc4_++)
         {
            _loc1_.push(GUI.createIcon(this.skillMenu, _loc2_[_loc4_], this.selectSkill, _loc3_[_loc4_], Icon.TACTIC));
         }
         GUI.createIconMatrix(_loc1_, 2, 0, 0, 1, 0, GUI.iconScale);
         this.stretchSkillMenu(this.skillMenu, 2);
         return;
      }

      public function openSkillMenu():*
      {
         this.hideSkillMenus();
         if(this.currentMenu == "skill")
         {
            this.openRecentMenu();
            return;
         }
         this.currentMenu = "skill";
         Spell.SUMMON = false;
         Spell.SUMMON2 = false;
         this.pointer.y = 270;
         var _loc1_:Array = [];
         for(var _loc2_ = 0; _loc2_ < Battle.currentPlayer.skillsMain.length; _loc2_++)
         {
            if(Battle.currentPlayer.skillsMain[_loc2_].level != 0)
            {
               _loc1_.push(GUI.createIcon(this.skillMenu, Battle.currentPlayer.skillsMain[_loc2_], this.selectSkill, this.canUseSkill(Battle.currentPlayer.skillsMain[_loc2_]), Icon.SKILL));
            }
         }
         GUI.createIconMatrix(_loc1_, 3, 0, 0, 1, 0, GUI.iconScale);
         this.stretchSkillMenu(this.skillMenu, 3);
         return;
      }

      public function openSpecialMenu():*
      {
         this.hideSkillMenus();
         Spell.SUMMON = false;
         Spell.SUMMON2 = false;
         if(this.currentMenu == "special")
         {
            this.openRecentMenu();
            return;
         }
         this.currentMenu = "special";
         var _loc1_:Array = [];
         for(var _loc2_ = 0; _loc2_ < Battle.currentPlayer.skillsSub.length; _loc2_++)
         {
            if(Battle.currentPlayer.skillsSub[_loc2_] && Battle.currentPlayer.skillsSub[_loc2_].level != 0)
            {
               _loc1_.push(GUI.createIcon(this.skillMenu, Battle.currentPlayer.skillsSub[_loc2_], this.selectSkill, this.canUseSkill(Battle.currentPlayer.skillsSub[_loc2_]), Icon.SKILL));
            }
         }
         if(_loc1_.length != 0)
         {
            GUI.createIconMatrix(_loc1_, 3, 0, 0, 1, 0, GUI.iconScale);
            this.pointer.y = 315;
            this.stretchSkillMenu(this.skillMenu, 3);
         }
         return;
      }

      public function openSummonMenu():*
      {
         this.hideSkillMenus();
         if(this.currentMenu == "summon")
         {
            this.openRecentMenu();
            return;
         }
         this.currentMenu = "summon";
         this.skillMenu.visible = true;
         this.pointer.y = 365;
         Spell.SUMMON = true;
         var _loc1_:Array = [];
         for(var _loc2_ = 0; _loc2_ < Spells.summonsDisplay.length; _loc2_++)
         {
            if((Spells.summonsDisplay[_loc2_] as Spell).owned || Debug.allSpells)
            {
               _loc1_.push(GUI.createIcon(this.skillMenu, Spells.summonsDisplay[_loc2_], this.selectSkill, Battle.SP >= Spells.summonsDisplay[_loc2_].getStats().MP && APRules.canAfford(Spells.summonsDisplay[_loc2_].getApCost(), Battle.currentPlayer.actionPoints), Icon.SUMMON));
            }
         }
         var _loc3_ = 0;
         if(_loc1_.length > 19)
         {
            _loc3_ = 3;
         }
         if(_loc1_.length > 29)
         {
            _loc3_ = 8;
         }
         GUI.createIconMatrix(_loc1_, 4, 0, 0 + _loc3_, 1, -1, 1.2);
         this.stretchSkillMenu(this.skillMenu, 4);
         return;
      }

      public function openEquipMenu():*
      {
         this.hideSkillMenus();
         this.currentMenu = "equip";
         this.equipMenu.visible = true;
         this.pointer.y = 420;
         var _loc1_:Array = [];
         var _loc2_:Player = Battle.currentPlayer;
         if(this.newEquips[0])
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, this.newEquips[0], this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 0));
         }
         else
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, _loc2_.weapon, this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 0));
         }
         if(this.newEquips[1])
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, this.newEquips[1], this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 1));
         }
         else
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, _loc2_.flair1, this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 1));
         }
         if(this.newEquips[2])
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, this.newEquips[2], this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 2));
         }
         else
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, _loc2_.hat, this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 2));
         }
         if(this.newEquips[3])
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, this.newEquips[3], this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 3));
         }
         else
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, _loc2_.flair2, this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 3));
         }
         if(this.newEquips[4])
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, this.newEquips[4], this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 4));
         }
         else
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, _loc2_.armor, this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 4));
         }
         if(this.newEquips[5])
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, this.newEquips[5], this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 5));
         }
         else
         {
            _loc1_.push(GUI.createIcon(this.equipMenu, _loc2_.flair3, this.selectEquip, true, Icon.EQUIP, 0, 0, 0, 5));
         }
         GUI.createIconMatrix(_loc1_, 2, 0, 0, 1, 0, GUI.iconScale);
      }

      public function selectEquip(param1:Object):*
      {
         var _loc4_ = 0;
         var _loc5_:Icon = null;
         this.hideSkillMenus();
         var _loc2_:Array = [];
         if(param1.type == Equip.FLAIR)
         {
            _loc2_ = Equips.FLAIRS_ALT;
         }
         if(param1.type == Equip.SWORD)
         {
            _loc2_ = Equips.SWORDS;
         }
         if(param1.type == Equip.STAFF)
         {
            _loc2_ = Equips.STALVES;
         }
         if(param1.type == Equip.GUN)
         {
            _loc2_ = Equips.GUNS;
         }
         if(param1.type == Equip.BOW)
         {
            _loc2_ = Equips.BOWS;
         }
         if(param1.type == Equip.HAT_MALE)
         {
            _loc2_ = Equips.MALE_HATS;
         }
         if(param1.type == Equip.ARMOR_MALE)
         {
            _loc2_ = Equips.MALE_ARMOR;
         }
         if(param1.type == Equip.HAT_FEMALE)
         {
            _loc2_ = Equips.FEMALE_HATS;
         }
         if(param1.type == Equip.ARMOR_FEMALE)
         {
            _loc2_ = Equips.FEMALE_ARMOR;
         }
         var _loc3_:Array = [];
         if(param1.type != Equip.FLAIR)
         {
            this.equipMenu2.visible = true;
            for(_loc4_ = 0; _loc4_ < _loc2_.length; _loc4_++)
            {
               if(_loc2_[_loc4_] && (_loc2_[_loc4_] as Equip).owned)
               {
                  _loc5_ = GUI.createIcon(this.equipMenu2, _loc2_[_loc4_], this.selectEquip2, !_loc2_[_loc4_].equipped2(this.newEquips, Battle.currentPlayer), Icon.EQUIP);
                  MapMenu.showPlayerIconOnEquip(_loc5_);
                  _loc3_.push(_loc5_);
               }
               else
               {
                  _loc3_.push(null);
               }
            }
            GUI.createIconMatrix(_loc3_, 6, 0, 0, 1, 0, GUI.iconScale);
         }
         else
         {
            this.equipMenu3.visible = true;
            for(_loc4_ = 0; _loc4_ < _loc2_.length; _loc4_++)
            {
               if(_loc2_[_loc4_] && (_loc2_[_loc4_] as Equip).owned)
               {
                  _loc5_ = GUI.createIcon(this.equipMenu3, _loc2_[_loc4_], this.selectEquip2, !_loc2_[_loc4_].equipped2(this.newEquips, Battle.currentPlayer), Icon.EQUIP);
                  MapMenu.showPlayerIconOnEquip(_loc5_);
                  _loc3_.push(_loc5_);
               }
               else
               {
                  _loc3_.push(null);
               }
            }
            GUI.createIconMatrix(_loc3_, 10, 0, 0, 1, 0, GUI.iconScale);
         }
      }

      public function selectEquip2(param1:Object):*
      {
         this.equipFlag = true;
         this.newEquips[this.equipPos] = param1;
         this.openEquipMenu();
      }

      public function cancelEquipSelection():*
      {
         this.openEquipMenu();
      }

      public function removeFlair():*
      {
         this.equipFlag = true;
         this.newEquips[this.equipPos] = Equips.empty;
         this.openEquipMenu();
      }

      public function acceptEquips():*
      {
         this.selectedSkill = null;
         if(this.equipFlag)
         {
            var player:Player = Battle.currentPlayer;
            var weaponNew:Object = this.newEquips[0] != null ? this.newEquips[0] : Equips.empty;
            var hatNew:Object = this.newEquips[2] != null ? this.newEquips[2] : Equips.empty;
            var flair1New:Object = this.newEquips[1] != null ? this.newEquips[1] : Equips.empty;
            var flair2New:Object = this.newEquips[3] != null ? this.newEquips[3] : Equips.empty;
            var armorNew:Object = this.newEquips[4] != null ? this.newEquips[4] : Equips.empty;
            var flair3New:Object = this.newEquips[5] != null ? this.newEquips[5] : Equips.empty;
            var weaponChanged:Boolean = weaponNew != player.weapon;
            var armorChanged:Boolean = armorNew != player.armor;
            var accessoryChanged:Boolean = hatNew != player.hat || flair1New != player.flair1 || flair2New != player.flair2 || flair3New != player.flair3;
            var cost:int = (weaponChanged ? 1 : 0) + (armorChanged ? 1 : 0) + (accessoryChanged ? 1 : 0);
            if(cost > 0 && player.actionPoints < cost)
            {
               this.openEquipMenu();
               return;
            }
            this.pendingEquipCost = cost;
            this.hideSkillMenus();
            this.selectTarget(player);
            if(this.newEquips[0])
            {
               Battle.currentPlayer.weapon = this.newEquips[0];
            }
            if(this.newEquips[2])
            {
               Battle.currentPlayer.hat = this.newEquips[2];
            }
            if(this.newEquips[4])
            {
               Battle.currentPlayer.armor = this.newEquips[4];
            }
            if(this.newEquips[1])
            {
               Battle.currentPlayer.flair1 = this.newEquips[1];
            }
            if(this.newEquips[3])
            {
               Battle.currentPlayer.flair2 = this.newEquips[3];
            }
            if(this.newEquips[5])
            {
               Battle.currentPlayer.flair3 = this.newEquips[5];
            }
            MapMenu.tipCompleteFlag[6] = true;
            Battle.currentPlayer.buffHP();
            Battle.currentPlayer.buffMP();
         }
      }

      public function openItemMenu():*
      {
         this.hideSkillMenus();
         if(this.currentMenu == "item")
         {
            this.openRecentMenu();
            return;
         }
         this.currentMenu = "item";
         Spell.SUMMON = false;
         Spell.SUMMON2 = false;
         var _loc1_:Boolean = true;
         var _loc2_:Array = [];
         for(var _loc3_ = 0; _loc3_ < Items.FOOD_LIST.length; _loc3_++)
         {
            if(Options.noRareFood && (Items.FOOD_LIST[_loc3_] == Items.pizza || Items.FOOD_LIST[_loc3_] == Items.sauce || Items.FOOD_LIST[_loc3_] == Items.burger || Items.FOOD_LIST[_loc3_] == Items.orangejuice))
            {
               _loc1_ = false;
            }
            else
            {
               _loc1_ = true;
            }
            if(Items.FOOD_LIST[_loc3_].quantity)
            {
               _loc2_.push(GUI.createIcon(this.skillMenu, Items.FOOD_LIST[_loc3_], this.selectSkill, _loc1_ && Battle.currentPlayer.actionPoints >= 2, Icon.ITEM));
            }
            else
            {
               _loc2_.push(null);
            }
         }
         if(_loc2_.length != 0)
         {
            GUI.createIconMatrix(_loc2_, 4, 0, 0, 1, 0, GUI.iconScale);
         }
         this.skillMenu.visible = true;
         this.pointer.y = 465;
         this.stretchSkillMenu(this.skillMenu, 4);
         return;
      }

      public function showStats(param1:int):*
      {
         this.stats.visible = true;
         if(param1 == 4)
         {
            this.stats.display(Battle.standbyPlayer);
         }
         else
         {
            this.stats.display(Battle.players[param1 - 1]);
         }
      }

      public function showFoeStats(param1:Foe):*
      {
         this.foeStats.visible = true;
         this.foeStats.display(param1);
      }

      public function hideFoeStats():*
      {
         this.foeStats.visible = false;
      }

      public function updateFoeBars():*
      {
         if(Options.noFoeHPbars)
         {
            this.foeBars.foeBar0.gotoAndStop(106);
            this.foeBars.foeBar1.gotoAndStop(106);
            this.foeBars.foeBar2.gotoAndStop(106);
            this.foeBars.foeBar3.gotoAndStop(106);
            this.foeBars.foeBar4.gotoAndStop(106);
            this.foeBars.hpBox0.text = "";
            this.foeBars.hpb0.visible = false;
            this.foeBars.hpBox1.text = "";
            this.foeBars.hpb1.visible = false;
            this.foeBars.hpBox2.text = "";
            this.foeBars.hpb2.visible = false;
            this.foeBars.hpBox3.text = "";
            this.foeBars.hpb3.visible = false;
            this.foeBars.hpBox4.text = "";
            this.foeBars.hpb4.visible = false;
         }
         else
         {
            if(Battle.foes[0])
            {
               this.foeBars.foeBar0.gotoAndStop(Battle.foes[0].getHpPercent());
               if(Battle.foes[0].scanned || Options.autoScan)
               {
                  this.foeBars.hpBox0.text = Battle.foes[0].realHP;
               }
            }
            if(Battle.foes[1])
            {
               this.foeBars.foeBar1.gotoAndStop(Battle.foes[1].getHpPercent());
               if(Battle.foes[1].scanned || Options.autoScan)
               {
                  this.foeBars.hpBox1.text = Battle.foes[1].realHP;
               }
            }
            if(Battle.foes[2])
            {
               this.foeBars.foeBar2.gotoAndStop(Battle.foes[2].getHpPercent());
               if(Battle.foes[2].scanned || Options.autoScan)
               {
                  this.foeBars.hpBox2.text = Battle.foes[2].realHP;
               }
            }
            if(Battle.foes[3])
            {
               this.foeBars.foeBar3.gotoAndStop(Battle.foes[3].getHpPercent());
               if(Battle.foes[3].scanned || Options.autoScan)
               {
                  this.foeBars.hpBox3.text = Battle.foes[3].realHP;
               }
            }
            if(Battle.foes[4])
            {
               this.foeBars.foeBar4.gotoAndStop(Battle.foes[4].getHpPercent());
               if(Battle.foes[4].scanned || Options.autoScan)
               {
                  this.foeBars.hpBox4.text = Battle.foes[4].realHP;
               }
            }
         }
      }

      public function updateWave():*
      {
         if(Global.endlessBattle)
         {
            this.playerBars.waveBox.text = "" + Global.endlessBattleWave;
         }
         else
         {
            this.playerBars.waveBox.text = "" + Battle.wave + "/" + Battle.foeWaves.length;
         }
         this.playerBars.waveBox.setTextFormat(GUI.boldText);
         this.foeBars.init();
      }

      public function updatePlayerBars():*
      {
         var p:int;
         var players:Array;
         players = null;
         try
         {
            players = [Battle.players[0], Battle.players[1], Battle.players[2], Battle.standbyPlayer];
         }
         catch(e:Error)
         {
            return;
         }
         p = 0;
         for(; p < 4; p++)
         {
            if(players[p])
            {
               this.playerBars["hpBar" + p].visible = true;
               this.playerBars["mpBar" + p].visible = true;
               this.playerBars["limitBar" + p].visible = true;
               this.playerBars["hpBar" + p].gotoAndStop(players[p].getHpPercent());
               this.playerBars["mpBar" + p].gotoAndStop(players[p].getMpPercent());
               this.playerBars["limitBar" + p].gotoAndStop(players[p].getLimitPercent());
               this.playerBars["hpBox" + p].text = players[p].getHp();
               this.playerBars["mpBox" + p].text = players[p].getMp();
               this.playerBars["icon" + p].gotoAndStop(players[p].playerNo);
               this.playerBars["section" + p].visible = true;
            }
            else
            {
               this.playerBars["hpBar" + p].visible = false;
               this.playerBars["mpBar" + p].visible = false;
               this.playerBars["limitBar" + p].visible = false;
               this.playerBars["hpBox" + p].text = "";
               this.playerBars["mpBox" + p].text = "";
               this.playerBars["icon" + p].gotoAndStop(5);
               this.playerBars["section" + p].visible = false;
            }
         }
         this.playerBars.spBox.text = "" + Battle.SP + "/" + Battle.maxSP;
         this.playerBars.spBar.gotoAndStop(Math.floor(Battle.SP / Battle.maxSP * 100));
         if(this.apDisplay && Battle.currentPlayer)
         {
            this.apDisplay.text = this.getApText(Battle.currentPlayer.actionPoints);
         }
      }

      internal function frame1():*
      {
         this.init();
         this.debugButton.addEventListener(MouseEvent.MOUSE_DOWN, (function(param1:MouseEvent):*
         {
            Debug.debug();
         }));
      }
   }
}
