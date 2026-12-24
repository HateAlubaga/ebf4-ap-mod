import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

RANGE_MARK = "1..3"


def as3_string(value):
    return json.dumps(value, ensure_ascii=False)


def cost_to_config_value(cost):
    if cost == RANGE_MARK or cost == "1/2/3":
        # Not assigned by Jev yet: temporary placeholder until the final single cost arrives.
        return "2"
    if cost == "ALL":
        return "ALL"
    return str(int(cost))


def main():
    with (ROOT / "skills.csv").open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))

    lines = [
        "// Generated from skills.csv by tools/generate_ap_config.py. Do not edit manually.",
        "package",
        "{",
        "   public class APConfig",
        "   {",
        "      public static var COSTS:Object = {",
    ]
    for row in rows:
        cost = row["ap_cost"]
        value = cost_to_config_value(cost)
        lines.append(f'         {as3_string(row["id"])}: {as3_string(value)},')
    lines.extend([
        "      };",
        "",
        "      public function APConfig()",
        "      {",
        "      }",
        "",
        "      public static function applyToSpells():void",
        "      {",
        "         // Direct assignments avoid sealed-class dynamic property lookup in AIR.",
    ])
    for row in rows:
        cost = row["ap_cost"]
        value = cost_to_config_value(cost)
        skill_id = row["id"]
        lines.append(f'         Spells.{skill_id}.apCost = {as3_string(value)};')
    lines.extend([
        "      }",
        "   }",
        "}",
        "",
    ])
    (ROOT / "src" / "APConfig.as").write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    main()
