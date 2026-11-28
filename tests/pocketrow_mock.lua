local objects = {}
local named = {}
local methods = {}
local state = { counts = {}, cooldowns = {}, uses = {}, combat = false }
TestState = state
SlashCmdList = {}
DEFAULT_CHAT_FRAME = {AddMessage = function() end}

local function noop() end
local function object(kind, name, parent, template)
    local obj = setmetatable({
        kind = kind, name = name, parent = parent, template = template or "",
        scripts = {}, hooks = {}, events = {}, attrs = {}, points = {}, shown = true,
        width = 36, height = 36,
    }, { __index = methods })
    if name then named[name], _G[name] = obj, obj end
    objects[#objects + 1] = obj
    if kind == "ItemButton" then
        obj.icon = object("Texture", nil, obj)
        obj.Count = object("FontString", nil, obj)
    end
    return obj
end

function methods:GetName() return self.name end
function methods:GetObjectType() return self.kind end
function methods:GetParent() return self.parent end
function methods:SetParent(parent) self.parent = parent end
function methods:SetScript(event, callback) self.scripts[event] = callback end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event, callback)
    self.hooks[event] = self.hooks[event] or {}
    table.insert(self.hooks[event], callback)
end
function methods:Fire(event, ...)
    if self.scripts[event] then self.scripts[event](self, ...) end
    for _, hook in ipairs(self.hooks[event] or {}) do hook(self, ...) end
end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:IsEventRegistered(event) return self.events[event] or false end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:RegisterUnitEvent(event) self:RegisterEvent(event) end
function methods:SetAttribute(key, value) self.attrs[key] = value end
function methods:GetAttribute(key) return self.attrs[key] end
function methods:GetFrameLevel() return self.level or 1 end
function methods:SetFrameLevel(level) self.level = level end
function methods:GetFrameStrata() return self.strata or "MEDIUM" end
function methods:SetFrameStrata(strata) self.strata = strata end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:Show() if not self.shown then self.shown = true; self:Fire("OnShow") end end
function methods:Hide() if self.shown then self.shown = false; self:Fire("OnHide") end end
function methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
function methods:CreateTexture(name) return object("Texture", name, self) end
function methods:CreateFontString(name) return object("FontString", name, self) end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetWidth(w) self.width = w end
function methods:SetHeight(h) self.height = h end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetScale(value) self.scale = value end
function methods:GetScale() return self.scale or 1 end
function methods:GetEffectiveScale() return self:GetScale() * (self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:SetPoint(point, ...)
    for n, existing in ipairs(self.points) do
        if existing[1] == point then
            self.points[n] = {point, ...}
            return
        end
    end
    self.points[#self.points + 1] = {point, ...}
end
function methods:GetPoint(idx) return unpack(self.points[idx or 1] or {}) end
function methods:GetNumPoints() return #self.points end
function methods:ClearAllPoints() self.points = {} end
function methods:GetLeft() return self.left or 600 end
function methods:GetRight() return self:GetLeft() + self:GetWidth() end
function methods:GetBottom() return self.bottom or 100 end
function methods:GetTop() return self:GetBottom() + self:GetHeight() end
function methods:SetTexture(tex) self.texture = tex end
function methods:GetTexture() return self.texture end
function methods:SetText(text) self.text = text end
function methods:GetText() return self.text end
function methods:SetDesaturated(value) self.desaturated = value end
function methods:SetCooldown(start, duration) self.cooldown = {start, duration} end
function methods:Clear() self.cooldown = nil end
function methods:SetOwner(owner) self.owner = owner end
function methods:GetOwner() return self.owner end
function methods:IsOwned(owner) return self.owner == owner end
function methods:SetItemByID(id) self.itemID = id end
function methods:SetHyperlink(link) self.link = link end
function methods:SetID(id) self.id = id end
function methods:GetID() return self.id end
function methods:RegisterForClicks(...) self.clicks = {...} end

for _,name in ipairs({
    "SetBackdrop", "SetBackdropColor", "SetBackdropBorderColor", "SetAllPoints",
    "SetTexCoord", "SetNormalTexture", "SetPushedTexture", "SetHighlightTexture",
    "SetVertexColor", "SetColorTexture", "SetDrawLayer", "SetAlpha", "SetJustifyH",
    "SetJustifyV", "SetFont", "SetFontObject", "SetTextColor", "SetShadowOffset",
    "SetShadowColor", "SetClampedToScreen", "EnableMouse", "EnableMouseWheel",
    "RegisterForDrag", "SetMouseClickEnabled", "SetMouseMotionEnabled", "SetHitRectInsets",
    "SetDrawSwipe", "SetDrawEdge", "SetSwipeColor", "SetHideCountdownNumbers",
    "SetReverse", "SetSwipeTexture", "SetDrawBling", "SetEdgeTexture", "SetAtlas",
    "ClearLines", "AddLine", "AddDoubleLine", "SetPadding", "AddTexture",
    "SetPropagateMouseClicks", "SetPropagateMouseMotion", "SetClipsChildren",
    "SetDontSavePosition", "SetMovable", "SetClipsChildren", "SetToplevel"
}) do methods[name] = noop end

function CreateFrame(kind, name, parent, template) return object(kind, name, parent, template) end
UIParent = object("Frame", "UIParent")
UIParent.left, UIParent.bottom = 0, 0
UIParent:SetSize(1920, 1080)
GameTooltip = object("GameTooltip", "GameTooltip", UIParent)
ContainerFrame1 = object("Frame", "ContainerFrame1", UIParent)
ContainerFrame1:SetID(0)
ContainerFrame1:SetSize(300, 400)
ContainerFrame1:Hide()
for index = 2, 6 do
    local frame = object("Frame", "ContainerFrame" .. index, UIParent)
    frame:SetID(index - 1)
    frame:Hide()
end
NUM_CONTAINER_FRAMES = 6
NUM_BAG_SLOTS = 4
BACKPACK_CONTAINER = 0
ContainerFrameCombinedBags = object("Frame", "ContainerFrameCombinedBags", UIParent)
ContainerFrameCombinedBags:SetSize(450, 450)
ContainerFrameCombinedBags:Hide()
BagItemSearchBox = object("EditBox", "BagItemSearchBox", ContainerFrame1)
BagItemSearchBox:SetSize(150, 18)
BagItemAutoSortButton = object("Button", "BagItemAutoSortButton", ContainerFrame1)
BagItemAutoSortButton:SetSize(28, 26)
InputUtil = {IsGamepadUIEnabled = function() return state.gamepad or false end}
NineSliceUtil = {UpdateCornerCropping = function(_, height) state.cropHeight = height end}
function ContainerFrameCombinedBags:UpdateFrameSize() self:SetHeight(450) end
-- 1.60.1 ContainerFrameMixin and ContainerFrameCombinedBagsMixin share these widgets.
local function nativeSearchBox(self)
    BagItemSearchBox:SetParent(self)
    BagItemSearchBox:ClearAllPoints()
    if self == ContainerFrameCombinedBags then
        BagItemSearchBox:SetPoint("TOPLEFT", self, "TOPLEFT", 62, -37)
        if InputUtil.IsGamepadUIEnabled() then
            BagItemSearchBox:SetPoint("TOPRIGHT", self, "TOPRIGHT", -12, -37)
        else
            BagItemSearchBox:SetWidth(330)
        end
    else
        BagItemSearchBox:SetPoint("TOPLEFT", self, "TOPLEFT", 42, -37)
        BagItemSearchBox:SetWidth(96)
    end
    BagItemSearchBox.anchorBag = self
    BagItemSearchBox:Show()
    if InputUtil.IsGamepadUIEnabled() then
        BagItemAutoSortButton:ClearAllPoints()
        BagItemAutoSortButton:Hide()
    else
        BagItemAutoSortButton:SetParent(self)
        BagItemAutoSortButton:SetPoint("TOPRIGHT", self, "TOPRIGHT", -9, -34)
        BagItemAutoSortButton:Show()
    end
end
ContainerFrameCombinedBags.UpdateSearchBox = nativeSearchBox
ContainerFrame1.UpdateSearchBox = nativeSearchBox
function UpdateContainerFrameAnchors() end
function ToggleBackpack() ContainerFrame1:SetShown(not ContainerFrame1:IsShown()) end
function OpenBackpack() ContainerFrame1:Show(); ContainerFrame1:UpdateSearchBox() end
function CloseBackpack() ContainerFrame1:Hide() end
function OpenAllBags() ContainerFrame1:Show() end
function CloseAllBags() ContainerFrame1:Hide(); ContainerFrameCombinedBags:Hide() end
function ToggleAllBags() ToggleBackpack() end

function hooksecurefunc(target, key, callback)
    if type(target) == "string" then callback, key, target = key, target, _G end
    assert(type(target[key]) == "function", "unknown hook target " .. tostring(key))
    local original = target[key]
    target[key] = function(...)
        local result = { original(...) }
        callback(...)
        return unpack(result)
    end
end

function InCombatLockdown() return state.combat end
function GetCursorInfo()
    if state.cursor then return unpack(state.cursor) end
end
function ClearCursor() state.cursor = nil end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
function IsModifiedClick() return false end
function GetTime() return 100 end
function GetCVarBool() return false end
function GetCVar() return "0" end
C_CVar = { GetCVarBool = GetCVarBool, GetCVar = GetCVar }
C_Item = {
    GetItemCount = function(id) return state.counts[id] or 0 end,
    GetItemIconByID = function(id) return 100000 + id end,
    GetItemCooldown = function(id) return unpack(state.cooldowns[id] or {0,0,true}) end,
    GetItemInfo = function(id) return "Item "..id, "|Hitem:"..id.."|h[Item "..id.."]|h" end,
    GetItemInfoInstant = function(id) return id, "Miscellaneous", "", "", 100000 + id end,
    RequestLoadItemDataByID = noop,
}
GetItemCount, GetItemIcon, GetItemCooldown = C_Item.GetItemCount, C_Item.GetItemIconByID, C_Item.GetItemCooldown
C_Container = { GetItemCooldown = C_Item.GetItemCooldown }
C_AddOns = { IsAddOnLoaded = function() return true end }
function CooldownFrame_Set(frame, start, duration, enable)
    if not start or start == 0 or not duration or duration == 0 or enable == 0 then
        frame:Clear()
    else frame:SetCooldown(start, duration) end
end
function CooldownFrame_Clear(frame) frame:Clear() end
local callbacks = {}
C_Timer = {After = function(_, callback) callbacks[#callbacks + 1] = callback end}
function FlushTimers()
    for _ = 1, 30 do
        if #callbacks == 0 then return end
        local pending = callbacks
        callbacks = {}
        for _, callback in ipairs(pending) do callback() end
    end
    error("timer loop")
end
function TestEvent(event, ...)
    for _, obj in ipairs(objects) do
        if obj.events[event] then obj:Fire("OnEvent", event, ...) end
    end
    FlushTimers()
end
function TestSearchScale(argument)
    for key, callback in pairs(SlashCmdList) do
        if _G["SLASH_" .. key .. "1"] == "/pocketrow" then
            callback("searchscale " .. argument)
            FlushTimers()
            return
        end
    end
    error("/pocketrow handler missing")
end

-- Resolve horizontal anchors into physical coordinates to catch scale-dependent drift.
local function horizontalBounds(frame)
    local frameScale = frame:GetEffectiveScale()
    local left, right, center
    for _, p in ipairs(frame.points) do
        local own, relative, other, offset = unpack(p)
        if relative and other then
            local rLeft, rRight = horizontalBounds(relative)
            local x = (other:find("LEFT") and rLeft)
                or (other:find("RIGHT") and rRight) or ((rLeft + rRight) / 2)
            x = x + (offset or 0) * frameScale
            if own:find("LEFT") then left = x
            elseif own:find("RIGHT") then right = x
            else center = x end
        end
    end
    local width = frame:GetWidth() * frameScale
    if not left then left = (right and (right - width)) or (center and (center - width / 2)) or 0 end
    return left, right or left + width
end

function TestSearchGeometry()
    local bag = ContainerFrameCombinedBags
    local left, right = horizontalBounds(BagItemSearchBox)
    local bagLeft = horizontalBounds(bag)
    local sortLeft = horizontalBounds(BagItemAutoSortButton)
    local bagScale = bag:GetEffectiveScale()
    -- The native edit box draws its left texture 5 UI units outside its hit rect.
    local paintedLeft = left - 5 * BagItemSearchBox:GetEffectiveScale()
    return (paintedLeft - bagLeft) / bagScale, (sortLeft - right) / bagScale,
        BagItemSearchBox:GetHeight() * BagItemSearchBox:GetEffectiveScale() / bagScale,
        (right - paintedLeft) / bagScale
end
function TestDrag(slot, id)
    state.cursor = {"item", id, "|Hitem:"..id.."|h[item]|h"}
    slot:Fire("OnReceiveDrag")
    FlushTimers()
end
function TestClick(slot, button)
    local registered = false
    for _, click in ipairs(slot.clicks or {"LeftButtonUp"}) do
        if click == button .. "Up" or click == "AnyUp" then registered = true end
    end
    assert(registered, button .. "Up is not registered")
    slot:Fire("OnMouseDown", button)
    slot:Fire("OnMouseUp", button)
    slot:Fire("PreClick", button, false)
    -- Model the native template's out-of-combat check and button-specific attributes.
    if not slot.scripts.OnClick and slot.template:find("InsecureActionButtonTemplate", 1, true) and not state.combat then
        local suffix = button == "LeftButton" and "1" or "2"
        local action = slot:GetAttribute("type"..suffix) or slot:GetAttribute("type")
        local item = slot:GetAttribute("item"..suffix) or slot:GetAttribute("item")
        if action == "item" and item then state.uses[#state.uses + 1] = item end
    end
    slot:Fire("OnClick", button, false)
    slot:Fire("PostClick", button, false)
    FlushTimers()
end
