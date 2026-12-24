import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
CSV = ROOT / "skills.csv"
OUT = SRC / "SkillRegistry.as"


def main():
    with CSV.open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    ids = [row["id"] for row in rows]

    lines = []
    lines.append("// Generated from skills.csv by tools/generate_skill_registry.py. Do not edit manually.")
    lines.append("package")
    lines.append("{")
    lines.append("   public class SkillRegistry")
    lines.append("   {")
    lines.append("      public static var IDS:Array = [")
    for i, skill_id in enumerate(ids):
        comma = "," if i < len(ids) - 1 else ""
        lines.append('         "%s"%s' % (skill_id, comma))
    lines.append("      ];")
    lines.append("")
    lines.append("      public static var META:Object = {")
    for i, row in enumerate(rows):
        comma = "," if i < len(rows) - 1 else ""
        lines.append(
            '         "%s": {owner: "%s", kind: "%s"}%s'
            % (row["id"], row["owner"], row["kind"], comma)
        )
    lines.append("      };")
    lines.append("")
    lines.append("      public function SkillRegistry()")
    lines.append("      {")
    lines.append("      }")
    lines.append("")
    lines.append("      public static function getSpell(id:String):Spell")
    lines.append("      {")
    lines.append("         switch(id)")
    lines.append("         {")
    for skill_id in ids:
        lines.append('            case "%s":' % skill_id)
        lines.append("               return Spells.%s;" % skill_id)
    lines.append("         }")
    lines.append("         return null;")
    lines.append("      }")
    lines.append("   }")
    lines.append("}")
    lines.append("")

    OUT.write_text("\n".join(lines), encoding="utf-8")
    print("wrote", OUT, "skills:", len(ids))


if __name__ == "__main__":
    main()
