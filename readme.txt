==========================================================================
 KIT SEASON - Season selector for the SP Football Life 2027 kitserver  v1.6
 Sider Lua module (kit_season.lua) + small addition to common\kits.lua
==========================================================================

WHAT IT DOES
------------
Choose a season in the sider overlay (for example 2024-25) and every team
that has kits for that season in the kitserver shows them FIRST, players
and goalkeeper. Made for Master League immersion: change the kits of all
teams at once instead of picking them before every match.

  - OFF by default: the kitserver works exactly as usual.
  - A team is changed only if it has a season folder covering the chosen
    season. Multi-season folders count too: with 2024-25 selected, a folder
    named 2023-25 is used; it is also used for 2023-24.
    If a team has both, the exact folder (2024-25) comes before 2023-25.
  - Teams without a folder for that season are not changed.
  - All the other kits stay available with the kitserver keys, as before.
  - The choice is saved and kept the next time you start the game.


HOW YOUR KITS MUST BE ORGANISED
-------------------------------
Season folders inside the team folder, named YYYY-YY, and listed in
order.ini / gk_order.ini like any other kit:

    Benfica\order.ini          Benfica\gk_order.ini
        p1                         g1
        p2                         2024-25/g1
        2024-25/p1                 2003-05/g1
        2024-25/p2
        2003-05/p1             (2003-05 = seasons 2003-04 and 2004-05)

Only kits of the list the kitserver would load anyway are reordered
(default section, or the competition section if you use map_comp.txt).


INSTALLATION
------------
1. BACK UP your  SiderAddons\modules\common\kits.lua .

2. Copy the SiderAddons folder of this archive into your FL27 folder
   (it adds modules\kit_season.lua and replaces modules\common\kits.lua
   with SP FL27 kitserver 1.9 + the season addition).

   If your kits.lua is different / newer, do not replace it: open it with
   Notepad and apply "manual patch" instead (see below).

3. Open SiderAddons\sider.ini and add this line AFTER the kitserver line
   lua.module = "common\kits.lua" :

       lua.module = "kit_season.lua"

MANUAL PATCH of kits.lua (only if you did not copy the provided one)
   a) rename the line
        local function load_configs_for_team(ctx, team_id)
      to
        local function load_configs_for_team_org(ctx, team_id)
   b) paste the whole content of "manual patch\kits_season_patch.lua" just
      BEFORE the line
        local function get_curr_kit(ctx, team_id, home_or_away)
   c) paste the whole content of "manual patch\kits_season_patch_resync.lua"
      just BEFORE the line
        function m.set_teams(ctx, home, away)
   d) add these lines as the FIRST lines inside these functions:
        function m.set_teams(ctx, home, away)
            ks_state.on_kit_screen = false
        function m.set_kits(ctx, home_info, away_info)
            kit_season_resync(ctx)
            ks_state.on_kit_screen = true
        function m.finalize_kits(ctx)
            ks_state.on_kit_screen = false
   e) in function m.init, add this line just BEFORE the line
      ctx.register("set_teams", m.set_teams) :
        ctx.kit_season_changed = function(c) kit_season_resync(c, true) end
   (c, d, e make the season change live: kits switch right away, even on
   the kit selection screen.)


HOW TO USE
----------
  - Open the sider overlay (SPACE, or LT+RT on a gamepad) and switch to
    the kit_season module (key 1, or LT / RT).
  - PageUp / PageDown (or LB / RB on a gamepad): change the season.
    The D-pad is left to the game (kit selection keeps working).
    The list shows every season found in your kit folders, and how many
    teams have kits for it.
  - Key 0: back to OFF.
  - The change is LIVE, in every mode (Master League, Champions League,
    cups, leagues, exhibition), kit selection screen included: the kits of
    both teams switch right away, like with the kitserver keys 6/7.
    Slot 1, 2, 3... show the season kits first, then the other kits.
  - The goalkeeper switches to the first GK kit of the season.
  - The game keeps its controls while the overlay is open: the D-pad still
    switches kits on the kit selection screen. (Set BLOCK_GAME_INPUT = true
    at the top of kit_season.lua if you prefer the game to ignore the pad
    while the kit_season overlay is shown.)

Keys can be changed at the top of kit_season.lua.
The choice is stored in SiderAddons\content\kits\kit_season.txt.


UNINSTALL
---------
Remove the kit_season.lua line from sider.ini, restore your kits.lua backup
and delete content\kits\kit_season.txt.


CREDITS
-------
  - Sider and the original kitserver: juce
  - SP Football Life kitserver (kits.lua): juce and zlac
==========================================================================
