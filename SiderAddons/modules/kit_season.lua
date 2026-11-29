-- kit_season.lua  v1.6
-- Season selector for the SP Football Life kitserver (Sider 7.x)
--
-- Pick a season in the sider overlay (e.g. 2024-25): every team that has a
-- season folder covering it (2024-25, or a multi-season folder like 2023-25)
-- gets the kits of that folder FIRST in its kit list, players and goalkeepers.
-- Teams without such a folder are not changed. OFF (default) = the kitserver
-- works exactly as usual. All kits stay selectable with the kitserver keys.
--
-- This module is only the selector: it lists the seasons found in the
-- order.ini / gk_order.ini files and saves the choice in
-- content\kits\kit_season.txt. The reordering itself is done by a small
-- addition to common\kits.lua (block "kit_season: BEGIN ... END"), which
-- reads that file each time the kits of a team are loaded.
--
-- The choice is kept between game sessions and is applied the next time the
-- game loads the teams: choose the season BEFORE entering the kit selection
-- screen of a match.

local m = { version = "1.6" }

----------------------------------------------------------------------------
-- Settings (virtual key codes)
----------------------------------------------------------------------------
local KEY_NEXT = 0x22    -- PageDown : next season in the list (older)
local KEY_PREV = 0x21    -- PageUp   : previous season in the list (newer)
local KEY_OFF  = 0x30    -- 0        : OFF
local GAMEPAD  = true    -- RB / LB change the season (D-pad left to the game)
-- true = the game ignores pad/keys while the kit_season overlay is shown
-- (false = the D-pad keeps working in the game menus, e.g. kit selection)
local BLOCK_GAME_INPUT = false
local MAX_SPAN = 10      -- ignore folders spanning more than 10 years

----------------------------------------------------------------------------
local kroot
local STATE_NAME = "kit_season.txt"
local seasons = {}       -- sorted list of start years, newest first
local team_count = {}    -- start year -> number of teams with kits
local selected           -- start year or nil (OFF)

local function logf(fmt, ...)
    log(string.format(fmt, ...))
end

local function label(y)
    return string.format("%d-%02d", y, (y + 1) % 100)
end

-- "2024-25/p1" -> 2024, 2025 ; "2003-05\p2" -> 2003, 2005 ; "1999-00/p1" -> 1999, 2000
local function span_of(name)
    local y1, yy = string.match(name, "^(%d%d%d%d)%-(%d%d)[/\\]")
    if not y1 then return nil end
    y1, yy = tonumber(y1), tonumber(yy)
    local y2 = math.floor(y1 / 100) * 100 + yy
    if y2 <= y1 then y2 = y2 + 100 end
    return y1, y2
end

local function load_map(filename)
    local map = {}
    local f = io.open(filename)
    if not f then return map end
    f:close()
    for line in io.lines(filename) do
        line = string.gsub(line, "#.*", "")
        local tid, path = string.match(line, "%s*(%d+)%s*,%s*[\"]?([^\"]*)")
        tid = tonumber(tid)
        if tid and path then
            path = string.gsub(path, "%s+$", "")
            if path ~= "" then map[tid] = path end
        end
    end
    return map
end

local function scan_order(filename, found)
    local f = io.open(filename)
    if not f then return end
    f:close()
    for line in io.lines(filename) do
        line = string.gsub(line, "^\239\187\191", "")
        line = string.gsub(line, ";.*", "")
        line = string.gsub(line, "#.*", "")
        local v = string.match(line, "%s*([^%s]+)%s*")
        if v then
            local y1, y2 = span_of(v)
            if y1 and y2 - y1 <= MAX_SPAN then
                for y = y1, y2 - 1 do found[y] = true end
            end
        end
    end
end

local function scan_all()
    seasons, team_count = {}, {}
    local map = load_map(kroot .. "map.txt")
    for tid, path in pairs(map) do
        local found = {}
        scan_order(kroot .. path .. "\\order.ini", found)
        scan_order(kroot .. path .. "\\gk_order.ini", found)
        for y in pairs(found) do
            if not team_count[y] then
                team_count[y] = 0
                seasons[#seasons + 1] = y
            end
            team_count[y] = team_count[y] + 1
        end
    end
    table.sort(seasons, function(a, b) return a > b end)
    logf("%d season(s) found in the kitserver folders", #seasons)
end

local function load_state()
    local f = io.open(kroot .. STATE_NAME)
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return tonumber(string.match(s or "", "season%s*=%s*(%d%d%d%d)"))
end

local function save_state()
    local f = io.open(kroot .. STATE_NAME, "w")
    if not f then
        logf("WARNING: unable to write %s", STATE_NAME)
        return
    end
    f:write("# written by kit_season.lua - read by common\\kits.lua\n")
    if selected then
        f:write("season = " .. label(selected) .. "\n")
    else
        f:write("season = off\n")
    end
    f:close()
    logf("kit season: %s", selected and label(selected) or "OFF")
end

local function index_of(y)
    for i, s in ipairs(seasons) do
        if s == y then return i end
    end
    return 0
end

-- list = OFF, seasons[1] (newest), seasons[2], ...
local function apply(ctx)
    save_state()
    -- tell common\kits.lua (shared ctx): it switches the kits of the teams it
    -- has already loaded right away, kit selection screen included
    if ctx and ctx.kit_season_changed then
        ctx.kit_season_changed(ctx)
    end
end

local function step(ctx, delta)
    local n = #seasons + 1
    local i = (index_of(selected) + delta) % n
    selected = i > 0 and seasons[i] or nil
    apply(ctx)
end

----------------------------------------------------------------------------
-- Sider events
----------------------------------------------------------------------------
function m.overlay_on(ctx)
    local cur
    if selected then
        local c = team_count[selected] or 0
        cur = string.format("%s (%d team%s)", label(selected), c, c == 1 and "" or "s")
    else
        cur = "OFF (kitserver default)"
    end
    return string.format("Kit season: %s | [PgUp]/[PgDn] or LB/RB - change, [0] - OFF"
        .. "\nLive: the kits of both teams change right away (also on the kit selection screen)", cur)
end

-- optional: while this module holds the overlay, the game ignores pad/keys
function m.show(ctx)
    if BLOCK_GAME_INPUT and input and input.set_blocked then input.set_blocked(true) end
end

function m.hide(ctx)
    if BLOCK_GAME_INPUT and input and input.set_blocked then input.set_blocked(false) end
end

function m.key_down(ctx, vkey)
    if vkey == KEY_NEXT then
        step(ctx, 1)
    elseif vkey == KEY_PREV then
        step(ctx, -1)
    elseif vkey == KEY_OFF then
        if selected then
            selected = nil
            apply(ctx)
        end
    end
end

function m.gamepad_input(ctx, inputs)
    if not GAMEPAD then return end
    for name, value in pairs(inputs) do
        if name == "RB" and value == 1 then
            step(ctx, 1)
        elseif name == "LB" and value == 1 then
            step(ctx, -1)
        end
    end
end

function m.init(ctx)
    kroot = ctx.sider_dir .. "content\\kits\\"
    scan_all()
    selected = load_state()
    logf("kit season at start: %s", selected and label(selected) or "OFF")
    ctx.register("overlay_on", m.overlay_on)
    ctx.register("show", m.show)
    ctx.register("hide", m.hide)
    ctx.register("key_down", m.key_down)
    ctx.register("gamepad_input", m.gamepad_input)
end

return m
