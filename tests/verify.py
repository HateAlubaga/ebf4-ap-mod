import csv
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"


def read_csv():
    with (ROOT / "skills.csv").open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


class APModTests(unittest.TestCase):
    def test_every_named_spell_is_in_inventory(self):
        source = (SRC / "Spells.as").read_text(encoding="utf-8-sig")
        named = set(re.findall(r"^\s*(\w+)\s*=\s*new Spell\(\{name:", source, re.M))
        inventory = {row["id"] for row in read_csv()}
        self.assertEqual(named, inventory)

    def test_overrides_match_inventory(self):
        overrides = json.loads((ROOT / "ap-overrides.json").read_text(encoding="utf-8-sig"))
        inventory = {row["id"]: row for row in read_csv()}
        for skill_id, cost in overrides.items():
            if skill_id == "all_limit_breaks":
                continue
            self.assertIn(skill_id, inventory)
            self.assertEqual(str(cost), inventory[skill_id]["ap_cost"], skill_id)

    def test_corrected_translations(self):
        inventory = {row["id"]: row for row in read_csv()}
        self.assertEqual("3", inventory["sawblades"]["ap_cost"])
        self.assertEqual("3", inventory["musicalblast"]["ap_cost"])
        self.assertEqual("3", inventory["abzero"]["ap_cost"])
        self.assertEqual("2", inventory["criticalshot"]["ap_cost"])
        self.assertEqual("2", inventory["talisman"]["ap_cost"])
        self.assertEqual("1", inventory["thunder"]["ap_cost"])
        self.assertEqual("1", inventory["hail"]["ap_cost"])
        self.assertEqual("3", inventory["hellfire"]["ap_cost"])

    def test_all_limit_breaks_default_to_three(self):
        inventory = read_csv()
        exceptions = {"cleaver", "ragnarok", "tsunami", "criticalshot"}
        for row in inventory:
            if row["kind"] == "limit" and row["id"] not in exceptions:
                self.assertEqual("3", row["ap_cost"], row["id"])
        self.assertEqual("ALL", next(r for r in inventory if r["id"] == "cleaver")["ap_cost"])

    def test_swap_and_summons_cost_one(self):
        inventory = {row["id"]: row for row in read_csv()}
        self.assertEqual("1", inventory["swap"]["ap_cost"])
        self.assertEqual("ALL", inventory["skip"]["ap_cost"])
        for row in inventory.values():
            if row["kind"] == "summon":
                self.assertEqual("1", row["ap_cost"], row["id"])

    def test_three_version_skills_wait_for_jev_and_use_placeholder(self):
        ranges = {r["id"] for r in read_csv() if r["ap_cost"] == "1..3"}
        self.assertIn("quake", ranges)
        self.assertIn("gust", ranges)
        self.assertIn("gaiaglow", ranges)
        self.assertEqual(30, len(ranges))
        self.assertNotIn("thunder", ranges)
        self.assertNotIn("hail", ranges)
        self.assertFalse(any(r["ap_cost"] == "1/2/3" for r in read_csv()))
        rules = (SRC / "APRules.as").read_text(encoding="utf-8-sig")
        self.assertIn("PLACEHOLDER_COST", rules)
        self.assertNotIn("BY_LEVEL", rules)
        spell = (SRC / "Spell.as").read_text(encoding="utf-8-sig")
        self.assertNotIn("costAtLevel", spell)
        menu = (SRC / "BattleMenu.as").read_text(encoding="utf-8-sig")
        self.assertNotIn("APChoiceMenu", menu)
        self.assertNotIn("selectedApChoice", menu)
        config = (SRC / "APConfig.as").read_text(encoding="utf-8-sig")
        self.assertIn('"gust": "2"', config)
        self.assertNotIn('"BY_LEVEL"', config)
        self.assertNotIn('"1..3"', config)

    def test_generated_config_covers_inventory(self):
        config = (SRC / "APConfig.as").read_text(encoding="utf-8-sig")
        for row in read_csv():
            self.assertIn('"' + row["id"] + '"', config, row["id"])

    def test_food_and_equipment_have_ap_costs(self):
        source = (SRC / "BattleMenu.as").read_text(encoding="utf-8-sig")
        self.assertIn('APRules.spend(Battle.currentPlayer.actionPoints, "2")', source)
        self.assertIn("weaponChanged", source)
        self.assertIn("armorChanged", source)
        self.assertIn("accessoryChanged", source)
        self.assertIn("this.pendingEquipCost = cost;", source)

    def test_ap_is_not_cramped_into_mp_box(self):
        source = (SRC / "BattleMenu.as").read_text(encoding="utf-8-sig")
        self.assertIn('this.playerBars["mpBox" + p].text = players[p].getMp();', source)

    def test_config_initializes_after_spells_are_ready(self):
        main_source = (SRC / "Main.as").read_text(encoding="utf-8-sig")
        spells_source = (SRC / "Spells.as").read_text(encoding="utf-8-sig")
        rules_source = (SRC / "APRules.as").read_text(encoding="utf-8-sig")
        self.assertIn("ACTION_POINTS_PER_TURN", rules_source)
        self.assertNotIn("public static const MAX_ACTION_POINTS", rules_source)
        self.assertIn("Spells.init();\n         APConfig.applyToSpells();", main_source)
        self.assertNotIn("APConfig.applyToSpells();", spells_source)

    def test_player_resets_three_points_each_round(self):
        player_source = (SRC / "Player.as").read_text(encoding="utf-8-sig")
        battle_source = (SRC / "Battle.as").read_text(encoding="utf-8-sig")
        self.assertIn("public var actionPoints:int", player_source)
        self.assertIn("this.actionPoints = APRules.ACTION_POINTS_PER_TURN;", player_source)
        self.assertRegex(battle_source, r"_loc2_\.turnTaken = false;\s*_loc2_\.actionPoints = APRules\.ACTION_POINTS_PER_TURN;")

    def test_menu_spends_points_and_keeps_turn_while_points_remain(self):
        source = (SRC / "BattleMenu.as").read_text(encoding="utf-8-sig")
        self.assertIn("APRules.spend(", source)
        self.assertIn("Battle.currentPlayer.turnTaken = Battle.currentPlayer.actionPoints <= 0;", source)

    def test_every_crit_cleanses_status_and_buffs(self):
        source = (SRC / "Target.as").read_text(encoding="utf-8-sig")
        self.assertIn("APRules.cleanseOnCrit(this.status, this.buffs, Status.LIST)", source)

    def test_skill_editor_is_wired_and_guarded(self):
        editor = (SRC / "SkillEditor.as").read_text(encoding="utf-8-sig")
        registry = (SRC / "SkillRegistry.as").read_text(encoding="utf-8-sig")
        main_source = (SRC / "Main.as").read_text(encoding="utf-8-sig")
        maps_source = (SRC / "Maps.as").read_text(encoding="utf-8-sig")
        spell_source = (SRC / "Spell.as").read_text(encoding="utf-8-sig")
        save_source = (SRC / "SaveData.as").read_text(encoding="utf-8-sig")
        inventory = {row["id"] for row in read_csv()}

        self.assertIn("APConfig.applyToSpells();\n         SkillEditor.init();", main_source)
        self.assertEqual(3, maps_source.count("if(SkillEditor.isOpen())"))
        self.assertIn('SO_NAME:String = "EBF4skillEditor"', editor)
        self.assertIn("GUI.createIcon(holder, sp, null, true, Icon.SKILL", editor)
        self.assertIn("SharedObject.getLocal(SO_NAME)", editor)
        self.assertIn("exportJSONString", editor)
        self.assertIn('field == "type"', editor)
        self.assertIn("applyLevelArrayLength", editor)
        for sid in inventory:
            self.assertIn('"' + sid + '"', registry, sid)
        ids = re.findall(r'^\s*"([^"]+)",?\s*$', registry, re.M)
        self.assertEqual(inventory, set(ids))
        self.assertIn("this.MP.length - 1", spell_source)
        self.assertIn("this.statusChance.length - 1", spell_source)
        self.assertIn("_editorMaxLevel", save_source)

    def test_skill_editor_multilang_dropdowns_ux_and_launchers(self):
        editor = (SRC / "SkillEditor.as").read_text(encoding="utf-8-sig")
        # UI language RU/EN + auto-detect from Options.language, skill names in the game language.
        self.assertIn("detectGameUiLang", editor)
        self.assertIn("_uiLangExplicit", editor)
        self.assertIn("so.data.uiLang = _uiLang;", editor)
        self.assertIn("sp.name[idx]", editor)
        self.assertIn("hay += \" \" + String(nm).toLowerCase();", editor)
        # Enum dropdowns replace the old steppers; booleans are toggles.
        self.assertIn("onEnumClick", editor)
        self.assertIn("chooseEnumValue", editor)
        self.assertIn("closeDropdown", editor)
        self.assertIn("_dropLayer", editor)
        self.assertIn("toggleBoolField", editor)
        self.assertNotIn("makeCycleHandler", editor)
        self.assertNotIn("_enumLabels", editor)
        # Keyboard + modified-only filter + changed-field highlight.
        self.assertIn("e.ctrlKey && code == 70", editor)
        self.assertIn("_pendingFocusSearch", editor)
        self.assertIn("moveSelection", editor)
        self.assertIn("_modifiedOnly", editor)
        self.assertIn("refreshFieldMarks", editor)
        self.assertIn("_l10n", editor)
        # Mod / original launchers.
        for name, mode in (("Play-AP-Mod.bat", "-Mode mod"), ("Play-Original.bat", "-Mode vanilla")):
            bat = (ROOT / name).read_text(encoding="utf-8-sig")
            self.assertIn("play_mode.ps1", bat)
            self.assertIn(mode, bat)
        ps = (ROOT / "tools" / "play_mode.ps1").read_text(encoding="utf-8-sig")
        for token in ("ValidateSet('mod','vanilla','status')", "EBF4-AP-Mod.swf",
                      "Epic Battle Fantasy 4.swf.pre-ap-mod-20261220.bak", "taskkill", "Start-Process"):
            self.assertIn(token, ps)


if __name__ == "__main__":
    unittest.main(verbosity=2)
