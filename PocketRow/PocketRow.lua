local addonName, ns = ...
local buttons = {}
local slotCount = 3
local hearthstoneID = 6948
local unknownIcon = 134400

local function showTooltip(button)
    local itemID = PocketRowDB[button:GetID()]
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    if not itemID then
        GameTooltip:SetText("Pocket Row", 1, 0.82, 0)
        GameTooltip:AddLine("Drag an item here to pin a shortcut.", 1, 1, 1)
    else
        GameTooltip:SetItemByID(itemID)
        if C_Item.GetItemCount(itemID) == 0 then
            GameTooltip:AddLine("Out of stock. This item stays pinned.", 0.75, 0.75, 0.75)
        end
        if InCombatLockdown() then
            GameTooltip:AddLine("Use the original bag slot or action bar during combat.", 1, 0.82, 0, true)
        else
            GameTooltip:AddLine("Left-click to use. Right-click to unpin.", 1, 0.82, 0)
        end
    end
    GameTooltip:Show()
end

local function refreshButton(button)
    local itemID = PocketRowDB[button:GetID()]
    local count = itemID and C_Item.GetItemCount(itemID) or 0
    local icon = itemID and (C_Item.GetItemIconByID(itemID) or unknownIcon)
    button.icon:SetTexture(icon)
    button.icon:SetDesaturated(count == 0)
    button.icon:SetAlpha(count == 0 and 0.55 or 1)
    button.emptyMark:SetShown(not itemID)
    button.Count:SetText(count)
    button.Count:SetShown(itemID ~= nil and count ~= 1)

    if itemID and count > 0 then
        local start, duration, enabled = C_Item.GetItemCooldown(itemID)
        if enabled and duration > 0 then
            button.cooldown:SetCooldown(start, duration)
        else
            button.cooldown:Clear()
        end
    else
        button.cooldown:Clear()
    end

    if GameTooltip:IsOwned(button) then
        showTooltip(button)
    end
end

local function setPin(button, itemID)
    PocketRowDB[button:GetID()] = itemID
    button:SetAttribute("item1", itemID and ("item:" .. itemID))
    if itemID then
        C_Item.RequestLoadItemDataByID(itemID)
    end
    refreshButton(button)
end

local function pinFromCursor(button)
    local kind, itemID = GetCursorInfo()
    if kind ~= "item" or type(itemID) ~= "number" or InCombatLockdown() then
        return
    end
    setPin(button, itemID)
    ClearCursor() -- Return the physical stack to its original bag slot.
    -- Drag release may also deliver a click in the same frame.
    button.justPinned = true
    C_Timer.After(0, function() button.justPinned = nil end)
end

local function beforeClick(button, mouseButton)
    -- Select an action for this input only. Placing an item must never use it.
    button:SetAttribute("type1", nil)
    if InCombatLockdown() then
        return
    end
    if GetCursorInfo() then
        if mouseButton == "LeftButton" then
            pinFromCursor(button)
        end
        return
    end
    if button.justPinned then
        return
    end
    if mouseButton == "RightButton" then
        setPin(button, nil)
    elseif PocketRowDB[button:GetID()] and C_Item.GetItemCount(PocketRowDB[button:GetID()]) > 0 then
        button:SetAttribute("type1", "item")
    end
end

local function createSlot(row, index)
    -- A protected action button here would also restrict the Blizzard bag's layout
    -- during combat. Use the stock out-of-combat item action on a native item button.
    local button = CreateFrame("ItemButton", "PocketRowSlot" .. index, row, "InsecureActionButtonTemplate")
    button:SetID(index)
    button:SetSize(37, 37)
    button:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", (index - 1) * 43, 1)
    button.icon:SetAllPoints(button)
    button.emptyMark = button:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    button.emptyMark:SetPoint("CENTER")
    button.emptyMark:SetText("+")
    button.emptyMark:SetAlpha(0.55)
    button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.cooldown:SetAllPoints(button.icon)
    button.cooldown:EnableMouse(false)
    button:SetAttribute("useOnKeyDown", false)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("PreClick", beforeClick)
    button:SetScript("OnReceiveDrag", pinFromCursor)
    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    setPin(button, PocketRowDB[index])
    buttons[index] = button
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == addonName and type(PocketRowDB) ~= "table" then
            PocketRowDB = { hearthstoneID }
        end
        return
    end
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("ADDON_LOADED")
        self:UnregisterEvent("PLAYER_LOGIN")
        local row = ns.AttachLayout(ContainerFrameCombinedBags)
        for index = 1, slotCount do
            createSlot(row, index)
        end
        for _, name in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "PLAYER_ENTERING_WORLD",
            "ITEM_DATA_LOAD_RESULT", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
            self:RegisterEvent(name)
        end
        return
    end
    for _, button in ipairs(buttons) do
        if event ~= "ITEM_DATA_LOAD_RESULT" or PocketRowDB[button:GetID()] == arg1 then
            refreshButton(button)
        end
    end
end)
