# airpods-anc-toggle

A keyboard shortcut (`Cmd+0` by default) that toggles connected AirPods Pro
between **Transparency** and **Active Noise Cancellation**, since macOS has
no built-in shortcut for this.

It works by driving the menu-bar "Sound" popover the same way you would with
a mouse: click it open, find the Listening Mode section, click the other
mode, close it again, and restore focus to whatever app you were in.

## Requirements

- macOS with Control Centre's "Sound" menu bar extra (tested on macOS 26;
  the UI it automates has changed across macOS versions before and will
  likely change again — see [Known limitations](#known-limitations))
- [Karabiner-Elements](https://karabiner-elements.pqrs.org/) installed, with
  Accessibility permission granted (Karabiner prompts for this on first run)
- AirPods Pro (or another model with a multi-mode Listening Mode control)
  connected

## Install

```bash
git clone <this-repo> ~/Documents/airpods-anc-toggle
cd ~/Documents/airpods-anc-toggle
./install.sh
```

`install.sh` copies the Karabiner rule into
`~/.config/karabiner/assets/complex_modifications/`, pointed at this
checkout's copy of the AppleScript — it does **not** touch your existing
`karabiner.json` directly, so it can't corrupt your other rules.

Then:

1. Open **Karabiner-Elements > Settings > Complex Modifications > Add rule**,
   find "Toggle AirPods Pro Noise Control (Cmd+0)", and click **Enable**.
2. Open **System Settings > Control Centre > Sound** and set it to always
   show in the menu bar. The script depends on that icon existing.
3. Press **Cmd+0** with your AirPods connected.

The first time it runs, macOS will likely prompt for permission for
Karabiner's background process to control "System Events" — allow it (System
Settings > Privacy & Security > Automation).

## Usage

Press `Cmd+0`. It flips between Transparency and Noise Cancellation. If your
AirPods also expose "Adaptive" mode, this shortcut skips over it by design —
it's a two-way toggle, not a cycle through all modes.

To use a different shortcut, edit the `from` block in
[`karabiner/airpods_noise_toggle.json`](karabiner/airpods_noise_toggle.json)
before running `install.sh` (see the [Karabiner-Elements
docs](https://karabiner-elements.pqrs.org/docs/json/complex-modifications-manipulator-definition/)
for key codes).

## How it works / known limitations

Control Centre's UI on recent macOS versions exposes no accessible names or
descriptions on its controls via the Accessibility API — every button reports
itself as a generic "toggle button". So this script can't find "Transparency"
or "Noise Cancellation" by label. Instead it locates them **structurally**:
within the Sound popover, the "Listening Mode" section is the run of
checkboxes between the 2nd and 3rd heading, and within that run, Transparency
is always the 2nd checkbox and Noise Cancellation is always the last one —
regardless of whether "Adaptive" sits between them.

This is inherently fragile to macOS UI changes. If Apple reorders Listening
Mode options, renames the menu-bar extra's identifier
(`com.apple.menuextra.sound`), or restructures the popover, this will break.
Check `~/Library/Logs/airpods_toggle.log` first if it stops working — every
run logs what it found (or didn't).

## Troubleshooting

All runs log to `~/Library/Logs/airpods_toggle.log`. Common messages:

| Log line | Likely cause |
|---|---|
| (nothing logged at all) | Karabiner isn't intercepting the key — check the rule is enabled in Karabiner-Elements' Complex Modifications tab, and that `~/.config/karabiner/karabiner.json` is valid JSON (`python3 -m json.tool ~/.config/karabiner/karabiner.json`) |
| `Could not find Sound menu extra...` | Control Centre > Sound isn't set to always show in the menu bar |
| `Sound panel window did not open.` | Transient popover conflict (e.g. pressing the shortcut twice in quick succession); or Karabiner's Automation permission to control "System Events" hasn't been granted |
| `Could not locate Listening Mode checkboxes...` | AirPods aren't connected, or the connected device doesn't expose a multi-mode Listening Mode control |

## License

MIT — see [LICENSE](LICENSE).
