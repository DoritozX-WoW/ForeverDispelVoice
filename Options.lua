local _, A = ...
local t = A.say
local panel, refresh
local selected, offset, preview = 118, 0, false
local sample = "self"

local function sortedIDs(query)
    local ids = {}
    for id in pairs(A.db.spells) do
        local info = query ~= "" and C_Spell.GetSpellInfo(id)
        local name = info and info.name or ""
        if query == "" or tostring(id):find(query, 1, true) or name:lower():find(query, 1, true) then
            ids[#ids + 1] = id
        end
    end
    table.sort(ids)
    return ids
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
    local searchLabel = label(panel, 18, 99, 110)
    searchLabel:SetText(t("名称 / SpellID", "Name / SpellID"))
    local search = field(panel, 136, 92, 384, 80)
    local viewport = CreateFrame("Frame", nil, panel)
    viewport:SetSize(504, 175)
    viewport:SetPoint("TOPLEFT", 18, -125)
    viewport:EnableMouseWheel(true)
    local rows = {}
    local function scroll(delta)
        offset = offset - delta
        refresh()
    end
    viewport:SetScript("OnMouseWheel", function(_, delta) scroll(delta) end)
    local message = label(panel, 18, 528, 506, "GameFontNormalSmall")
    local notice = ""
    local function play()
        local path = A.path(selected, A.db.spells[selected], A.db.numbers and sample or "plain")
        local ok = path and PlaySoundFile(path, "Master")
        notice = ok and "" or t("试听失败，请检查音频目录与声音设置。", "Preview failed. Check the voice files and sound settings.")
        message:SetText(notice)
    end
    for i = 1, 7 do
        local row = CreateFrame("Button", nil, viewport)
        row:SetSize(500, 24)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * 25)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.check = check(row, 0, 0, "", function(on)
            A.db.spells[row.id].enabled = on
            A.update()
        end)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("TOPLEFT", 31, -2)
        row.name = label(row, 59, 4, 433)
        row:SetScript("OnClick", function()
            if preview then
                sample = row.member.clip
                play()
            else
                selected = row.id
                notice = ""
            end
            refresh()
        end)
        rows[i] = row
    end
    local prev = button(panel, 18, 305, 32, "▲", function() scroll(1) end)
    local count = label(panel, 58, 311, 108)
    local following = button(panel, 168, 305, 32, "▼", function() scroll(-1) end)
    local addID = field(panel, 221, 305, 89, 10)
    addID:SetNumeric(true)
    local function add()
        local id = tonumber(addID:GetText())
        local info = id and id >= 1 and id <= 2147483647 and C_Spell.GetSpellInfo(id)
        if not info then
            notice = t("客户端无法识别这个 SpellID。", "The client does not recognize this SpellID.")
        else
            if not A.db.spells[id] then A.db.spells[id] = {enabled = false, voice = "custom"} end
            selected, preview, notice = id, false, ""
            search:SetText("")
            for i, value in ipairs(sortedIDs("")) do
                if value == id then offset = i - 1 break end
            end
            addID:SetText("")
            addID:ClearFocus()
            A.update()
        end
        refresh()
    end
    addID:SetScript("OnEnterPressed", add)
    local addButton = button(panel, 318, 305, 105, t("添加 SpellID", "Add SpellID"), add)
    local del = button(panel, 427, 305, 95, t("删除", "Delete"), function()
        if A.defaults[selected] then return end
        A.db.spells[selected], selected, notice = nil, 118, ""
        A.update()
        refresh()
    end)
    local title = label(panel, 18, 348, 504, "GameFontNormal")
    local function dropdown(x, y, width, items, get, set)
        local box = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
        box:SetPoint("TOPLEFT", x, -y)
        box:SetWidth(width)
        box:SetupMenu(function(_, root)
            for _, item in ipairs(items) do
                root:CreateRadio(item[2], function(value) return get() == value end, set, item[1])
            end
        end)
        return box
    end
    local banks = {}
    for _, bank in ipairs(A.voices) do banks[#banks + 1] = {bank[1], t(bank[2], bank[3])} end
    banks[#banks + 1] = {"custom", t("自定义", "Custom")}
    local voice = dropdown(18, 372, 318, banks, function() return A.db.spells[selected].voice end, function(key)
        A.db.spells[selected].voice, notice = key, ""
        A.update()
        refresh()
    end)
    button(panel, 354, 372, 168, t("试听", "Preview voice"), play)
    local phrase = field(panel, 24, 410, 314, 80)
    local savedFor, savedLang
    local save = button(panel, 354, 410, 168, t("使用自定义语音", "Use custom phrase"), function()
        local text = phrase:GetText():match("^%s*(.-)%s*$")
        if text == "" then return end
        local entry = A.db.spells[selected]
        entry.voice, entry[A.voiceLocale()] = "custom", text
        phrase:ClearFocus()
        notice = t("请安装该文本对应的 OGG，详见 README。", "Install the matching OGG pack. See README.")
        A.update()
        refresh()
    end)
    phrase:SetScript("OnEnterPressed", function() save:Click() end)
    label(panel, 18, 456, 100):SetText(t("语音语言", "Voice language"))
    local language = dropdown(124, 446, 208, {
        {"auto", t("跟随客户端", "Client language")}, {"zhCN", "中文"}, {"enUS", "English"},
    }, function() return A.db.voiceLocale or "auto" end, function(lang)
        A.db.voiceLocale = lang ~= "auto" and lang or nil
        A.update()
        refresh()
    end)
    local icon = check(panel, 354, 448, t("小地图图标", "Minimap icon"), A.setMinimapShown)
    local hint = label(panel, 18, 493, 500, "GameFontHighlightSmall")
    refresh = function()
        for key, widget in pairs(flags) do widget:SetChecked(A.db[key]) end
        local locked = A.status == "locked" or InCombatLockdown()
        local statuses = {ready = t("注册完成", "Ready"), retry = t("等待重试", "Waiting to retry"),
            working = t("正在注册", "Registering")}
        status:SetText(locked and t("已锁定，位置可能过期", "Locked. Positions may be stale.") or statuses[A.status] or "…")
        mode:SetText(preview and t("返回法术", "Back to spells") or t("队伍位置预览", "Roster preview"))
        searchLabel:SetShown(not preview)
        search:SetShown(not preview)
        local items = preview and A.roster or sortedIDs(search:GetText():lower())
        offset = math.max(0, math.min(offset, #items - #rows))
        count:SetText(#items == 0 and "0" or ("%d–%d / %d"):format(offset + 1, math.min(offset + #rows, #items), #items))
        prev:SetEnabled(offset > 0)
        following:SetEnabled(offset + #rows < #items)
        for i, row in ipairs(rows) do
            local value = items[offset + i]
            row:SetShown(value ~= nil)
            if value then
                row.check:SetShown(not preview)
                row.icon:SetShown(not preview)
                if preview then
                    row.member = value
                    local pos = A.position(value)
                    if value.group and value.token == "player" then pos = pos .. (" (G%d/%d)"):format(value.group, value.slot) end
                    row.name:SetText(pos .. "   " .. value.name .. "   [" .. value.token .. "]")
                else
                    row.id = value
                    local info = C_Spell.GetSpellInfo(value)
                    row.check:SetChecked(A.db.spells[value].enabled)
                    row.icon:SetTexture(info and info.iconID or 134400)
                    row.name:SetText((info and info.name or "?") .. "   " .. value)
                end
                local marked = preview and sample == value.clip or not preview and selected == value
                row.name:SetTextColor(1, marked and 0.82 or 1, marked and 0.2 or 1)
            end
        end
        for _, w in ipairs({addID, addButton, del}) do w:SetShown(not preview) end
        del:SetEnabled(not A.defaults[selected])
        local entry = A.db.spells[selected]
        local info = C_Spell.GetSpellInfo(selected)
        title:SetText((info and info.name or "?") .. "   " .. selected)
        voice:GenerateMenu()
        language:GenerateMenu()
        icon:SetChecked(not A.db.minimap.hide)
        if savedFor ~= selected or savedLang ~= A.voiceLocale() then
            phrase:SetText(type(entry[A.voiceLocale()]) == "string" and entry[A.voiceLocale()] or "")
            savedFor, savedLang = selected, A.voiceLocale()
        end
        hint:SetText(preview and t("点击成员试听该位置。显示最近一次可读取的名单。", "Click a member to hear their position. Showing the last available roster.")
            or t("选择法术后可更改语音。自定义文本需配套 OGG。", "Select a spell to change its voice. Custom phrases require matching OGG files."))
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
