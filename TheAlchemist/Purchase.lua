local _, N = ...
local P, A = {}, N.Auction
N.Purchase = P

-- One pending transaction. Only a click can start an order. The direct button
-- authorises exactly the amount displayed for that one server round trip.
-- Success is credited by Transit, never by a price event.
local frame = CreateFrame("Frame")
local current, ownCall, foreignUntil = nil, nil, 0
local hooked,foreignWaiting,drainUntil={},false,0
local used = {}
local lastMessage,messageUntil,serial=nil,nil,0
function P.RecentMessage()
    if messageUntil and GetTime()<messageUntil then return lastMessage end
end
local stale = "Angebot geändert oder abgelaufen. Bitte erneut scannen."
local unsupported = "Direktkauf nicht verfügbar. Verwende die AH-Suche."
local noBuyout = "Sofortkauf nicht eindeutig bestätigt. Bitte manuell im AH prüfen."
local uncertain = "Kaufstatus unklar. Prüfe vor einem weiteren Kauf deinen Briefkasten."
local function positive(v)
    return not (issecretvalue and issecretvalue(v)) and type(v)=="number"
        and v>0 and v<math.huge and v==math.floor(v)
end
local function notify(text)
    N.status = text
    N.Refresh()
end
function P.Feedback(text)
    lastMessage,messageUntil=text,GetTime()+5
    notify(text)
end
local function request(name, ...)
    local previous=ownCall
    local id,qty=...
    ownCall={name=name,id=id,qty=qty}
    local ok, answer = pcall(C_AuctionHouse[name], ...)
    ownCall = previous
    return ok and answer ~= false
end
local function finish(text, release)
    local p=current
    current=nil
    frame:SetScript("OnUpdate",nil)
    if p and p.commodity and p.state=="waiting" and not p.responded then
        -- A cancelled request can still deliver an untagged price event.
        drainUntil=GetTime()+4
    end
    if release and p and p.commodity and p.state~="sent" and A.IsOpen() then
        request("CancelCommoditiesPurchase")
    end
    P.Feedback(text)
    return false,text
end
local function reject(p,text,release)
    A.Invalidate(p.id)
    if p.group==N.db.group then N.Recheck(p.id) end
    return finish(text,release)
end
function P.Busy() return current~=nil end
function P.Current()
    local p=current
    if not p then return nil end
    return {token=p.token,id=p.id,qty=p.qty,unit=p.unit,total=p.total,expected=p.expected,state=p.state,
            commodity=p.commodity,auctionID=p.auctionID,expires=p.expires,direct=p.direct}
end
function P.Cancel()
    if current and current.state~="sent" then finish("Kauf abgebrochen.",true) end
end
function P.CancelKeyboard()
    if current and current.keyboard then P.Cancel() end
end
local function keyboardAllowed()
    if not N.WatchVisible or not N.WatchVisible() or not A.IsOpen() then return false end
    local active,paused=N.WatchState()
    return active and not paused
end
function P.ResetGroup()
    -- Submitted orders keep their lock until the AH responds. A request
    -- still waiting for a price must never confirm in the next category.
    P.Cancel()
    lastMessage,messageUntil=nil,nil
end

local function blocked()
    if not A.IsOpen() then return "Öffne zuerst das Auktionshaus." end
    if InCombatLockdown() then return "Im Kampf ist kein Kauf möglich." end
    if A.IsBusy() then return "Warte, bis der Preischeck beendet ist." end
    if GetTime()<foreignUntil then return "Ein anderer Kauf ist noch aktiv." end
    return A.Competing()
end
local function valid(p)
    local id=p.id
    if p.group~=N.db.group or not N.InGroup(id) then return false end
    local offer=A.Offer(id)
    local q=N.db.quotes[id]
    if not offer or not q or q~=p.quote or used[id]==q or not positive(q.stamp)
       or q.stamp~=offer.stamp or q.stamp~=p.stamp or N.Now()<q.stamp or N.Now()-q.stamp>90
       or not offer.key or offer.key.itemID~=id or offer.commodity~=p.commodity
       or not positive(q.price) or p.unit~=q.price or not positive(q.quantity)
       or not positive(p.qty) or p.qty>q.quantity then return false end
    local limit, need = N.Limit(id), N.Missing(id)
    local deal,total,auctionID=N.Deal(id)
    if p.direct and (deal~=p.qty or total~=p.expected or auctionID~=p.auctionID) then return false end
    return positive(limit) and limit>=p.unit and positive(need) and need>=p.qty
       and positive(deal) and deal>=p.qty
end
local function afford(total)
    local money = GetMoney()
    return positive(total) and positive(money) and total<=money
end
-- Forever reports remaining quote time in seconds, possibly fractional.
local function quoteActive()
    local ok,left=pcall(C_AuctionHouse.GetQuoteDurationRemaining)
    if ok and not (issecretvalue and issecretvalue(left)) and type(left)=="number" then
        return left>0,left
    end
end

-- Items sell as whole auctions. Re-read the same auction immediately before
-- the click is committed. Never substitute another auction at the same price.
local function listing(p)
    local ah=C_AuctionHouse
    if ah.HasSearchResults and not ah.HasSearchResults(p.key) then return end
    for i=1,ah.GetNumItemSearchResults(p.key) do
        local r=ah.GetItemSearchResultInfo(p.key,i)
        if r and (not r.itemKey or r.itemKey.itemID==p.id) and positive(r.auctionID)
          and not r.containsOwnerItem and not r.containsAccountItem and (r.numOwnerItems or 0)==0
          and positive(r.quantity) and r.quantity<=p.qty and positive(r.buyoutAmount)
          and math.ceil(r.buyoutAmount/r.quantity)==p.unit
          and (not p.auctionID or (r.auctionID==p.auctionID and r.quantity==p.qty and r.buyoutAmount==p.total)) then
            local info=ah.GetAuctionInfoByID(r.auctionID)
            if info and info.itemKey and info.itemKey.itemID==p.id
               and not info.containsOwnerItem and not info.containsAccountItem
               and info.buyoutAmount==r.buyoutAmount
               and (not info.quantity or info.quantity==r.quantity) then
                return r.auctionID,r.quantity,r.buyoutAmount
            end
        end
    end
end
local function check()
    local p=current
    if not p then return end
    if GetTime()>=p.expires then
        if p.state=="sent" then return finish(uncertain) end
        return reject(p,"Kaufangebot abgelaufen. Kein Kauf.",true)
    end
    if p.state=="sent" then return end
    if p.keyboard and not keyboardAllowed() then return finish("Sniper verlassen. Kein Kauf.",true) end
    local why=blocked()
    if why then return finish(why,true) end
    if not valid(p) then return finish(stale,true) end
    if not afford(p.total or p.expected) then return finish("Zu wenig Gold.",true) end
    return true
end
local function tick()
    if current and GetTime()>=current.nextCheck then
        current.nextCheck=GetTime()+0.2
        if check() and current.commodity and current.state=="ready" and C_AuctionHouse.GetQuoteDurationRemaining then
            local active,left=quoteActive()
            if not active then return reject(current,"AH-Angebot abgelaufen. Kein Kauf.",true) end
            current.expires=math.min(current.expires,GetTime()+left)
        end
    end
end
local function ready(p)
    p.state,p.expires="ready",GetTime()+12
    notify(("Bitte bestätigen: %dx %s für insgesamt %s g."):format(p.qty,N.Name(p.id),N.Money(p.total)))
    return true
end

local function begin(id,display,keyboard)
    if keyboard and not keyboardAllowed() then return false,"Tastenkauf nur im aktiven Sniper." end
    if current then return false,"Bitte zuerst den laufenden Kauf abschließen." end
    local why=blocked()
    if why then return false,why end
    local it=positive(id) and N.Items[id]
    if not it or it.vendor or it.product or id==13423 then return false,"Keine AH-Zutat." end
    if not N.InGroup(id) or (display and display.group and display.group~=N.db.group) then return false,stale end
    local ah,offer,q=C_AuctionHouse,A.Offer(id),N.db.quotes[id]
    if not ah or not GetMoney then return false,unsupported end
    if not q or not positive(q.price) or not positive(q.stamp) or not positive(q.quantity)
       or not offer or type(offer.commodity)~="boolean" then return false,stale end
    local qty,total,auctionID=N.Deal(id)
    if display and (display.quote~=q or display.qty~=qty or display.total~=total or display.unit~=q.price
        or display.auctionID~=auctionID or not positive(total) or (not offer.commodity and not positive(auctionID))) then
        return false,stale
    end
    local p={id=id,group=N.db.group,qty=qty,quote=q,stamp=q.stamp,unit=q.price,key=offer.key,direct=display~=nil,keyboard=keyboard,
             commodity=offer.commodity,state="waiting",expires=GetTime()+(display and 4 or 8),nextCheck=0}
    if display then
        p.expected,p.auctionID=total,auctionID
        if not p.commodity then p.total=total end
    end
    if not valid(p) then return false,stale end
    if p.commodity then
        if not (ah.StartCommoditiesPurchase and ah.ConfirmCommoditiesPurchase and ah.CancelCommoditiesPurchase) then
            return false,unsupported
        end
        if GetTime()<drainUntil then return false,"Vorige AH-Anfrage noch offen. Bitte kurz warten." end
        if ah.GetQuoteDurationRemaining then
            local active=quoteActive()
            if active==nil then return false,"Das AH konnte den Angebotsstatus nicht prüfen." end
            if active then return false,"Ein anderes AH-Preisangebot ist noch aktiv." end
        end
        if display and not (hooked.StartCommoditiesPurchase and hooked.ConfirmCommoditiesPurchase and hooked.CancelCommoditiesPurchase) then
            return false,"Direktkauf nicht verfügbar. Verwende „Prüfen“."
        end
        if ah.IsThrottledMessageSystemReady and not ah.IsThrottledMessageSystemReady() then
            if A.HoldForClick then A.HoldForClick(1.2) end
            return false,"AH noch belegt. Keine Anfrage gesendet. Bitte gleich erneut versuchen."
        end
        p.expected=p.qty*p.unit
    else
        if not (ah.PlaceBid and ah.GetAuctionInfoByID and ah.GetNumItemSearchResults and ah.GetItemSearchResultInfo) then
            return false,unsupported
        end
        local ok,auctionID,qty,total=pcall(listing,p)
        if not ok or not auctionID then
            if display then return reject(p,noBuyout) end
            return false,noBuyout
        end
        p.auctionID,p.qty,p.total,p.expected=auctionID,qty,total,total
    end
    if not afford(p.expected) then return false,"Zu wenig Gold." end
    serial=serial+1
    p.token=serial
    current,messageUntil=p,nil
    frame:SetScript("OnUpdate",tick)
    if not p.commodity then
        if not display then return ready(p) end
        p.state="ready"
        return P.Confirm()
    end
    local ok=request("StartCommoditiesPurchase",id,p.qty)
    if current~=p then return false,lastMessage end
    if not ok then p.responded=true;return finish("AH-Preisabfrage fehlgeschlagen. Kein Kauf.") end
    if p.state=="waiting" then
        notify(p.direct and "Direktkauf läuft. Warte auf den exakten AH-Preis …" or "Verbindlicher Gesamtpreis beim AH angefragt …")
    end
    return true
end

function P.Begin(id) return begin(id) end
function P.Direct(display,keyboard)
    if not display or not display.id then return false,stale end
    return begin(display.id,display,keyboard)
end

-- A key press in the review dialog belongs to this exact transaction.
-- While the price is in flight, reuse that one request. Never re-send it.
function P.ConfirmShown(v,keyboard)
    if keyboard and not keyboardAllowed() then return false,"Tastenkauf nur im aktiven Sniper." end
    local p=current
    if not p or not v or p.token~=v.token or p.id~=v.id or p.qty~=v.qty or p.unit~=v.unit
       or p.expected~=v.expected or p.direct or p.state=="sent" then return false,stale end
    if p.state=="ready" then
        p.keyboard=keyboard==true
        return P.Confirm()
    end
    if not keyboard then return false,"Bitte auf den bestätigten Preis warten." end
    if not (p.commodity and hooked.StartCommoditiesPurchase and hooked.ConfirmCommoditiesPurchase
        and hooked.CancelCommoditiesPurchase) then return false,"Bitte auf den bestätigten Preis warten." end
    local ok,reason=check()
    if not ok then return false,reason end
    p.direct,p.keyboard=true,true
    p.expires=math.min(p.expires,GetTime()+4)
    notify("Direktkauf freigegeben. Warte auf den exakten AH-Preis …")
    return true
end

function P.Confirm()
    local p=current
    if not p or p.state~="ready" then return false,"Kein Kaufangebot zur Bestätigung." end
    local ok,why=check()
    if not ok then return false,why end
    local ah=C_AuctionHouse
    if p.commodity then
        if ah.GetQuoteDurationRemaining and not quoteActive() then
            return reject(p,"AH-Angebot abgelaufen. Kein Kauf.",true)
        end
    else
        local found,id=pcall(listing,p)
        if not found or id~=p.auctionID then return finish(noBuyout) end
    end
    -- Lock before calling the client. No second click can resend this order.
    -- Transit waits 20 s for a receipt. Keep the order locked at least that long.
    p.state,p.expires="sent",GetTime()+21
    used[p.id]=p.quote
    if A.Invalidate then A.Invalidate(p.id) end
    if p.commodity then ok=request("ConfirmCommoditiesPurchase",p.id,p.qty)
    else ok=request("PlaceBid",p.auctionID,p.total) end
    if not ok then return finish("Kauf nicht bestätigt. Bitte Angebot prüfen.") end
    if current==p and not p.ambiguous then notify("Kauf gesendet. Warte auf Bestätigung vom AH.") end
    return true
end

-- Commodity price events have no item ID. A quote started by another UI
-- takes ownership of that channel. Neither accept nor cancel its quote.
local function install()
    if not C_AuctionHouse or not hooksecurefunc then return end
    for _,name in ipairs({"StartCommoditiesPurchase","ConfirmCommoditiesPurchase","CancelCommoditiesPurchase"}) do
        if C_AuctionHouse[name] and not hooked[name] then
            hooked[name]=pcall(hooksecurefunc,C_AuctionHouse,name,function(id,qty)
                -- A third-party hook can start a second request before our
                -- first call returns. Match exactly one observed invocation.
                if ownCall and ownCall.name==name and ownCall.id==id and ownCall.qty==qty then
                    ownCall=nil
                    return
                end
                if name=="CancelCommoditiesPurchase" and foreignWaiting then drainUntil=GetTime()+4 end
                foreignWaiting=name=="StartCommoditiesPurchase"
                foreignUntil=name=="CancelCommoditiesPurchase" and 0 or GetTime()+30
                if current and current.commodity then
                    if current.state~="sent" then
                        finish("Andere Kaufanfrage im AH. Bitte erneut prüfen.")
                    elseif name=="ConfirmCommoditiesPurchase" then
                        -- Two untagged receipts can no longer be attributed.
                        current.ambiguous,current.expires=true,GetTime()+21
                        notify(uncertain)
                    end
                end
            end)
        end
    end
end
local function event(_,name,a,b)
    if name=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or name=="PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        local auctioneer=Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Auctioneer
        if not auctioneer or a~=auctioneer then return end
        name=name=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "AUCTION_HOUSE_SHOW" or "AUCTION_HOUSE_CLOSED"
    end
    if name=="PLAYER_LOGIN" or name=="AUCTION_HOUSE_SHOW" then install();return end
    local closed=name=="AUCTION_HOUSE_CLOSED" or name=="AUCTION_HOUSE_DISABLED"
    if name=="COMMODITY_PRICE_UPDATED" or name=="COMMODITY_PRICE_UNAVAILABLE" or name=="COMMODITY_PURCHASE_FAILED" then
        foreignWaiting,drainUntil=false,0
    end
    if closed or name=="COMMODITY_PURCHASE_SUCCEEDED" or name=="COMMODITY_PURCHASE_FAILED"
       or name=="COMMODITY_PRICE_UNAVAILABLE" then foreignUntil=0 end
    local p=current
    if not p then return end
    if closed then return finish(p.state=="sent" and uncertain or "Auktionshaus geschlossen.") end
    if p.ambiguous then return end
    if name=="PLAYER_REGEN_DISABLED" then
        if p.state~="sent" then finish("Kauf im Kampf abgebrochen.",true) end
        return
    end
    if name=="AUCTION_HOUSE_SHOW_ERROR" then
        -- This notification can also belong to a browse request. It cannot
        -- establish whether an already submitted order succeeded.
        if p.state=="sent" then return notify("AH meldet einen Fehler. Warte noch auf den Kaufbeleg.") end
        return reject(p,"AH-Fehler bei der Preisprüfung. Kein Kauf.",true)
    end
    if p.commodity and name=="COMMODITY_PRICE_UPDATED" and p.state~="sent" then
        p.responded=true
        -- Direct orders run the final checks in Confirm, in this same event.
        if not p.direct and not check() then return end
        if not positive(a) or not positive(b) then
            return reject(p,"AH-Preis fehlt. Kein Kauf.",true)
        end
        if a~=p.unit or b~=p.expected then
            local what,old,new="Gesamtpreis",p.expected,b
            if b==p.expected then what,old,new="Stückpreis",p.unit,a end
            return reject(p,("%s · %s von %s auf %s g geändert. Kein Kauf."):format(
                N.Name(p.id),what,N.Money(old),N.Money(new)),true)
        end
        if p.state=="waiting" then
            p.total=b
            if not p.direct then return ready(p) end
            p.state="ready"
            return P.Confirm()
        end
    elseif p.commodity and (name=="COMMODITY_PRICE_UNAVAILABLE" or name=="COMMODITY_PURCHASE_FAILED") then
        p.responded=true
        if p.state=="sent" and name=="COMMODITY_PRICE_UNAVAILABLE" then return end
        return reject(p,"Angebot für "..N.Name(p.id).." nicht mehr verfügbar. Kein Kauf.",true)
    elseif p.state=="sent" and ((p.commodity and name=="COMMODITY_PURCHASE_SUCCEEDED")
       or (not p.commodity and name=="AUCTION_HOUSE_PURCHASE_COMPLETED" and positive(a) and a==p.auctionID)) then
        N.AfterPurchase(p)
        if p.group==N.db.group then N.Recheck(p.id) end
        finish(("Gekauft: %dx %s für %s g."):format(p.qty,N.Name(p.id),N.Money(p.total)))
    end
end
frame:SetScript("OnEvent",event)
for _,name in ipairs({"PLAYER_LOGIN","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","AUCTION_HOUSE_DISABLED",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW","PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
    "PLAYER_REGEN_DISABLED","COMMODITY_PRICE_UPDATED","COMMODITY_PRICE_UNAVAILABLE","COMMODITY_PURCHASE_FAILED",
    "COMMODITY_PURCHASE_SUCCEEDED","AUCTION_HOUSE_PURCHASE_COMPLETED","AUCTION_HOUSE_SHOW_ERROR"}) do
    pcall(frame.RegisterEvent,frame,name)
end
install()
