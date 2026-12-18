local _, NS = ...
local floor, min = math.floor, math.min
-- FIFO costing. A lot can be backed by an invoice or by an explicit stock
-- entry. Unknown costs and substituted market values must stay distinguishable.
local function add(id, qty, total, quality, stamp)
    local stock=NS.db.stock
    stock[id]=stock[id] or {}
    local list=stock[id]
    local entry={qty=qty,cost=total,level=quality or 0,stamp=stamp or NS.Now()}
    local pos=#list+1
    while pos>1 and list[pos-1].stamp>entry.stamp do pos=pos-1 end
    table.insert(list,pos,entry)
end
function NS.Stock(id)
    local count,cost,level=0,0,0
    for _,lot in ipairs(NS.db.stock[id] or {}) do
        count=count+lot.qty
        cost=cost and lot.cost and cost+lot.cost
        level=math.max(level,lot.level)
    end
    return count,cost,level
end
function NS.SetStock(id,qty,total)
    if not NS.Items[id] or qty<0 or (qty>0 and not total) then return end
    NS.db.stock[id]={}
    if qty>0 then add(id,qty,total,0) end
end
local function purchase(id,qty,net,stamp)
    local db=NS.db
    add(id,qty,net,0,stamp)
    db.lastBuy=db.lastBuy or {}
    if not db.lastBuy[id] or stamp>=db.lastBuy[id].stamp then
        db.lastBuy[id]={qty=qty,net=net,stamp=stamp}
    end
end
function NS.VendorReceipt(id,qty,net)
    if NS.Items[id] and NS.Items[id].vendor and qty>0 and net>0 then
        purchase(id,qty,net,NS.Now())
    end
end

-- Split total copper proportionally. The last portion always takes the exact
-- remainder, including odd prices for the two oils of a single craft.
local function take(id,qty,stamp)
    local list=NS.db.stock[id] or {}
    local n,cost,quality=qty,0,0
    while n>0 and list[1] and list[1].stamp<=stamp+5 do
        local lot=list[1]
        local count=min(n,lot.qty)
        if lot.cost then
            local part=floor(lot.cost*count/lot.qty+0.5)
            cost=cost+part
            lot.cost=lot.cost-part
        else
            quality=2
        end
        quality=math.max(quality,lot.level)
        n=n-count
        lot.qty=lot.qty-count
        if lot.qty==0 then table.remove(list,1) end
    end
    if n>0 then
        local estimate
        if NS.Items[id].product then estimate=NS.Recipe(id,false,false,n).cost
        elseif id==3824 then
            estimate=NS.ShadowPlan(n,false).cost
        elseif id==13423 then
            local batches=math.ceil(n/2)
            local eel,vial=NS.Basket(13422,batches),NS.Basket(3372,batches)
            if eel.unit and vial.unit then estimate=floor((eel.unit+vial.unit)*n/2+.5) end
        else estimate=NS.Basket(id,n).cost end
        -- A vendor price is not proof of purchase either.
        if estimate==nil then quality=2
        else
            cost=cost+estimate
            quality=math.max(quality,1)
        end
    end
    if quality==2 then return nil,2 end
    return cost,quality
end

function NS.Crafted(spell)
    local id=NS.Spells[spell]
    if not id or not NS.db then return end
    local stamp, total, quality=NS.Now(),0,0
    local function use(mat,n)
        local amount,level=take(mat,n,stamp)
        quality=math.max(quality,level)
        total=total and amount and total+amount
    end
    local item=NS.Items[id]
    for mat,n in pairs(item.reagents) do use(mat,n) end
    add(id,item.yield or 1,total,quality,stamp)
    if item.product then
        local db=NS.db
        -- The player may have switched categories during a running batch.
        if NS.SavedRemaining(id)>0 then db.done[id]=(db.done[id] or 0)+1 end
    end
    NS.Refresh()
end

local function logSale(id,qty,net,stamp,gross,fee,manual,cost)
    local value,level=take(id,qty,stamp)
    local rec={id=id,qty=qty,net=net,gross=gross,fee=fee,stamp=stamp,manual=manual,
               basis=value,level=level,override=cost}
    table.insert(NS.db.history,rec)
    return rec
end
function NS.RecordMail(record)
    local db=NS.db
    if not db or not record.key or db.seen[record.key] or not NS.Items[record.id] then return false end
    if not record.net or record.net<0 or not record.qty or record.qty<=0 then return false end
    local stamp=record.stamp or NS.Now()
    db.seen[record.key]=NS.Now()
    local id=record.id
    if record.kind=="purchase" then
        purchase(id,record.qty,record.net,stamp)
    elseif record.kind=="sale" and NS.Items[id].product then
        logSale(id,record.qty,record.net,stamp,record.gross,record.fee)
        NS.Print(NS.Items[id].short.."  +"..NS.Money(record.net).." g netto ("..record.qty.." verkauft)")
    elseif record.kind=="sale" then
        -- Raw materials resold on the AH no longer belong to future flask batches.
        take(id,record.qty,stamp)
        return false
    else return false end
    return true
end
function NS.ManualSale(id,qty,net,cost)
    return logSale(id,qty,net,NS.Now(),nil,nil,true,cost)
end
local basisNames={[0]="FIFO",[1]="Schätzung",[2]="offen"}
function NS.Basis(rec)
    if rec.override~=nil then return rec.override,0,"Eintrag" end
    return rec.basis,rec.level,basisNames[rec.level]
end
-- Both the report and the chart use net receipts. Only the full report
-- totals the estimated profit separately from confirmed profit.
local function addProfit(result,v)
    local cost,level=NS.Basis(v)
    if not cost then result.unknown=result.unknown+v.qty
    elseif level==0 then
        result.real=result.real+v.net-cost
        result.known=result.known+v.qty
    else
        if result.estimated~=nil then result.estimated=result.estimated+v.net-cost end
        result.approx=result.approx+v.qty
    end
end
-- Mail timestamps estimate payment arrival. Manual entries use entry time.
-- Invoices can arrive out of order, so scan once before rendering the chart.
function NS.SaleHours(id,now,window)
    now=now or NS.Now()
    local hours,cutoff={},now-(window or 72)*3600
    local summary=window and {real=0,known=0,approx=0,unknown=0}
    for _,v in ipairs(NS.db.history) do
        if v.id==id and not v.excluded and v.stamp>cutoff and v.stamp<=now then
            local hour=floor(v.stamp/3600)
            local bucket=hours[hour]
            if not bucket then
                bucket={real=0,known=0,approx=0,unknown=0}
                hours[hour]=bucket
            end
            addProfit(bucket,v)
            if summary then addProfit(summary,v) end
        end
    end
    if summary then return hours,summary end
    return hours
end
function NS.Report(days,product)
    local result={sold=0,net=0,real=0,estimated=0,known=0,approx=0,unknown=0,rows={}}
    -- Keep both comparisons on the same cutoff and exclusion rules. An
    -- individual product only narrows the rows and selection statistics.
    local group=type(product)=="string" and product or NS.Items[product] and NS.Items[product].group
    if group then
        result.category={real=0,known=0,approx=0,unknown=0}
        result.overall={real=0,known=0,approx=0,unknown=0}
    end
    local cutoff=days and days>0 and NS.Now()-days*86400 or 0
    for i=#NS.db.history,1,-1 do
        local v=NS.db.history[i]
        if v.stamp>=cutoff then
            local item=NS.Items[v.id]
            local inGroup=group and item and item.group==group
            if group and not v.excluded then
                addProfit(result.overall,v)
                if inGroup then addProfit(result.category,v) end
            end
            if not product or product==v.id or (product==group and inGroup) then
                result.rows[#result.rows+1]=v
                if not v.excluded then
                    result.net=result.net+v.net
                    result.sold=result.sold+v.qty
                    addProfit(result,v)
                end
            end
        end
    end
    return result
end
