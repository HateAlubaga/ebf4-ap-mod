# Builds tests\editor-harness\editor-harness.swf: the real SkillEditor/SkillRegistry/Spell
# classes plus the stub classes from tests\editor-harness (see gen_stub.py).
# Requires swf-toolkit in PATH. Run from anywhere:
#   powershell -ExecutionPolicy Bypass -File tests\build_harness.ps1
$ErrorActionPreference = 'Stop'
$tests = $PSScriptRoot
$root = Split-Path -Parent $tests
$h = Join-Path $tests 'editor-harness'
$out = Join-Path $h 'editor-harness.swf'

$src = @(
  (Join-Path $h 'Main.as'),
  (Join-Path $h 'Spells.as'),
  (Join-Path $h 'GUI.as'),
  (Join-Path $h 'Icon.as'),
  (Join-Path $h 'Game.as'),
  (Join-Path $h 'Maps.as'),
  (Join-Path $h 'Element.as'),
  (Join-Path $h 'Target.as'),
  (Join-Path $h 'Stats.as'),
  (Join-Path $h 'Status.as'),
  (Join-Path $h 'Options.as'),
  (Join-Path $h 'Skills.as'),
  (Join-Path $h 'Battle.as'),
  (Join-Path $root 'src\SkillEditor.as'),
  (Join-Path $root 'src\SkillRegistry.as'),
  (Join-Path $root 'src\Spell.as')
)
& swf-toolkit build $out @src --main Main --width 894 --height 500
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Output "built $out"
