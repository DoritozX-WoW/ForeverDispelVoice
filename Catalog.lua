local _, A = ...
A.locale = GetLocale() == "zhCN" and "zhCN" or "enUS"
A.voices = {
    {"sheep", "羊", "Sheep", {118, 12824, 12825, 12826, 28271, 28272, 434754}},
    {"fear", "恐惧", "Fear", {5782, 6213, 6215}},
    {"nova", "冰环", "Frost nova", {122, 865, 6131, 10230}},
    {"silence", "沉默", "Silence", {15487, 18469, 18498, 1329552}},
    {"hammer", "制裁", "Hammer of justice", {853, 5588, 5589, 10308}},
    {"control", "精神控制", "Mind control", {605, 10911, 10912}},
    {"repent", "忏悔", "Repentance", {20066}},
    {"roots", "缠绕", "Roots", {339, 1062, 5195, 5196, 9852, 9853, 19975, 19974, 19973, 19972, 19971, 19970}},
}
A.defaults = {}
A.byVoice = {}
for _, voice in ipairs(A.voices) do
    A.byVoice[voice[1]] = voice
    for _, id in ipairs(voice[4]) do A.defaults[id] = voice[1] end
end

function A.say(zh, en)
    return A.locale == "zhCN" and zh or en
end

-- UTF-8 のバイト列を使い、生成ツールと同じフォルダー名を求める。
function A.customKey(id, text)
    local value = 0
    for i = 1, #text do value = (value * 31 + text:byte(i)) % 2147483647 end
    return ("custom-%d-%08x"):format(id, value)
end
