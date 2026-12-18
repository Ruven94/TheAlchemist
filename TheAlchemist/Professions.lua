local addonName, NS = ...
local P = {}
NS.Professions = P

local icon = NS.Emblem
-- OneForAll stores this private key in existing user layouts.
local key = "FlaskLedger_Shopping"
local buttons = {}
local barAPI, lastCount

-- Only read the active profession. Never change a recipe selection, a Blizzard
-- tab, or the user's shopping lists in another addon.
local function try(fn)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn)
    if ok then return a, b end
end

local function isAlchemyName(name)
    if not name then return false end
    local localized = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(2259)
    return name == localized or name == "Alchemy" or name == "Alchimie" or name == "Alchemie"
end

function P.IsAlchemy(host)
    -- Forever can keep both windows loaded with different active professions.
    if host == TradeSkillFrame then
        local legacy = try(GetTradeSkillLine)
        if legacy and legacy ~= "" then return isAlchemyName(legacy) end
    end
    local api = C_TradeSkillUI
    local info = try(api and api.GetBaseProfessionInfo)
    local id, name
    if type(info) == "table" then
        id = info.parentProfessionID or info.professionID
        name = info.parentProfessionName or info.professionName
    end
    if not id and not name then
        id, name = try(api and api.GetTradeSkillLine)
        if type(id) == "string" then name, id = id, nil end
    end
    if id == 171 then return true end
    if not id and not name then name = try(GetTradeSkillLine) end
    return isAlchemyName(name)
end

local function open(button, host)
    if not NS.db then return end
    NS.Show(button == "RightButton" and "overview" or "shopping", host)
end

local function tooltip(tip)
    tip:AddLine("TheAlchemist", .95, .81, .52)
    tip:AddLine("Linksklick öffnet die Einkaufsliste.", .85, .91, .84)
    tip:AddLine("Rechtsklick öffnet die Übersicht.", .85, .91, .84)
    if not NS.db then return end
    local planned, missing = false, false
    for _, id in ipairs(NS.ActiveMaterials and NS.ActiveMaterials() or NS.Materials) do
        if NS.Need(id) > 0 then planned = true end
        local n = NS.Missing(id)
        if n > 0 then
            if not missing then tip:AddLine("Noch einzukaufen", .95, .81, .52) end
            tip:AddDoubleLine(NS.Name(id), tostring(n), 1, 1, 1, .95, .81, .52)
            missing = true
        end
    end
    if not missing then
        if planned then tip:AddLine("Alle Zutaten vorhanden.", .45, .95, .65)
        else tip:AddLine("Kein offener Einkauf.", .8, .8, .8) end
    end
end

local function showTip(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:ClearLines()
    tooltip(GameTooltip)
    GameTooltip:Show()
end

local function hideTip(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

local function attach(host, isTrade)
    if not host or buttons[host] then return end
    local b = CreateFrame("Button", nil, host)
    buttons[host] = { button = b, trade = isTrade, title = NS.StyleLauncher(b) }
    -- Keep clear of the profession tabs on the right, the AH tabs below and
    -- the close button. If the window is against the top, clamp to its title.
    b:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", -74, 2)
    b:SetClampedToScreen(true)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", showTip)
    b:SetScript("OnLeave", hideTip)
    b:SetScript("OnHide", hideTip)
    b:SetScript("OnClick", function(self, button)
        hideTip(self)
        open(button, host)
    end)
end

local function label()
    return lastCount and lastCount > 0 and ("TheAlchemist (" .. lastCount .. ")") or "TheAlchemist"
end

local function registerBar()
    local api = OneForAll_API
    if barAPI or not api or (api.version or 0) < 1 or not api.RegisterInfoBarElement then return end
    local ok, registered = pcall(api.RegisterInfoBarElement, {
        addon = addonName, key = key, label = "TheAlchemist", icon = icon,
        text = label, tooltip = tooltip,
        onClick = function(_, button) open(button) end,
    })
    if ok and registered then barAPI = api end
end

function P.Refresh()
    if not NS.db then return end
    local n = 0
    for _, id in ipairs(NS.ActiveMaterials and NS.ActiveMaterials() or NS.Materials) do
        if NS.Missing(id) > 0 then n = n + 1 end
    end
    local changed = lastCount ~= n
    lastCount = n
    for _, entry in pairs(buttons) do
        local b = entry.button
        if changed or not entry.ready then entry.title:SetText(label()); entry.ready = true end
        if GameTooltip:IsOwned(b) then showTip(b) end
    end
    if changed and barAPI and barAPI.RefreshInfoBarElement then
        pcall(barAPI.RefreshInfoBarElement, key)
    end
end

local queued = false
local function sync()
    queued = false
    if InCombatLockdown() then return end
    registerBar()
    attach(AuctionHouseFrame or AuctionFrame, false)
    attach(ProfessionsFrame, true)
    attach(TradeSkillFrame, true)
    for host, entry in pairs(buttons) do
        if entry.trade then entry.button:SetShown(host:IsShown() and P.IsAlchemy(host)) end
    end
    P.Refresh()
end

-- Profession and auction frames are load-on-demand. Wait for Blizzard to finish
-- opening and selecting the active page, coalescing bursts of recipe updates.
local function schedule()
    if queued then return end
    queued = true
    C_Timer.After(0, sync)
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_REGEN_ENABLED", "AUCTION_HOUSE_SHOW",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
}) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", schedule)
if EventRegistry and EventRegistry.RegisterCallback then
    for _, event in ipairs({ "ProfessionsFrame.Show", "Professions.ProfessionSelected", "Professions.ShowSelectedCraftingPage" }) do
        EventRegistry:RegisterCallback(event, schedule, events)
    end
end
