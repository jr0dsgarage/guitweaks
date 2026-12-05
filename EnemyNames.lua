---@diagnostic disable: undefined-global
-- Garage UI Tweaks - Enemy Names
-- Colors the names on hostile and neutral nameplates. Blizzard only colors nameplate names
-- by reaction in the Legacy nameplate style; every other style shows them white.
--
-- A neutral unit that's fighting you counts as hostile, which is Blizzard's own rule.
-- Blizzard redraws the name whenever that changes, so the color follows it.
local addonName, addon = ...

-- Blizzard's color underneath each name we've recolored, by name font string. A name is in
-- here only while it shows our color, so turning the tweak off can put Blizzard's back.
local blizzardColors = setmetatable({}, { __mode = "k" })
local hooked = false

local function IsEnabled()
    return addon.db.nameplateHostileNamesEnabled or addon.db.nameplateNeutralNamesEnabled
end

local function IsFightingPlayer(unit)
    local _, threatStatus = UnitDetailedThreatSituation("player", unit)
    -- A secret value still means there is a status, so the unit is on your threat list
    if addon.IsSecret(threatStatus) then
        return true
    end
    return threatStatus ~= nil
end

-- The color to show, or nil to keep Blizzard's
local function GetNameColor(frame, unit)
    local db = addon.db

    -- Leave the names Blizzard has its own reason to color: the mouseover highlight, and grey
    -- for mobs someone else has tagged and dead mobs
    local options = frame.optionTable
    if options and options.nameMouseoverColor and UnitIsUnit(frame.displayedUnit or unit, "mouseover") then
        return nil
    end
    if CompactUnitFrame_IsTapDenied(frame) or (UnitIsDead(unit) and not UnitIsPlayer(unit)) then
        return nil
    end

    local reaction = UnitReaction(unit, "player")
    if addon.IsSecret(reaction) or not reaction or reaction > 4 then
        return nil
    end

    local hostile = reaction < 4 or IsFightingPlayer(frame.displayedUnit or unit)
    if hostile and db.nameplateHostileNamesEnabled then
        return db.nameplateHostileNameColor
    end
    if reaction == 4 and db.nameplateNeutralNamesEnabled then
        return db.nameplateNeutralNameColor
    end
    return nil
end

-- Runs after Blizzard's CompactUnitFrame_UpdateName, which has just set the name's color
local function ColorName(frame)
    if not IsEnabled() or not frame or frame:IsForbidden() then
        return
    end

    local unit = frame.unit
    local name = frame.name
    if type(unit) ~= "string" or not unit:match("^nameplate%d+$") or not name then
        return
    end

    -- Blizzard set no color on a name it hid, so what's there now may be ours
    if not name:IsShown() then
        return
    end

    local color = GetNameColor(frame, unit)
    if color then
        blizzardColors[name] = { name:GetVertexColor() }
        name:SetVertexColor(color.r, color.g, color.b, color.a or 1)
    else
        blizzardColors[name] = nil
    end
end

function addon:UpdateEnemyNames()
    -- Back to Blizzard's colors first, so every name is recolored from them
    for name, color in pairs(blizzardColors) do
        name:SetVertexColor(color[1], color[2], color[3], color[4])
    end
    wipe(blizzardColors)

    if not IsEnabled() then
        return
    end

    if not hooked then
        hooksecurefunc("CompactUnitFrame_UpdateName", ColorName)
        hooked = true
    end

    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        ColorName(plate.UnitFrame)
    end
end
