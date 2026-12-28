#!/usr/bin/env bash
# Checks every script for mistakes in one run (about 10 seconds). New files are registered first. usage: tools/check.sh
{ # bash reads up to the closing bracket before it begins: whoever changes this file breaks no script that waits in it
source "$(dirname "$0")/env.sh" || exit 1
[ -d "$GAME/.godot" ] || NEW=1; wait_quiet
# Forward+ can load a second set of variants for the entire game, even for
# SSS_STRENGTH = 0. Headless t_check never compiles the shaders. See performance_2026-12-26.
python -S - "$GAME" <<'PY' || exit 1
import os, re, sys
from pathlib import Path

sss = re.compile(r'\bSSS_(?:STRENGTH|TRANSMITTANCE_(?:COLOR|DEPTH|BOOST))\b')
switches = ('use_taa', 'subsurf_scatter_enabled', 'subsurf_scatter_transmittance_enabled',
            'sdfgi_enabled', 'needs_motion_vectors', 'needs_separate_specular')
switch = '(?:' + '|'.join(switches) + ')'
keywords = switches + ('SSS_', 'FEATURE_SUBSURFACE_', 'scaling_3d_mode', 'scaling_3d/mode')
taa = r'anti_aliasing/quality/use_taa(?:\.\w+)*'
scaling = r'scaling_3d/mode(?:\.\w+)*'
enable = re.compile(rf'''(?x)
    (?: \.\s*{switch}\s*=(?!=)
      | \bset_{switch}\s*\(
      | \bviewport_set_use_taa\s*\([^,]*,
      | \.set_feature\s*\(\s*\w+\.FEATURE_SUBSURFACE_(?:SCATTERING|TRANSMITTANCE)\s*,
      | \.set\s*\(\s*&?["']{switch}["']\s*,
      | \bProjectSettings\.set_setting\s*\(\s*&?["']rendering/{taa}["']\s*,
    ) (?!\s*\(*\s*(?:false|0)\b(?!\s*if\b))
''')
# Like TAA, temporal upscaling requests motion vectors. Spatial FSR and MSAA are fine.
temporal = re.compile(rf'''(?x)
    (?: \.scaling_3d_mode\s*=(?!=)
      | \bset_scaling_3d_mode\s*\(
      | \bviewport_set_scaling_3d_mode\s*\([^,]*,
      | \.set\s*\(\s*&?["']scaling_3d_mode["']\s*,
      | \bProjectSettings\.set_setting\s*\(\s*&?["']rendering/{scaling}["']\s*,
    ) \s* (?: [^;\n]*\belse\s+ )? \(? \s*
    (?: [24] | (?:Viewport\.|RenderingServer\.VIEWPORT_)?SCALING_3D_MODE_(?:FSR2|METALFX_TEMPORAL) )\b
''')
resource = re.compile(rf'(?m)^[ \t]*(?:{switch}\s*=\s*true|scaling_3d_mode\s*=\s*[24])\b')
literal = re.compile(r"""#[^\n]*|\bfunc[ \t]+\w+|(?P<q>"{3}|'{3}|["'])(?:\\.|(?!(?P=q))[^\\])*(?P=q)""", re.S)
failed = False

def report(offset):
    global failed
    failed = True
    line = text.count('\n', 0, offset) + 1
    print(f'{path}:{line}: expensive Forward+ feature: {text.splitlines()[line-1].strip()}')

def blank(m):
    return re.sub(r'[^\n]', ' ', m[0])

def shader(code, start=0):
    code = re.sub(r'//[^\n]*|/\*.*?\*/|#\s*include\s*"[^"\n]*"', blank, code, flags=re.S)
    for m in sss.finditer(code):
        report(start + m.start())

def script_token(m):
    # Housecat also builds spatial shaders in multiline GDScript strings.
    if m['q'] and re.search(r'\bshader_type\s+spatial\b|\bvoid\s+fragment\s*\(', m[0]):
        shader(m[0], m.start())
    # Keep literal property keys for set() and set_setting(), mask comments and prose.
    return m[0] if re.fullmatch(r"""["'][\w/.]+["']""", m[0]) else blank(m)

for root, dirs, files in os.walk(sys.argv[1]):
    dirs[:] = [d for d in dirs if not d.startswith('.')]
    for name in files:
        path = Path(root, name)
        config = name in ('project.godot', 'override.cfg')
        if not config and path.suffix not in ('.gdshader', '.gdshaderinc', '.gd', '.tscn', '.tres'):
            continue
        text = path.read_text(encoding='utf-8-sig')
        if config:
            section = ''
            for m in re.finditer(r'(?m)^[ \t]*(\[[^]\n]*\]|[\w/.]+\s*=\s*\w+)', text):
                if m[1].startswith('['):
                    section = m[1][1:-1] + '/'
                elif re.fullmatch(rf'rendering/(?:{taa}\s*=\s*(?:true|1)|{scaling}\s*=\s*[24])', section + m[1]):
                    report(m.start())
        elif path.suffix in ('.gdshader', '.gdshaderinc'):
            shader(text)
        elif any(word in text for word in keywords):
            code = literal.sub(script_token, text)
            for pattern in ((enable, temporal) if path.suffix == '.gd' else (resource,)):
                for m in pattern.finditer(code):
                    report(m.start())
sys.exit(int(failed))
PY
L=$(mktemp) || exit 1
trap 'rm -f "$L"' EXIT
find "$GAME/src" "$GAME/tests" "$GAME/shaders" -name '*.gd' -o -name '*.gdshader' -o -name '*.gdshaderinc' > "$L" || exit 1
while IFS= read -r f; do [ -f "$f.uid" ] || NEW=1; done < "$L"
ERR='SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script|^[[:space:]]*FAIL([[:space:]]|$)|^RESULT (BAD|no such test)'
if [ -n "$NEW" ]; then
  timeout -k 2 120 "$GDEXE" --headless --path "$GAME" --import > "$L" 2>&1; R=$?
  if [ "$R" != 0 ] || grep -aqE "$ERR|ERROR:" "$L"; then
    echo "import: exit $R"; grep -aA1 -E "$ERR|ERROR:" "$L" | head -${LINES_MAX:-40}
    [ "$R" != 0 ] || R=1
    exit "$R"
  fi
fi
timeout -k 2 280 "$GDEXE" --headless --path "$GAME" -- --auto=t_check --mods=none > "$L" 2>&1; R=$?
grep -aA1 -E "$ERR" "$L" | grep -av "^--" | sed -E 's/SCRIPT ERROR: //' | awk '!s[$0]++' | cut -c1-260 | head -${LINES_MAX:-40}
grep -a "RESULT\|checked" "$L"
if [ "$R" != 0 ]; then echo "check: exit $R"; exit "$R"; fi
if grep -aqE "$ERR" "$L"; then exit 1; fi
grep -aqE '^RESULT ok([,[:space:]]|$)' "$L" || { echo "check: missing success result"; exit 1; }
exit 0; }
