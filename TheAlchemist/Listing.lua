local _,N=...
local A=N.Auction
local L={}
N.Listing=L

-- Only a click on the reviewed order can post. An AH reply, timer or
-- another visit to the auctioneer must never be able to submit an order.
local current,notice
local frame=CreateFrame("Frame")
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and not (issecretvalue and issecretvalue(v)) then return v end
end
local function integer(v)
    return type(v)=="number" and v>=0 and v<math.huge and v==math.floor(v)
end
local function refresh()
    if N.Refresh then N.Refresh() end
end
function L.Current() return current end
function L.Notice() return notice end
function L.Reference(id)
    local goal=N.db.aim[id]
    if goal and goal>0 then return goal,"Zielpreis" end
    local price,kind=N.Price(id)
    if price and price>0 and kind~="Vorlage" then return price,kind end
    return nil,"Kein Vergleichspreis"
end
-- Allow a discount of at most 1%. Only whole copper can be discounted,
-- so a fractional floor rounds up to the next valid unit price.
function L.WarningFloor(reference)
    if reference then return reference-math.floor(reference/100) end
end
local function clear(reason)
    local old=current
    current,notice=nil,reason
    frame:SetScript("OnUpdate",nil)
    if old and old.state=="search" then A.CancelSell() end
    if reason then N.status=reason end
    refresh()
    return false,reason
end
function L.Cancel()
    if current and current.state=="sent" then return end
    if current or notice then clear() end
end
local function blocked()
    if not A.IsOpen() then return "Öffne zuerst das Auktionshaus." end
    if InCombatLockdown and InCombatLockdown() then return "Im Kampf ist das Einstellen gesperrt." end
    if N.Purchase and N.Purchase.Busy() then return "Zuerst den laufenden Kauf abschließen." end
    if A.IsBusy() then return "Bitte den laufenden Scan abwarten." end
    if A.Competing then return A.Competing() end
end

-- Only use ordinary bag slots, never bank items or an item the player
-- happens to have on the cursor. Resolve the location again at submission.
local function findItem(id,qty)
    local ah,bag=C_AuctionHouse,C_Container
    local kind=Enum and Enum.ItemCommodityStatus and Enum.ItemCommodityStatus.Commodity
    if not (ah and ah.PostCommodity and ItemLocation and bag and kind) then
        return nil,"Der Client unterstützt den Warenverkauf hier nicht."
    end
    if ah.SupportsCopperValues and not safe(ah.SupportsCopperValues) then
        return nil,"Der Client erlaubt keine Kupferpreise."
    end
    if qty>N.Count(id) then return nil,"Zu wenige Stück in den Taschen." end
    local reason="Kein verkaufbarer Stapel in den Taschen."
    for b=0,NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
        for slot=1,safe(bag.GetContainerNumSlots,b) or 0 do
            local info=safe(bag.GetContainerItemInfo,b,slot)
            local itemID=info and info.itemID or safe(bag.GetContainerItemID,b,slot)
            if itemID==id and not (info and info.isLocked) then
                local loc=safe(ItemLocation.CreateFromBagAndSlot,ItemLocation,b,slot)
                if loc and safe(C_Item and C_Item.GetItemID,loc)==id and safe(ah.IsSellItemValid,loc,false) then
                    if safe(ah.GetItemCommodityStatus,loc)~=kind then
                        return nil,"Dieses Produkt wird im AH nicht als Stapelware gehandelt."
                    end
                    local max=safe(ah.GetAvailablePostCount,loc)
                    if integer(max) and qty<=max then return loc end
                    reason="Diese Menge ist im AH gerade nicht verkaufbar."
                end
            end
        end
    end
    return nil,reason
end
local function checkBag(p)
    local loc,issue=findItem(p.id,p.qty)
    if not loc then return nil,issue end
    local cost=safe(C_AuctionHouse.CalculateCommodityDeposit,p.id,p.duration,p.qty)
    if not integer(cost) then return nil,"Kaution nicht verfügbar. Bitte erneut prüfen." end
    if cost>(safe(GetMoney) or -1) then return nil,"Nicht genug Gold für die Kaution." end
    if p.deposit and cost~=p.deposit then return nil,"Kaution geändert. Bitte erneut prüfen." end
    p.deposit=cost
    return loc
end
local function tick()
    local p=current
    if not p then return end
    if p.state=="sent" then
        if GetTime()>=p.expires then clear("Status unklar. Prüfe deine Auktionen vor einem weiteren Versuch.") end
    elseif not A.IsOpen() or not N.InGroup(p.id) or (InCombatLockdown and InCombatLockdown()) then
        clear("Verkauf abgebrochen. Keine Auktion gesendet.")
    elseif p.expires and GetTime()>=p.expires then
        clear("Preisvorschlag abgelaufen. Bitte erneut prüfen.")
    end
end
function L.Prepare(id,qty,duration)
    if current then return false,"Bitte zuerst die aktuelle Anfrage abschließen." end
    local issue=blocked()
    if issue then return clear(issue) end
    if not (N.Items[id] and N.Items[id].product and N.InGroup(id)) then return clear("Bitte Produkt wählen.") end
    if not integer(qty) or qty<1 or qty>999999 then return clear("Gib eine ganze Menge ab 1 ein.") end
    if not integer(duration) or duration<1 or duration>3 then return clear("Ungültige Laufzeit.") end
    local p={id=id,qty=qty,duration=duration,state="search",fee=N.db.fee}
    p.reference,p.source=L.Reference(id)
    p.floor=L.WarningFloor(p.reference)
    local loc,why=checkBag(p)
    if not loc then return clear(why) end
    current,notice=p,nil
    frame:SetScript("OnUpdate",tick)
    local ok,reason=A.ScanSell(id,function(v,msg)
        if current~=p or p.state~="search" then return end
        if not v or v.id~=id or not A.IsOpen() or not N.InGroup(id) then
            return clear(msg or "Keine gültige AH-Antwort. Bitte erneut prüfen.")
        end
        if not v.commodity then return clear("Dieser Artikel ist keine AH-Stapelware.") end
        if not integer(v.price) then return clear("Kein fremdes Angebot zum Unterbieten gefunden.") end
        if v.price<=1 then return clear("Ein Kupfer lässt sich nicht unterbieten.") end
        if v.own and (not integer(v.own) or v.own==0) then return clear("Eigener Preis unklar.") end
        p.ask,p.own,p.available=v.price,v.own,v.qty
        p.match=v.own and v.own<=v.price
        p.price=p.match and v.own or v.price-1
        p.total=p.price*qty
        p.net=p.total-N.Cut(p.total)
        p.warning=not p.floor or p.price<p.floor
        p.state,p.expires="ready",GetTime()+20
        N.status="Vorschlag für "..N.Items[id].short.." bereit. Prüfe Menge und Stückpreis."
        refresh()
    end)
    if not ok then return clear(reason) end
    refresh()
    return true
end

function L.Submit(display,confirmed)
    local p=current
    if not p or display~=p or p.state~=(confirmed and "warning" or "ready") then
        return false,"Bitte zuerst den AH-Preis prüfen."
    end
    if GetTime()>=p.expires or not N.InGroup(p.id) or p.fee~=N.db.fee or p.reference~=L.Reference(p.id) then
        return clear("Vorschlag abgelaufen oder geändert. Bitte erneut prüfen.")
    end
    local reason=blocked()
    if reason then return clear(reason) end
    local v=A.SellPrices(p.id)
    if not v or v.id~=p.id or not v.commodity or v.price~=p.ask or v.own~=p.own then
        return clear("AH-Angebot geändert. Bitte den Preis erneut prüfen.")
    end
    local loc,issue=checkBag(p)
    if not loc then return clear(issue) end
    if p.warning and not confirmed then
        p.state="warning"
        refresh()
        return true
    end
    local ah=C_AuctionHouse
    if ah.IsThrottledMessageSystemReady and not safe(ah.IsThrottledMessageSystemReady) then
        return clear("AH noch belegt. Bitte erneut prüfen.")
    end
    p.state,p.expires="sent",GetTime()+15
    notice="Auftrag gesendet. Prüfe die Bestätigung im AH."
    local ok,pending=pcall(ah.PostCommodity,loc,p.duration,p.qty,p.price)
    if not ok then return clear("AH-Aufruf fehlgeschlagen. Prüfe deine Auktionen.") end
    if current~=p then return true end
    if pending then
        local f=AuctionHouseFrame and AuctionHouseFrame.CommoditiesSellFrame
        if f then safe(f.CachePendingPost,f,loc,p.duration,p.qty,p.price) end
        notice="Eine weitere Bestätigung im WoW-Auktionshaus ist nötig."
    end
    N.status=notice
    refresh()
    return true
end

-- The server's creation event does not identify a sale. Only the mailbox
-- can later provide proceeds. Never book a sale or consume FIFO stock here.
for _,name in ipairs({"AUCTION_HOUSE_AUCTION_CREATED","AUCTION_HOUSE_SHOW_ERROR","AUCTION_MULTISELL_FAILURE",
    "AUCTION_HOUSE_CLOSED","AUCTION_HOUSE_DISABLED","PLAYER_INTERACTION_MANAGER_FRAME_HIDE"}) do
    pcall(frame.RegisterEvent,frame,name)
end
frame:SetScript("OnEvent",function(_,name,kind)
    if name=="PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if Enum and Enum.PlayerInteractionType and kind==Enum.PlayerInteractionType.Auctioneer then L.Cancel() end
        return
    end
    if name=="AUCTION_HOUSE_CLOSED" or name=="AUCTION_HOUSE_DISABLED" then return L.Cancel() end
    if not current or current.state~="sent" then return end
    if name=="AUCTION_HOUSE_AUCTION_CREATED" then
        clear("AH meldet eine neue Auktion. Der Verkauf zählt erst mit der Abrechnung.")
    else
        clear("AH meldet einen Fehler. Bitte prüfe deine Auktionen.")
    end
end)
