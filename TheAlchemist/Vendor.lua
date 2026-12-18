local _,N=...
local V={}
N.Vendor=V
local active,baseline,offers,batch,hooked,issuing
local visit=0
local ids={8925,18256,3372}
local function integer(v)
    return not (issecretvalue and issecretvalue(v)) and type(v)=="number"
        and v>=0 and v<math.huge and v==math.floor(v)
end
local function snapshot()
    if not GetMoney then return end
    local money=GetMoney()
    if not integer(money) then return end
    local counts={}
    for _,id in ipairs(ids) do
        counts[id]=N.ReadBagCount(id)
        if not integer(counts[id]) then return end
    end
    return {gold=money,bags=counts}
end
-- A displayed vendor price alone is never a receipt. Multiple server
-- acknowledgements can arrive in either order (money first or bags first).
local function reconcile()
    if issuing then return end
    local current=snapshot()
    if not batch then baseline=current;return end
    if not current or not baseline or batch.invalid then return end
    local spent=baseline.gold-current.gold
    if spent<=0 then return end
    local receipts,total={},0
    for id,n in pairs(current.bags) do
        local gain=n-baseline.bags[id]
        if gain<0 then return end
        if gain>0 then
            local item=batch[id]
            if not item or gain%item.size~=0 or (batch.left and gain>(batch.left[id] or 0)) then return end
            local expense=gain/item.size*item.price
            total=total+expense
            receipts[id]={qty=gain,paid=expense}
        end
    end
    if total~=spent then return end
    for id,row in pairs(receipts) do
        N.VendorReceipt(id,row.qty,row.paid)
        if batch.left then
            local left=batch.left[id]-row.qty
            batch.left[id]=left>0 and left or nil
        end
    end
    baseline=current
    if not batch.left or not next(batch.left) then
        if batch.left then
            N.status="Phiolenkauf bestätigt. Die Einkaufsliste ist aktualisiert."
            N.Print(N.status)
        end
        batch=nil
    end
    N.Refresh()
end
local function checkLater(ticket)
    C_Timer.After(0.25,function()
        if ticket==batch then pcall(reconcile) end
    end)
    C_Timer.After(5,function()
        if ticket~=batch then return end
        pcall(reconcile)
        if ticket~=batch then return end
        if ticket.left then
            N.status="Kauf nur teilweise oder nicht bestätigt. Bitte Taschen und restlichen Bedarf prüfen."
            N.Print(N.status)
        end
        batch=nil
        if active then baseline=snapshot() end
        N.Refresh()
    end)
end
local function observe(slot)
    if issuing or not active or not baseline then return end
    if not batch then batch={};checkLater(batch) end
    local item=offers[slot]
    if item and not batch.left then batch[item.id]=item else batch.invalid=true end
    N.Refresh()
end
local function install()
    if hooked or not hooksecurefunc then return end
    local function onPurchase(...) pcall(observe,...) end
    if BuyMerchantItem then hooked=pcall(hooksecurefunc,"BuyMerchantItem",onPurchase) end
    if C_MerchantFrame and C_MerchantFrame.BuyItem then
        hooked=pcall(hooksecurefunc,C_MerchantFrame,"BuyItem",onPurchase) or hooked
    end
end
local function inspect(i)
    local api=C_MerchantFrame or {}
    local id=GetMerchantItemID and GetMerchantItemID(i)
    if not id and GetMerchantItemLink then
        local link=GetMerchantItemLink(i)
        id=link and tonumber(link:match("item:(%d+)"))
    end
    if not id or not N.Items[id] or not N.Items[id].vendor then return end
    local price,size,extended,stock,allowed
    if api.GetItemInfo then
        local info=api.GetItemInfo(i)
        if info then
            price,size,extended=info.price,info.stackCount,info.hasExtendedCost
            stock,allowed=info.numAvailable,info.isPurchasable
        end
    elseif GetMerchantItemInfo then
        local _,_,p,q,s,a,_,extra=GetMerchantItemInfo(i)
        price,size,extended,stock,allowed=p,q,extra,s,a
    end
    if extended or not integer(price) or price==0 or not integer(size) or size==0 then return end
    local limit=GetMerchantItemMaxStack and GetMerchantItemMaxStack(i) or size
    if not integer(limit) then limit=0 end
    return {id=id,price=price,size=size,slot=i,stock=stock,allowed=allowed,limit=limit-limit%size}
end
local function examine()
    local count=GetMerchantNumItems or (C_MerchantFrame and C_MerchantFrame.GetNumItems)
    local new={}
    for i=1,(count and count() or 0) do new[i]=inspect(i) end
    return new
end
local function readPrices()
    local ok,new=pcall(examine)
    offers=ok and new or {}
    for _,item in pairs(offers) do
        if N.Discounts then N.Discounts.Record(item.id,item.price,item.size)
        else N.db.vendor[item.id]=item.price/item.size end
    end
    N.Refresh()
end
local function buyer()
    return BuyMerchantItem or (C_MerchantFrame and C_MerchantFrame.BuyItem)
end
local function build(list)
    local cart={visit=visit,group=N.db.group,rows={},total=0,busy=batch~=nil,missing={},visible=next(list)~=nil}
    local snap=snapshot()
    local key={visit,N.UsesBags() and 1 or 0}
    local remaining=15 -- bound work in a click, even for an enormous plan
    for _,id in ipairs(ids) do
        local need=N.Missing(id)
        local offer
        for _,v in pairs(list) do
            if v.id==id and v.allowed==true and (v.stock==-1 or (integer(v.stock) and v.stock>=v.size)) and v.limit>=v.size
                and (not offer or v.slot<offer.slot) then offer=v end
        end
        if need>0 then
            key[#key+1]=id.."/"..need
            local qty=0
            if offer then
                local size=offer.size
                local want=math.ceil(need/size)*size
                local stock=offer.stock
                local max=integer(stock) and (stock-stock%size) or want
                qty=math.min(want,max,remaining*offer.limit)
                if qty>0 then
                    remaining=remaining-math.ceil(qty/offer.limit)
                    local cost=qty/size*offer.price
                    local row={id=id,slot=offer.slot,need=need,qty=qty,size=size,price=offer.price,cost=cost,limit=offer.limit}
                    cart.rows[#cart.rows+1]=row
                    cart.total=cart.total+cost
                    key[#key+1]=table.concat({id,row.slot,size,row.price,qty,row.limit},"/")
                end
            end
            if qty<need then cart.missing[#cart.missing+1]=N.Name(id) end
        end
    end
    cart.key=table.concat(key,";")
    if cart.busy then cart.reason="Warte auf die Bestätigung des Händlers."
    elseif #cart.rows==0 then cart.reason=#cart.missing==0 and "Alle Phiolen vorhanden." or "Keine passenden Phiolen verfügbar."
    elseif not snap or not integer(N.ReadBagCount(13423)) then cart.reason="Taschen oder Gold noch nicht lesbar."
    elseif not buyer() then cart.reason="Händlerkauf ist hier nicht verfügbar."
    elseif snap.gold<cart.total then cart.reason="Zu wenig Gold für diesen Einkauf."
    elseif InCombatLockdown and InCombatLockdown() then cart.reason="Im Kampf ist kein Einkauf möglich." end
    return cart
end
function V.Plan()
    if active then return build(offers) end
end
-- Only the player's button handler calls Buy. No timer or merchant event
-- submits or retries an order. Inspect the live slots again at click time.
function V.Buy(displayed)
    if not active or not displayed or displayed.visit~=visit then return false,"Bitte Händlerangebot neu öffnen." end
    if displayed.group~=N.db.group then return false,"Kategorie gewechselt. Prüfe den neuen Phiolenkauf." end
    if displayed.reason then return false,displayed.reason end
    if batch or issuing then return false,"Der vorige Einkauf läuft noch." end
    local ok,new=pcall(examine)
    if not ok then return false,"Händlerangebot nicht lesbar." end
    local cart=build(new)
    if cart.key~=displayed.key or cart.total~=displayed.total then
        readPrices()
        return false,"Preise oder Bedarf geändert. Prüfe den neuen Einkauf."
    end
    if cart.reason then return false,cart.reason end
    baseline=snapshot()
    if not baseline or baseline.gold<cart.total then return false,"Goldstand prüfen." end
    local order={left={}}
    batch=order
    issuing=true
    local stopped=false
    for _,row in ipairs(cart.rows) do
        local remaining=row.qty
        while remaining>0 do
            local amount=math.min(remaining,row.limit)
            local success,fresh=pcall(inspect,row.slot)
            if not active or visit~=cart.visit or cart.group~=N.db.group or not success or not fresh or fresh.id~=row.id
                or fresh.size~=row.size or fresh.price~=row.price or fresh.limit<amount or fresh.allowed~=true
                or (fresh.stock~=-1 and (not integer(fresh.stock) or fresh.stock<amount)) then stopped=true;break end
            -- The quantity argument is in individual items, not packs.
            local sent,result=pcall(buyer(),row.slot,amount)
            if not sent or result==false then stopped=true;break end
            order[row.id]=row
            order.left[row.id]=(order.left[row.id] or 0)+amount
            remaining=remaining-amount
        end
        if stopped then break end
    end
    issuing=false
    if not next(order.left) then
        batch=nil;readPrices()
        return false,"Kein Kauf gesendet. Händler und Taschen prüfen."
    end
    checkLater(order)
    N.Refresh()
    return true,stopped and "Nur ein Teil wurde angefragt. Bitte Taschen prüfen." or "Phiolen angefragt. Warte auf die Bestätigung."
end
local events=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_LOGIN","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","PLAYER_MONEY","BAG_UPDATE_DELAYED"}) do
    pcall(events.RegisterEvent,events,e)
end
events:SetScript("OnEvent",function(_,event)
    if not N.db then return end
    if event=="PLAYER_LOGIN" then install()
    elseif event=="MERCHANT_SHOW" then
        install()
        visit=visit+1
        active=true
        if not batch then baseline=snapshot() end
        readPrices()
    elseif event=="MERCHANT_CLOSED" then
        active=false
        if batch then pcall(reconcile) end
        N.Refresh()
    elseif active and event=="MERCHANT_UPDATE" then readPrices()
    elseif active or batch then pcall(reconcile) end
end)
