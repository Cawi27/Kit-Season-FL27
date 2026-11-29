-- kit_season: BEGIN resync (switch the kits of both teams when the season is
-- changed after the game has loaded the teams: live, like the keys 6/7)
local function ks_live(ctx, team, side, season)
    local orig = ks_state.orig[team]
    if not orig then return end
    local kits = side == 0 and home_kits or away_kits
    local gks = side == 0 and home_gk_kits or away_gk_kits
    local loaded = side == 0 and home_loaded_for or away_loaded_for
    local radar = side == 0 and 0 or 1
    local cur_id = ctx.kits.get_current_kit_id(side)
    local changed = false

    -- players: slot 0, 1, 2... = season kits first, then the others
    if kits and #kits > 0 then
        local pos = {}
        for i, k in ipairs(kits) do pos[k[1]] = i end
        local target, nhit = ks_state.order(orig.pt, season)
        local slot = 0
        for _, path in ipairs(target) do
            local idx = pos[path]
            if idx then
                if not ctx.kits.get(team, slot) then break end
                local curr = kits[idx]
                local cfg = table_copy(curr[2])
                update_kit_config(team, idx, curr[1], cfg)
                loaded[slot] = idx
                if slot == cur_id then
                    if side == 0 then home_next_kit = idx else away_next_kit = idx end
                    if not is_gk_mode then
                        ctx.kits.set(team, slot, cfg, radar)
                    end
                else
                    ctx.kits.set(team, slot, cfg, radar)
                end
                slot = slot + 1
                changed = true
            end
        end
        log(string.format("kit_season: live, team %s: %d season kit(s), slot %d -> %s",
            team, nhit, cur_id, kits[loaded[cur_id] or 1][1]))
    end

    -- goalkeeper: first kit of the season (or the default one)
    if gks and #gks > 0 then
        local pos = {}
        for i, k in ipairs(gks) do pos[k[1]] = i end
        local target, nhit = ks_state.order(orig.gt, season)
        local idx = pos[target[1]] or 1
        local curr = gks[idx]
        local cfg = table_copy(curr[2])
        update_gk_kit_config(team, idx, curr[1], cfg)
        ctx.kits.set_gk(team, cfg)
        if side == 0 then
            home_gk_loaded_for[0] = idx
            home_next_gk_kit = idx
        else
            away_gk_loaded_for[0] = idx
            away_next_gk_kit = idx
        end
        if nhit > 0 then
            -- keep the season GK instead of the kitserver colour auto-choice
            gk_initial_choice = false
        end
        if is_gk_mode then
            ctx.kits.set(team, cur_id, cfg)
        end
        changed = true
    end

    if changed then
        ctx.kits.refresh(side)
    end
end

local function kit_season_resync(ctx, from_selector)
    if is_edit_mode(ctx) then
        return
    end
    local season = ks_state.read() or false
    if ks_state.prepped == nil or season == ks_state.prepped then
        return
    end
    local home, away = ctx.home_team, ctx.away_team
    if not home or not away or home == 0x1ffff or away == 0x1ffff then
        return
    end
    if from_selector then
        -- live change (any screen, kit selection included), done like the
        -- kitserver keys 6/7: the kit lists keep their order, the slots just
        -- point to other kits of these lists
        ks_live(ctx, home, 0, season or nil)
        ks_live(ctx, away, 1, season or nil)
        ks_state.prepped = season
        return
    end
    log(string.format("kit_season: season changed (%s -> %s), reloading kits of teams %s and %s",
        ks_state.prepped, season, home, away))
    reset_match(ctx)
    init_home_team_kits(ctx, home)
    init_away_team_kits(ctx, away)
end
-- kit_season: END resync

