local name, A = "ForeverDispelVoice", {}
local lang = arg[1] or "zhCN"
function GetLocale() return lang end
Enum = {AddOnRestrictionType = {Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3},
    AddOnRestrictionState = {Inactive = 0}, UnitAuraSoundTrigger = {Added = 0}}
local combat, restrict, announced = false, 0, false
local group, party, selfIndex = {}, 0, 1
local handles, registered, serial, calls, refusedAdd, refusedRemove = {}, {}, 0, 0
local frames, widgets = {}, {}
local W = {}
function W:SetScript(k, fn) self.scripts[k] = fn end
function W:Show() self.visible = true end
function W:Hide() self.visible = false end
function W:IsShown() return self.visible end
function W:SetText(s)
    self.text = s
    if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function W:GetText() return self.text end
function W:GetName() return self.name end
function W:SetEnabled(v) self.enabled = v end
function W:SetChecked(v) self.checked = v end
function W:GetChecked() return self.checked end
function W:SetShown(v) self.visible = v end
function W:Click() if self.enabled ~= false then self.scripts.OnClick(self) end end
for _, method in ipairs({"SetFrameStrata","SetSize","SetPoint","EnableMouse","RegisterEvent","SetWidth","SetJustifyH",
    "EnableMouseWheel","SetFixedFrameStrata","SetFrameLevel","SetFixedFrameLevel","RegisterForClicks","RegisterForDrag",
    "ClearAllPoints","SetOrder","SetDuration","SetFromAlpha","SetToAlpha","SetStartDelay","SetToFinalAlpha",
    "SetTexCoord","SetVertexColor","LockHighlight","UnlockHighlight","HookScript","SetMaxLetters","SetAutoFocus","SetHighlightTexture","SetNumeric","SetTexture","SetTextColor","ClearFocus"}) do
    W[method] = function() end
end
function W:RegisterEvent(key)
    self.events = self.events or {}
    self.events[key] = true
end
local function widget(kind, parent)
    local w = setmetatable({kind = kind, parent = parent, text = "", scripts = {}, visible = true}, {__index=W})
    widgets[#widgets+1] = w
    return w
end
function W:CreateFontString() return widget("FontString", self) end
function W:GetVertexColor() return 1,1,1 end
function W:GetParent() return self.parent end
function W:GetEffectiveScale() return 1 end
function W:GetCenter() return 0,0 end
function W:GetWidth() return 140 end
function W:GetHeight() return 140 end
function W:CreateAnimationGroup() return widget("AnimationGroup",self) end
function W:CreateAnimation() return widget("Animation",self) end
function W:SetupMenu(generator) self.generator = generator self:GenerateMenu() end
function W:IsMenuOpen() return false end
function W:GenerateMenu()
    local items = {}
    self.generator(self, {CreateRadio = function(_, text, checked, set, key)
        items[key] = {checked = checked(key), choose = function() set(key) end}
    end})
    self.items = items
end
function W:CreateTexture() return widget("Texture", self) end
function CreateFrame(kind, key, parent, template)
    local f = widget(kind, parent)
    f.name = key
    if lang == "enUS" and template == "UICheckButtonTemplate" then f.Text = f:CreateFontString() end
    if lang == "enUS" and template == "BasicFrameTemplateWithInset" then f.TitleText = f:CreateFontString() end
    frames[#frames+1] = f
    return f
end
function InCombatLockdown() return combat end
C_RestrictedActions = {GetAddOnRestrictionState = function(k) return k == 3 and restrict or 0 end}
C_Secrets = {ShouldAurasBeSecret = function() return false end}
function debugprofilestop() return 0 end
function issecretvalue() return false end
local function legal() assert(not combat and restrict == 0 and not announced, "restricted API") end
function IsInRaid() legal() return #group > 0 end
function GetNumGroupMembers() legal() return #group end
function GetNumSubgroupMembers() legal() return party end
function GetRaidRosterInfo(i) legal() return "member" .. i, 0, group[i] end
function UnitName(u) legal() return u end
function UnitExists(u) legal() return true end
function UnitIsUnit(a,b) legal() return a == "raid" .. selfIndex and b == "player" end
C_UnitAuras = {}
function C_UnitAuras.AddAuraSound(trigger, sound)
    legal()
    calls = calls + 1
    local key = sound.unitToken .. ":" .. sound.spellID
    assert(trigger == 0 and not registered[key] and sound.outputChannel == "Master")
    if refusedAdd == key then return nil end
    serial = serial + 1
    handles[serial], registered[key] = key, sound.soundFileName
    return serial
end
function C_UnitAuras.RemoveAuraSound(h)
    legal()
    calls = calls + 1
    local key = assert(handles[h])
    if key == refusedRemove then error("busy") end
    handles[h], registered[key] = nil, nil
end
local function count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end
local lastPlay
function PlaySoundFile(s) lastPlay = s return true end
C_Spell = {GetSpellInfo = function(id) if id > 0 then return {name = "Spell " .. id, iconID = 1} end end}
SlashCmdList, UISpecialFrames, UIParent = {}, {}, {}
strmatch = string.match
Minimap = widget("Minimap",UIParent)
function GetCursorPosition() return 0,50 end
function securecallfunction(fn, ...) return fn(...) end
local category
Settings = {
    RegisterCanvasLayoutCategory = function(frame, title) return {panel=frame, title=title} end,
    RegisterAddOnCategory = function(c) category = c end,
}
local f
for line in io.lines("ForeverDispelVoice_Forever.toc") do
    local file = line:match("^(.-%.lua)%s*$")
    if file then
        assert(loadfile((file:gsub("\\","/"))))(name,A)
        if file == "Core.lua" then f = frames[#frames] end
    end
end
local function event(key, ...)
    for _, frame in ipairs(frames) do
        if frame.events and frame.events[key] and frame.scripts.OnEvent then
            frame.scripts.OnEvent(frame,key,...)
        end
    end
end
local function tick(elapsed)
    local before = calls
    if f:IsShown() then f.scripts.OnUpdate(f,elapsed or 1) end
    assert(calls-before <= 20, "batch limit")
end
local function drain()
    for _ = 1, 1000 do
        if not f:IsShown() then return end
        tick()
    end
    error("did not converge")
end
local function ends(key, suffix)
    local s = assert(registered[key], key)
    assert(s:sub(-#suffix) == suffix, s)
end
-- 旧版データは同じテーブルのまま引き継ぐ。
local legacy = {enabled=false, numbers=false, minimap={hide=true,minimapPos=75}, voiceLocale="enUS", spells={
    [118]={enabled=true,voice="sheep"}, [12824]={enabled=true,voice="custom",zhCN="蛙",enUS="Frog"},
    [12825]={enabled=false,voice="fear"}, [865]={enabled=false,voice="nova"},
    [10230]={enabled=false,voice="nova"}, [12345]={enabled=true,voice="custom",zhCN="自定",enUS="Mine"}
}}
ForeverDispelVoiceDB = legacy
event("ADDON_LOADED",name)
assert(A.db == legacy and not A.db.enabled and not A.db.numbers)
local sheep = A.db.groups.sheep
assert(not sheep.enabled and sheep.voice == "custom" and sheep.packID == 12824)
assert(A.path(28271,sheep,"plain"):find(A.customKey(12824,"Frog"),1,true))
assert(not A.db.groups.nova.enabled and A.db.groups.nova.voice == "nova")
assert(A.db.groups.fear.enabled and A.db.groups.fear.voice == "fear")
assert(count(A.db.groups) == 8 and count(A.db.spells) == 1)
assert(A.db.spells[12345].enabled and A.db.spells[12345].zhCN == "自定" and A.db.spells[12345].enUS == "Mine")
assert(A.voiceLocale() == "enUS" and A.db.minimap.hide and A.db.minimap.minimapPos == 75)
-- 保存済みグループを再初期化しても、選択と音声フォルダーは変化しない。
local reload = {byVoice=A.byVoice, defaults=A.defaults, voices=A.voices,
    registerSettings=function() end, registerMinimap=function() end}
assert(loadfile("Core.lua"))(name,reload)
local worker = frames[#frames]
worker.scripts.OnEvent(worker,"ADDON_LOADED",name)
assert(reload.db.groups.sheep == sheep and not sheep.enabled and sheep.packID == 12824)
assert(reload.db.spells[12345].enUS == "Mine")
worker.events = {}
-- カタログ全件を同一ビルドの検証表と照合する。
local audited = {}
for line in io.lines("docs/spell-evidence.csv") do
    local bank, id = line:match("^1%.60%.1%.71139,(%w+),(%d+),")
    if id then
        id = tonumber(id)
        assert(not audited[id] and A.defaults[id] == bank)
        audited[id] = bank
    end
end
local seen = {}
for _, bank in ipairs(A.voices) do
    for _, id in ipairs(bank[4]) do
        assert(not seen[id] and audited[id] == bank[1])
        seen[id] = true
    end
end
assert(count(seen) == 38 and count(audited) == 38)
for _, id in ipairs({8122,8124,10888,10890}) do assert(not A.defaults[id]) end
A.db.voiceLocale = nil
assert(category.title == "Forever Dispel Voice")
local icon = assert(LibStub("LibDBIcon-1.0"):GetMinimapButton(name))
assert(icon:GetParent() == Minimap and icon.db == A.db.minimap)
icon.scripts.OnDragStart(icon)
icon.scripts.OnUpdate(icon)
icon.scripts.OnDragStop(icon)
assert(A.db.minimap.minimapPos == 90)
A.setMinimapShown(false)
assert(A.db.minimap.hide and not icon:IsShown())
SlashCmdList.FOREVERDISPELVOICE("minimap")
assert(icon:IsShown() and not A.db.minimap.hide and A.db.minimap.minimapPos == 90)
local tooltip = {}
icon.dataObject.OnTooltipShow({AddLine=function(_, line) tooltip[#tooltip+1] = line end})
assert(tooltip[1] == "Forever Dispel Voice" and tooltip[2] == A.say("已停用","Disabled"))
icon.scripts.OnClick(icon,"RightButton")
assert(A.db.enabled)
A.db.numbers = true
sheep.enabled, sheep.voice = true, "sheep"
A.db.groups.nova.enabled = true
A.db.spells[12345] = nil
event("PLAYER_LOGIN")
drain()
local spells = count(A.defaults)
assert(spells == 38 and count(handles) == spells)
ends("player:118","self.ogg")
party = 4
event("GROUP_ROSTER_UPDATE")
drain()
assert(count(handles) == 5*spells)
ends("party4:605","control\\p4.ogg")
party, selfIndex = 0, 11
for i = 1,40 do group[i] = (i-1)%8+1 end
event("GROUP_ROSTER_UPDATE")
tick()
combat = true
event("PLAYER_REGEN_DISABLED")
local partial = count(handles)
tick()
assert(partial == count(handles))
combat = false
event("PLAYER_REGEN_ENABLED")
drain()
assert(count(handles) == 40*spells and not registered["raid11:118"])
ends("raid18:118","sheep\\g2s3.ogg")
ends("raid35:122","nova\\g3s5.ogg")
ends("raid4:5782","fear\\g4s1.ogg")
ends("player:15487","silence\\self.ogg")
local before = calls
combat = true
group[18], group[20] = group[20], group[18]
event("GROUP_ROSTER_UPDATE")
tick()
assert(calls == before and A.status == "locked")
ends("raid18:118","sheep\\g2s3.ogg")
combat = false
event("PLAYER_REGEN_ENABLED")
drain()
ends("raid18:118","sheep\\g4s3.ogg")
ends("raid20:118","sheep\\g2s3.ogg")
before = calls
event("GROUP_ROSTER_UPDATE")
drain()
assert(before == calls)
announced = true
event("ADDON_RESTRICTION_STATE_CHANGED",3,1)
sheep.enabled = false
tick()
assert(calls == before)
restrict, announced = 2, false
tick()
assert(calls == before)
restrict = 0
event("ADDON_RESTRICTION_STATE_CHANGED",3,0)
drain()
assert(not registered["raid18:118"] and not registered["raid18:12824"] and registered["raid18:122"])
A.db.numbers, refusedRemove = false, "player:122"
A.update()
for _ = 1,200 do tick() end
ends("player:122","self.ogg")
refusedRemove = nil
drain()
ends("player:122","plain.ogg")
refusedAdd = "player:118"
sheep.enabled = true
sheep.voice = "nova"
A.update()
for _ = 1,120 do tick() end
assert(not registered["player:118"])
ends("raid18:118","nova\\plain.ogg")
refusedAdd = nil
drain()
ends("player:118","nova\\plain.ogg")
A.db.self, A.db.raid = false, false
A.update()
drain()
assert(count(handles) == 0)
group, party, A.db.self, A.db.party = {}, 4, true, false
event("GROUP_ROSTER_UPDATE")
drain()
assert(count(handles) == spells)
A.db.enabled = false
A.update()
drain()
assert(count(handles) == 0)

-- 設定画面の通常の入口から追加・試聴・削除を行う。
SlashCmdList.FOREVERDISPELVOICE()
local function find(kind, caption)
    for _, w in ipairs(widgets) do
        if w.kind == kind and (not caption or w.text == caption) then return w end
    end
    error(caption or kind)
end
local open = find("Button",A.say("打开设置","Open settings"))
assert(open.parent == category.panel)
local panel = find("Frame")
for _, frame in ipairs(frames) do if frame.name == "ForeverDispelVoiceOptions" then panel = frame end end
icon.scripts.OnClick(icon,"LeftButton")
assert(not panel:IsShown())
open:Click()
assert(panel:IsShown())
local fields, menus, rows, viewport = {}, {}, {}
for _, w in ipairs(widgets) do
    if w.kind == "EditBox" then fields[#fields+1] = w end
    if w.kind == "DropdownButton" then menus[#menus+1] = w end
    if w.check then rows[#rows+1] = w end
    if w.scripts.OnMouseWheel then viewport = w end
end
local search, input, phrase = unpack(fields)
local language = menus[#menus]
assert(#rows == 8 and not input.parent:IsShown())
for i, bank in ipairs(A.voices) do
    local row = rows[i]
    assert(row.key == bank[1] and row:IsShown() and row.check:GetChecked() and row.voice.items.sheep)
    assert(not row.name:GetText():match("%d"))
end
search:SetText(A.say("冰环", "fRoSt"))
assert(rows[1].key == "nova" and not rows[2]:IsShown())
rows[1].voice.items.silence.choose()
assert(A.db.groups.nova.voice == "silence" and sheep.voice == "nova")
search:SetText("122")
assert(not rows[1]:IsShown())
search:SetText("")
local other = lang == "enUS" and "zhCN" or "enUS"
language.items[other].choose()
assert(A.voiceLocale() == other and A.locale == lang)
find("Button",A.say("试听","Preview voice")):Click()
assert(lastPlay:find(other,1,true))
combat = true
A.db.enabled = true
A.update()
tick()
assert(count(handles) == 0)
combat = false
event("PLAYER_REGEN_ENABLED")
drain()
ends("player:118",other .. "\\nova\\plain.ogg")
ends("player:12824",other .. "\\nova\\plain.ogg")
language.items.auto.choose()
drain()
ends("player:118",lang .. "\\nova\\plain.ogg")
assert(A.voiceLocale() == lang)
-- 設定の各行から切り替え、全員の全ランクだけが解除・再登録されることを調べる。
A.db.raid, selfIndex = true, 11
for i = 1,40 do group[i] = (i-1)%8+1 end
event("GROUP_ROSTER_UPDATE")
drain()
for _, row in ipairs(rows) do
    local ids = A.byVoice[row.key][4]
    before = calls
    row.check:SetChecked(false)
    row.check:Click()
    drain()
    assert(calls - before == 40 * #ids and count(handles) == 40 * (spells-#ids))
    for _, member in ipairs(A.roster) do
        for _, id in ipairs(ids) do assert(not registered[member.token .. ":" .. id]) end
    end
    row.check:SetChecked(true)
    row.check:Click()
    drain()
    assert(calls - before == 80 * #ids and count(handles) == 40*spells)
    row.play:Click()
    for _, member in ipairs(A.roster) do
        for _, id in ipairs(ids) do assert(registered[member.token .. ":" .. id] == lastPlay) end
    end
end
find("Button",A.say("队伍位置预览","Roster preview")):Click()
rows[1]:Click()
assert(lastPlay:find("plain.ogg",1,true))
find("Button",A.say("返回法术","Back to spells")):Click()
find("Button",A.say("高级设置","Advanced settings")):Click()
assert(input.parent:IsShown())
input:SetText("865")
find("Button",A.say("添加 SpellID","Add SpellID")):Click()
assert(not A.db.spells[865])
input:SetText("12345")
find("Button",A.say("添加 SpellID","Add SpellID")):Click()
assert(A.db.spells[12345] and not A.db.spells[12345].enabled)
local custom = A.say("额外控制","Custom silence")
phrase:SetText(custom)
find("Button",A.say("使用自定义语音","Use custom phrase")):Click()
assert(A.db.spells[12345][lang] == custom)
rows[8].play:Click()
assert(lastPlay:find(A.customKey(12345,custom),1,true))
language.items[other].choose()
assert(phrase:GetText() == "")
phrase:SetText("Alt")
find("Button",A.say("使用自定义语音","Use custom phrase")):Click()
rows[8].play:Click()
assert(lastPlay:find(other,1,true) and lastPlay:find(A.customKey(12345,"Alt"),1,true))
language.items.auto.choose()
assert(phrase:GetText() == custom)
rows[8].check:SetChecked(true)
rows[8].check:Click()
drain()
assert(registered["player:12345"]:find(A.customKey(12345,custom),1,true))
find("Button",A.say("收起高级设置","Hide advanced settings")):Click()
assert(not input.parent:IsShown() and rows[1].key == "sheep" and A.db.spells[12345].enabled)
find("Button",A.say("高级设置","Advanced settings")):Click()
search:SetText("12345")
assert(rows[1].key == 12345 and not rows[2]:IsShown())
rows[1]:Click()
find("Button",A.say("删除","Delete")):Click()
assert(not A.db.spells[12345])
A.db.enabled = true
A.update()
drain()
event("PLAYER_LOGOUT")
assert(count(handles) == 0)
print(lang, spells .. " IDs, 1520 raid registrations, combat swap, restrictions, retry, cleanup and UI passed")
