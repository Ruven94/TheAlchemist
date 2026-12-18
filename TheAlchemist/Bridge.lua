local addon,N=...
-- Keep a separate, temporary list while a shopping trip is active. The public
-- CreateShoppingList API replaces names and can start a search on its own.
-- Keep an identity reference instead. Never claim a pre-existing list by name.
local list,search,held,queued
local title="TheAlchemist - Bedarf"
local function manager()
    return Auctionator and Auctionator.Shopping and Auctionator.Shopping.ListManager
end
local function current(m,entry)
    if not m or not entry then return end
    local i=m:GetIndexForName(entry.name)
    if not i then return end
    local obj=m:GetByIndex(i)
    if obj.data==entry.data and obj:IsTemporary() and table.concat(obj:GetAllItems(),"\n")==entry.signature then
        return obj
    end
end
-- Auctionator's MultiSearch creates its own temporary list, separate from
-- our live trip. Never clear a renamed, saved or manually edited list.
function N.RememberShoppingList()
    local name=addon.." ("..AUCTIONATOR_L_TEMPORARY_LOWER_CASE..")"
    local obj=manager():GetByName(name)
    if obj and obj.data and obj:IsTemporary() then
        search={name=name,data=obj.data,signature=table.concat(obj:GetAllItems(),"\n")}
    end
end
local function clearOwned(entry)
    local obj=current(manager(),entry)
    if not obj then return end
    local f=AuctionatorShoppingFrame
    if f and f.searchRunning and not f.singleSearch and f.StopSearch and f.ListsContainer then
        local expanded=f.ListsContainer:GetExpandedList()
        if expanded and expanded.data==entry.data then f:StopSearch() end
    end
    obj:ClearItems()
    entry.signature=""
    obj:AppendItems({}) -- ClearItems alone does not notify the list UI.
end
function N.ResetTripGroup()
    if search then pcall(clearOwned,search);search=nil end
    if list then pcall(clearOwned,list) end
end
local function update()
    local m=manager()
    local api=Auctionator and Auctionator.API and Auctionator.API.v1
    if not m or not api or not api.ConvertToSearchString then return "Auctionator fehlt" end
    local obj=current(m,list)
    if list and not obj then
        -- The user deleted, edited, renamed or saved our list. Leave it alone.
        held,list=true,nil
    end
    if held then return "Liste geändert, Abgleich aus" end
    local terms={}
    for _,row in ipairs(N.List(true)) do
        if row.group~=N.db.group or not N.InGroup(row.id) then return "Kategorie gewechselt" end
        local cap=N.Limit(row.id)
        if cap~=0 then
            local get=C_Item and (C_Item.GetItemNameByID or C_Item.GetItemInfo) or GetItemInfo
            local name=get and get(row.id)
            if not name and GetLocale()=="enUS" then name=N.Name(row.id) end
            if not name then return "Lade Artikelnamen" end
            terms[#terms+1]=api.ConvertToSearchString(addon,{
                searchString=name, isExact=true, categoryKey="", maxPrice=cap, quantity=row.qty
            })
        end
    end
    local key=table.concat(terms,"\n")
    if not obj and #terms==0 then return "Keine AH-Zutaten" end
    if not obj then
        local name=m:GetUnusedName(title)
        m:Create(name,true)
        obj=m:GetByName(name)
        if not obj.data or not obj:IsTemporary() or obj:GetItemCount()~=0 then return "Liste nicht verfügbar" end
        list={name=name,data=obj.data,signature=""}
    end
    if key~=list.signature then
        obj:ClearItems()
        list.signature=key
        obj:AppendItems(terms)
    end
    return list.name.." ("..#terms..")"
end
function N.SyncTrip()
    if not N.db.trip or InCombatLockdown() then return end
    if AuctionatorShoppingFrame and AuctionatorShoppingFrame.searchRunning then
        if not queued then
            queued=true
            C_Timer.After(2,function() queued=false;N.Refresh() end)
        end
        return
    end
    local ok,s=pcall(update)
    N.tripLabel=ok and s or "Liste nicht verfügbar"
end
function N.BeginTrip()
    if #N.List(true)==0 then
        N.status="Alle AH-Zutaten vorhanden. Prüfe noch deine Phiolen beim Händler."
        N.Refresh()
        return false
    end
    held=false
    N.db.trip=true
    N.SyncTrip()
    if N.Show and not (N.WatchVisible and N.WatchVisible()) then N.Show("watch") end
    N.Watch(true)
    N.Refresh()
    return true
end
function N.EndTrip()
    if N.Purchase then N.Purchase.Cancel() end
    N.db.trip=false
    N.Watch(false)
    N.Auction.Stop()
    N.ResetTripGroup()
    pcall(function()
        local m=manager()
        if current(m,list) and not (AuctionatorShoppingFrame and AuctionatorShoppingFrame.searchRunning) then
            m:Delete(list.name)
        end
    end)
    list,held,N.tripLabel=nil,nil,nil
    N.status="Einkauf beendet. Dein Plan und die Kostenbestände bleiben erhalten."
    N.Refresh()
    return true
end
