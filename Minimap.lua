local addon, A = ...
local icons = LibStub("LibDBIcon-1.0")

function A.setMinimapShown(shown)
    A.db.minimap.hide = not shown
    if shown then icons:Show(addon) else icons:Hide(addon) end
    if A.refreshView then A.refreshView() end
end

function A.registerMinimap()
    local broker = LibStub("LibDataBroker-1.1"):NewDataObject(addon, {
        type = "launcher",
        label = "Forever Dispel Voice",
        icon = "Interface\\Icons\\Spell_Holy_DispelMagic",
        OnClick = function(_, button)
            if button == "LeftButton" then
                A.toggleOptions()
            elseif button == "RightButton" then
                A.db.enabled = not A.db.enabled
                A.update()
                if A.refreshView then A.refreshView() end
            end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine("Forever Dispel Voice")
            tooltip:AddLine(A.db.enabled and A.say("已启用", "Enabled") or A.say("已停用", "Disabled"))
            if A.status == "locked" or InCombatLockdown() then
                tooltip:AddLine(A.say("受限中，注册更新已延后", "Restricted. Registration changes are pending."))
            end
            tooltip:AddLine(A.say("左键打开或关闭设置", "Left-click to toggle settings"))
            tooltip:AddLine(A.say("右键启用或停用", "Right-click to enable or disable"))
            tooltip:AddLine(A.say("拖动可调整位置", "Drag to move"))
        end,
    })
    icons:Register(addon, broker, A.db.minimap)
end
