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
function W:SetText(s) self.text = s end
function W:GetText() return self.text end
function W:GetName() return self.name end
function W:SetEnabled(v) self.enabled = v end
function W:SetChecked(v) self.checked = v end
function W:GetChecked() return self.checked end
function W:SetShown(v) self.visible = v end
function W:Click() if self.enabled ~= false then self.scripts.OnClick(self) end end
for _, method in ipairs({"SetFrameStrata","SetSize","SetPoint","EnableMouse","RegisterEvent","SetWidth","SetJustifyH",
    "SetMaxLetters","SetAutoFocus","SetHighlightTexture","SetNumeric","SetTexture","SetTextColor","ClearFocus"}) do
    W[method] = function() end
end
local function widget(kind, parent)
    local w = setmetatable({kind = kind, parent = parent, text = "", scripts = {}, visible = true}, {__index=W})
    widgets[#widgets+1] = w
    return w
end
function W:CreateFontString() return widget("FontString", self) end
function W:CreateTexture() return widget("Texture", self) end
function CreateFrame(kind, key, parent, template)
    local f = widget(kind, parent)
    f.name = key
    if template == "UICheckButtonTemplate" then f.Text = f:CreateFontString() end
    if template == "BasicFrameTemplateWithInset" then f.TitleText = f:CreateFontString() end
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
for _, file in ipairs({"Catalog.lua","Core.lua","Options.lua"}) do assert(loadfile(file))(name,A) end
local f = frames[1]
local function event(key, ...) f.scripts.OnEvent(f,key,...) end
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
event("ADDON_LOADED",name)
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
A.db.spells[118].enabled = false
tick()
assert(calls == before)
restrict, announced = 2, false
tick()
assert(calls == before)
restrict = 0
event("ADDON_RESTRICTION_STATE_CHANGED",3,0)
drain()
assert(not registered["raid18:118"] and registered["raid18:12824"])
A.db.numbers, refusedRemove = false, "player:12824"
A.update()
for _ = 1,200 do tick() end
ends("player:12824","self.ogg")
refusedRemove = nil
drain()
ends("player:12824","plain.ogg")
refusedAdd = "player:118"
A.db.spells[118].enabled = true
A.db.spells[118].voice = "nova"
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
local input = find("EditBox")
input:SetText("12345")
find("Button",A.say("添加 SpellID","Add SpellID")):Click()
assert(A.db.spells[12345] and not A.db.spells[12345].enabled)
local custom = A.say("额外控制","Custom silence")
for _, w in ipairs(widgets) do if w.kind == "EditBox" and w ~= input then w:SetText(custom) end end
find("Button",A.say("使用自定义语音","Use custom phrase")):Click()
assert(A.db.spells[12345][lang] == custom)
find("Button",A.say("试听","Preview voice")):Click()
assert(lastPlay:find(A.customKey(12345,custom),1,true))
find("Button",A.say("删除","Delete")):Click()
assert(not A.db.spells[12345])
A.db.enabled = true
A.update()
drain()
event("PLAYER_LOGOUT")
assert(count(handles) == 0)
print(lang, spells .. " IDs, 1520 raid registrations, combat swap, restrictions, retry, cleanup and UI passed")
