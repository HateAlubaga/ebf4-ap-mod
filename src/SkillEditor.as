// Temporary in-game skill editor for the EBF4 AP mod.
// Remove the SkillEditor.init() call in Main.as (and optionally this file + SkillRegistry.as)
// to take the GUI out again. Edits live in SharedObject "EBF4skillEditor".
package
{
   import flash.display.Graphics;
   import flash.display.MovieClip;
   import flash.display.Shape;
   import flash.display.Sprite;
   import flash.display.Stage;
   import flash.events.Event;
   import flash.events.FocusEvent;
   import flash.events.IOErrorEvent;
   import flash.events.KeyboardEvent;
   import flash.events.MouseEvent;
   import flash.geom.Rectangle;
   import flash.net.FileReference;
   import flash.net.SharedObject;
   import flash.system.System;
   import flash.text.TextField;
   import flash.text.TextFieldType;
   import flash.text.TextFormat;
   import flash.text.TextFormatAlign;

   public class SkillEditor
   {
      private static const SO_NAME:String = "EBF4skillEditor";
      private static const VERSION:int = 1;

      private static const STAGE_W:Number = 894;
      private static const STAGE_H:Number = 500;

      private static const LEFT_X:Number = 10;
      private static const LEFT_Y:Number = 10;
      private static const LEFT_W:Number = 286;
      private static const LEFT_H:Number = 480;

      private static const RIGHT_X:Number = 304;
      private static const RIGHT_Y:Number = 10;
      private static const RIGHT_W:Number = 580;
      private static const RIGHT_H:Number = 480;

      private static const VIEW_X:Number = 312;
      private static const VIEW_Y:Number = 72;
      private static const VIEW_W:Number = 552;
      private static const VIEW_H:Number = 366;

      private static const LIST_Y:Number = 116;
      private static const ROW_W:Number = 266;
      private static const ROW_H:Number = 38;
      private static const ROW_STEP:Number = 41;
      private static const PAGE_SIZE:int = 8;

      private static const TRACK_X:Number = 869;
      private static const TRACK_Y:Number = 92;
      private static const TRACK_W:Number = 10;
      private static const TRACK_H:Number = 326;

      private static var _inited:Boolean = false;
      private static var _open:Boolean = false;
      private static var _stage:Stage;

      private static var _baseline:Object = {};
      private static var _overrides:Object = {};
      private static var _spellIndex:Object = {};
      private static var _storageError:Boolean = false;

      private static var _selectedId:String = "fireball";
      private static var _filterOwner:String = "all";
      private static var _filterText:String = "";
      private static var _filteredIds:Array = [];
      private static var _page:int = 0;
      private static var _renderGen:int = 0;

      private static var _launcher:Sprite;
      private static var _overlay:Sprite;
      private static var _leftPanel:Sprite;
      private static var _listLayer:Sprite;
      private static var _countTF:TextField;
      private static var _searchTF:TextField;
      private static var _searchHint:TextField;
      private static var _pagerTF:TextField;
      private static var _pagerPrev:Object;
      private static var _pagerNext:Object;
      private static var _ownerBtns:Array = [];

      private static var _headerLayer:Sprite;
      private static var _headerInfoTF:TextField;
      private static var _headerBadgeShape:Shape;
      private static var _headerBadgeTF:TextField;

      private static var _viewport:Sprite;
      private static var _content:Sprite;
      private static var _contentHeight:Number = 0;
      private static var _scrollY:Number = 0;
      private static var _scrollMax:Number = 0;
      private static var _scrollBarLayer:Sprite;
      private static var _scrollThumb:Shape;
      private static var _scrollUp:Object;
      private static var _scrollDown:Object;

      private static var _costBtns:Array = [];
      private static var _dropLayer:Sprite;
      private static var _dropField:String = "";
      private static var _enumBtns:Object = {};
      private static var _fieldCaptions:Object = {};

      private static var _statusTF:TextField;
      private static var _confirmLayer:Sprite;
      private static var _fileRef:FileReference;
      private static var _lastClipOk:Boolean = false;

      // Localization: UI in Russian or English (follows the game language at first run).
      private static var _uiLang:String = "ru";
      private static var _uiLangExplicit:Boolean = false;
      private static var _l10n:Array = [];
      private static var _langBtn:Object;

      // "Only modified skills" filter.
      private static var _modifiedOnly:Boolean = false;
      private static var _modifiedBtn:Object;
      private static var _pendingFocusSearch:Boolean = false;

      // ---------------------------------------------------------------- public API

      public static function init():void
      {
         if (_inited)
         {
            return;
         }
         _inited = true;
         _spellIndex = {};
         _baseline = {};
         _overrides = {};
         _storageError = false;
         _l10n = [];

         var i:int;
         var id:String;
         var sp:Spell;
         for (i = 0; i < SkillRegistry.IDS.length; i++)
         {
            id = String(SkillRegistry.IDS[i]);
            sp = SkillRegistry.getSpell(id);
            if (sp == null)
            {
               continue;
            }
            _spellIndex[id] = sp;
            _baseline[id] = snapshotSpell(sp);
         }
         loadStoredOverrides();
         loadUiLang();

         buildUi();
         _stage = Game.root.stage;
         _launcher.visible = Game.mode != Game.BATTLE;
         _stage.addChild(_launcher);
         _stage.addChild(_overlay);
         _stage.addEventListener(KeyboardEvent.KEY_DOWN, onStageKeyDown);
         _stage.addEventListener(Event.ENTER_FRAME, onStageFrame);
      }

      public static function isOpen():Boolean
      {
         return _open;
      }

      public static function open():void
      {
         if (!_inited || _open)
         {
            return;
         }
         if (Game.mode == Game.BATTLE)
         {
            return;
         }
         _open = true;
         _pendingFocusSearch = false;
         if (!_uiLangExplicit)
         {
            // Options.load() / the language picker may finish after SkillEditor.init() ran.
            var wantLang:String = detectGameUiLang();
            if (wantLang != _uiLang)
            {
               _uiLang = wantLang;
               applyUiLanguage();
            }
         }
         clearGameKeys();
         closeDropdown();
         _overlay.visible = true;
         _confirmLayer.visible = false;
         _launcher.visible = false;

         _filterOwner = "all";
         _filterText = "";
         _modifiedOnly = false;
         updateModifiedOnlyBtn();
         if (_searchTF != null)
         {
            _searchTF.text = "";
         }
         if (_searchHint != null)
         {
            _searchHint.visible = true;
         }
         updateOwnerButtons();

         _filteredIds = computeFiltered();
         if (_filteredIds.length == 0)
         {
            _selectedId = "";
         }
         else if (_filteredIds.indexOf(_selectedId) < 0)
         {
            _selectedId = String(_filteredIds[0]);
         }
         var idx:int = _filteredIds.indexOf(_selectedId);
         _page = idx >= 0 ? int(Math.floor(idx / PAGE_SIZE)) : 0;
         _scrollY = 0;

         renderHeader();
         renderContent();
         rebuildList();
         updatePager();
         updateCount();
         updateModifiedUi(false);

         if (_stage != null)
         {
            _stage.setChildIndex(_overlay, _stage.numChildren - 1);
            _stage.focus = null;
         }
      }

      public static function close():void
      {
         if (!_open)
         {
            return;
         }
         _open = false;
         _pendingFocusSearch = false;
         closeDropdown();
         _overlay.visible = false;
         _confirmLayer.visible = false;
         clearGameKeys();
         if (_stage != null)
         {
            _stage.focus = null;
         }
         if (_launcher != null)
         {
            _launcher.visible = Game.mode != Game.BATTLE;
         }
      }

      public static function exportJSONString():String
      {
         var skills:Object = {};
         var i:int;
         var id:String;
         for (i = 0; i < SkillRegistry.IDS.length; i++)
         {
            id = String(SkillRegistry.IDS[i]);
            if (hasOverride(id))
            {
               skills[id] = _overrides[id];
            }
         }
         var root:Object = {
            version: VERSION,
            game: "Epic Battle Fantasy 4 3.0.6 AP mod",
            skills: skills
         };
         return stringifyJSON(root, "");
      }

      public static function debugSummary():String
      {
         return "editor open=" + _open + " selected=" + _selectedId + " overrides=" + overriddenCount() + " json=" + exportJSONString();
      }

      // ------------------------------------------------------- storage / snapshots

      private static function getSpell(id:String):Spell
      {
         if (id == null)
         {
            return null;
         }
         return _spellIndex[id] as Spell;
      }

      private static function getSelectedSpell():Spell
      {
         return getSpell(_selectedId);
      }

      private static function has(obj:Object, key:String):Boolean
      {
         return obj != null && obj[key] !== undefined;
      }

      private static function isNum(v:*):Boolean
      {
         return (v is Number) && !isNaN(Number(v)) && isFinite(Number(v));
      }

      private static function validCost(c:*):Boolean
      {
         return c == "0" || c == "1" || c == "2" || c == "3" || c == "4" || c == "ALL";
      }

      private static function snapshotSpell(sp:Spell):Object
      {
         return {
            apCost: sp.apCost,
            type: sp.type,
            target: sp.target,
            element: sp.element,
            elementDegree: sp.elementDegree,
            statusEffect: sp.statusEffect,
            buffEffect: sp.buffEffect,
            accuracy: sp.accuracy,
            critical: sp.critical,
            randomness: sp.randomness,
            bonusChance: sp.bonusChance,
            bonus: sp.bonus,
            statusOnly: sp.statusOnly,
            ignoreDef: sp.ignoreDef,
            damage: sp.damage != null ? sp.damage.slice() : null,
            MP: sp.MP != null ? sp.MP.slice() : null,
            AP: sp.AP != null ? sp.AP.slice() : null,
            statusChance: sp.statusChance != null ? sp.statusChance.slice() : null,
            statusDegree: sp.statusDegree != null ? sp.statusDegree.slice() : null,
            buffChance: sp.buffChance != null ? sp.buffChance.slice() : null,
            buffDegree: sp.buffDegree != null ? sp.buffDegree.slice() : null
         };
      }

      private static function applyBaseline(sp:Spell, b:Object):void
      {
         sp.apCost = b.apCost;
         sp.type = b.type;
         sp.target = b.target;
         sp.element = b.element;
         sp.elementDegree = int(b.elementDegree);
         sp.statusEffect = b.statusEffect;
         sp.buffEffect = b.buffEffect;
         sp.accuracy = int(b.accuracy);
         sp.critical = int(b.critical);
         sp.randomness = int(b.randomness);
         sp.bonusChance = Number(b.bonusChance);
         sp.bonus = b.bonus;
         sp.statusOnly = Boolean(b.statusOnly);
         sp.ignoreDef = Boolean(b.ignoreDef);
         sp.damage = b.damage != null ? b.damage.slice() : null;
         sp.MP = b.MP != null ? b.MP.slice() : null;
         sp.AP = b.AP != null ? b.AP.slice() : null;
         sp.statusChance = b.statusChance != null ? b.statusChance.slice() : null;
         sp.statusDegree = b.statusDegree != null ? b.statusDegree.slice() : null;
         sp.buffChance = b.buffChance != null ? b.buffChance.slice() : null;
         sp.buffDegree = b.buffDegree != null ? b.buffDegree.slice() : null;
      }

      private static function cleanNumberArray(raw:*, minLen:int):Array
      {
         if (!(raw is Array))
         {
            return null;
         }
         var src:Array = raw as Array;
         if (src.length < minLen || src.length > 8)
         {
            return null;
         }
         var out:Array = [];
         var i:int;
         for (i = 0; i < src.length; i++)
         {
            if (!isNum(src[i]))
            {
               return null;
            }
            out.push(Math.round(Number(src[i])));
         }
         return out;
      }

      private static function applyOverrideToSpell(sp:Spell, raw:Object):void
      {
         var v:*;
         if (has(raw, "apCost"))
         {
            v = raw["apCost"];
            if (v is String && validCost(v))
            {
               sp.apCost = v;
            }
         }
         if (has(raw, "type"))
         {
            v = raw["type"];
            if (v is String && optionsFor("type").indexOf(v) >= 0)
            {
               sp.type = v;
            }
         }
         if (has(raw, "target"))
         {
            v = raw["target"];
            if (v is String && optionsFor("target").indexOf(v) >= 0)
            {
               sp.target = v;
            }
         }
         if (has(raw, "element"))
         {
            v = raw["element"];
            if (v is String && optionsFor("element").indexOf(v) >= 0)
            {
               sp.element = v;
            }
         }
         if (has(raw, "elementDegree"))
         {
            v = raw["elementDegree"];
            if (isNum(v))
            {
               sp.elementDegree = int(Math.round(Number(v)));
            }
         }
         if (has(raw, "statusEffect"))
         {
            v = raw["statusEffect"];
            if (v is String && optionsFor("statusEffect").indexOf(v) >= 0)
            {
               sp.statusEffect = v;
            }
         }
         if (has(raw, "buffEffect"))
         {
            v = raw["buffEffect"];
            if (v is String && optionsFor("buffEffect").indexOf(v) >= 0)
            {
               sp.buffEffect = v;
            }
         }
         if (has(raw, "accuracy"))
         {
            v = raw["accuracy"];
            if (isNum(v))
            {
               sp.accuracy = int(Math.round(Number(v)));
            }
         }
         if (has(raw, "critical"))
         {
            v = raw["critical"];
            if (isNum(v))
            {
               sp.critical = int(Math.round(Number(v)));
            }
         }
         if (has(raw, "randomness"))
         {
            v = raw["randomness"];
            if (isNum(v))
            {
               sp.randomness = int(Math.round(Number(v)));
            }
         }
         if (has(raw, "bonusChance"))
         {
            v = raw["bonusChance"];
            if (isNum(v))
            {
               sp.bonusChance = Number(v);
            }
         }
         if (has(raw, "bonus"))
         {
            v = raw["bonus"];
            if (v is String && optionsFor("bonus").indexOf(v) >= 0)
            {
               sp.bonus = v;
            }
         }
         if (has(raw, "statusOnly"))
         {
            v = raw["statusOnly"];
            if (v is Boolean)
            {
               sp.statusOnly = Boolean(v);
            }
         }
         if (has(raw, "ignoreDef"))
         {
            v = raw["ignoreDef"];
            if (v is Boolean)
            {
               sp.ignoreDef = Boolean(v);
            }
         }
         applyArrayOverride(sp, raw, "damage", 1, false);
         applyArrayOverride(sp, raw, "MP", 1, false);
         applyArrayOverride(sp, raw, "AP", 1, true);
         applyArrayOverride(sp, raw, "statusChance", 1, false);
         applyArrayOverride(sp, raw, "statusDegree", 1, false);
         applyArrayOverride(sp, raw, "buffChance", 1, false);
         applyArrayOverride(sp, raw, "buffDegree", 1, false);
      }

      private static function applyArrayOverride(sp:Spell, raw:Object, field:String, minLen:int, allowNull:Boolean):void
      {
         if (!has(raw, field))
         {
            return;
         }
         var v:* = raw[field];
         if (v == null)
         {
            if (allowNull)
            {
               setArrayField(sp, field, null);
            }
            return;
         }
         var cleaned:Array = cleanNumberArray(v, minLen);
         if (cleaned != null)
         {
            setArrayField(sp, field, cleaned);
         }
      }

      private static function loadStoredOverrides():void
      {
         var loaded:Object = null;
         var so:SharedObject = null;
         try
         {
            so = SharedObject.getLocal(SO_NAME);
            loaded = so.data.overrides;
         }
         catch (e:Error)
         {
            _storageError = true;
            loaded = null;
         }

         var i:int;
         var id:String;
         var sp:Spell;
         var raw:Object;
         if (loaded != null && !(loaded is Array))
         {
            for (i = 0; i < SkillRegistry.IDS.length; i++)
            {
               id = String(SkillRegistry.IDS[i]);
               if (!loaded.hasOwnProperty(id))
               {
                  continue;
               }
               raw = loaded[id];
               if (raw == null || raw is Array || !(raw is Object))
               {
                  continue;
               }
               sp = getSpell(id);
               if (sp == null)
               {
                  continue;
               }
               applyOverrideToSpell(sp, raw);
            }
         }

         // Normalize: only keep fields that really differ from the baseline snapshot.
         _overrides = {};
         for (i = 0; i < SkillRegistry.IDS.length; i++)
         {
            id = String(SkillRegistry.IDS[i]);
            var diff:Object = computeDiff(id);
            if (hasProps(diff))
            {
               _overrides[id] = diff;
            }
         }
      }

      private static function saveStore():void
      {
         try
         {
            var so:SharedObject = SharedObject.getLocal(SO_NAME);
            so.data.overrides = _overrides;
            so.data.uiLang = _uiLang;
            so.flush();
            _storageError = false;
         }
         catch (e:Error)
         {
            _storageError = true;
         }
      }

      private static function loadUiLang():void
      {
         var stored:* = null;
         try
         {
            var so:SharedObject = SharedObject.getLocal(SO_NAME);
            stored = so.data.uiLang;
         }
         catch (e:Error)
         {
            stored = null;
         }
         if (stored == "ru" || stored == "en")
         {
            _uiLang = String(stored);
            _uiLangExplicit = true;
            return;
         }
         _uiLang = detectGameUiLang();
      }

      private static function detectGameUiLang():String
      {
         var gameLang:int = 0;
         try
         {
            gameLang = int(Options.language);
         }
         catch (e2:Error)
         {
            gameLang = 0;
         }
         // 5 = Russian in the localized game builds; everything else starts in English.
         return (gameLang == 5) ? "ru" : "en";
      }

      private static function hasOverride(id:String):Boolean
      {
         return _overrides[id] != null;
      }

      private static function overriddenCount():int
      {
         var n:int = 0;
         for (var k:String in _overrides)
         {
            if (_overrides[k] != null)
            {
               n++;
            }
         }
         return n;
      }

      private static function hasProps(obj:Object):Boolean
      {
         for (var k:String in obj)
         {
            return true;
         }
         return false;
      }

      private static function sameValue(a:*, b:*):Boolean
      {
         if (a is Number && b is Number && isNaN(Number(a)) && isNaN(Number(b)))
         {
            return true;
         }
         return a === b;
      }

      private static function arraysEqual(a:Array, b:Array):Boolean
      {
         if (a == null || b == null)
         {
            return a == null && b == null;
         }
         if (a.length != b.length)
         {
            return false;
         }
         var i:int;
         for (i = 0; i < a.length; i++)
         {
            if (!sameValue(a[i], b[i]))
            {
               return false;
            }
         }
         return true;
      }

      private static function computeDiff(id:String):Object
      {
         var sp:Spell = getSpell(id);
         var b:Object = _baseline[id];
         var d:Object = {};
         if (sp == null || b == null)
         {
            return d;
         }
         if (sp.apCost !== b.apCost)
         {
            d.apCost = sp.apCost;
         }
         if (sp.type !== b.type)
         {
            d.type = sp.type;
         }
         if (sp.target !== b.target)
         {
            d.target = sp.target;
         }
         if (sp.element !== b.element)
         {
            d.element = sp.element;
         }
         if (Number(sp.elementDegree) !== Number(b.elementDegree))
         {
            d.elementDegree = int(sp.elementDegree);
         }
         if (sp.statusEffect !== b.statusEffect)
         {
            d.statusEffect = sp.statusEffect;
         }
         if (sp.buffEffect !== b.buffEffect)
         {
            d.buffEffect = sp.buffEffect;
         }
         if (Number(sp.accuracy) !== Number(b.accuracy))
         {
            d.accuracy = int(sp.accuracy);
         }
         if (Number(sp.critical) !== Number(b.critical))
         {
            d.critical = int(sp.critical);
         }
         if (Number(sp.randomness) !== Number(b.randomness))
         {
            d.randomness = int(sp.randomness);
         }
         if (Number(sp.bonusChance) !== Number(b.bonusChance))
         {
            d.bonusChance = Number(sp.bonusChance);
         }
         if (sp.bonus !== b.bonus)
         {
            d.bonus = sp.bonus;
         }
         if (Boolean(sp.statusOnly) !== Boolean(b.statusOnly))
         {
            d.statusOnly = Boolean(sp.statusOnly);
         }
         if (Boolean(sp.ignoreDef) !== Boolean(b.ignoreDef))
         {
            d.ignoreDef = Boolean(sp.ignoreDef);
         }
         if (!arraysEqual(sp.damage, b.damage))
         {
            d.damage = sp.damage != null ? sp.damage.slice() : null;
         }
         if (!arraysEqual(sp.MP, b.MP))
         {
            d.MP = sp.MP != null ? sp.MP.slice() : null;
         }
         if (!arraysEqual(sp.AP, b.AP))
         {
            d.AP = sp.AP != null ? sp.AP.slice() : null;
         }
         if (!arraysEqual(sp.statusChance, b.statusChance))
         {
            d.statusChance = sp.statusChance != null ? sp.statusChance.slice() : null;
         }
         if (!arraysEqual(sp.statusDegree, b.statusDegree))
         {
            d.statusDegree = sp.statusDegree != null ? sp.statusDegree.slice() : null;
         }
         if (!arraysEqual(sp.buffChance, b.buffChance))
         {
            d.buffChance = sp.buffChance != null ? sp.buffChance.slice() : null;
         }
         if (!arraysEqual(sp.buffDegree, b.buffDegree))
         {
            d.buffDegree = sp.buffDegree != null ? sp.buffDegree.slice() : null;
         }
         return d;
      }

      private static function commitOverride(id:String):void
      {
         var d:Object = computeDiff(id);
         if (hasProps(d))
         {
            _overrides[id] = d;
         }
         else
         {
            delete _overrides[id];
         }
      }

      // ---------------------------------------------------------------- UI build

      private static function buildUi():void
      {
         _overlay = new Sprite();
         _overlay.visible = false;

         var bg:Shape = new Shape();
         bg.graphics.beginFill(0x0a101c);
         bg.graphics.drawRect(0, 0, STAGE_W, STAGE_H);
         bg.graphics.endFill();
         _overlay.addChild(bg);

         buildLeftPanel();
         buildRightPanel();
         buildFooter();
         buildScrollBar();
         buildDropdownLayer();
         buildConfirmLayer();

         // Launcher tab (lives on stage, separate from the editor overlay).
         var lb:Object = makeBtn("", STAGE_W - 142, 4, 132, 22, onLauncherClick, "normal", 10);
         locBtn(lb, "Редактор навыков  F2", "Skill editor  F2");
         _launcher = lb.sp;
         _launcher.visible = false;
         _launcher.alpha = 0.92;

         _overlay.addEventListener(MouseEvent.MOUSE_WHEEL, onMouseWheel);
      }

      private static function buildLeftPanel():void
      {
         _leftPanel = new Sprite();
         _leftPanel.x = LEFT_X;
         _leftPanel.y = LEFT_Y;
         drawBox(_leftPanel, LEFT_W, LEFT_H, 0x121b2d, 0x2b3d5c, 9);
         _overlay.addChild(_leftPanel);

         _leftPanel.addChild(loc(makeLabel("", 10, 8, 128, 22, 13, 0xf2f6ff, true), "Редактор навыков", "Skill editor"));
         _countTF = makeLabel("", 136, 11, 100, 18, 10, 0x8fa3c4, false, "right");
         _leftPanel.addChild(_countTF);
         _langBtn = makeBtn(_uiLang.toUpperCase(), 242, 8, 36, 20, onLangClick, "ghost", 10);
         _leftPanel.addChild(_langBtn.sp);

         _searchTF = makeInput("", 10, 34, 236, 24, 12, true);
         _leftPanel.addChild(_searchTF);
         _searchTF.addEventListener(Event.CHANGE, onSearchChange);

         _searchHint = loc(makeLabel("", 15, 38, 200, 16, 11, 0x5f7292), "Поиск: имя или id", "Search: name or id");
         _leftPanel.addChild(_searchHint);

         var clear:Object = makeBtn("x", 250, 34, 26, 24, onClearSearch, "ghost", 12);
         _leftPanel.addChild(clear.sp);

         var keys:Array = ["all", "Matt", "Natalie", "Lance", "Anna", "Shared", "Summon", "Enemy"];
         var names:Array = ["Все", "Мэтт", "Натали", "Лэнс", "Анна", "Общие", "Призывы", "Враги"];
         var namesEn:Array = ["All", "Matt", "Natalie", "Lance", "Anna", "Shared", "Summons", "Enemies"];
         _ownerBtns = [];
         var i:int;
         var b:Object;
         for (i = 0; i < keys.length; i++)
         {
            var fx:Number = 10 + (i % 4) * 67;
            var fy:Number = 62 + int(Math.floor(i / 4)) * 26;
            b = makeBtn(String(names[i]), fx, fy, 63, 22, makeHandler(onOwnerClick, String(keys[i])), "ghost", 10);
            b.filterKey = String(keys[i]);
            b.ru = String(names[i]);
            b.en = String(namesEn[i]);
            b.tf.text = _uiLang == "en" ? b.en : b.ru;
            b.selected = (keys[i] == "all");
            styleBtn(b);
            _ownerBtns.push(b);
            _leftPanel.addChild(b.sp);
         }

         _listLayer = new Sprite();
         _listLayer.x = 10;
         _listLayer.y = LIST_Y;
         _leftPanel.addChild(_listLayer);

         var prev:Object = makeBtn("<", 10, 450, 24, 26, onPrevPageClick, "ghost", 12);
         _pagerPrev = prev;
         _leftPanel.addChild(prev.sp);
         _pagerTF = makeLabel("1 / 1", 34, 454, 128, 20, 11, 0xdbe6f7, true, "center");
         _leftPanel.addChild(_pagerTF);
         var next:Object = makeBtn(">", 164, 450, 24, 26, onNextPageClick, "ghost", 12);
         _pagerNext = next;
         _leftPanel.addChild(next.sp);
         _modifiedBtn = makeBtn("", 196, 450, 80, 26, onModifiedOnlyClick, "ghost", 10);
         locBtn(_modifiedBtn, "изменённые", "modified");
         _leftPanel.addChild(_modifiedBtn.sp);
      }

      private static function buildRightPanel():void
      {
         var panel:Sprite = new Sprite();
         panel.x = RIGHT_X;
         panel.y = RIGHT_Y;
         drawBox(panel, RIGHT_W, RIGHT_H, 0x121b2d, 0x2b3d5c, 9);
         _overlay.addChild(panel);

         _headerLayer = new Sprite();
         _headerLayer.x = RIGHT_X;
         _headerLayer.y = RIGHT_Y;
         _overlay.addChild(_headerLayer);

         _viewport = new Sprite();
         _viewport.x = VIEW_X;
         _viewport.y = VIEW_Y;
         _viewport.scrollRect = new Rectangle(0, 0, VIEW_W, VIEW_H);
         _overlay.addChild(_viewport);

         _content = new Sprite();
         _viewport.addChild(_content);
      }

      private static function buildScrollBar():void
      {
         _scrollBarLayer = new Sprite();
         _scrollBarLayer.x = 0;
         _scrollBarLayer.y = 0;
         _overlay.addChild(_scrollBarLayer);

         var track:Shape = new Shape();
         track.graphics.beginFill(0x172338);
         track.graphics.lineStyle(1, 0x2a3c5a, 1, true);
         track.graphics.drawRoundRect(TRACK_X, TRACK_Y, TRACK_W, TRACK_H, 4, 4);
         track.graphics.endFill();
         _scrollBarLayer.addChild(track);

         _scrollThumb = new Shape();
         _scrollBarLayer.addChild(_scrollThumb);

         _scrollUp = makeBtn("", 866, 70, 16, 20, onScrollUpClick, "ghost", 8);
         _scrollDown = makeBtn("", 866, 419, 16, 20, onScrollDownClick, "ghost", 8);
         attachArrow(_scrollUp, 8, 10, -1);
         attachArrow(_scrollDown, 8, 10, 1);
         _overlay.addChild(_scrollUp.sp);
         _overlay.addChild(_scrollDown.sp);
      }

      private static function buildDropdownLayer():void
      {
         _dropLayer = new Sprite();
         _dropLayer.visible = false;
         _dropLayer.mouseEnabled = false;
         _dropLayer.mouseChildren = false;
         _overlay.addChild(_dropLayer);
      }

      private static function buildFooter():void
      {
         var resetSkill:Object = locBtn(makeBtn("", 314, 450, 118, 28, onResetSkillClick, "ghost", 11), "Сбросить навык", "Reset skill");
         var resetAll:Object = locBtn(makeBtn("", 438, 450, 100, 28, onResetAllClick, "ghost", 11), "Сбросить всё", "Reset all");
         var exportBtn:Object = locBtn(makeBtn("", 544, 450, 104, 28, onExportClick, "normal", 11), "Экспорт JSON", "Export JSON");
         var closeBtn:Object = locBtn(makeBtn("", 796, 450, 86, 28, onCloseClick, "primary", 12), "Закрыть", "Close");
         _overlay.addChild(resetSkill.sp);
         _overlay.addChild(resetAll.sp);
         _overlay.addChild(exportBtn.sp);

         _statusTF = makeLabel("", 652, 457, 138, 18, 10, 0x8fa3c4, false, "right");
         _overlay.addChild(_statusTF);

         _overlay.addChild(closeBtn.sp);
      }

      private static function buildConfirmLayer():void
      {
         _confirmLayer = new Sprite();
         _confirmLayer.visible = false;
         var dim:Shape = new Shape();
         dim.graphics.beginFill(0x000000, 0.68);
         dim.graphics.drawRect(0, 0, STAGE_W, STAGE_H);
         dim.graphics.endFill();
         _confirmLayer.addChild(dim);
         _overlay.addChild(_confirmLayer);

         var dlg:Sprite = new Sprite();
         dlg.x = 267;
         dlg.y = 165;
         drawBox(dlg, 360, 150, 0x162238, 0xe6a33a, 10);
         dlg.addChild(loc(makeLabel("", 20, 18, 320, 24, 15, 0xf2f6ff, true, "center"), "Сбросить все изменения?", "Reset all changes?"));
         dlg.addChild(loc(makeLabel("", 24, 48, 312, 40, 11, 0xb9c9e2, false, "center", true),
            "Все навыки вернутся к исходным значениям\nэтого запуска игры.",
            "All skills return to the original values\nof this game build."));
         var yes:Object = locBtn(makeBtn("", 34, 100, 138, 30, onResetAllConfirm, "danger", 12), "Да, сбросить", "Yes, reset");
         var no:Object = locBtn(makeBtn("", 188, 100, 138, 30, onResetAllCancel, "normal", 12), "Отмена", "Cancel");
         dlg.addChild(yes.sp);
         dlg.addChild(no.sp);
         _confirmLayer.addChild(dlg);
      }

      // ------------------------------------------------------------ UI widgets

      private static function L(ru:String, en:String):String
      {
         return _uiLang == "en" ? en : ru;
      }

      private static function loc(tf:TextField, ru:String, en:String):TextField
      {
         tf.text = L(ru, en);
         _l10n.push({tf: tf, ru: ru, en: en});
         return tf;
      }

      private static function locBtn(obj:Object, ru:String, en:String):Object
      {
         obj.ru = ru;
         obj.en = en;
         obj.label = L(ru, en);
         obj.tf.text = L(ru, en);
         _l10n.push({tf: obj.tf, ru: ru, en: en});
         return obj;
      }

      private static function onLangClick(e:MouseEvent = null):void
      {
         _uiLang = (_uiLang == "ru") ? "en" : "ru";
         _uiLangExplicit = true;
         saveStore();
         applyUiLanguage();
      }

      private static function applyUiLanguage():void
      {
         if (_overlay == null)
         {
            return;
         }
         closeDropdown();
         var i:int;
         for (i = 0; i < _l10n.length; i++)
         {
            var slot:Object = _l10n[i];
            if (slot != null && slot.tf != null)
            {
               slot.tf.text = _uiLang == "en" ? String(slot.en) : String(slot.ru);
            }
         }
         for (i = 0; i < _ownerBtns.length; i++)
         {
            var b:Object = _ownerBtns[i];
            b.tf.text = _uiLang == "en" ? String(b.en) : String(b.ru);
         }
         if (_langBtn != null)
         {
            _langBtn.tf.text = _uiLang.toUpperCase();
         }
         if (_stage != null)
         {
            _stage.focus = null;
         }
         renderHeader();
         renderContent();
         rebuildList();
         updatePager();
         updateCount();
         updateModifiedUi(false);
      }

      private static function onModifiedOnlyClick(e:MouseEvent = null):void
      {
         _modifiedOnly = !_modifiedOnly;
         updateModifiedOnlyBtn();
         _page = 0;
         closeDropdown();
         applyFilterAndRefresh();
         if (_stage != null)
         {
            _stage.focus = null;
         }
      }

      private static function updateModifiedOnlyBtn():void
      {
         if (_modifiedBtn == null)
         {
            return;
         }
         _modifiedBtn.selected = _modifiedOnly;
         styleBtn(_modifiedBtn);
      }

      private static function makeLabel(text:String, x:Number, y:Number, w:Number, h:Number, size:Number = 12, color:uint = 0xe8eef8, bold:Boolean = false, align:String = "left", multiline:Boolean = false):TextField
      {
         var tf:TextField = new TextField();
         tf.x = x;
         tf.y = y;
         tf.width = w;
         tf.height = h;
         tf.multiline = multiline;
         tf.wordWrap = multiline;
         tf.selectable = false;
         tf.mouseEnabled = false;
         tf.tabEnabled = false;
         var fmt:TextFormat = new TextFormat("_sans", size, color, bold);
         fmt.align = align;
         tf.defaultTextFormat = fmt;
         tf.text = text;
         tf.setTextFormat(fmt);
         return tf;
      }

      private static function makeInput(text:String, x:Number, y:Number, w:Number, h:Number, size:Number = 12, isSearch:Boolean = false, textColor:uint = 0xf2f6ff):TextField
      {
         var tf:TextField = new TextField();
         tf.x = x;
         tf.y = y;
         tf.width = w;
         tf.height = h;
         tf.type = TextFieldType.INPUT;
         tf.background = true;
         tf.backgroundColor = 0x0b1322;
         tf.border = true;
         tf.borderColor = 0x3c557e;
         tf.textColor = textColor;
         tf.selectable = true;
         tf.mouseEnabled = true;
         tf.tabEnabled = true;
         tf.maxChars = isSearch ? 40 : 9;
         if (!isSearch)
         {
            tf.restrict = "0-9.,";
         }
         var fmt:TextFormat = new TextFormat("_sans", size, textColor, false);
         fmt.align = isSearch ? TextFormatAlign.LEFT : TextFormatAlign.CENTER;
         if (isSearch)
         {
            fmt.leftMargin = 4;
            fmt.rightMargin = 4;
         }
         tf.defaultTextFormat = fmt;
         tf.text = text;
         tf.setTextFormat(fmt);
         return tf;
      }

      private static function makeBtn(label:String, x:Number, y:Number, w:Number, h:Number, handler:Function, style:String = "normal", fontSize:Number = 12):Object
      {
         var sp:Sprite = new Sprite();
         sp.x = x;
         sp.y = y;
         var tf:TextField = makeLabel(label, 0, 0, w, h, fontSize, 0xffffff, false, "center");
         tf.y = Math.round((h - fontSize * 1.45) / 2);
         var obj:Object = {
            sp: sp,
            tf: tf,
            w: w,
            h: h,
            style: style,
            selected: false,
            enabled: true,
            hover: false,
            pressed: false,
            label: label
         };
         sp.addChild(tf);
         sp.buttonMode = true;
         sp.useHandCursor = true;
         styleBtn(obj);
         sp.addEventListener(MouseEvent.MOUSE_OVER, function(e:MouseEvent):void
         {
            if (obj.enabled)
            {
               obj.hover = true;
               styleBtn(obj);
            }
         });
         sp.addEventListener(MouseEvent.MOUSE_OUT, function(e:MouseEvent):void
         {
            obj.hover = false;
            obj.pressed = false;
            styleBtn(obj);
         });
         sp.addEventListener(MouseEvent.MOUSE_DOWN, function(e:MouseEvent):void
         {
            if (obj.enabled)
            {
               obj.pressed = true;
               styleBtn(obj);
            }
         });
         sp.addEventListener(MouseEvent.MOUSE_UP, function(e:MouseEvent):void
         {
            obj.pressed = false;
            styleBtn(obj);
         });
         if (handler != null)
         {
            sp.addEventListener(MouseEvent.CLICK, handler);
         }
         return obj;
      }

      private static function styleBtn(obj:Object):void
      {
         var g:Graphics = obj.sp.graphics;
         g.clear();
         var fill:uint;
         var hoverFill:uint;
         var pressFill:uint;
         var border:uint;
         var txt:uint;
         if (!obj.enabled)
         {
            fill = 0x182131;
            hoverFill = fill;
            pressFill = fill;
            border = 0x263550;
            txt = 0x566884;
         }
         else if (obj.selected || obj.open || obj.style == "primary")
         {
            fill = 0xe3a13b;
            hoverFill = 0xf0b24e;
            pressFill = 0xcf8f2c;
            border = 0xffd27a;
            txt = 0x1b1206;
         }
         else if (obj.style == "danger")
         {
            fill = 0x742c3a;
            hoverFill = 0x8e3849;
            pressFill = 0x5d2230;
            border = 0xc25d71;
            txt = 0xffeef0;
         }
         else if (obj.style == "ghost")
         {
            fill = 0x19263f;
            hoverFill = 0x24385b;
            pressFill = 0x131e33;
            border = 0x334a70;
            txt = 0xd6e2f5;
         }
         else
         {
            fill = 0x223453;
            hoverFill = 0x2f486f;
            pressFill = 0x1a2942;
            border = 0x46618e;
            txt = 0xeaf1fd;
         }
         if (obj.enabled && obj.hover)
         {
            fill = hoverFill;
         }
         if (obj.enabled && obj.pressed)
         {
            fill = pressFill;
         }
         g.beginFill(fill);
         g.lineStyle(1, border, 1, true);
         g.drawRoundRect(0, 0, obj.w, obj.h, 6, 6);
         g.endFill();
         obj.tf.textColor = txt;
         if (obj.arrowShape != null)
         {
            var ax:Number = obj.arrowX != null ? Number(obj.arrowX) : Number(obj.w) - 16;
            var ay:Number = obj.arrowY != null ? Number(obj.arrowY) : Number(obj.h) / 2;
            var adir:int = obj.arrowDir != null ? int(obj.arrowDir) : 1;
            drawArrowShape(obj.arrowShape, txt, ax, ay, adir);
         }
      }

      private static function drawArrowShape(shape:Shape, color:uint, cx:Number, cy:Number, dir:int):void
      {
         var g:Graphics = shape.graphics;
         g.clear();
         g.beginFill(color);
         if (dir > 0)
         {
            g.moveTo(cx - 5, cy - 3);
            g.lineTo(cx + 5, cy - 3);
            g.lineTo(cx, cy + 4);
         }
         else
         {
            g.moveTo(cx - 5, cy + 3);
            g.lineTo(cx + 5, cy + 3);
            g.lineTo(cx, cy - 4);
         }
         g.endFill();
      }

      private static function attachArrow(obj:Object, ax:Number, ay:Number, dir:int):void
      {
         var shape:Shape = new Shape();
         obj.sp.addChild(shape);
         obj.arrowShape = shape;
         obj.arrowX = ax;
         obj.arrowY = ay;
         obj.arrowDir = dir;
         styleBtn(obj);
      }

      private static function setBtnEnabled(obj:Object, enabled:Boolean):void
      {
         if (obj == null)
         {
            return;
         }
         obj.enabled = enabled;
         obj.hover = false;
         obj.pressed = false;
         obj.sp.mouseEnabled = enabled;
         obj.sp.mouseChildren = enabled;
         obj.sp.buttonMode = enabled;
         obj.sp.useHandCursor = enabled;
         styleBtn(obj);
      }

      private static function makeHandler(fn:Function, arg:*):Function
      {
         return function(e:Event):void
         {
            fn(arg);
         };
      }

      private static function drawBox(sp:Sprite, w:Number, h:Number, fill:uint, border:uint = 0, radius:Number = 6):void
      {
         var g:Graphics = sp.graphics;
         g.clear();
         g.beginFill(fill);
         if (border != 0)
         {
            g.lineStyle(1, border, 1, true);
         }
         g.drawRoundRect(0, 0, w, h, radius, radius);
         g.endFill();
      }

      private static function drawHLine(container:Sprite, x1:Number, x2:Number, y:Number, color:uint = 0x2a3c5a):void
      {
         var s:Shape = new Shape();
         s.graphics.lineStyle(1, color, 1);
         s.graphics.moveTo(x1, y);
         s.graphics.lineTo(x2, y);
         container.addChild(s);
      }

      private static function removeChildren(sp:Sprite):void
      {
         while (sp.numChildren > 0)
         {
            sp.removeChildAt(0);
         }
      }

      private static function clearGameKeys():void
      {
         Maps.keyIsDown = [];
         if (_stage != null)
         {
            _stage.focus = null;
         }
      }

      // --------------------------------------------------------- stage handlers

      private static function onStageKeyDown(e:KeyboardEvent):void
      {
         var code:int = e.keyCode;
         if (code == 113)
         {
            if (_open)
            {
               close();
            }
            else
            {
               open();
            }
            e.preventDefault();
            return;
         }
         if (!_open)
         {
            return;
         }
         if (code == 27)
         {
            _pendingFocusSearch = false;
            if (_confirmLayer != null && _confirmLayer.visible)
            {
               _confirmLayer.visible = false;
            }
            else if (_dropField != "")
            {
               closeDropdown();
            }
            else if (_stage != null && _stage.focus != null)
            {
               _stage.focus = null;
            }
            else
            {
               close();
            }
            e.preventDefault();
            return;
         }
         // Ctrl+F: focus the search box on the next frame (so the "f" keystroke is not typed into it).
         if (e.ctrlKey && code == 70)
         {
            _pendingFocusSearch = true;
            e.preventDefault();
            e.stopPropagation();
            return;
         }
         if (_stage != null && _stage.focus is TextField)
         {
            return;
         }
         if (code == 38 || code == 40 || code == 33 || code == 34)
         {
            if (_dropField != "")
            {
               closeDropdown();
               e.preventDefault();
               return;
            }
            if (code == 38)
            {
               moveSelection(-1);
            }
            else if (code == 40)
            {
               moveSelection(1);
            }
            else if (code == 33)
            {
               changePage(-1);
            }
            else
            {
               changePage(1);
            }
            e.preventDefault();
         }
      }

      private static function moveSelection(delta:int):void
      {
         if (_filteredIds.length == 0)
         {
            return;
         }
         var idx:int = _filteredIds.indexOf(_selectedId);
         var ni:int = idx < 0 ? 0 : idx + delta;
         if (ni < 0)
         {
            ni = 0;
         }
         if (ni >= _filteredIds.length)
         {
            ni = _filteredIds.length - 1;
         }
         if (ni == idx)
         {
            return;
         }
         _page = int(Math.floor(ni / PAGE_SIZE));
         selectSkill(String(_filteredIds[ni]));
         updatePager();
      }

      private static function onStageFrame(e:Event):void
      {
         if (_overlay == null || _launcher == null)
         {
            return;
         }
         if (_pendingFocusSearch)
         {
            _pendingFocusSearch = false;
            if (_open && _stage != null && _searchTF != null)
            {
               _stage.focus = _searchTF;
               _searchTF.setSelection(_searchTF.text.length, _searchTF.text.length);
            }
         }
         if (_open && Game.mode == Game.BATTLE)
         {
            close();
         }
         var show:Boolean = !_open && Game.mode != Game.BATTLE;
         if (_launcher.visible != show)
         {
            _launcher.visible = show;
         }
         if (show && _stage != null && _stage.getChildIndex(_launcher) != _stage.numChildren - 1)
         {
            _stage.setChildIndex(_launcher, _stage.numChildren - 1);
         }
      }

      private static function onLauncherClick(e:MouseEvent = null):void
      {
         open();
      }

      private static function onCloseClick(e:MouseEvent = null):void
      {
         close();
      }

      private static function onMouseWheel(ev:MouseEvent):void
      {
         if (!_open)
         {
            return;
         }
         if (_dropField != "")
         {
            closeDropdown();
            return;
         }
         var mx:Number = 0;
         var my:Number = 0;
         var dir:Number = 1;
         try
         {
            mx = ev.mouseX;
            my = ev.mouseY;
         }
         catch (errRead:Error)
         {
            return;
         }
         if (mx < RIGHT_X || mx > RIGHT_X + RIGHT_W || my < VIEW_Y - 4 || my > VIEW_Y + VIEW_H + 6)
         {
            return;
         }
         try
         {
            var rawDelta:* = ev["delta"];
            if (rawDelta !== undefined && rawDelta !== null && !isNaN(Number(rawDelta)))
            {
               dir = Number(rawDelta);
            }
         }
         catch (errDelta:Error)
         {
            dir = 1;
         }
         if (dir == 0)
         {
            dir = 1;
         }
         try
         {
            scrollBy(-dir * 18);
         }
         catch (errScroll:Error)
         {
         }
      }

      // ------------------------------------------------------ filtering / list

      private static function computeFiltered():Array
      {
         var out:Array = [];
         var q:String = _filterText != null ? _filterText.toLowerCase() : "";
         var i:int;
         var id:String;
         var sp:Spell;
         var meta:Object;
         for (i = 0; i < SkillRegistry.IDS.length; i++)
         {
            id = String(SkillRegistry.IDS[i]);
            meta = SkillRegistry.META[id];
            if (_filterOwner != "all")
            {
               if (meta == null)
               {
                  continue;
               }
               if (_filterOwner == "Summon")
               {
                  if (meta.kind != "summon")
                  {
                     continue;
                  }
               }
               else if (_filterOwner == "Enemy")
               {
                  if (meta.kind != "enemy")
                  {
                     continue;
                  }
               }
               else if (meta.owner != _filterOwner)
               {
                  continue;
               }
            }
            if (_modifiedOnly && !hasOverride(id))
            {
               continue;
            }
            if (q != "")
            {
               sp = getSpell(id);
               var hay:String = id.toLowerCase();
               if (sp != null && sp.name != null)
               {
                  var j:int;
                  for (j = 0; j < sp.name.length; j++)
                  {
                     var nm:* = sp.name[j];
                     if (nm != null && String(nm).length > 0)
                     {
                        hay += " " + String(nm).toLowerCase();
                     }
                  }
               }
               if (hay.indexOf(q) < 0)
               {
                  continue;
               }
            }
            out.push(id);
         }
         return out;
      }

      private static function onSearchChange(e:Event = null):void
      {
         if (_searchTF == null)
         {
            return;
         }
         _filterText = _searchTF.text != null ? _searchTF.text : "";
         if (_searchHint != null)
         {
            _searchHint.visible = _filterText == "";
         }
         _page = 0;
         applyFilterAndRefresh();
      }

      private static function onClearSearch(e:MouseEvent = null):void
      {
         if (_searchTF == null)
         {
            return;
         }
         _searchTF.text = "";
         _filterText = "";
         if (_searchHint != null)
         {
            _searchHint.visible = true;
         }
         _page = 0;
         if (_stage != null)
         {
            _stage.focus = null;
         }
         applyFilterAndRefresh();
      }

      private static function onOwnerClick(key:String):void
      {
         _filterOwner = key;
         _page = 0;
         updateOwnerButtons();
         applyFilterAndRefresh();
      }

      private static function updateOwnerButtons():void
      {
         if (_ownerBtns == null)
         {
            return;
         }
         var i:int;
         for (i = 0; i < _ownerBtns.length; i++)
         {
            var b:Object = _ownerBtns[i];
            b.selected = (b.filterKey == _filterOwner);
            styleBtn(b);
         }
      }

      private static function applyFilterAndRefresh():void
      {
         _filteredIds = computeFiltered();
         var pages:int = Math.max(1, Math.ceil(_filteredIds.length / PAGE_SIZE));
         if (_page >= pages)
         {
            _page = pages - 1;
         }
         if (_page < 0)
         {
            _page = 0;
         }
         var newSel:String = _selectedId;
         if (_filteredIds.length == 0)
         {
            newSel = "";
         }
         else if (_filteredIds.indexOf(newSel) < 0)
         {
            newSel = String(_filteredIds[0]);
         }
         var changed:Boolean = newSel != _selectedId;
         _selectedId = newSel;
         if (changed)
         {
            _scrollY = 0;
            renderHeader();
            renderContent();
         }
         rebuildList();
         updatePager();
         updateCount();
         updateModifiedUi(false);
      }

      private static function updateCount():void
      {
         if (_countTF != null)
         {
            _countTF.text = L("Найдено: ", "Found: ") + _filteredIds.length;
         }
      }

      private static function rebuildList():void
      {
         if (_listLayer == null)
         {
            return;
         }
         removeChildren(_listLayer);
         var pages:int = Math.max(1, Math.ceil(_filteredIds.length / PAGE_SIZE));
         if (_page >= pages)
         {
            _page = pages - 1;
         }
         if (_page < 0)
         {
            _page = 0;
         }
         var start:int = _page * PAGE_SIZE;
         var i:int;
         var id:String;
         var slot:int = 0;
         for (i = start; i < _filteredIds.length && slot < PAGE_SIZE; i++)
         {
            id = String(_filteredIds[i]);
            buildRow(id, slot);
            slot++;
         }
      }

      private static function buildRow(id:String, slot:int):void
      {
         var sp:Spell = getSpell(id);
         var selected:Boolean = id == _selectedId;
         var mod:Boolean = hasOverride(id);
         var row:Sprite = new Sprite();
         row.x = 0;
         row.y = slot * ROW_STEP;
         drawRowBg(row, selected, false);

         var rowRef:Sprite = row;
         var selRef:Boolean = selected;
         row.addEventListener(MouseEvent.MOUSE_OVER, function(e:MouseEvent):void
         {
            if (!selRef)
            {
               drawRowBg(rowRef, false, true);
            }
         });
         row.addEventListener(MouseEvent.MOUSE_OUT, function(e:MouseEvent):void
         {
            if (!selRef)
            {
               drawRowBg(rowRef, false, false);
            }
         });
         row.addEventListener(MouseEvent.CLICK, makeHandler(selectSkill, id));
         row.buttonMode = true;
         row.useHandCursor = true;

         if (sp != null)
         {
            var holder:MovieClip = new MovieClip();
            holder.x = 5;
            holder.y = 1;
            row.addChild(holder);
            try
            {
               var ic:Icon = GUI.createIcon(holder, sp, null, true, Icon.SKILL, 0, 0, 0, 1, 0);
               if (ic != null)
               {
                  ic.scaleX = 0.72;
                  ic.scaleY = 0.72;
                  ic.mouseEnabled = false;
                  ic.mouseChildren = false;
               }
            }
            catch (e:Error)
            {
            }

            row.addChild(makeLabel(spellName(sp, id), 48, 3, 156, 17, 11, 0xf0f4fb, true));
            row.addChild(makeLabel(costShort(sp.apCost), 204, 4, 56, 16, 10, mod ? 0xf0b24a : 0x9fb8dc, true, "right"));
            var meta:Object = SkillRegistry.META[id];
            var sub:String = (meta != null ? ownerShort(String(meta.owner)) : "") + " · " + id;
            row.addChild(makeLabel(sub, 48, 20, 212, 14, 9, mod ? 0xe6a33a : 0x8498b8));
         }

         _listLayer.addChild(row);
      }

      private static function drawRowBg(row:Sprite, selected:Boolean, hover:Boolean):void
      {
         var g:Graphics = row.graphics;
         g.clear();
         var fill:uint = selected ? 0x2a4f82 : (hover ? 0x203250 : 0x172338);
         var border:uint = selected ? 0x6397d6 : (hover ? 0x3a537c : 0x243553);
         g.beginFill(fill);
         g.lineStyle(1, border, 1, true);
         g.drawRoundRect(0, 0, ROW_W, ROW_H, 6, 6);
         g.endFill();
      }

      private static function updatePager():void
      {
         if (_pagerTF == null)
         {
            return;
         }
         var total:int = _filteredIds.length;
         var pages:int = Math.max(1, Math.ceil(total / PAGE_SIZE));
         if (_page >= pages)
         {
            _page = pages - 1;
         }
         if (_page < 0)
         {
            _page = 0;
         }
         _pagerTF.text = total == 0 ? "0 / 0" : ((_page + 1) + " / " + pages);
         setBtnEnabled(_pagerPrev, total > 0 && _page > 0);
         setBtnEnabled(_pagerNext, total > 0 && _page < pages - 1);
      }

      private static function changePage(delta:int):void
      {
         var total:int = _filteredIds.length;
         var pages:int = Math.max(1, Math.ceil(total / PAGE_SIZE));
         var np:int = _page + delta;
         if (np < 0 || np >= pages)
         {
            return;
         }
         _page = np;
         rebuildList();
         updatePager();
      }

      private static function onPrevPageClick(e:MouseEvent = null):void
      {
         changePage(-1);
      }

      private static function onNextPageClick(e:MouseEvent = null):void
      {
         changePage(1);
      }

      private static function selectSkill(id:String):void
      {
         if (id == null || id == _selectedId)
         {
            return;
         }
         closeDropdown();
         _selectedId = id;
         _scrollY = 0;
         renderHeader();
         renderContent();
         rebuildList();
         updateModifiedUi(false);
         if (_stage != null && _stage.focus != null)
         {
            _stage.focus = null;
         }
      }

      // -------------------------------------------------------------- header

      private static function renderHeader():void
      {
         if (_headerLayer == null)
         {
            return;
         }
         removeChildren(_headerLayer);
         _headerInfoTF = null;
         _headerBadgeShape = null;
         _headerBadgeTF = null;

         var sp:Spell = getSelectedSpell();
         if (sp == null)
         {
            _headerLayer.addChild(makeLabel(L("Навык не выбран", "No skill selected"), 14, 18, 320, 24, 15, 0x8fa3c4));
            drawHLine(_headerLayer, 8, 572, 59);
            return;
         }

         var holder:MovieClip = new MovieClip();
         holder.x = 8;
         holder.y = 6;
         _headerLayer.addChild(holder);
         try
         {
            var ic:Icon = GUI.createIcon(holder, sp, null, true, Icon.SKILL, 0, 0, 0, 1, 0);
            if (ic != null)
            {
               ic.scaleX = 0.86;
               ic.scaleY = 0.86;
               ic.mouseEnabled = false;
               ic.mouseChildren = false;
            }
         }
         catch (e:Error)
         {
         }

         _headerLayer.addChild(makeLabel(spellName(sp, _selectedId), 64, 7, 404, 24, 17, 0xf2f6ff, true));
         _headerInfoTF = makeLabel("", 64, 32, 500, 16, 10, 0x8fa3c4);
         _headerLayer.addChild(_headerInfoTF);
         updateHeaderInfo();

         _headerBadgeShape = new Shape();
         _headerBadgeShape.x = 478;
         _headerBadgeShape.y = 9;
         _headerLayer.addChild(_headerBadgeShape);
         _headerBadgeTF = makeLabel("", 478, 12, 86, 16, 10, 0x9fb4d6, true, "center");
         _headerLayer.addChild(_headerBadgeTF);
         updateHeaderBadge(hasOverride(_selectedId));

         drawHLine(_headerLayer, 8, 572, 59);
      }

      private static function updateHeaderInfo():void
      {
         if (_headerInfoTF == null)
         {
            return;
         }
         var sp:Spell = getSelectedSpell();
         if (sp == null)
         {
            _headerInfoTF.text = "";
            return;
         }
         var meta:Object = SkillRegistry.META[_selectedId];
         var lv:int = sp.MP != null ? sp.MP.length : 1;
         _headerInfoTF.text = _selectedId + "  ·  " + (meta != null ? ownerLabel(String(meta.owner)) : "") + "  ·  " + (meta != null ? kindLabel(String(meta.kind)) : "") + "  ·  " + L("уровней: ", "levels: ") + lv + "  ·  " + costText(sp.apCost);
      }

      private static function updateHeaderBadge(modified:Boolean):void
      {
         if (_headerBadgeTF == null || _headerBadgeShape == null)
         {
            return;
         }
         var g:Graphics = _headerBadgeShape.graphics;
         g.clear();
         if (modified)
         {
            g.beginFill(0xe6a33a);
            g.lineStyle(1, 0xffd27a, 1, true);
            g.drawRoundRect(0, 0, 86, 20, 6, 6);
            g.endFill();
            _headerBadgeTF.text = L("изменён", "modified");
            _headerBadgeTF.textColor = 0x1b1206;
         }
         else
         {
            g.beginFill(0x1b2a43);
            g.lineStyle(1, 0x2f466a, 1, true);
            g.drawRoundRect(0, 0, 86, 20, 6, 6);
            g.endFill();
            _headerBadgeTF.text = L("оригинал", "original");
            _headerBadgeTF.textColor = 0x8fa3c4;
         }
      }

      private static function updateModifiedUi(saved:Boolean):void
      {
         if (_headerBadgeTF != null)
         {
            updateHeaderBadge(hasOverride(_selectedId));
         }
         if (_headerInfoTF != null)
         {
            updateHeaderInfo();
         }
         refreshStatus(saved);
      }

      private static function refreshStatus(saved:Boolean):void
      {
         if (_statusTF == null)
         {
            return;
         }
         if (_storageError)
         {
            _statusTF.text = L("Ошибка сохранения!", "Save error!");
            _statusTF.textColor = 0xff8a8a;
            return;
         }
         var n:int = overriddenCount();
         if (n == 0)
         {
            _statusTF.text = L("Изменений нет", "No changes");
            _statusTF.textColor = 0x8fa3c4;
         }
         else
         {
            _statusTF.text = L(saved ? "Сохранено: " : "Изменено: ", saved ? "Saved: " : "Changed: ") + n;
            _statusTF.textColor = 0xf0c274;
         }
      }

      // ------------------------------------------------------------- content

      private static function renderContent():void
      {
         _renderGen++;
         if (_content == null)
         {
            return;
         }
         closeDropdown();
         removeChildren(_content);
         _content.y = 0;
         _enumBtns = {};
         _fieldCaptions = {};
         _costBtns = [];

         var sp:Spell = getSelectedSpell();
         if (sp == null)
         {
            _content.addChild(makeLabel(L("Ничего не найдено", "Nothing found"), 0, 150, VIEW_W, 24, 14, 0x8fa3c4, false, "center"));
            _contentHeight = VIEW_H;
            _scrollMax = 0;
            _scrollY = 0;
            updateScrollBar();
            return;
         }
         var diff:Object = computeDiff(_selectedId);

         // AP cost row
         _content.addChild(makeLabel(L("Стоимость ОД:", "AP cost:"), 8, 11, 106, 20, 11, 0xb9c9e2));
         var costs:Array = ["0", "1", "2", "3", "4", "ALL"];
         var i:int;
         for (i = 0; i < costs.length; i++)
         {
            var c:String = String(costs[i]);
            var cb:Object = makeBtn(c, 116 + i * 47, 8, 42, 24, makeCostHandler(c), "ghost", 11);
            cb.cost = c;
            cb.selected = sp.apCost == c;
            styleBtn(cb);
            _costBtns.push(cb);
            _content.addChild(cb.sp);
         }
         _content.addChild(makeLabel(L("0 = бесплатно, ALL = все ОД", "0 = free, ALL = all AP"), 350, 12, 194, 18, 9, 0x7388a8, false, "right"));
         drawHLine(_content, 8, 544, 39);
         _content.addChild(makeLabel(L("Характеристики", "Stats"), 8, 46, 220, 18, 12, 0xf0b24a, true));

         var gy:Number = 66;
         var rowH:Number = 27;
         addEnumControl(8, gy + rowH * 0, L("Тип", "Type"), "type", sp, diff["type"] !== undefined);
         addEnumControl(276, gy + rowH * 0, L("Цель", "Target"), "target", sp, diff["target"] !== undefined);
         addEnumControl(8, gy + rowH * 1, L("Элемент", "Element"), "element", sp, diff["element"] !== undefined);
         addNumControl(276, gy + rowH * 1, L("Степень элем.", "Element %"), "elementDegree", sp, false, diff["elementDegree"] !== undefined);
         addEnumControl(8, gy + rowH * 2, L("Статус", "Status"), "statusEffect", sp, diff["statusEffect"] !== undefined);
         addEnumControl(276, gy + rowH * 2, L("Только статус", "Status only"), "statusOnly", sp, diff["statusOnly"] !== undefined);
         addEnumControl(8, gy + rowH * 3, L("Бафф", "Buff"), "buffEffect", sp, diff["buffEffect"] !== undefined);
         addEnumControl(276, gy + rowH * 3, L("Бонус", "Bonus"), "bonus", sp, diff["bonus"] !== undefined);
         addNumControl(8, gy + rowH * 4, L("Точность", "Accuracy"), "accuracy", sp, false, diff["accuracy"] !== undefined);
         addNumControl(276, gy + rowH * 4, L("Крит", "Crit"), "critical", sp, false, diff["critical"] !== undefined);
         addNumControl(8, gy + rowH * 5, L("Разброс", "Randomness"), "randomness", sp, false, diff["randomness"] !== undefined);
         addNumControl(276, gy + rowH * 5, L("Шанс бонуса", "Bonus chance"), "bonusChance", sp, true, diff["bonusChance"] !== undefined);
         addEnumControl(8, gy + rowH * 6, L("Игнор. защиты", "Ignore defence"), "ignoreDef", sp, diff["ignoreDef"] !== undefined);

         drawHLine(_content, 8, 544, 260);
         _content.addChild(makeLabel(L("Значения по уровням", "Values per level"), 8, 266, 260, 18, 12, 0xf0b24a, true));
         _content.addChild(makeLabel(
            L("1 значение = на все уровни (статус/бафф). MP, урон и AP: длина = число уровней.",
              "1 value = all levels (status/buff). MP, damage and AP: length = number of levels."),
            8, 284, 536, 14, 9.5, 0x8196b7));

         var ay:Number = 302;
         var af:Array = arrayFields();
         for (i = 0; i < af.length; i++)
         {
            addArrayRow(String(af[i]), ay + rowH * i, sp, diff[String(af[i])] !== undefined);
         }

         _contentHeight = ay + rowH * af.length + 12;
         _scrollMax = Math.max(0, _contentHeight - VIEW_H);
         if (_scrollY < 0)
         {
            _scrollY = 0;
         }
         if (_scrollY > _scrollMax)
         {
            _scrollY = _scrollMax;
         }
         _content.y = -_scrollY;
         updateScrollBar();
      }

      private static function registerCaption(field:String, tf:TextField, baseColor:uint):void
      {
         _fieldCaptions[field] = {tf: tf, base: baseColor};
      }

      private static function refreshFieldMarks(id:String):void
      {
         var diff:Object = computeDiff(id);
         for (var k:String in _fieldCaptions)
         {
            var slot:Object = _fieldCaptions[k];
            if (slot != null && slot.tf != null)
            {
               slot.tf.textColor = diff[k] !== undefined ? 0xf0b24a : uint(slot.base);
            }
         }
      }

      private static function addEnumControl(colX:Number, rowY:Number, caption:String, field:String, sp:Spell, isMod:Boolean):void
      {
         var baseColor:uint = 0xb9c9e2;
         var capTF:TextField = makeLabel(caption, colX, rowY + 3, 90, 20, 11, isMod ? 0xf0b24a : baseColor);
         _content.addChild(capTF);
         registerCaption(field, capTF, baseColor);

         var bx:Number = colX + 94;
         var val:* = getFieldValue(sp, field);
         var btn:Object;
         if (field == "statusOnly" || field == "ignoreDef")
         {
            btn = makeBtn(fieldLabel(field, val), bx, rowY, 84, 24, makeToggleHandler(field), "ghost", 11);
         }
         else
         {
            var w:Number = 166;
            btn = makeBtn(fieldLabel(field, val), bx, rowY, w, 24, makeEnumClickHandler(field), "ghost", 11);
            btn.tf.width = w - 24;
            attachArrow(btn, w - 15, 12, 1);
            _enumBtns[field] = btn;
         }
         _content.addChild(btn.sp);
      }

      private static function addNumControl(colX:Number, rowY:Number, caption:String, field:String, sp:Spell, isFloat:Boolean, isMod:Boolean):void
      {
         var baseColor:uint = 0xb9c9e2;
         var capTF:TextField = makeLabel(caption, colX, rowY + 3, 90, 20, 11, isMod ? 0xf0b24a : baseColor);
         _content.addChild(capTF);
         registerCaption(field, capTF, baseColor);
         var tf:TextField = makeInput(formatNum(getScalarNumber(sp, field), isFloat), colX + 94, rowY, 78, 24, 11, false, isMod ? 0xffd27a : 0xf2f6ff);
         _content.addChild(tf);
         bindInput(tf, _renderGen, _selectedId, field, -1, isFloat);
         if (field == "elementDegree")
         {
            _content.addChild(makeLabel("%", colX + 176, rowY + 4, 30, 20, 11, 0x7f93b4));
         }
      }

      private static function addArrayRow(field:String, rowY:Number, sp:Spell, isMod:Boolean):void
      {
         var arr:Array = getArrayField(sp, field);
         var baseColor:uint = 0xd4e0f4;
         var cap:String = arrayLabel(field) + (arr == null ? " (" + L("нет", "none") + ")" : " (" + arr.length + ")");
         var capTF:TextField = makeLabel(cap, 8, rowY + 3, 110, 20, 10, isMod ? 0xf0b24a : baseColor);
         _content.addChild(capTF);
         registerCaption(field, capTF, baseColor);

         var bx:Number = 120;
         var i:int;
         var cellColor:uint = isMod ? 0xffd27a : 0xf2f6ff;
         if (arr != null)
         {
            for (i = 0; i < arr.length && i < 8; i++)
            {
               var tf:TextField = makeInput(formatNum(arr[i], false), bx + i * 44, rowY, 40, 24, 10, false, cellColor);
               _content.addChild(tf);
               bindInput(tf, _renderGen, _selectedId, field, i, false);
            }
         }
         var plusX:Number = bx + 8 * 44 + 2;
         var plus:Object = makeBtn("+", plusX, rowY + 1, 26, 22, makeArrayHandler(field, 1), "ghost", 12);
         var minus:Object = makeBtn("-", plusX + 30, rowY + 1, 26, 22, makeArrayHandler(field, -1), "ghost", 12);
         var minLen:int = isLevelField(field) ? Math.max(1, int(sp.level)) : 1;
         var curLen:int = isLevelField(field) ? levelArrayLength(sp) : (arr != null ? arr.length : 0);
         setBtnEnabled(plus, arr == null || curLen < 8);
         setBtnEnabled(minus, arr != null && curLen > minLen);
         _content.addChild(plus.sp);
         _content.addChild(minus.sp);
      }

      // ------------------------------------------------------- enum dropdowns

      private static function makeEnumClickHandler(field:String):Function
      {
         return function(e:MouseEvent):void
         {
            onEnumClick(field);
         };
      }

      private static function makeToggleHandler(field:String):Function
      {
         return function(e:MouseEvent):void
         {
            toggleBoolField(field);
         };
      }

      private static function makeChooseHandler(field:String, value:String):Function
      {
         return function(e:MouseEvent):void
         {
            chooseEnumValue(field, value);
         };
      }

      private static function onDropBackdropClick(e:MouseEvent = null):void
      {
         closeDropdown();
      }

      private static function toggleBoolField(field:String):void
      {
         var id:String = _selectedId;
         var sp:Spell = getSpell(id);
         if (sp == null)
         {
            return;
         }
         var nv:Boolean = !Boolean(getFieldValue(sp, field));
         setFieldValue(sp, field, nv);
         var btn:Object = _enumBtns[field];
         if (btn != null)
         {
            btn.tf.text = fieldLabel(field, nv);
            styleBtn(btn);
         }
         markEdited(id);
         rebuildList();
      }

      private static function chooseEnumValue(field:String, value:String):void
      {
         var id:String = _selectedId;
         var sp:Spell = getSpell(id);
         var btn:Object = _enumBtns[field];
         closeDropdown();
         if (sp == null || btn == null)
         {
            return;
         }
         var same:Boolean = String(getFieldValue(sp, field)) == value;
         if (!same)
         {
            setFieldValue(sp, field, value);
         }
         btn.tf.text = fieldLabel(field, getFieldValue(sp, field));
         styleBtn(btn);
         if (!same)
         {
            markEdited(id);
            rebuildList();
         }
      }

      private static function onEnumClick(field:String):void
      {
         if (_dropField == field)
         {
            closeDropdown();
            return;
         }
         closeDropdown();
         var sp:Spell = getSelectedSpell();
         var btn:Object = _enumBtns[field];
         if (sp == null || btn == null)
         {
            return;
         }
         var opts:Array = optionsFor(field);
         var n:int = opts.length;
         if (n == 0)
         {
            return;
         }
         var sx:Number = VIEW_X + btn.sp.x;
         var sy:Number = VIEW_Y + btn.sp.y - _scrollY;

         var itemW:Number = 152;
         var itemH:Number = 22;
         var pad:Number = 4;
         var gap:Number = 2;
         var spaceBelow:Number = STAGE_H - (sy + 24) - 4;
         var spaceAbove:Number = sy - 4;
         var useBelow:Boolean = spaceBelow >= spaceAbove;
         var avail:Number = useBelow ? spaceBelow : spaceAbove;
         var rowsCap:int = int(Math.floor((avail - pad * 2) / itemH));
         if (rowsCap > 14)
         {
            rowsCap = 14;
         }
         if (rowsCap < 6)
         {
            rowsCap = 6;
         }
         if (n < rowsCap)
         {
            rowsCap = n;
         }
         var cols:int = Math.ceil(n / rowsCap);
         var rows:int = Math.ceil(n / cols);
         var panelW:Number = pad * 2 + cols * itemW + (cols - 1) * gap;
         var panelH:Number = pad * 2 + rows * itemH;
         var px:Number = sx;
         if (px + panelW > STAGE_W - 4)
         {
            px = STAGE_W - 4 - panelW;
         }
         if (px < 4)
         {
            px = 4;
         }
         var py:Number;
         if (useBelow && sy + 26 + panelH <= STAGE_H - 2)
         {
            py = sy + 26;
         }
         else if (sy - panelH - 2 >= 0)
         {
            py = sy - panelH - 2;
         }
         else
         {
            py = STAGE_H - 2 - panelH;
            if (py < 2)
            {
               py = 2;
            }
         }

         removeChildren(_dropLayer);
         var backdrop:Sprite = new Sprite();
         backdrop.graphics.beginFill(0x030812, 0.22);
         backdrop.graphics.drawRect(0, 0, STAGE_W, STAGE_H);
         backdrop.graphics.endFill();
         backdrop.useHandCursor = false;
         backdrop.addEventListener(MouseEvent.CLICK, onDropBackdropClick);
         _dropLayer.addChild(backdrop);

         var panel:Sprite = new Sprite();
         panel.x = px;
         panel.y = py;
         drawBox(panel, panelW, panelH, 0x16233a, 0x6b8fc4, 8);
         _dropLayer.addChild(panel);

         var curStr:String = String(getFieldValue(sp, field));
         var i:int;
         var col:int;
         var row:int;
         var val:String;
         var it:Object;
         var fmt:TextFormat;
         for (i = 0; i < n; i++)
         {
            col = int(i / rows);
            row = i % rows;
            val = String(opts[i]);
            it = makeBtn(fieldLabel(field, val), pad + col * (itemW + gap), pad + row * itemH, itemW, itemH, makeChooseHandler(field, val), "ghost", 11);
            it.tf.x = 6;
            it.tf.width = itemW - 12;
            fmt = new TextFormat("_sans", 11, 0xeaf1fd, false);
            fmt.align = TextFormatAlign.LEFT;
            it.tf.defaultTextFormat = fmt;
            it.tf.setTextFormat(fmt);
            it.selected = (curStr == val);
            styleBtn(it);
            panel.addChild(it.sp);
         }

         _dropLayer.visible = true;
         _dropLayer.mouseEnabled = true;
         _dropLayer.mouseChildren = true;
         _dropField = field;
         btn.open = true;
         styleBtn(btn);
         if (_stage != null)
         {
            _stage.focus = null;
         }
      }

      private static function closeDropdown():void
      {
         if (_dropField == "")
         {
            return;
         }
         var btn:Object = _enumBtns[_dropField];
         _dropField = "";
         if (btn != null)
         {
            btn.open = false;
            styleBtn(btn);
         }
         if (_dropLayer != null)
         {
            _dropLayer.visible = false;
            _dropLayer.mouseEnabled = false;
            _dropLayer.mouseChildren = false;
            removeChildren(_dropLayer);
         }
      }

      private static function isLevelField(field:String):Boolean
      {
         return field == "damage" || field == "MP" || field == "AP";
      }

      private static function levelArrayLength(sp:Spell):int
      {
         if (sp != null && sp.MP != null && sp.MP.length > 0)
         {
            return sp.MP.length;
         }
         return 1;
      }

      private static function resizedArray(arr:Array, len:int):Array
      {
         var out:Array = [];
         var i:int;
         if (arr != null)
         {
            for (i = 0; i < arr.length && i < len; i++)
            {
               out.push(arr[i]);
            }
         }
         while (out.length < len)
         {
            out.push(out.length > 0 ? out[out.length - 1] : 0);
         }
         return out;
      }

      private static function applyLevelArrayLength(sp:Spell, len:int):void
      {
         setArrayField(sp, "damage", resizedArray(sp.damage, len));
         setArrayField(sp, "MP", resizedArray(sp.MP, len));
         if (sp.AP != null)
         {
            setArrayField(sp, "AP", resizedArray(sp.AP, len));
         }
      }

      private static function makeCostHandler(cost:String):Function
      {
         return function(e:MouseEvent):void
         {
            onCostClick(cost);
         };
      }

      private static function makeArrayHandler(field:String, delta:int):Function
      {
         return function(e:MouseEvent):void
         {
            onArrayLen(field, delta);
         };
      }

      private static function onCostClick(cost:String):void
      {
         var id:String = _selectedId;
         var sp:Spell = getSpell(id);
         if (sp == null || sp.apCost === cost)
         {
            return;
         }
         closeDropdown();
         sp.apCost = cost;
         updateCostButtons(sp);
         markEdited(id);
         rebuildList();
      }

      private static function updateCostButtons(sp:Spell):void
      {
         var i:int;
         for (i = 0; i < _costBtns.length; i++)
         {
            var b:Object = _costBtns[i];
            b.selected = sp != null && b.cost == sp.apCost;
            styleBtn(b);
         }
      }

      private static function onArrayLen(field:String, delta:int):void
      {
         var id:String = _selectedId;
         var sp:Spell = getSpell(id);
         if (sp == null)
         {
            return;
         }
         var arr:Array = getArrayField(sp, field);
         if (isLevelField(field))
         {
            if (field == "AP" && arr == null)
            {
               if (delta <= 0)
               {
                  return;
               }
               var apLen:int = levelArrayLength(sp);
               var newAp:Array = [];
               var k:int;
               for (k = 0; k < apLen; k++)
               {
                  newAp.push(0);
               }
               setArrayField(sp, "AP", newAp);
            }
            else
            {
               var curLen:int = levelArrayLength(sp);
               if (delta > 0)
               {
                  if (curLen >= 8)
                  {
                     return;
                  }
                  applyLevelArrayLength(sp, curLen + 1);
               }
               else
               {
                  var minLen:int = Math.max(1, int(sp.level));
                  if (curLen <= minLen)
                  {
                     return;
                  }
                  applyLevelArrayLength(sp, curLen - 1);
               }
            }
         }
         else if (delta > 0)
         {
            if (arr == null)
            {
               arr = [0];
            }
            else
            {
               if (arr.length >= 8)
               {
                  return;
               }
               arr = resizedArray(arr, arr.length + 1);
            }
            setArrayField(sp, field, arr);
         }
         else
         {
            if (arr == null || arr.length <= 1)
            {
               return;
            }
            setArrayField(sp, field, arr.slice(0, arr.length - 1));
         }
         commitOverride(id);
         saveStore();
         renderHeader();
         renderContent();
         rebuildList();
         updatePager();
         updateModifiedUi(true);
      }

      // ----------------------------------------------------- input commit

      private static function bindInput(tf:TextField, gen:int, id:String, field:String, index:int, isFloat:Boolean):void
      {
         var commit:Function = function(e:Event):void
         {
            if (gen != _renderGen || _selectedId != id)
            {
               return;
            }
            var sp:Spell = getSpell(id);
            if (sp == null)
            {
               return;
            }
            var raw:String = tf.text;
            if (raw == null)
            {
               raw = "";
            }
            raw = trimStr(raw).split(",").join(".");
            if (raw == "" || raw == "-" || raw == ".")
            {
               revertInput(tf, sp, field, index, isFloat);
               return;
            }
            var num:Number = Number(raw);
            if (isNaN(num) || !isFinite(num))
            {
               revertInput(tf, sp, field, index, isFloat);
               return;
            }
            if (!isFloat)
            {
               num = Math.round(num);
            }
            var changed:Boolean = false;
            if (index >= 0)
            {
               var arr:Array = getArrayField(sp, field);
               if (arr == null || index >= arr.length)
               {
                  return;
               }
               var oldArrVal:Number = Number(arr[index]);
               if (!sameValue(oldArrVal, num))
               {
                  arr[index] = num;
                  changed = true;
               }
               tf.text = formatNum(arr[index], isFloat);
            }
            else
            {
               var oldVal:Number = getScalarNumber(sp, field);
               if (!sameValue(oldVal, num))
               {
                  setScalarNumber(sp, field, num);
                  changed = true;
               }
               tf.text = formatNum(getScalarNumber(sp, field), isFloat);
            }
            if (changed)
            {
               markEdited(id);
            }
         };
         tf.addEventListener(FocusEvent.FOCUS_OUT, commit);
         tf.addEventListener(KeyboardEvent.KEY_DOWN, function(e:KeyboardEvent):void
         {
            if (e.keyCode == 13)
            {
               commit(e);
            }
         });
      }

      private static function revertInput(tf:TextField, sp:Spell, field:String, index:int, isFloat:Boolean):void
      {
         if (index >= 0)
         {
            var arr:Array = getArrayField(sp, field);
            tf.text = (arr != null && index < arr.length) ? formatNum(arr[index], isFloat) : "";
         }
         else
         {
            tf.text = formatNum(getScalarNumber(sp, field), isFloat);
         }
      }

      private static function trimStr(s:String):String
      {
         var a:int = 0;
         var b:int = s.length;
         while (a < b)
         {
            var c:int = s.charCodeAt(a);
            if (c == 32 || c == 9 || c == 10 || c == 13)
            {
               a++;
            }
            else
            {
               break;
            }
         }
         while (b > a)
         {
            var c2:int = s.charCodeAt(b - 1);
            if (c2 == 32 || c2 == 9 || c2 == 10 || c2 == 13)
            {
               b--;
            }
            else
            {
               break;
            }
         }
         return s.substring(a, b);
      }

      private static function formatNum(v:*, isFloat:Boolean):String
      {
         if (isFloat)
         {
            return String(Number(v));
         }
         return String(Math.round(Number(v)));
      }

      private static function markEdited(id:String):void
      {
         commitOverride(id);
         saveStore();
         if (id == _selectedId)
         {
            updateHeaderBadge(hasOverride(id));
            updateHeaderInfo();
            refreshFieldMarks(id);
         }
         refreshStatus(true);
      }

      // ---------------------------------------------------- field accessors

      private static function getFieldValue(sp:Spell, field:String):*
      {
         switch (field)
         {
            case "type":
               return sp.type;
            case "target":
               return sp.target;
            case "element":
               return sp.element;
            case "statusEffect":
               return sp.statusEffect;
            case "buffEffect":
               return sp.buffEffect;
            case "bonus":
               return sp.bonus;
            case "statusOnly":
               return sp.statusOnly;
            case "ignoreDef":
               return sp.ignoreDef;
         }
         return null;
      }

      private static function setFieldValue(sp:Spell, field:String, value:*):void
      {
         switch (field)
         {
            case "type":
               sp.type = String(value);
               break;
            case "target":
               sp.target = String(value);
               break;
            case "element":
               sp.element = String(value);
               break;
            case "statusEffect":
               sp.statusEffect = String(value);
               break;
            case "buffEffect":
               sp.buffEffect = String(value);
               break;
            case "bonus":
               sp.bonus = String(value);
               break;
            case "statusOnly":
               sp.statusOnly = Boolean(value);
               break;
            case "ignoreDef":
               sp.ignoreDef = Boolean(value);
               break;
         }
      }

      private static function optionsFor(field:String):Array
      {
         switch (field)
         {
            case "type":
               return [Stats.ATTACK, Stats.MAGIC_ATTACK, Stats.NONE];
            case "target":
               return [Target.ONE_ENEMY, Target.ALL_ENEMY, Target.CENTER_ENEMY, Target.ONE_ALLY, Target.ALL_ALLY, Target.ANY_ALLY, Target.ONE_ANY, Target.DEAD_ALLY, Target.READY_ALLY, Target.SWAPABLE_ALLY, Target.ALL, Target.AUTO];
            case "element":
               return [Element.NONE, Element.FIRE, Element.THUNDER, Element.ICE, Element.EARTH, Element.WIND, Element.WATER, Element.POISON, Element.BOMB, Element.HOLY, Element.DARK, Element.WEAPON, Element.HEALING];
            case "statusEffect":
               return [Status.NONE, Status.BERSERK, Status.BURN, Status.CHILL, Status.FREEZE, Status.WET, Status.VENOM, Status.STUN, Status.STAGGER, Status.DEATH, Status.DOOM, Status.TIRED, Status.WEAKEN, Status.CURSE, Status.DISPEL, Status.SYPHON, Status.SLIME, Status.DEFEND, Status.CHARGE, Status.REGEN, Status.AUTOLIFE, Status.BLESS, Status.MORALE, Status.BRAVE, Status.WEAPON, Status.RANDOM];
            case "buffEffect":
               return [Stats.NONE, Stats.ATTACK, Stats.MAGIC_ATTACK, Stats.DEFENCE, Stats.MAGIC_DEFENCE, Stats.ACCURACY, Stats.EVADE, Stats.HP, Stats.MP, Stats.WEAPON];
            case "bonus":
               return [Spell.NONE, Spell.BERSERKABLE, Spell.NO_DEF_BUFFS, Spell.NO_ATK_BUFFS, Spell.STATUS_DAMAGE];
         }
         return [];
      }

      private static function arrayFields():Array
      {
         return ["damage", "MP", "AP", "statusChance", "statusDegree", "buffChance", "buffDegree"];
      }

      private static function arrayLabel(field:String):String
      {
         switch (field)
         {
            case "damage":
               return L("Урон", "Damage");
            case "MP":
               return L("MP (мана)", "MP (mana)");
            case "AP":
               return L("AP (изучение)", "AP (learning)");
            case "statusChance":
               return L("Шанс статуса, %", "Status chance, %");
            case "statusDegree":
               return L("Сила статуса", "Status power");
            case "buffChance":
               return L("Шанс баффа, %", "Buff chance, %");
            case "buffDegree":
               return L("Сила баффа, %", "Buff power, %");
         }
         return field;
      }

      private static function getArrayField(sp:Spell, field:String):Array
      {
         switch (field)
         {
            case "damage":
               return sp.damage;
            case "MP":
               return sp.MP;
            case "AP":
               return sp.AP;
            case "statusChance":
               return sp.statusChance;
            case "statusDegree":
               return sp.statusDegree;
            case "buffChance":
               return sp.buffChance;
            case "buffDegree":
               return sp.buffDegree;
         }
         return null;
      }

      private static function setArrayField(sp:Spell, field:String, arr:Array):void
      {
         switch (field)
         {
            case "damage":
               sp.damage = arr;
               break;
            case "MP":
               sp.MP = arr;
               break;
            case "AP":
               sp.AP = arr;
               break;
            case "statusChance":
               sp.statusChance = arr;
               break;
            case "statusDegree":
               sp.statusDegree = arr;
               break;
            case "buffChance":
               sp.buffChance = arr;
               break;
            case "buffDegree":
               sp.buffDegree = arr;
               break;
         }
      }

      private static function getScalarNumber(sp:Spell, field:String):Number
      {
         switch (field)
         {
            case "elementDegree":
               return Number(sp.elementDegree);
            case "accuracy":
               return Number(sp.accuracy);
            case "critical":
               return Number(sp.critical);
            case "randomness":
               return Number(sp.randomness);
            case "bonusChance":
               return Number(sp.bonusChance);
         }
         return 0;
      }

      private static function setScalarNumber(sp:Spell, field:String, value:Number):void
      {
         switch (field)
         {
            case "elementDegree":
               sp.elementDegree = int(value);
               break;
            case "accuracy":
               sp.accuracy = int(value);
               break;
            case "critical":
               sp.critical = int(value);
               break;
            case "randomness":
               sp.randomness = int(value);
               break;
            case "bonusChance":
               sp.bonusChance = Number(value);
               break;
         }
      }

      // -------------------------------------------------------------- scroll

      private static function scrollBy(delta:Number):void
      {
         var ny:Number = _scrollY + delta;
         if (ny < 0)
         {
            ny = 0;
         }
         if (ny > _scrollMax)
         {
            ny = _scrollMax;
         }
         if (ny == _scrollY)
         {
            return;
         }
         _scrollY = ny;
         if (_content != null)
         {
            _content.y = -_scrollY;
         }
         updateScrollBar();
      }

      private static function updateScrollBar():void
      {
         if (_scrollThumb == null)
         {
            return;
         }
         _scrollThumb.graphics.clear();
         var canScroll:Boolean = _scrollMax > 0.5 && _contentHeight > VIEW_H;
         setBtnEnabled(_scrollUp, canScroll);
         setBtnEnabled(_scrollDown, canScroll);
         if (!canScroll)
         {
            return;
         }
         var thumbH:Number = Math.max(26, Math.round(TRACK_H * VIEW_H / _contentHeight));
         if (thumbH > TRACK_H)
         {
            thumbH = TRACK_H;
         }
         var maxOff:Number = TRACK_H - thumbH;
         var t:Number = _scrollMax > 0 ? _scrollY / _scrollMax : 0;
         if (t < 0)
         {
            t = 0;
         }
         if (t > 1)
         {
            t = 1;
         }
         var ty:Number = TRACK_Y + t * maxOff;
         var g:Graphics = _scrollThumb.graphics;
         g.beginFill(0x5a83bb);
         g.lineStyle(1, 0x8cb1e3, 1, true);
         g.drawRoundRect(TRACK_X + 1, ty, TRACK_W - 2, thumbH, 4, 4);
         g.endFill();
      }

      private static function onScrollUpClick(e:MouseEvent = null):void
      {
         scrollBy(-54);
      }

      private static function onScrollDownClick(e:MouseEvent = null):void
      {
         scrollBy(54);
      }

      // ------------------------------------------------------------- actions

      private static function onResetSkillClick(e:MouseEvent = null):void
      {
         var id:String = _selectedId;
         var sp:Spell = getSpell(id);
         var b:Object = _baseline[id];
         if (sp == null || b == null)
         {
            return;
         }
         applyBaseline(sp, b);
         commitOverride(id);
         saveStore();
         closeDropdown();
         _scrollY = 0;
         renderHeader();
         renderContent();
         applyFilterAndRefresh();
         updateModifiedUi(true);
         if (_stage != null)
         {
            _stage.focus = null;
         }
      }

      private static function onResetAllClick(e:MouseEvent = null):void
      {
         closeDropdown();
         if (_confirmLayer != null)
         {
            _confirmLayer.visible = true;
            if (_stage != null)
            {
               _stage.focus = null;
            }
            _confirmLayer.parent.setChildIndex(_confirmLayer, _confirmLayer.parent.numChildren - 1);
         }
      }

      private static function onResetAllConfirm(e:MouseEvent = null):void
      {
         var i:int;
         var id:String;
         var sp:Spell;
         var b:Object;
         for (i = 0; i < SkillRegistry.IDS.length; i++)
         {
            id = String(SkillRegistry.IDS[i]);
            sp = getSpell(id);
            b = _baseline[id];
            if (sp != null && b != null)
            {
               applyBaseline(sp, b);
            }
         }
         _overrides = {};
         saveStore();
         if (_confirmLayer != null)
         {
            _confirmLayer.visible = false;
         }
         _page = 0;
         _scrollY = 0;
         renderHeader();
         renderContent();
         applyFilterAndRefresh();
         updateModifiedUi(true);
      }

      private static function onResetAllCancel(e:MouseEvent = null):void
      {
         if (_confirmLayer != null)
         {
            _confirmLayer.visible = false;
         }
      }

      private static function onExportClick(e:MouseEvent = null):void
      {
         var json:String = exportJSONString();
         var copied:Boolean = false;
         try
         {
            System.setClipboard(json);
            copied = true;
         }
         catch (err:Error)
         {
            copied = false;
         }
         var saved:Boolean = false;
         try
         {
            _fileRef = new FileReference();
            _fileRef.save(json, "ebf4-skill-overrides.json");
            saved = true;
         }
         catch (err2:Error)
         {
            saved = false;
         }
         if (_statusTF != null)
         {
            if (copied)
            {
               _statusTF.text = saved ? L("JSON в буфере и файле", "JSON copied + saved") : L("JSON в буфере обмена", "JSON copied to clipboard");
               _statusTF.textColor = 0x86d6a4;
            }
            else if (saved)
            {
               _statusTF.text = L("JSON сохранён в файл", "JSON saved to file");
               _statusTF.textColor = 0x86d6a4;
            }
            else
            {
               _statusTF.text = L("Экспорт не удался", "Export failed");
               _statusTF.textColor = 0xff8a8a;
            }
         }
      }

      // --------------------------------------------------------------- labels

      private static function spellName(sp:Spell, id:String):String
      {
         if (sp != null && sp.name != null && sp.name.length > 0)
         {
            var idx:int = 0;
            try
            {
               idx = int(Options.language);
            }
            catch (e:Error)
            {
               idx = 0;
            }
            if (idx >= 0 && idx < sp.name.length && sp.name[idx] != null)
            {
               var n:String = String(sp.name[idx]);
               if (n.length > 0)
               {
                  return n;
               }
            }
            if (sp.name[0] != null)
            {
               var n0:String = String(sp.name[0]);
               if (n0.length > 0)
               {
                  return n0;
               }
            }
         }
         return id;
      }

      private static function ownerLabel(owner:String):String
      {
         switch (owner)
         {
            case "Matt":
               return L("Мэтт", "Matt");
            case "Natalie":
               return L("Натали", "Natalie");
            case "Lance":
               return L("Лэнс", "Lance");
            case "Anna":
               return L("Анна", "Anna");
            case "Shared":
               return L("Общие", "Shared");
            case "Summon":
               return L("Призывы", "Summons");
            case "Enemy":
               return L("Враги", "Enemies");
         }
         return owner;
      }

      private static function ownerShort(owner:String):String
      {
         switch (owner)
         {
            case "Matt":
               return L("Мэтт", "Matt");
            case "Natalie":
               return L("Натали", "Natalie");
            case "Lance":
               return L("Лэнс", "Lance");
            case "Anna":
               return L("Анна", "Anna");
            case "Shared":
               return L("Общие", "Shared");
            case "Summon":
               return L("Призыв", "Summon");
            case "Enemy":
               return L("Враг", "Enemy");
         }
         return owner;
      }

      private static function kindLabel(kind:String):String
      {
         switch (kind)
         {
            case "player":
               return L("навык героя", "player skill");
            case "limit":
               return L("лимит", "limit");
            case "tactic":
               return L("тактика", "tactic");
            case "summon":
               return L("призыв", "summon");
            case "enemy":
               return L("навык врага", "enemy skill");
         }
         return kind;
      }

      private static function costShort(cost:*):String
      {
         var c:String = String(cost);
         if (c == "ALL")
         {
            return L("ALL ОД", "ALL AP");
         }
         return c + L(" ОД", " AP");
      }

      private static function costText(cost:*):String
      {
         var c:String = String(cost);
         if (c == "ALL")
         {
            return L("стоимость: все ОД", "cost: all AP");
         }
         if (c == "0")
         {
            return L("стоимость: 0 ОД", "cost: 0 AP");
         }
         return L("стоимость: ", "cost: ") + c + L(" ОД", " AP");
      }

      private static function fieldLabel(field:String, value:*):String
      {
         if (field == "statusOnly" || field == "ignoreDef")
         {
            return Boolean(value) ? L("да", "yes") : L("нет", "no");
         }
         var s:String = value == null ? "" : String(value);
         var ru:String = s;
         var en:String = s;
         if (field == "element")
         {
            switch (s)
            {
               case "none":
                  ru = "нет";
                  en = "none";
                  break;
               case "fire":
                  ru = "огонь";
                  en = "fire";
                  break;
               case "thunder":
                  ru = "молния";
                  en = "thunder";
                  break;
               case "ice":
                  ru = "лёд";
                  en = "ice";
                  break;
               case "earth":
                  ru = "земля";
                  en = "earth";
                  break;
               case "wind":
                  ru = "ветер";
                  en = "wind";
                  break;
               case "water":
                  ru = "вода";
                  en = "water";
                  break;
               case "poison":
                  ru = "яд";
                  en = "poison";
                  break;
               case "bomb":
                  ru = "бомба";
                  en = "bomb";
                  break;
               case "holy":
                  ru = "святость";
                  en = "holy";
                  break;
               case "dark":
                  ru = "тьма";
                  en = "dark";
                  break;
               case "weapon":
                  ru = "оружие";
                  en = "weapon";
                  break;
               case "healing":
                  ru = "лечение";
                  en = "healing";
                  break;
            }
         }
         else if (field == "target")
         {
            switch (s)
            {
               case "one enemy":
                  ru = "один враг";
                  en = "one enemy";
                  break;
               case "all enemies":
                  ru = "все враги";
                  en = "all enemies";
                  break;
               case "center":
                  ru = "центр врагов";
                  en = "enemy center";
                  break;
               case "one ally":
                  ru = "один союзник";
                  en = "one ally";
                  break;
               case "all allies":
                  ru = "все союзники";
                  en = "all allies";
                  break;
               case "any ally":
                  ru = "любой союзник";
                  en = "any ally";
                  break;
               case "one any":
                  ru = "любая цель";
                  en = "any target";
                  break;
               case "dead ally":
                  ru = "павший союзник";
                  en = "dead ally";
                  break;
               case "ready ally":
                  ru = "готовый союзник";
                  en = "ready ally";
                  break;
               case "swapable ally":
                  ru = "сменный союзник";
                  en = "swappable ally";
                  break;
               case "all":
                  ru = "все";
                  en = "all";
                  break;
               case "auto":
                  ru = "авто";
                  en = "auto";
                  break;
            }
         }
         else if (field == "type")
         {
            switch (s)
            {
               case "attack":
                  ru = "физический";
                  en = "physical";
                  break;
               case "magicAttack":
                  ru = "магический";
                  en = "magic";
                  break;
               case "none":
                  ru = "нет";
                  en = "none";
                  break;
            }
         }
         else if (field == "statusEffect")
         {
            switch (s)
            {
               case "none":
                  ru = "нет";
                  en = "none";
                  break;
               case "berserk":
                  ru = "ярость";
                  en = "berserk";
                  break;
               case "burn":
                  ru = "ожог";
                  en = "burn";
                  break;
               case "chill":
                  ru = "озноб";
                  en = "chill";
                  break;
               case "freeze":
                  ru = "заморозка";
                  en = "freeze";
                  break;
               case "wet":
                  ru = "мокрый";
                  en = "wet";
                  break;
               case "venom":
                  ru = "яд";
                  en = "venom";
                  break;
               case "stun":
                  ru = "оглушение";
                  en = "stun";
                  break;
               case "stagger":
                  ru = "ошеломление";
                  en = "stagger";
                  break;
               case "death":
                  ru = "смерть";
                  en = "death";
                  break;
               case "doom":
                  ru = "погибель";
                  en = "doom";
                  break;
               case "tired":
                  ru = "усталость";
                  en = "tired";
                  break;
               case "weak":
                  ru = "слабость";
                  en = "weaken";
                  break;
               case "curse":
                  ru = "проклятие";
                  en = "curse";
                  break;
               case "dispel":
                  ru = "рассеивание";
                  en = "dispel";
                  break;
               case "syphon":
                  ru = "иссушение";
                  en = "syphon";
                  break;
               case "slime":
                  ru = "слизь";
                  en = "slime";
                  break;
               case "defend":
                  ru = "защита";
                  en = "defend";
                  break;
               case "charge":
                  ru = "заряд";
                  en = "charge";
                  break;
               case "regenerate":
                  ru = "регенерация";
                  en = "regenerate";
                  break;
               case "auto-revive":
                  ru = "авто-воскрешение";
                  en = "auto-revive";
                  break;
               case "bless":
                  ru = "благословение";
                  en = "bless";
                  break;
               case "morale":
                  ru = "боевой дух";
                  en = "morale";
                  break;
               case "brave":
                  ru = "храбрость";
                  en = "brave";
                  break;
               case "weapon":
                  ru = "оружие";
                  en = "weapon";
                  break;
               case "random":
                  ru = "случайный";
                  en = "random";
                  break;
            }
         }
         else if (field == "buffEffect")
         {
            switch (s)
            {
               case "none":
                  ru = "нет";
                  en = "none";
                  break;
               case "attack":
                  ru = "атака";
                  en = "attack";
                  break;
               case "magicAttack":
                  ru = "маг. атака";
                  en = "magic attack";
                  break;
               case "defence":
                  ru = "защита";
                  en = "defence";
                  break;
               case "magicDefence":
                  ru = "маг. защита";
                  en = "magic defence";
                  break;
               case "accuracy":
                  ru = "точность";
                  en = "accuracy";
                  break;
               case "evade":
                  ru = "уклонение";
                  en = "evade";
                  break;
               case "HP":
                  ru = "HP";
                  en = "HP";
                  break;
               case "MP":
                  ru = "MP";
                  en = "MP";
                  break;
               case "weapon":
                  ru = "оружие";
                  en = "weapon";
                  break;
            }
         }
         else if (field == "bonus")
         {
            switch (s)
            {
               case "none":
                  ru = "нет";
                  en = "none";
                  break;
               case "berserkable":
                  ru = "ярость";
                  en = "berserkable";
                  break;
               case "no def buffs":
                  ru = "без бафф. защиты";
                  en = "no def buffs";
                  break;
               case "no atk buffs":
                  ru = "без бафф. атаки";
                  en = "no atk buffs";
                  break;
               case "status damage":
                  ru = "урон от статуса";
                  en = "status damage";
                  break;
            }
         }
         return _uiLang == "en" ? en : ru;
      }

      // ---------------------------------------------------------------- JSON

      private static function jsonEscape(s:String):String
      {
         var out:String = "";
         var i:int;
         var c:int;
         for (i = 0; i < s.length; i++)
         {
            c = s.charCodeAt(i);
            if (c == 34)
            {
               out += "\\\"";
            }
            else if (c == 92)
            {
               out += "\\\\";
            }
            else if (c == 10)
            {
               out += "\\n";
            }
            else if (c == 13)
            {
               out += "\\r";
            }
            else if (c == 9)
            {
               out += "\\t";
            }
            else if (c < 32)
            {
               out += " ";
            }
            else
            {
               out += s.charAt(i);
            }
         }
         return out;
      }

      private static function stringifyJSON(v:*, indent:String):String
      {
         if (v == null)
         {
            return "null";
         }
         if (v is String)
         {
            return "\"" + jsonEscape(String(v)) + "\"";
         }
         if (v is Boolean)
         {
            return v ? "true" : "false";
         }
         if (v is Number)
         {
            var n:Number = Number(v);
            if (isNaN(n) || !isFinite(n))
            {
               return "0";
            }
            return String(n);
         }
         var next:String = indent + "  ";
         var parts:Array = [];
         var i:int;
         var k:String;
         if (v is Array)
         {
            var arr:Array = v as Array;
            if (arr.length == 0)
            {
               return "[]";
            }
            for (i = 0; i < arr.length; i++)
            {
               parts.push(next + stringifyJSON(arr[i], next));
            }
            return "[\n" + parts.join(",\n") + "\n" + indent + "]";
         }
         var obj:Object = v as Object;
         var keys:Array = [];
         for (k in obj)
         {
            keys.push(k);
         }
         if (keys.length == 0)
         {
            return "{}";
         }
         keys.sort();
         for (i = 0; i < keys.length; i++)
         {
            k = String(keys[i]);
            parts.push(next + "\"" + jsonEscape(k) + "\": " + stringifyJSON(obj[k], next));
         }
         return "{\n" + parts.join(",\n") + "\n" + indent + "}";
      }
   }
}
