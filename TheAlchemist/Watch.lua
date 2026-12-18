local addon,N=...
local A=N.Auction
local ticker,watching,paused,inside,nextAt,notified=nil,false,false,false,0,{}
local priority,idle
local function visible()
    return N.WatchVisible and N.WatchVisible()
end
local nextChime=0
function N.Chime(test)
    if not test and (N.db.mute or GetTime()<nextChime) then return end
    nextChime=GetTime()+1.1
    if PlaySoundFile then
        local ok,played=pcall(PlaySoundFile,"Interface\\AddOns\\"..addon.."\\Treffer.ogg","Master")
        if ok and played then return end
    end
    if PlaySound and SOUNDKIT then
        local kit=SOUNDKIT.READY_CHECK or SOUNDKIT.IG_QUEST_LIST_OPEN
        if kit then pcall(PlaySound,kit,"Master") end
    end
end
local function status(text)
    N.status=text
    N.Refresh()
end
function N.Deal(id)
    if not N.InGroup(id) then return end
    local q=N.db.quotes[id]
    local offer=A.Offer(id)
    if not A.IsOpen() or not q or not offer or offer.stamp~=q.stamp then return end
    local limit=N.Limit(id)
    if not limit or limit<=0 or N.Missing(id)<=0 or not q or not q.price then return end
    if N.Now()<q.stamp or N.Now()-q.stamp>90 or q.price>limit or (q.quantity or 0)<=0 then return end
    local qty=math.min(N.Missing(id),q.quantity)
    if not offer.commodity and q.depth and q.depth.lots then
        -- Show one real buyout, including any fractional-copper rounding.
        for _,lot in ipairs(q.depth.lots) do
            if lot.qty<=qty and math.ceil(lot.total/lot.qty)==q.price then
                return lot.qty,lot.total,offer.auctions and offer.auctions[lot]
            end
        end
        return
    end
    return qty,qty*q.price
end
function N.CheckDeal(id)
    if not watching or paused or not visible() or N.Items[id].product then return end
    local qty=N.Deal(id)
    if not qty then notified[id]=nil;return end
    local p=N.db.quotes[id].price
    if not notified[id] or p<notified[id] then
        N.Print(("Treffer! %dx %s zu %s g. /alch sniper"):format(qty,N.Name(id),N.Money(p)))
        N.latestDeal=id
        N.dealSerial=(N.dealSerial or 0)+1
        if N.ShowDealNow then N.ShowDealNow() end
        N.Chime()
    end
    notified[id]=p
end
function N.CheckLimits()
    if not A.IsOpen() then return end
    for _,id in ipairs(N.ActiveMaterials()) do
        if not N.Items[id].vendor then N.CheckDeal(id) end
    end
end
function N.Deals()
    local t={}
    for _,row in ipairs(N.List(true)) do
        local n,total,auctionID=N.Deal(row.id)
        if n and n>0 then t[#t+1]={id=row.id,qty=n,total=total,auctionID=auctionID,limit=N.Limit(row.id),group=N.db.group} end
    end
    return t
end
function N.WatchDone()
    inside=false
end
function N.WatchState() return watching,paused end
function N.WatchIdle() return idle end
function N.WatchDelay() return math.max(0,math.ceil(nextAt-GetTime())) end
function N.ChangeInterval(_,mouse)
    local times=N.Intervals
    for i,seconds in ipairs(times) do
        if seconds==N.db.interval then
            N.db.interval=times[(i-1+(mouse=="RightButton" and -1 or 1))%#times+1]
            break
        end
    end
    nextAt=GetTime()+N.db.interval
    N.Refresh()
end
-- Only request fresh prices. A failed or completed order never authorises
-- another purchase, even if the same item reappears below the limit.
function N.Recheck(id)
    if watching and not paused and visible() and A.IsOpen() and N.InGroup(id) then
        priority,notified[id]=id,nil
        nextAt=GetTime()+0.2
    end
end
function N.PauseWatch()
    paused=watching
    if N.ReleaseBuyKey then N.ReleaseBuyKey() end
    if N.Purchase and N.Purchase.CancelKeyboard then N.Purchase.CancelKeyboard() end
    if inside then A.Stop() end
end
function N.ScanMissing()
    if not visible() then return end
    if N.Purchase.Busy() then status("Bitte zuerst den laufenden Kauf abschließen.");return end
    if A.IsBusy() then status("Eine Preissuche läuft bereits.");return end
    local busy=A.Competing()
    if busy then nextAt=GetTime()+1;status(busy);return end
    local ids={}
    for _,row in ipairs(N.List(true)) do
        local cap=N.Limit(row.id)
        if not cap or cap>0 then
            if row.id==priority then table.insert(ids,1,row.id) else ids[#ids+1]=row.id end
        end
    end
    priority,idle=nil,#ids==0
    -- Start-to-start cadence. Longer rounds don't incur an extra interval.
    nextAt=GetTime()+N.db.interval
    if idle then
        local text=N.Purchase.RecentMessage and N.Purchase.RecentMessage() or "Alle AH-Zutaten sind abgedeckt oder mit 0 bewertet."
        if N.status~=text then status(text) end
        return
    end
    local ok,reason=A.Scan(ids,true)
    inside=ok
    if not ok then status(reason) end
end
local function check()
    if not watching then return end
    if not visible() then N.WatchVisibility();return end
    if paused or not A.IsOpen() or InCombatLockdown() or A.IsBusy() or N.Purchase.Busy() then return end
    if GetTime()>=nextAt then N.ScanMissing() end
end
-- A manual start belongs to this continuously visible Sniper tab only.
local function stopWatch()
    watching,paused,inside,nextAt,notified=false,false,false,0,{}
    N.latestDeal,priority,idle=nil,nil,false
    if ticker then ticker:Cancel();ticker=nil end
    if N.ReleaseBuyKey then N.ReleaseBuyKey() end
    if N.Purchase and N.Purchase.CancelKeyboard then N.Purchase.CancelKeyboard() end
end
function N.WatchVisibility()
    if not visible() then
        local running=watching
        stopWatch()
        A.LeaveSniper()
        if N.Purchase and N.Purchase.Cancel then N.Purchase.Cancel() end
        if running and not (N.Purchase and N.Purchase.RecentMessage and N.Purchase.RecentMessage()) then
            status("Sniper gestoppt. Zum Fortfahren im Reiter Sniper neu starten.")
        end
        return
    end
    if watching and not ticker then
        nextAt=0
        ticker=C_Timer.NewTicker(0.1,check)
        check()
    end
end
function N.Watch(on)
    if not on then
        local scanning=inside
        stopWatch()
        if scanning then A.Stop() end
        status("Sniper gestoppt. Einzelne Preischecks bleiben möglich.")
        return
    end
    if not A.IsOpen() or not visible() then
        stopWatch()
        status("Öffne im AH den Reiter Sniper und klicke auf „Sniper starten“.")
        return
    end
    if ticker then ticker:Cancel();ticker=nil end
    watching,paused,notified,priority,idle=true,false,{},nil,false
    status("Sniper aktiv.")
    N.WatchVisibility()
end
function N.WatchAH(open)
    -- Window visibility and an active shopping list do not authorize a scan.
    -- Reset on both boundaries, including a paused watch and a hidden tab.
    stopWatch()
    if open and N.db and N.db.autoAH then
        N.status="Sniper aus. „Sniper starten“ überwacht laufend, „Jetzt prüfen“ scannt einmal."
    elseif not open and N.status=="Sniper aktiv." then
        N.status="Sniper beendet. Beim nächsten AH-Besuch kannst du ihn wieder starten."
    end
end
-- Stop the old plan before replacing db.group. Keep preferences, receipts
-- and price history. A shared herb also needs a fresh actionable offer.
function N.BeforeGroupChange()
    if ticker then ticker:Cancel();ticker=nil end
    inside,priority,idle,notified,nextAt=false,nil,false,{},0
    N.latestDeal,N.tripLabel=nil,nil
    N.dealSerial=(N.dealSerial or 0)+1
    A.ResetGroup()
    if N.Purchase and N.Purchase.ResetGroup then N.Purchase.ResetGroup() end
    if N.ResetTripGroup then N.ResetTripGroup() end
end
-- Read only the selected recipe in the profession window. No protected
-- trade-skill action is triggered by our frame.
local function readSelected()
    if TradeSkillFrame and TradeSkillFrame:IsShown() and GetTradeSkillSelectionIndex then
        local i=GetTradeSkillSelectionIndex()
        if i and i>0 then
            local link=GetTradeSkillRecipeLink and GetTradeSkillRecipeLink(i)
            local spell=link and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
            if N.Spells[spell] then return N.Spells[spell] end
            link=GetTradeSkillItemLink and GetTradeSkillItemLink(i)
            if link then return tonumber(link:match("item:(%d+)")) end
        end
    end
    local page=ProfessionsFrame and ProfessionsFrame:IsShown() and ProfessionsFrame.CraftingPage
    local form=page and page.SchematicForm
    local rec
    if form and form.GetRecipeInfo then
        local ok,info=pcall(form.GetRecipeInfo,form)
        if ok and info then rec=info.recipeID end
    end
    if not rec and form and form.recipeSchematic then rec=form.recipeSchematic.recipeID end
    if issecretvalue and issecretvalue(rec) then return end
    return N.Spells[rec]
end
function N.Selected()
    local ok,id=pcall(readSelected)
    if ok and id and N.Items[id] and N.Items[id].product then return id end
end
function N.SetPlan(id,n)
    N.db.qty[id]=n
    N.db.done[id]=0
    N.Refresh()
end
