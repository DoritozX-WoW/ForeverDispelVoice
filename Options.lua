local _, A = ...
local t = A.say
local panel, refresh
local selected, page, preview = 118, 1, false
local sample = "self"

local function sortedIDs()
    local ids = {}
    for id in pairs(A.db.spells) do ids[#ids + 1] = id end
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
    b.Text:SetText(caption)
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
    panel:SetSize(540, 487)
    panel:SetPoint("CENTER")
    panel:EnableMouse(true)
    panel.TitleText:SetText("Forever Dispel Voice")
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
        preview, page = not preview, 1
        refresh()
    end)
    local rows = {}
    local message = label(panel, 18, 456, 506, "GameFontNormalSmall")
    local notice = ""
    local function play()
        local path = A.path(selected, A.db.spells[selected], A.db.numbers and sample or "plain")
        local ok = path and PlaySoundFile(path, "Master")
        notice = ok and "" or t("试听失败，请检查音频目录与声音设置。", "Preview failed. Check the voice files and sound settings.")
        message:SetText(notice)
    end
    for i = 1, 7 do
        local row = CreateFrame("Button", nil, panel)
        row:SetSize(500, 24)
        row:SetPoint("TOPLEFT", 18, -92 - (i - 1) * 25)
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
    local prev = button(panel, 18, 272, 52, "<", function() page = page - 1 refresh() end)
    local count = label(panel, 84, 278, 60)
    local following = button(panel, 145, 272, 52, ">", function() page = page + 1 refresh() end)
    local addID = field(panel, 221, 272, 89, 10)
    addID:SetNumeric(true)
    local function add()
        local id = tonumber(addID:GetText())
        local info = id and id >= 1 and id <= 2147483647 and C_Spell.GetSpellInfo(id)
        if not info then
            notice = t("客户端无法识别这个 SpellID。", "The client does not recognize this SpellID.")
        else
            if not A.db.spells[id] then A.db.spells[id] = {enabled = false, voice = "custom"} end
            selected, preview, notice = id, false, ""
            for i, value in ipairs(sortedIDs()) do
                if value == id then page = math.ceil(i / #rows) break end
            end
            addID:SetText("")
            addID:ClearFocus()
            A.update()
        end
        refresh()
    end
    addID:SetScript("OnEnterPressed", add)
    local addButton = button(panel, 318, 272, 105, t("添加 SpellID", "Add SpellID"), add)
    local del = button(panel, 427, 272, 95, t("删除", "Delete"), function()
        if A.defaults[selected] then return end
        A.db.spells[selected], selected, notice = nil, 118, ""
        A.update()
        refresh()
    end)
    local title = label(panel, 18, 314, 504, "GameFontNormal")
    local voice = button(panel, 18, 338, 319, "", function()
        local entry = A.db.spells[selected]
        local nextKey = A.voices[1][1]
        for i, item in ipairs(A.voices) do
            if item[1] == entry.voice then nextKey = A.voices[i + 1] and A.voices[i + 1][1] or "custom" break end
        end
        entry.voice, notice = nextKey, ""
        A.update()
        refresh()
    end)
    button(panel, 354, 338, 168, t("试听", "Preview voice"), play)
    local phrase = field(panel, 24, 378, 314, 80)
    local savedFor
    local save = button(panel, 354, 378, 168, t("使用自定义语音", "Use custom phrase"), function()
        local text = phrase:GetText():match("^%s*(.-)%s*$")
        if text == "" then return end
        local entry = A.db.spells[selected]
        entry.voice, entry[A.locale] = "custom", text
        phrase:ClearFocus()
        notice = t("请安装该文本对应的 OGG，详见 README。", "Install the matching OGG pack. See README.")
        A.update()
        refresh()
    end)
    phrase:SetScript("OnEnterPressed", function() save:Click() end)
    local hint = label(panel, 18, 415, 500, "GameFontHighlightSmall")
    refresh = function()
        for key, widget in pairs(flags) do widget:SetChecked(A.db[key]) end
        local locked = A.status == "locked" or InCombatLockdown()
        local statuses = {ready = t("注册完成", "Ready"), retry = t("等待重试", "Waiting to retry"),
            working = t("正在注册", "Registering")}
        status:SetText(locked and t("已锁定，位置可能过期", "Locked. Positions may be stale.") or statuses[A.status] or "…")
        mode:SetText(preview and t("返回法术", "Back to spells") or t("队伍位置预览", "Roster preview"))
        local items = preview and A.roster or sortedIDs()
        local pages = math.max(1, math.ceil(#items / #rows))
        page = math.max(1, math.min(page, pages))
        count:SetText(page .. " / " .. pages)
        prev:SetEnabled(page > 1)
        following:SetEnabled(page < pages)
        for i, row in ipairs(rows) do
            local value = items[(page - 1) * #rows + i]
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
        local bank = A.byVoice[entry.voice]
        voice:SetText(t("语音", "Voice") .. "   " .. (bank and t(bank[2], bank[3]) or t("自定义", "Custom")) .. "   >")
        if savedFor ~= selected then
            phrase:SetText(type(entry[A.locale]) == "string" and entry[A.locale] or "")
            savedFor = selected
        end
        hint:SetText(preview and t("点击成员试听该位置。显示最近一次可读取的名单。", "Click a member to hear their position. Showing the last available roster.")
            or t("点击语音切换音库。自定义文本需配套离线生成的 OGG。", "Click Voice to cycle packs. Custom text requires matching offline OGG files."))
        message:SetText(notice)
    end
    A.refreshView = function() if panel:IsShown() then refresh() end end
end

SLASH_FOREVERDISPELVOICE1 = "/fdv"
SlashCmdList.FOREVERDISPELVOICE = function()
    if not A.db then return end
    if not panel then build() end
    panel:Show()
    refresh()
end
