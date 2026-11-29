-- kit_season: BEGIN (season selection - see kit_season.lua)
-- Puts the kits of the selected season first in the kit lists of a team.
-- The selected season is read from content\kits\kit_season.txt
local ks_state = { on_kit_screen = false, orig = {} }
-- "2024-25/p1" -> 2024, 2025 ; "2003-05/p1" -> 2003, 2005 ; else nil
function ks_state.span(path)
    local y1, yy = string.match(path, "^(%d%d%d%d)%-(%d%d)[/\\]")
    if not y1 then return nil end
    y1, yy = tonumber(y1), tonumber(yy)
    local y2 = math.floor(y1 / 100) * 100 + yy
    if y2 <= y1 then y2 = y2 + 100 end
    return y1, y2
end
-- paths (in order.ini order) -> paths of the season first, then the others
function ks_state.order(paths, season)
    if not season then return paths, 0 end
    local hit, rest = {}, {}
    for i, path in ipairs(paths) do
        local y1, y2 = ks_state.span(path)
        if y1 and y1 <= season and season + 1 <= y2 then
            hit[#hit + 1] = { y2 - y1, i, path }
        else
            rest[#rest + 1] = path
        end
    end
    -- exact season folder before multi-season ones, then order.ini order
    table.sort(hit, function(a, b)
        if a[1] ~= b[1] then return a[1] < b[1] end
        return a[2] < b[2]
    end)
    local out = {}
    for _, h in ipairs(hit) do out[#out + 1] = h[3] end
    for _, path in ipairs(rest) do out[#out + 1] = path end
    return out, #hit
end
function ks_state.read()
    local f = io.open(kroot .. "kit_season.txt")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return tonumber(string.match(s or "", "season%s*=%s*(%d%d%d%d)"))
end
local function load_configs_for_team(ctx, team_id)
    local pt, gt = load_configs_for_team_org(ctx, team_id)

    -- remember the order.ini order (used by the live season change)
    local function paths(t)
        local r = {}
        for _, k in ipairs(t or {}) do r[#r + 1] = k[1] end
        return r
    end
    if team_id then
        ks_state.orig[team_id] = { pt = paths(pt), gt = paths(gt) }
    end

    local season = ks_state.read()
    ks_state.prepped = season or false
    if not season then
        return pt, gt
    end

    local function reorder(t, what)
        if not t then return t end
        local hit, rest = {}, {}
        for i, k in ipairs(t) do
            -- season folder: "2024-25/p1", or multi-season: "2023-25/p1"
            local y1, yy = string.match(k[1], "^(%d%d%d%d)%-(%d%d)[/\\]")
            local y2
            if y1 then
                y1, yy = tonumber(y1), tonumber(yy)
                y2 = math.floor(y1 / 100) * 100 + yy
                if y2 <= y1 then y2 = y2 + 100 end
            end
            if y1 and y1 <= season and season + 1 <= y2 then
                hit[#hit + 1] = { y2 - y1, i, k }
            else
                rest[#rest + 1] = k
            end
        end
        if #hit == 0 then return t end
        -- exact season folder before multi-season ones, then order.ini order
        table.sort(hit, function(a, b)
            if a[1] ~= b[1] then return a[1] < b[1] end
            return a[2] < b[2]
        end)
        local out = {}
        for _, h in ipairs(hit) do out[#out + 1] = h[3] end
        for _, k in ipairs(rest) do out[#out + 1] = k end
        log(string.format("kit_season: season %d, team %s: %d %s kit(s) moved first (%s)",
            season, team_id, #hit, what, out[1][1]))
        return out
    end

    return reorder(pt, "player"), reorder(gt, "gk")
end
-- kit_season: END

