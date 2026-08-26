#!/usr/bin/env bash
# Installs the "Toggle AirPods Pro Noise Control (Cmd+0)" Karabiner-Elements
# rule, pointing it at this checkout's copy of the AppleScript (wherever it
# happens to be cloned).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST_DIR="$HOME/.config/karabiner/assets/complex_modifications"
mkdir -p "$DEST_DIR"

python3 - "$SCRIPT_DIR" "$DEST_DIR" <<'PY'
import json
import pathlib
import sys

script_dir, dest_dir = sys.argv[1], sys.argv[2]
rule_path = pathlib.Path(script_dir) / "karabiner" / "airpods_noise_toggle.json"
rule = json.loads(rule_path.read_text())

applescript_path = pathlib.Path(script_dir) / "airpods_noise_toggle.applescript"
rule["rules"][0]["manipulators"][0]["to"][0]["shell_command"] = (
    f'/usr/bin/osascript "{applescript_path}"'
)

out_path = pathlib.Path(dest_dir) / "airpods_noise_toggle.json"
out_path.write_text(json.dumps(rule, indent=2) + "\n")
print(f"Installed rule -> {out_path}")
print(f"  shell_command -> /usr/bin/osascript \"{applescript_path}\"")
PY

cat <<'EOF'

Next steps:
  1. Open Karabiner-Elements > Settings > Complex Modifications > Add rule,
     find "Toggle AirPods Pro Noise Control (Cmd+0)", and click Enable.
  2. In System Settings > Control Centre > Sound, set "Show in Menu Bar"
     to always-on. The script drives that menu-bar icon directly.
  3. Press Cmd+0 with your AirPods Pro connected. Check
     ~/Library/Logs/airpods_toggle.log if it doesn't do anything.
EOF
