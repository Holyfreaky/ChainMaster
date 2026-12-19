# Sources and licenses

ChainMaster 0.2.6, GNU GPL version 3. Source code is included. See COPYING.txt. This beta build is provided without warranty.

Modified for ChainMaster on 2026-12-19. Changes include module names, converted action tables, skillchain rules and the Ashita v4 HUD.

- https://github.com/Ivaar/Skillchains/blob/master/skills.lua — Copyright © 2017 Ivaar. BSD terms retained in chainmaster_data.lua. Fixed a LuaJIT-incompatible escape in Sub-zero Smash.
- https://github.com/Ivaar/Skillchains/blob/master/Skillchains.lua — same license, local property/element and combination tables adapted in chainmaster_rules.lua. No Windower runtime or network dependency.
- https://github.com/mousseng/xitools/tree/master/addons/skillchain/data — lin / mousseng, GPL v3. chainmaster_extra.lua contains additional retail entries converted from weaponskills.lua and mobskills.lua, checked against magicskills.lua. Existing records take precedence. No server-specific database is bundled.
- [BG Wiki skillchain table](https://www.bg-wiki.com/ffxi/Category:Skillchain), [Magic Burst](https://www.bg-wiki.com/ffxi/Magic_Burst), [Aeonic Aftermath](https://www.bg-wiki.com/ffxi/Aeonic_Aftermath), [Konzen-ittai](https://www.bg-wiki.com/ffxi/Konzen-ittai) and [Wild Flourish](https://www.bg-wiki.com/ffxi/Wild_Flourish) for retail mechanics.
- [Windower Resources](https://github.com/Windower/Resources/tree/master/resources_data) for checking equipment, buff, action and message IDs.
