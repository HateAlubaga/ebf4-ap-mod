"""Generates a stub Spells.as for the standalone SkillEditor Ruffle harness.

Reads the real IDS list from src/SkillRegistry.as and creates one synthetic
Spell per id, plus a few hand-shaped cases (fireball, skip, tactics, buffs, summon)
so the editor has something meaningful to display and edit.
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
REG = ROOT / "src" / "SkillRegistry.as"
OUT = Path(__file__).resolve().parent / "Spells.as"

text = REG.read_text(encoding="utf-8")
ids_block = re.search(r"IDS:Array\s*=\s*\[(.*?)\];", text, re.S).group(1)
ids = re.findall(r'"([^"]+)"', ids_block)
meta = {}
for m in re.finditer(r'"([^"]+)":\s*\{owner:\s*"([^"]+)",\s*kind:\s*"([^"]+)"\}', text):
    meta[m.group(1)] = (m.group(2), m.group(3))

extra = ["holyfire", "geyser", "hellfire", "revive", "sanddune", "abzero", "tsunami",
         "ion", "supernova", "blackhole", "annihilate", "criticalshot"]

defs = {}
elements = ["none", "fire", "thunder", "ice", "earth", "wind", "water", "poison", "bomb", "holy", "dark", "weapon", "healing"]
targets = ["one enemy", "all enemies", "one ally", "all allies", "any ally", "auto"]

for i, sid in enumerate(ids):
    owner, kind = meta.get(sid, ("Shared", "player"))
    if kind in ("tactic", "summon", "enemy") or sid in ("defend", "swap", "standby", "flee", "skip"):
        ap = None
    else:
        ap = [50 + (i % 5) * 25, 100 + (i % 5) * 50, 200 + (i % 5) * 75, 300 + (i % 5) * 100]
    mp = [0] if kind == "tactic" else [4 + (i % 7), 8 + (i % 7), 12 + (i % 7), 16 + (i % 7)]
    dmg = [0] * 8 if kind == "tactic" else [20 + i % 30, 35 + i % 30, 50 + i % 30, 65 + i % 30]
    el = "none" if kind == "tactic" else elements[(i % (len(elements) - 1)) + 1]
    typ = "none" if kind == "tactic" else ("attack" if owner in ("Matt", "Lance", "Anna") else "magicAttack")
    tgt = "all" if sid in ("skip", "defend", "standby", "flee") else targets[i % len(targets)]
    props = [
        'name:["%s"]' % sid,
        'icon:%d' % (1 + (i % 60)),
        'type:"%s"' % typ,
        'target:"%s"' % tgt,
        'element:"%s"' % el,
        'elementDegree:%d' % (0 if kind in ("tactic", "summon") else 100),
        'damage:[%s]' % ",".join(str(x) for x in dmg),
        'MP:[%s]' % ",".join(str(x) for x in mp),
        'accuracy:100',
        'critical:%d' % (0 if kind == "tactic" else 10),
        'randomness:%d' % (0 if kind == "tactic" else 10),
    ]
    if ap is not None:
        props.append("AP:[%s]" % ",".join(str(x) for x in ap))
    defs[sid] = "{" + ", ".join(props) + "}"

# Hand-shaped cases.
defs["fireball"] = ('{name:["Fireball", "Bola de fuego", "Bola de fogo", "Feuerball", "Boule de feu", "Огненный шар"], icon:26, type:"magicAttack", target:"one enemy", element:"fire", '
                    'elementDegree:100, damage:[60,90,120], MP:[8,12,16], AP:[150,300,600], accuracy:100, '
                    'critical:10, randomness:10, statusEffect:"burn", statusChance:[30,40,50], statusDegree:[2,2,2]}')
defs["thunder"] = ('{name:["Thunder", "Trueno", "Trovao", "Blitz", "Foudre", "Молния"], icon:27, type:"magicAttack", target:"one enemy", element:"thunder", '
                   'elementDegree:100, damage:[30,50,70], MP:[5,8,11], AP:[40,80,120], accuracy:100, '
                   'critical:10, randomness:10, statusEffect:"stun", statusChance:[10,15,20], statusDegree:[1,1,1]}')
defs["skip"] = ('{name:["Skip"], icon:3, type:"none", target:"all", element:"none", elementDegree:0, '
                'damage:[0,0,0,0,0,0,0,0], MP:[0], accuracy:100, critical:0, randomness:0}')
defs["defend"] = ('{name:["Defend"], icon:1, type:"none", target:"all", element:"none", elementDegree:0, '
                  'damage:[0,0,0,0,0,0,0,0], MP:[0], accuracy:100, critical:0, randomness:0}')
defs["swap"] = ('{name:["Swap"], icon:2, type:"none", target:"all", element:"none", elementDegree:0, '
                'damage:[0,0,0,0,0,0,0,0], MP:[0], accuracy:100, critical:0, randomness:0}')
defs["luckystar"] = ('{name:["Lucky Star"], icon:31, type:"magicAttack", target:"all allies", element:"holy", '
                     'elementDegree:50, damage:[0,0,0,0,0,0,0,0], MP:[10,14,18], AP:[100,200,400], accuracy:100, '
                     'critical:0, randomness:0, buffEffect:"attack", buffChance:[30,40,50], buffDegree:[20,30,40], '
                     'bonusChance:0.5, bonus:"no atk buffs"}')

first_summon = next((sid for sid in ids if meta.get(sid, ("", ""))[1] == "summon"), None)
if first_summon:
    defs[first_summon] = ('{name:["%s"], icon:70, type:"magicAttack", target:"one enemy", element:"holy", '
                          'elementDegree:100, damage:[40,60,80,100], MP:[10,20,30,40], apCost:"1"}'
                          % first_summon)
first_enemy = next((sid for sid in ids if meta.get(sid, ("", ""))[1] == "enemy"), None)
if first_enemy:
    defs[first_enemy] = ('{name:["%s"], icon:90, type:"attack", target:"one enemy", element:"dark", '
                         'elementDegree:100, damage:[15,25,35], MP:[0], statusEffect:"curse", '
                         'statusChance:[25,35,45], statusDegree:[2,3,4]}' % first_enemy)

for sid in extra:
    if sid not in defs:
        defs[sid] = '{name:["%s"], icon:10, MP:[0]}' % sid

lines = []
lines.append("// Generated by tests/editor-harness/gen_stub.py for the Ruffle harness only.")
lines.append("package")
lines.append("{")
lines.append("   public class Spells")
lines.append("   {")
for sid in list(defs.keys()):
    lines.append("      public static var %s:Spell;" % sid)
lines.append("")
lines.append("      public static function init():void")
lines.append("      {")
for sid, body in defs.items():
    lines.append("         %s = new Spell(%s);" % (sid, body))
lines.append("      }")
lines.append("   }")
lines.append("}")
OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
print("wrote", OUT, "spells:", len(defs))
