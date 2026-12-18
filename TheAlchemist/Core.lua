local addon,N=...
local events=CreateFrame("Frame")
local queued,ready=false,false
local function refreshNow()
    queued=false
    if not N.db or not ready then return end
    N.SyncTrip()
    N.Draw()
    if N.Professions and N.Professions.Refresh then N.Professions.Refresh() end
end
function N.Refresh()
    if not queued then queued=true;C_Timer.After(0,refreshNow) end
end

local function help()
    N.Print("/alch  Übersicht   ·   /alch einkauf   ·   /alch watch   ·   /alch verkauf   ·   /alch bestand")
    N.Print("/alch mini   ·   /alch scan   ·   /alch treffer   ·   /alch position   ·   /alch symbol")
    N.Print("/alch herstellen   ·   /alch start   ·   /alch stop   ·   /alch sniper   ·   /alch auto   ·   /alch trends")
    N.Print("/alch kurz  1, 5, 15, 30 oder 60 Minuten   ·   /alch stunden")
    N.Print("/alch flasks   ·   /alch elixiere   ·   /alch potions   ·   /alch protections   ·   /alch scan reiter|plan|alle")
end
local minimap
local function setIcon()
    if not Minimap then return end
    if not minimap then
        local b=CreateFrame("Button","TheAlchemistMinimap",Minimap)
        minimap=b
        b:SetSize(30,30)
        b:SetFrameLevel(Minimap:GetFrameLevel()+8)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:RegisterForDrag("LeftButton")
        local badge=b:CreateTexture(nil,"ARTWORK")
        badge:SetTexture(N.Emblem)
        badge:SetSize(23,23);badge:SetPoint("CENTER")
        badge:SetTexCoord(0,1,0,1)
        local border=b:CreateTexture(nil,"OVERLAY")
        border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        border:SetSize(51,51);border:SetPoint("TOPLEFT",-2,2)
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local function position()
            b:ClearAllPoints()
            local rad=math.rad(N.db.angle or 235)
            b:SetPoint("CENTER",Minimap,"CENTER",math.cos(rad)*(Minimap:GetWidth()/2+5),math.sin(rad)*(Minimap:GetHeight()/2+5))
        end
        b:SetScript("OnDragStart",function(self)
            self:SetScript("OnUpdate",function()
                local mx,my=GetCursorPosition()
                local x,y=Minimap:GetCenter()
                if not x or not y then return end
                local scale=Minimap:GetEffectiveScale()
                N.db.angle=math.deg(math.atan2(my/scale-y,mx/scale-x))
                position()
            end)
        end)
        b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
        b:SetScript("OnClick",function(self,button)
            GameTooltip:Hide()
            if button=="RightButton" then N.ToggleMini() else N.Toggle() end
        end)
        b:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_LEFT")
            GameTooltip:AddLine("TheAlchemist",.95,.81,.52)
            GameTooltip:AddLine("Links öffnen, rechts Mini-Ansicht, ziehen zum Verschieben.",.85,.91,.84,true)
            local t=N.Totals(false)
            if t.qty>0 then
                local title=({flasks="Flasks",elixirs="Elixiere",potions="Potions",protections="Protections"})[N.db.group]
                local amount=t.profit and ((t.estimated and "~ " or "")..N.Money(t.profit).." g") or "Preis offen"
                GameTooltip:AddLine(title.."   "..amount,.53,.88,.68)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        position()
    end
    minimap:SetShown(not N.db.hideIcon)
end
SLASH_THEALCHEMIST1="/alch"
SLASH_THEALCHEMIST2="/thealchemist"
SLASH_THEALCHEMIST3="/flask"
SLASH_THEALCHEMIST4="/flaskledger"
SLASH_THEALCHEMIST5="/flk"
SlashCmdList.THEALCHEMIST=function(msg)
    if not ready then return end
    local cmd=(msg or ""):lower():match("^%s*(%S*)")
    if cmd=="" then N.Toggle()
    elseif cmd=="einkauf" or cmd=="shop" then N.Show("shopping")
    elseif cmd=="herstellen" or cmd=="craft" or cmd=="brauen" then N.Show("craft")
    elseif cmd=="plan" then N.Show("overview")
    elseif cmd=="elixiere" or N.Groups[cmd] then
        N.SwitchCategory(cmd=="elixiere" and "elixirs" or cmd)
        N.Show("overview")
    elseif cmd=="watch" or cmd=="sniper" then N.Show("watch")
    elseif cmd=="trends" or cmd=="trend" or cmd=="preise" then N.Show("trends")
    elseif cmd=="kurz" then
        N.Trends.SelectMinutes(nil,tonumber(msg:match("%s+(%d+)%s*$") or ""))
        N.Show("trends")
    elseif cmd=="stunden" then N.db.showMinutes=false;N.Show("trends")
    elseif cmd=="auto" then N.ToggleAutoAH()
    elseif cmd=="treffer" then N.Show("watch"); N.BuyDeals()
    elseif cmd=="verkauf" or cmd=="post" then N.Show("sales")
    elseif cmd=="bestand" then N.Show("stock")
    elseif cmd=="mini" then N.ToggleMini()
    elseif cmd=="symbol" then N.db.hideIcon=not N.db.hideIcon;setIcon()
    elseif cmd=="position" then N.ResetPosition()
    elseif cmd=="scan" then
        local option=msg:lower():match("^%s*%S+%s+(%S+)")
        local mode=option and ({reiter=N.db.group,plan="plan",alle="all",alles="all"})[option]
        if option and not mode then N.Print("/alch scan reiter | plan | alle");return end
        if not mode then mode=N.ScanScope() end
        N.Show("overview")
        local ok,reason=N.Auction.Scan(N.MarketIDs(mode))
        if not ok then N.Print(reason) end
    elseif cmd=="start" then N.Show("watch"); N.BeginTrip()
    elseif cmd=="stop" then
        N.Purchase.Cancel()
        if N.db.trip then
            if not N.EndTrip() then N.Print(N.status) end
        else N.Watch(false);N.Auction.Stop() end
    else help() end
end

local function init()
    if N.db then return end
    local first
    TheAlchemistDB,first=N.Init(TheAlchemistDB)
    for k,v in pairs(N.db.seen) do
        if type(v)=="number" and N.Now()-v>45*86400 then N.db.seen[k]=nil end
    end
    if first then N.status="Startwerte aus Excel. Prüfe die Preisquellen und deine Ziele vor dem Einkauf." end
end
local function login()
    init()
    if ready then return end
    ready=true
    for id in pairs(N.Items) do
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID,id) end
    end
    N.LoadCache()
    N.Discounts.Refresh()
    N.Sniper.Session()
    setIcon()
    if N.db.pin then N.MakeUI() end
    N.Refresh()
    N.Print("Bereit. /alch öffnet deinen Plan. /alch herstellen führt direkt zur Alchemie.")
end
local lastCast
events:SetScript("OnEvent",function(_,event,a,b,c)
    if event=="ADDON_LOADED" then
        if a==addon then init() end
        return
    elseif event=="PLAYER_LOGIN" then login();return end
    if not ready then return end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then
        if issecretvalue and (issecretvalue(a) or issecretvalue(b) or issecretvalue(c)) then return end
        if a=="player" and N.Spells[c] and (not b or b~=lastCast) then
            lastCast=b
            N.Crafted(c)
            N.Craft.OnCast(event,c)
        end
        return
    elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
        if issecretvalue and (issecretvalue(a) or issecretvalue(c)) then return end
        if a=="player" and N.Spells[c] then N.Craft.OnCast(event,c) end
        return
    elseif event=="PLAYER_REGEN_ENABLED" then N.ResumeAHWindow()
    elseif event=="AUCTION_HOUSE_CLOSED" then N.LoadCache()
    elseif event=="GET_ITEM_INFO_RECEIVED" and not N.Items[a] then return
    end
    N.Refresh()
end)
for _,e in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_REGEN_ENABLED",
    "AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED"}) do
    pcall(events.RegisterEvent,events,e)
end
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED","player")
events:RegisterUnitEvent("UNIT_SPELLCAST_FAILED","player")
events:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED","player")
