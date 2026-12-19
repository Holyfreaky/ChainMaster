# ChainMaster 0.2.6 beta for Ashita v4

ChainMaster is a passive skillchain tracker. It reads incoming combat events and local game state. It never uses an ability, sends a command to the server or changes gear.

This beta separates player and NPC entries for Uriel Blade, improves spell and miss handling, and guards against invalid display settings and unavailable game state. Unknown subcommands print help. Use the command without arguments to toggle the HUD. The HUD position may reset when migrating from Arkan.

**Upgrading from Arkan** — Run `/addon unload Arkan` first. Remove any old Arkan autoload entry and use only one tracker at a time. Replace `/arkan` in your macros with `/chainmaster`.

## Install or update

1. If updating ChainMaster, unload the previous copy with `/addon unload ChainMaster` and back up its folder outside the addons directory.
2. Extract the complete ChainMaster folder into your Ashita addons directory. On Scythe the default is `C:\Scythe FFXI\Ashita\addons`. Check that the entry point is `addons\ChainMaster\ChainMaster.lua`.
3. Run `/addon load ChainMaster` and then `/chainmaster demo`. The demo lasts ten seconds. Use `/chainmaster live` to return immediately.

## Controls

Select a target. Its panel appears when ChainMaster sees a qualifying action. Drag the header to move it. Click the green filter to cycle through All jobs, My WS, Weaponskills, Magic and Pet / NPC. Use the arrows to change pages. The highlighted row is the first result in sort order.

| Command | Effect |
| --- | --- |
| /chainmaster | Toggle the panel |
| /chainmaster mine | Show weapon skills reported by your client (default) |
| /chainmaster all | Show theoretical options across jobs |
| /chainmaster find Light | Search names and results in the current filter |
| /chainmaster find | Clear the search |
| /chainmaster rows 5 | Set 1–5 rows. Four or five use the same height as three detailed rows |
| /chainmaster size 80 | Set the scale from 60 to 130 percent |
| /chainmaster reset | Clear chains and filters and show all jobs |

Display settings last until reload. Identical suggestions within a category are grouped. An option does not guarantee TP, range, equipment, buffs or party availability.

## Reading the display

- WAIT counts down to the estimated opening. OPEN shows time left to extend the chain. For a standard opener the estimates are three seconds and seven seconds. Shorter windows continue beyond step six with a two-second minimum.
- MB shows the estimated burst window while another step is possible. BURST appears when only the burst window remains. A closer starts a ten-second countdown. An Immanence Helix adds two seconds to the next opening and makes the burst window twelve seconds. Another weapon skill on the target ends the previous burst window.
- Area weapon skills use the first reported target. Other targets keep their own timers. ChainMaster needs to observe Chain Affinity or Immanence to identify a spell opener.
- A successful Wild Flourish starts a three-second Chainbound window unless a chain is already open. Konzen-ittai starts a window of up to sixty seconds. The next weapon skill consumes the opener.
- Light into Light and Darkness into Darkness show Lv. 4 when both steps are known. With no visible history ChainMaster uses the base level. Reported Radiance and Umbra always end the chain.
- In My WS, AM 1, 2 or 3 means ChainMaster detected a matching Aftermath icon and an equipped Aeonic weapon. Radiance and Umbra predictions require at least four, three or two actions respectively, including the closer. The matching weapon skill gains its extra property. Other filters show standard closers. The icon cannot identify the exact source of Aftermath when multiple weapons are involved.

## Release checks for 0.2.6

The offline suite checks Lua syntax, command handling, the 196 basic property combinations, all 976 action entries, Jump collisions and HUD recovery. It also exercises malformed packets, buff failures and job, zone and target changes. These tests use simulated Ashita events. This build still needs a live check on Scythe.

## Live checks and limits

Try Tachi: Fudo twice on the same target without Aeonic Aftermath. Look for Light Lv. 4 and a burst countdown. Next, have another player open on your target and compare the actor, result and countdown with the combat log. Check My WS with and without Aftermath.

**Known test gap** — High Jump previously appeared as Avalanche Axe. The fix passed simulated jump tests. The observed High Jump missed, so a successful hit still needs live verification. To check it, let the panel close, use High Jump on a selected target without a weapon skill, and verify that a landed hit does not open a new panel.

Offline tests use simulated events. Timers start on receipt and can differ from server time. Retail data may differ from Scythe. Missing actions, custom IDs and unseen buffs can affect predictions. ChainMaster does not infer other players' gear. See SOURCES.md and COPYING.txt for credits and licensing.


## License

ChainMaster is distributed under GNU GPL version 3 without warranty. This folder contains the Lua source. See [COPYING.txt](COPYING.txt) and [SOURCES.md](SOURCES.md) for the license and third-party notices.
