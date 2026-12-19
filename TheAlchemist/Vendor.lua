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
    local getID=GetMerchantItemID or api.GetItemID
    local getLink=GetMerchantItemLink or api.GetItemLink
    local id=getID and getID(i)
    if not id and getLink then
        local link=getLink(i)
        id=link and tonumber(link:match("item:(%d+)"))
    end
    local info
    if not id and api.GetItemInfo then
        info=api.GetItemInfo(i)
        id=info and info.itemID
    end
    if not id or not N.Items[id] or not N.Items[id].vendor then return end
    local price,size,extended,stock,allowed
    info=info or (api.GetItemInfo and api.GetItemInfo(i))
    if info then
        if info.itemID and info.itemID~=id then return end
        price,size,extended=info.price,info.stackCount,info.hasExtendedCost
        stock,allowed=info.numAvailable,info.isPurchasable
    elseif GetMerchantItemInfo then
        local _,_,p,q,s,a,_,extra=GetMerchantItemInfo(i)
        price,size,extended,stock,allowed=p,q,extra,s,a
    end
    if extended or not integer(price) or price==0 or not integer(size) or size==0 then return end
    local getMax=GetMerchantItemMaxStack or api.GetItemMaxStack
    local limit=getMax and getMax(i) or size
    if not integer(limit) then limit=0 end
    return {id=id,price=price,size=size,slot=i,stock=stock,allowed=allowed,limit=limit-limit%size}
end
local function examine()
    local count=GetMerchantNumItems or (C_MerchantFrame and C_MerchantFrame.GetNumItems)
    local new={}
    -- One uncached item must not hide valid vials in other slots. The buy
    -- path still checks the exact displayed basket and every slot afresh.
    for i=1,(count and count() or 0) do
        local ok,item=pcall(inspect,i)
        if ok then new[i]=item end
    end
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
local function merchantShown()
    return MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown()
end
local function opened()
    install()
    if active then readPrices();return end
    visit=visit+1
    active=true
    if not batch then baseline=snapshot() end
    readPrices()
    -- The first event can precede the inventory, even without a later
    -- MERCHANT_UPDATE. Retry reads only, bounded to this merchant visit.
    local ticket=visit
    for _,delay in ipairs({.2,.6,1.5,3}) do
        C_Timer.After(delay,function()
            if not active or ticket~=visit or issuing or batch then return end
            if delay==.6 or not next(offers) or #V.Plan().missing>0 then readPrices() end
        end)
    end
end
function V.Rescan()
    if active then readPrices()
    elseif merchantShown() then opened() end
    return V.Plan()
end
local function buyer()
    return BuyMerchantItem or (C_MerchantFrame and C_MerchantFrame.BuyItem)
end
-- Merchant batch limits and stack sizes in a player's bags can differ.
local function stackSize(id)
    local api=C_Item or {}
    local n=api.GetItemMaxStackSizeByID and api.GetItemMaxStackSizeByID(id)
    if integer(n) and n>0 then return n end
    local info=api.GetItemInfo or GetItemInfo
    if info then n=select(8,info(id)) end
    if integer(n) and n>0 then return n end
end
local function bagSpace(rows,snap)
    local api=C_Container or {}
    local free=api.GetContainerNumFreeSlots or GetContainerNumFreeSlots
    if not free then return end
    local slots=api.GetContainerNumSlots or GetContainerNumSlots
    local info=api.GetContainerItemInfo or GetContainerItemInfo
    local getID=api.GetContainerItemID or GetContainerItemID
    local byID={}
    for _,r in ipairs(rows) do
        r.stack=stackSize(r.id)
        if not r.stack then return end
        r.room=0
        r.unseen=snap and snap.bags[r.id] or 0
        if r.unseen>0 then byID[r.id]=r end
    end
    local total=0
    local reagent=Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
    for bag=0,NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
        local known,count,family=pcall(free,bag)
        if bag==0 and not (known and integer(count)) then return end
        -- Exclude quivers, profession bags and the dedicated reagent bag.
        if known and integer(count) and bag~=reagent and bag<=(NUM_BAG_SLOTS or 4)
            and (family==0 or (bag==0 and family==nil)) then
            total=total+count
        end
        -- Only count known, unlocked stacks. Without slot details we can
        -- still use confirmed empty slots, never guess from bag totals.
        if next(byID) and slots and info then
            local ok,length=pcall(slots,bag)
            for slot=1,ok and integer(length) and length or 0 do
                local read,data,n,locked,_,_,_,_,_,_,id=pcall(info,bag,slot)
                if type(data)=="table" then id,n,locked=data.itemID,data.stackCount,data.isLocked end
                if read and n and not id and getID then read,id=pcall(getID,bag,slot) end
                local r=read and byID[id]
                if r and integer(n) and n>0 and n<=r.unseen then
                    if not locked and n<r.stack then r.room=r.room+r.stack-n end
                    r.unseen=r.unseen-n
                    if r.unseen==0 then byID[id]=nil end
                    if not next(byID) then break end
                end
            end
        end
    end
    return total
end
local function packs(row,room,calls)
    return math.min(row.want,room-room%row.size,calls*row.limit)
end
local function allocate(cart,rows,snap)
    if #rows==0 then return end
    local ok,free=pcall(bagSpace,rows,snap)
    if not ok or not free then cart.spaceUnknown=true;return end
    cart.freeSlots,cart.slotsUsed=free,0
    if free==0 then cart.spaceLimited=true;return end
    local calls=15 -- bound work in a click, even for an enormous plan
    for _,r in ipairs(rows) do
        r.qty=packs(r,r.room,calls)
        calls=calls-math.ceil(r.qty/r.limit)
    end
    -- Share one budget across all vial types. Fill partial stacks first,
    -- then give each new slot to the largest remaining useful stack.
    while cart.slotsUsed<free-1 do
        local best,amount,gain=nil,nil,0
        for _,r in ipairs(rows) do
            local qty=packs(r,r.room+r.stack,calls+math.ceil(r.qty/r.limit))
            local extra=math.min(qty,r.need)-r.qty
            if extra>gain then best,amount,gain=r,qty,extra end
        end
        if not best then break end
        calls=calls+math.ceil(best.qty/best.limit)-math.ceil(amount/best.limit)
        best.qty,best.room=amount,best.room+best.stack
        cart.slotsUsed=cart.slotsUsed+1
    end
    for _,r in ipairs(rows) do
        local room=r.room+(free-1-cart.slotsUsed)*r.stack
        if r.qty<r.want and room<r.qty+r.size then cart.spaceLimited=true end
    end
end
local function build(list)
    local cart={visit=visit,group=N.db.group,rows={},total=0,busy=batch~=nil,missing={},visible=next(list)~=nil,planned=false}
    local snap=snapshot()
    local key={visit,N.UsesBags() and 1 or 0}
    local rows={}
    for _,id in ipairs(ids) do
        local need=N.Missing(id)
        if N.Need(id)>0 then cart.planned=true end
        local offer
        for _,v in pairs(list) do
            if v.id==id and v.allowed==true and (v.stock==-1 or (integer(v.stock) and v.stock>=v.size)) and v.limit>=v.size
                and (not offer or v.slot<offer.slot) then offer=v end
        end
        if need>0 then
            key[#key+1]=id.."/"..need
            if offer then
                local size=offer.size
                local want=math.ceil(need/size)*size
                local stock=offer.stock
                if integer(stock) then want=math.min(want,stock-stock%size) end
                rows[#rows+1]={id=id,slot=offer.slot,need=need,qty=0,size=size,
                    price=offer.price,limit=offer.limit,want=want}
            else
                cart.missing[#cart.missing+1]=N.Name(id)
            end
        end
    end
    allocate(cart,rows,snap)
    for _,row in ipairs(rows) do
        if row.qty>0 then
            row.cost=row.qty/row.size*row.price
            cart.rows[#cart.rows+1]=row
            cart.total=cart.total+row.cost
            key[#key+1]=table.concat({row.id,row.slot,row.size,row.price,row.qty,row.limit},"/")
        end
        if row.qty<row.need then cart.missing[#cart.missing+1]=N.Name(row.id) end
    end
    cart.key=table.concat(key,";")
    if cart.busy then cart.reason="Warte auf die Bestätigung des Händlers."
    elseif cart.spaceUnknown then cart.reason="Taschenplatz oder Stapelgröße unbekannt. Bitte erneut prüfen."
    elseif #cart.rows==0 then
        if cart.spaceLimited then cart.reason="Zu wenig Platz. Ein Taschenplatz muss frei bleiben."
        elseif #cart.missing>0 then cart.reason="Keine passenden Phiolen verfügbar."
        elseif not cart.planned then cart.reason="Kein offener Phiolenbedarf in dieser Kategorie."
        else cart.reason="Alle Phiolen vorhanden." end
    elseif not snap or not integer(N.ReadBagCount(13423)) then cart.reason="Taschen oder Gold noch nicht lesbar."
    elseif not buyer() then cart.reason="Händlerkauf ist hier nicht verfügbar."
    elseif snap.gold<cart.total then cart.reason="Zu wenig Gold für diesen Einkauf."
    elseif InCombatLockdown and InCombatLockdown() then cart.reason="Im Kampf ist kein Einkauf möglich." end
    return cart
end
function V.Plan()
    if active then return build(offers) end
end
function V.ShowPanel(cart)
    return cart and cart.visible and (cart.busy or #cart.rows>0 or #cart.missing>0)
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
        return false,"Preise, Platz oder Bedarf geändert. Prüfe den neuen Einkauf."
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
for _,e in ipairs({"PLAYER_LOGIN","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","PLAYER_MONEY","BAG_UPDATE_DELAYED",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW","PLAYER_INTERACTION_MANAGER_FRAME_HIDE"}) do
    pcall(events.RegisterEvent,events,e)
end
events:SetScript("OnEvent",function(_,event,kind)
    if not N.db then return end
    if event=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event=="PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        local merchant=Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
        if not merchant or kind~=merchant then return end
        event=event=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "MERCHANT_SHOW" or "MERCHANT_CLOSED"
    end
    if event=="PLAYER_LOGIN" then
        install()
        if merchantShown() then opened() end
    elseif event=="MERCHANT_SHOW" then opened()
    elseif event=="MERCHANT_CLOSED" then
        active=false
        if batch then pcall(reconcile) end
        N.Refresh()
    elseif event=="MERCHANT_UPDATE" then
        if active then readPrices() elseif merchantShown() then opened() end
    elseif active and event=="BAG_UPDATE_DELAYED" and not batch and not next(offers) then
        reconcile()
        readPrices()
    elseif active or batch then pcall(reconcile) end
end)
