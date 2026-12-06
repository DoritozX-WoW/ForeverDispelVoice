local _, A = ...
local t = A.say
local panel, refresh
local selected, offset, preview, advanced = "sheep", 0, false, false
local sample = "self"

local function effectName(key)
    local bank = A.byVoice[key]
    if key == "sheep" then return t("变羊", "Polymorph") end
    if key == "roots" then return t("缠绕", "Entangling Roots") end
    return t(bank[2], bank[3])
end

local function entryFor(key)
    return A.db.groups[key] or A.db.spells[key]
end

local function rowName(key)
    if A.byVoice[key] then return effectName(key) end
    local info = C_Spell.GetSpellInfo(key)
    return (info and info.name or "?") .. "   " .. key
end

local function visibleKeys(query)
    local keys = {}
    for _, bank in ipairs(A.voices) do
        if effectName(bank[1]):lower():find(query, 1, true) or t(bank[2], bank[3]):lower():find(query, 1, true) then
            keys[#keys + 1] = bank[1]
        end
    end
    if advanced then
        local ids = {}
        for id in pairs(A.db.spells) do
            if rowName(id):lower():find(query, 1, true) then ids[#ids + 1] = id end
        end
        table.sort(ids)
        for _, id in ipairs(ids) do keys[#keys + 1] = id end
    end
    return keys
end

local function label(parent, x, y, width, font)
    local s = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    s:SetPoint("TOPLEFT", x, -y)
    s:SetWidth(width)
    s:SetJustifyH("LEFT")
    return s
end

local function button(parent, x, y, w, caption, callback)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, 24)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetText(caption)
    b:SetScript("OnClick", callback)
    return b
end

local function check(parent, x, y, caption, callback)
    local b = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(24, 24)
    local captionText = b.Text or b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    if not b.Text then captionText:SetPoint("LEFT", b, "RIGHT", 0, 0) end
    captionText:SetText(caption)
    b:SetScript("OnClick", function(self) callback(self:GetChecked() and true or false, self) end)
    return b
end

local function field(parent, x, y, width, limit)
    local b = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, 24)
    b:SetAutoFocus(false)
    b:SetMaxLetters(limit)
    b:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return b
end

local function build()
    panel = CreateFrame("Frame", "ForeverDispelVoiceOptions", UIParent, "BasicFrameTemplateWithInset")
    panel:SetFrameStrata("DIALOG")
    panel:SetSize(540, 556)
    panel:SetPoint("CENTER")
    panel:EnableMouse(true)
    panel:Hide()
    local heading = panel.TitleText or label(panel, 18, 4, 460, "GameFontNormal")
    heading:SetText("Forever Dispel Voice")
    table.insert(UISpecialFrames, panel:GetName())
    local flags = {}
    for i, v in ipairs({
        {"enabled", t("总开关", "Enabled")}, {"self", t("自己", "Self")}, {"party", t("小队", "Party")},
        {"raid", t("团队", "Raid")}, {"numbers", t("播报位置", "Speak position")},
    }) do
        local key = v[1]
        flags[key] = check(panel, 16 + (i - 1) * 98, 32, v[2], function(on)
            A.db[key] = on
            A.update()
        end)
    end
    local status = label(panel, 18, 70, 328)
    local mode = button(panel, 353, 62, 169, "", function()
        preview, offset = not preview, 0
        refresh()
    end)
    local searchLabel = label(panel, 18, 101, 115)
    local search = field(panel, 140, 94, 380, 80)
    local viewport = CreateFrame("Frame", nil, panel)
    viewport:SetSize(504, 240)
    viewport:SetPoint("TOPLEFT", 18, -128)
    viewport:EnableMouseWheel(true)
    local rows, notice = {}, ""
    local function scroll(delta)
        offset = offset - delta
        refresh()
    end
    viewport:SetScript("OnMouseWheel", function(_, delta) scroll(delta) end)
    local message = label(panel, 18, 439, 504, "GameFontNormalSmall")
    local function play(key)
        local entry = entryFor(key)
        local path = A.path(entry.packID or key, entry, A.db.numbers and sample or "plain")
        local ok = path and PlaySoundFile(path, "Master")
        notice = ok and "" or t("试听失败，请检查音频目录与声音设置。", "Preview failed. Check the voice files and sound settings.")
    end
    local function dropdown(parent, x, y, width, generator)
        local box = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
        box:SetPoint("TOPLEFT", x, -y)
        box:SetWidth(width)
        box:SetupMenu(generator)
        return box
    end
    for i = 1, 8 do
        local row = CreateFrame("Button", nil, viewport)
        row:SetSize(504, 29)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * 30)
        row.check = check(row, 0, 1, "", function(on)
            entryFor(row.key).enabled = on
            A.update()
        end)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("TOPLEFT", 31, -4)
        row.name = label(row, 59, 6, 146)
        row.voice = dropdown(row, 210, 1, 190, function(_, root)
            local key = row.key
            if not key then return end
            local entry = entryFor(key)
            local function addVoice(value, caption)
                root:CreateRadio(caption, function(v) return entry.voice == v end, function(v)
                    selected, entry.voice, notice = key, v, ""
                    A.update()
                    refresh()
                end, value)
            end
            for _, bank in ipairs(A.voices) do addVoice(bank[1], t(bank[2], bank[3])) end
            if advanced or entry.voice == "custom" then addVoice("custom", t("自定义", "Custom")) end
        end)
        row.play = button(row, 410, 1, 92, t("试听", "Preview voice"), function()
            selected = row.key
            play(selected)
            refresh()
        end)
        row:SetScript("OnClick", function()
            if preview then
                sample = row.member.clip
                play(selected)
            else
                selected, notice = row.key, ""
            end
            refresh()
        end)
        rows[i] = row
    end
    local prev = button(panel, 18, 372, 34, "▲", function() scroll(1) end)
    local count = label(panel, 58, 379, 92)
    local following = button(panel, 146, 372, 34, "▼", function() scroll(-1) end)
    local expand = button(panel, 310, 372, 212, "", function()
        advanced, offset, notice = not advanced, 0, ""
        if not advanced and type(selected) == "number" then selected = "sheep" end
        refresh()
    end)
    label(panel, 18, 410, 110):SetText(t("语音语言", "Voice language"))
    local language = dropdown(panel, 138, 401, 164, function(_, root)
        for _, item in ipairs({{"auto", t("跟随客户端", "Client language")}, {"zhCN", "中文"}, {"enUS", "English"}}) do
            root:CreateRadio(item[2], function(v) return (A.db.voiceLocale or "auto") == v end, function(v)
                A.db.voiceLocale = v ~= "auto" and v or nil
                A.update()
                refresh()
            end, item[1])
        end
    end)
    local icon = check(panel, 339, 401, t("小地图图标", "Minimap icon"), A.setMinimapShown)
    local extra = CreateFrame("Frame", nil, panel)
    extra:SetSize(504, 90)
    extra:SetPoint("TOPLEFT", 18, -462)
    local addID = field(extra, 6, 0, 103, 10)
    addID:SetNumeric(true)
    local function add()
        local id = tonumber(addID:GetText())
        if not id or id < 1 or id > 2147483647 or id ~= math.floor(id) or not C_Spell.GetSpellInfo(id) then
            notice = t("客户端无法识别这个 SpellID。", "The client does not recognize this SpellID.")
        elseif A.defaults[id] then
            notice = t("此法术已包含在效果组中：", "Already included in the effect group: ") .. effectName(A.defaults[id])
        else
            if not A.db.spells[id] then A.db.spells[id] = {enabled = false, voice = "custom"} end
            selected, notice = id, ""
            search:SetText("")
            for i, key in ipairs(visibleKeys("")) do
                if key == id then offset = i - 1 break end
            end
            addID:SetText("")
            addID:ClearFocus()
            A.update()
        end
        refresh()
    end
    addID:SetScript("OnEnterPressed", add)
    button(extra, 122, 0, 115, t("添加 SpellID", "Add SpellID"), add)
    local del = button(extra, 247, 0, 105, t("删除", "Delete"), function()
        if type(selected) ~= "number" then return end
        A.db.spells[selected], selected, notice = nil, "sheep", ""
        A.update()
        refresh()
    end)
    local title = label(extra, 2, 31, 500, "GameFontNormalSmall")
    local phrase = field(extra, 6, 52, 306, 80)
    local savedFor, savedLang
    local save = button(extra, 330, 52, 174, t("使用自定义语音", "Use custom phrase"), function()
        local text = phrase:GetText():match("^%s*(.-)%s*$")
        if text == "" then return end
        local entry = entryFor(selected)
        entry.voice, entry[A.voiceLocale()] = "custom", text
        phrase:ClearFocus()
        notice = t("请安装该文本对应的 OGG，详见 README。", "Install the matching OGG pack. See README.")
        A.update()
        refresh()
    end)
    phrase:SetScript("OnEnterPressed", function() save:Click() end)
    refresh = function()
        for key, widget in pairs(flags) do widget:SetChecked(A.db[key]) end
        local locked = A.status == "locked" or InCombatLockdown()
        local statuses = {ready = t("注册完成", "Ready"), retry = t("等待重试", "Waiting to retry"),
            working = t("正在注册", "Registering")}
        status:SetText(locked and t("已锁定，更改将在解除限制后生效", "Locked. Changes apply after restrictions end.") or statuses[A.status] or "…")
        mode:SetText(preview and t("返回法术", "Back to spells") or t("队伍位置预览", "Roster preview"))
        searchLabel:SetShown(not preview)
        search:SetShown(not preview)
        searchLabel:SetText(advanced and t("效果 / 自定义 ID", "Effect / custom ID") or t("技能效果", "Effect name"))
        local items = preview and A.roster or visibleKeys(search:GetText():lower())
        offset = math.max(0, math.min(offset, #items - #rows))
        count:SetText(#items == 0 and "0" or ("%d–%d / %d"):format(offset + 1, math.min(offset + #rows, #items), #items))
        prev:SetEnabled(offset > 0)
        following:SetEnabled(offset + #rows < #items)
        for i, row in ipairs(rows) do
            local value = items[offset + i]
            local key = not preview and value or nil
            if row.key ~= key and row.voice:IsMenuOpen() then row.voice:CloseMenu() end
            row.key = key
            row:SetShown(value ~= nil)
            if value then
                row.check:SetShown(not preview)
                row.icon:SetShown(not preview)
                row.voice:SetShown(not preview)
                row.play:SetShown(not preview)
                if preview then
                    row.member = value
                    local pos = A.position(value)
                    if value.group and value.token == "player" then pos = pos .. (" (G%d/%d)"):format(value.group, value.slot) end
                    row.name:SetWidth(440)
                    row.name:SetText(pos .. "   " .. value.name .. "   [" .. value.token .. "]")
                else
                    local entry = entryFor(key)
                    local id = A.byVoice[key] and A.byVoice[key][4][1] or key
                    local info = C_Spell.GetSpellInfo(id)
                    row.check:SetChecked(entry.enabled)
                    row.icon:SetTexture(info and info.iconID or 134400)
                    row.name:SetWidth(146)
                    row.name:SetText(rowName(key))
                    if row.menuKey ~= key or row.menuVoice ~= entry.voice or row.menuAdvanced ~= advanced then
                        row.voice:GenerateMenu()
                        row.menuKey, row.menuVoice, row.menuAdvanced = key, entry.voice, advanced
                    end
                end
                local marked = preview and sample == value.clip or selected == key
                row.name:SetTextColor(1, marked and 0.82 or 1, marked and 0.2 or 1)
            end
        end
        expand:SetShown(not preview)
        expand:SetText(advanced and t("收起高级设置", "Hide advanced settings") or t("高级设置", "Advanced settings"))
        extra:SetShown(advanced and not preview)
        panel:SetSize(540, advanced and not preview and 556 or 466)
        if advanced and not preview then
            local entry = entryFor(selected)
            local target = rowName(selected)
            if entry.packID then target = target .. " · " .. entry.packID end
            title:SetText(t("自定义语音", "Custom phrase") .. " · " .. target)
            del:SetEnabled(type(selected) == "number")
            if savedFor ~= selected or savedLang ~= A.voiceLocale() then
                phrase:SetText(entry[A.voiceLocale()] or "")
                savedFor, savedLang = selected, A.voiceLocale()
            end
        end
        language:GenerateMenu()
        icon:SetChecked(not A.db.minimap.hide)
        message:SetText(notice)
    end
    search:SetScript("OnTextChanged", function() offset = 0 refresh() end)
    A.refreshView = function() if panel:IsShown() then refresh() end end
end

function A.openOptions()
    if not A.db then return end
    if not panel then build() end
    panel:Show()
    refresh()
end

function A.toggleOptions()
    if panel and panel:IsShown() then panel:Hide() else A.openOptions() end
end

function A.registerSettings()
    local entry = CreateFrame("Frame")
    entry:Hide()
    label(entry, 16, 18, 450, "GameFontNormalLarge"):SetText("Forever Dispel Voice")
    button(entry, 16, 58, 200, t("打开设置", "Open settings"), function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        A.openOptions()
    end)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(entry, "Forever Dispel Voice"))
end

SLASH_FOREVERDISPELVOICE1 = "/fdv"
SlashCmdList.FOREVERDISPELVOICE = function(msg)
    if (msg or ""):lower():match("^%s*minimap%s*$") then
        if A.db then A.setMinimapShown(true) end
    else
        A.openOptions()
    end
end
