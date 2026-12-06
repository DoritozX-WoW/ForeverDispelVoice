local addon, A = ...
local frame = CreateFrame("Frame")
local active, queue, head = {}, {}, 1
local dirty, retry, wait, failures = true, false, 0, 0
local restrictions, watched = {}, {}
for _, name in ipairs({"Combat", "Encounter", "ChallengeMode", "PvPMatch"}) do
    local kind = Enum.AddOnRestrictionType[name]
    if kind then watched[kind] = true end
end

local function safe()
    if InCombatLockdown() or next(restrictions) then return false end
    for kind in pairs(watched) do
        if C_RestrictedActions.GetAddOnRestrictionState(kind) ~= Enum.AddOnRestrictionState.Inactive then return false end
    end
    return not C_Secrets.ShouldAurasBeSecret()
end

A.roster = {}
function A.position(row)
    if row.token == "player" then return A.say("自己", "Self") end
    if row.group then return A.say("%d队%d号", "Group %d, slot %d"):format(row.group, row.slot) end
    return A.say("小队%d号", "Party %d"):format(row.slot)
end

-- 自分の raid トークンも順番には含めるが、通知の登録は player に一本化する。
local function roster()
    local rows = {}
    local player = {token = "player", scope = "self", clip = "self", name = UnitName("player") or "?"}
    if IsInRaid() then
        local slots, found = {}, false
        for index = 1, GetNumGroupMembers() do
            local name, _, group = GetRaidRosterInfo(index)
            local token = "raid" .. index
            if not name or not group or group < 1 or group > 8 or not UnitExists(token) then return {player}, false end
            local slot = (slots[group] or 0) + 1
            if slot > 5 then return {player}, false end
            slots[group] = slot
            if UnitIsUnit(token, "player") then
                player.group, player.slot = group, slot
                rows[#rows + 1] = player
                found = true
            else
                rows[#rows + 1] = {token = token, scope = "raid", name = name, group = group, slot = slot,
                    clip = ("g%ds%d"):format(group, slot)}
            end
        end
        if not found then return {player}, false end
    else
        rows[1] = player
        for i = 1, GetNumSubgroupMembers() do
            local token = "party" .. i
            if not UnitExists(token) then return {player}, false end
            rows[#rows + 1] = {token = token, scope = "party", slot = i, name = UnitName(token) or "?", clip = "p" .. i}
        end
    end
    return rows, true
end

function A.voiceLocale()
    return A.db.voiceLocale or A.locale
end

function A.path(id, entry, clip)
    local lang = A.voiceLocale()
    local voice = entry.voice
    if voice == "custom" then
        local phrase = entry[lang]
        if type(phrase) ~= "string" or phrase == "" then return end
        voice = A.customKey(entry.packID or id, phrase)
    elseif not A.byVoice[voice] then return end
    return "Interface\\AddOns\\" .. addon .. "\\Voices\\" .. lang .. "\\" .. voice .. "\\" .. clip .. ".ogg"
end

local function changed()
    if A.refreshView then A.refreshView() end
end

function A.update()
    dirty, wait, failures = true, 0, 0
    frame:Show()
end

local function plan()
    local complete
    A.roster, complete = roster()
    local desired = {}
    local db = A.db
    for _, row in ipairs(A.roster) do
        if db.enabled and db[row.scope] then
            local clip = db.numbers and row.clip or "plain"
            local function track(id, file)
                local key = row.token .. ":" .. id
                desired[key] = {key = key, unit = row.token, id = id, file = file}
            end
            for _, effect in ipairs(A.voices) do
                local entry = db.groups[effect[1]]
                if entry.enabled then
                    local file = A.path(effect[4][1], entry, clip)
                    if file then
                        for _, id in ipairs(effect[4]) do track(id, file) end
                    end
                end
            end
            for id, entry in pairs(db.spells) do
                if entry.enabled then
                    local file = A.path(id, entry, clip)
                    if file then track(id, file) end
                end
            end
        end
    end
    queue, head, dirty, retry = {}, 1, false, not complete
    for key, reg in pairs(active) do
        if not desired[key] or desired[key].file ~= reg.file then
            queue[#queue + 1] = {key = key, remove = reg.handle}
        end
    end
    for key, want in pairs(desired) do
        if not active[key] or active[key].file ~= want.file then queue[#queue + 1] = want end
    end
    changed()
end

local function apply(job)
    if job.remove then
        if not pcall(C_UnitAuras.RemoveAuraSound, job.remove) then return false end
        active[job.key] = nil
        return true
    end
    if active[job.key] then return false end
    local ok, handle = pcall(C_UnitAuras.AddAuraSound, Enum.UnitAuraSoundTrigger.Added, {
        unitToken = job.unit, spellID = job.id, soundFileName = job.file, outputChannel = "Master", throttleSeconds = 0,
    })
    if not ok or issecretvalue(handle) or type(handle) ~= "number" then return false end
    active[job.key] = {handle = handle, file = job.file}
    return true
end

frame:Hide()
frame:SetScript("OnUpdate", function(self, elapsed)
    if not A.db then self:Hide() return end
    wait = wait - elapsed
    if wait > 0 then return end
    if not safe() then
        dirty, wait = true, 0.5
        if A.status ~= "locked" then
            A.status = "locked"
            changed()
        end
        return
    end
    if dirty then plan() end
    A.status = "working"
    local start = debugprofilestop()
    for _ = 1, 20 do
        local job = queue[head]
        if not job then
            if retry then
                failures = math.min(5, failures + 1)
                dirty, wait, A.status = true, 2 ^ failures, "retry"
            else
                A.status = "ready"
                self:Hide()
            end
            changed()
            return
        end
        if not apply(job) then retry = true end
        head = head + 1
        if debugprofilestop() - start >= 2 then break end
    end
end)

-- 旧版で明示的に無効にしたランクと、変更済み音声の保存先を引き継ぐ。
local function migrateGroup(spells, effect)
    local key, ids = effect[1], effect[4]
    local enabled, source = true, nil
    for _, id in ipairs(ids) do
        local old = spells[id]
        if old then
            if old.enabled == false then enabled = false end
            if not source and old.voice ~= key then source = id end
        end
    end
    source = source or ids[1]
    local old = spells[source] or {}
    return {enabled = enabled, voice = old.voice or key, packID = source, zhCN = old.zhCN, enUS = old.enUS}
end

local function init()
    if type(ForeverDispelVoiceDB) ~= "table" then ForeverDispelVoiceDB = {} end
    local db = ForeverDispelVoiceDB
    for _, key in ipairs({"enabled", "self", "party", "raid", "numbers"}) do
        if type(db[key]) ~= "boolean" then db[key] = true end
    end
    if type(db.spells) ~= "table" then db.spells = {} end
    for id, entry in pairs(db.spells) do
        if type(id) ~= "number" or id < 1 or id > 2147483647 or id ~= math.floor(id) or type(entry) ~= "table" then
            db.spells[id] = nil
        elseif not A.byVoice[entry.voice] and entry.voice ~= "custom" then
            entry.voice = A.defaults[id] or "custom"
        end
    end
    if type(db.groups) ~= "table" then db.groups = {} end
    for _, effect in ipairs(A.voices) do
        local key, ids = effect[1], effect[4]
        local entry = db.groups[key]
        if type(entry) ~= "table" then
            entry = migrateGroup(db.spells, effect)
            db.groups[key] = entry
        end
        if type(entry.enabled) ~= "boolean" then entry.enabled = true end
        if not A.byVoice[entry.voice] and entry.voice ~= "custom" then entry.voice = key end
        if A.defaults[entry.packID] ~= key then entry.packID = ids[1] end
        for _, id in ipairs(ids) do db.spells[id] = nil end
    end
    if db.voiceLocale ~= "zhCN" and db.voiceLocale ~= "enUS" then db.voiceLocale = nil end
    if type(db.minimap) ~= "table" then db.minimap = {} end
    db.minimap.hide = db.minimap.hide == true
    if type(db.minimap.minimapPos) ~= "number" then db.minimap.minimapPos = nil end
    A.db = db
end

frame:SetScript("OnEvent", function(_, event, arg, state)
    if event == "ADDON_LOADED" then
        if arg == addon then
            init()
            A.registerSettings()
            A.registerMinimap()
        end
        return
    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" and watched[arg] then
        restrictions[arg] = state ~= Enum.AddOnRestrictionState.Inactive or nil
    elseif event == "PLAYER_ENTERING_WORLD" then
        restrictions = {}
    elseif event == "PLAYER_LOGOUT" then
        if A.db and safe() then
            for _, reg in pairs(active) do pcall(C_UnitAuras.RemoveAuraSound, reg.handle) end
        end
        return
    end
    if A.db then A.update() end
end)
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT", "ADDON_RESTRICTION_STATE_CHANGED"}) do
    frame:RegisterEvent(event)
end
