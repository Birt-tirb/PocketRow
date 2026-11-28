local _, ns = ...

local ROW_HEIGHT = 57
local SEARCH_ART_HEIGHT = 20
local SEARCH_LEFT_OVERHANG = 5
local SORT_HEIGHT = 26

local function addRule(row, label, left)
    local rule = row:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(0.64, 0.48, 0.24, 0.48)
    rule:SetHeight(1)
    if left then
        -- Start beyond the backpack portrait, which overlaps the title bar.
        rule:SetPoint("LEFT", row, "TOPLEFT", 36, -7)
        rule:SetPoint("RIGHT", label, "LEFT", -6, 0)
    else
        rule:SetPoint("LEFT", label, "RIGHT", 6, 0)
        rule:SetPoint("RIGHT", row, "TOPRIGHT", 0, -7)
    end
end

local function validPercent(value)
    return type(value) == "number" and value >= 75 and value <= 150 and value == math.floor(value)
end

function ns.AttachLayout(bag)
    local row = CreateFrame("Frame", nil, bag)
    row:SetPoint("TOPLEFT", bag, "TOPLEFT", 9, -27)
    row:SetPoint("TOPRIGHT", bag, "TOPRIGHT", -9, -27)
    row:SetHeight(ROW_HEIGHT)

    local label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetText("Pocket Row")
    label:SetPoint("CENTER", row, "TOP", 0, -7)
    addRule(row, label, true)
    addRule(row, label, false)

    local gamepad = InputUtil.IsGamepadUIEnabled()
    row:SetShown(not gamepad)

    local search = BagItemSearchBox
    local broom = BagItemAutoSortButton
    local percent = validPercent(PocketRowDB.searchScale) and PocketRowDB.searchScale or 100
    local nativeScale = search:GetScale()
    local ownsScale = false

    -- Unscaled edge anchors keep the field responsive at every magnification.
    local lane = CreateFrame("Frame", nil, bag)
    lane:SetPoint("TOPLEFT", bag, "TOPLEFT", 9, -34 - ROW_HEIGHT)
    lane:SetPoint("TOPRIGHT", bag, "TOPRIGHT", -9, -34 - ROW_HEIGHT)
    local function updateLaneHeight()
        lane:SetHeight(math.max(SORT_HEIGHT, SEARCH_ART_HEIGHT * nativeScale * percent / 100))
    end
    updateLaneHeight()

    local function restoreScale()
        if ownsScale then
            search:SetScale(nativeScale)
            ownsScale = false
        end
    end

    -- Both bag modes borrow this edit box. Blizzard resets its anchors when
    -- ownership changes, but does not reset its scale.
    hooksecurefunc(ContainerFrame1, "UpdateSearchBox", function()
        if search:GetParent() == ContainerFrame1 then restoreScale() end
    end)
    hooksecurefunc(bag, "UpdateSearchBox", function()
        if InputUtil.IsGamepadUIEnabled() then
            restoreScale()
            return
        end
        if search:GetParent() ~= bag or broom:GetParent() ~= bag then return end
        if not ownsScale then
            nativeScale = search:GetScale()
            ownsScale = true
            updateLaneHeight()
        end
        local scale = nativeScale * percent / 100
        search:SetScale(scale)
        -- Keep Blizzard's TOPRIGHT anchor type so its split-bag layout can replace it.
        broom:SetPoint("TOPRIGHT", lane, "RIGHT", 0, SORT_HEIGHT / 2)
        search:ClearAllPoints()
        search:SetPoint("LEFT", lane, "LEFT", SEARCH_LEFT_OVERHANG, 0)
        search:SetPoint("RIGHT", broom, "LEFT", -3 / scale, 0)
    end)

    hooksecurefunc(bag, "UpdateFrameSize", function()
        local nowGamepad = InputUtil.IsGamepadUIEnabled()
        if not nowGamepad then
            -- The native method has just restored the ordinary bag dimensions.
            -- Its item grid is anchored from the money footer at the bottom.
            local height = bag:GetHeight() + ROW_HEIGHT + lane:GetHeight() - SORT_HEIGHT
            bag:SetHeight(height)
            NineSliceUtil.UpdateCornerCropping(bag, height)
        end
        if nowGamepad ~= gamepad then
            gamepad = nowGamepad
            row:SetShown(not gamepad)
            if bag:IsShown() then bag:UpdateSearchBox() end
        end
    end)

    local function refreshLayout()
        if bag:IsShown() then
            bag:UpdateFrameSize()
            bag:UpdateSearchBox()
            UpdateContainerFrameAnchors()
        end
    end
    SLASH_POCKETROW1 = "/pocketrow"
    SlashCmdList.POCKETROW = function(message)
        local argument = message:lower():match("^%s*searchscale%s+(%S+)%s*$")
        local value = argument == "default" and 100 or tonumber(argument)
        if not validPercent(value) then
            print(("Pocket Row search is %d%%. Use /pocketrow searchscale 75–150 or /pocketrow searchscale default."):format(percent))
            return
        end
        percent = value
        PocketRowDB.searchScale = value
        updateLaneHeight()
        refreshLayout()
        print(("Pocket Row search set to %d%%."):format(percent))
    end
    refreshLayout()
    return row
end
