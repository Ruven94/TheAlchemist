local _,N=...
local S={}
N.Supply=S

-- Supply is observed stock, not an order book, a sale or a sniper price.
-- Never reconstruct it from saved price quotes or from a planned basket.
local floor=math.floor
local hour,life=3600,72*3600
local history,minutes,cache
local function supported(id)
    return N.Items[id] and not N.Items[id].vendor and id~=13423
end
local function count(n)
    return type(n)=="number" and n>=0 and n<=99999990000 and floor(n)==n
end
local function recent(stamp,now,span)
    return count(stamp) and stamp>0 and stamp<=now and stamp>now-span
end
local function valid(stamp,total,one,five,full,price,now,span)
    if not recent(stamp,now,span) or type(full)~="boolean"
        or not count(total) or not count(one) or not count(five)
        or one>five or five>total or (total==0 and not full) then return false end
    -- A complete empty market really has zero units. An own-only market
    -- may have a positive total but no competitor's buyout price.
    if price==nil then return five==0 end
    return count(price) and price>0 and one>0
end

-- Compact saved tuples: time, total, +1%, +5%, complete, optional price.
-- Each ring has one extra slot for the two partly covered end buckets.
-- A newer incomplete scan must not erase a complete sample in its bucket.
local function put(store,id,step,span,stamp,total,one,five,full,price)
    local rows=store[id]
    if not rows then rows={};store[id]=rows end
    local size=span/step+1
    local slot=floor(stamp/step)%size+1
    local partial=slot+size
    if not full then
        if rows[slot] and rows[slot][1]>=stamp then return end
        slot=partial
    elseif rows[partial] and rows[partial][1]<=stamp then
        rows[partial]=nil
    end
    local old=rows[slot]
    if not old or old[1]<=stamp then
        rows[slot]={stamp,total,one,five,full,price}
    end
end
local function restore(prior,now,step,span)
    local store={}
    if type(prior)=="table" then
        for id,rows in pairs(prior) do
            if supported(id) and type(rows)=="table" then
                for _,r in pairs(rows) do
                    if type(r)=="table" and valid(r[1],r[2],r[3],r[4],r[5],r[6],now,span) then
                        put(store,id,step,span,r[1],r[2],r[3],r[4],r[5],r[6])
                    end
                end
            end
        end
    end
    return store
end
function S.Init(db)
    local now=N.Now()
    history=restore(db.supplyHistory,now,300,life)
    minutes=restore(db.supplyMinutes,now,10,hour)
    db.supplyHistory,db.supplyMinutes=history,minutes
    cache={}
end
function S.Record(id,q)
    if not history or not supported(id) or type(q)~="table" or q.web then return end
    local now=N.Now()
    if not valid(q.stamp,q.total,q.one,q.five,q.full,q.price,now,life) then return end
    put(history,id,300,life,q.stamp,q.total,q.one,q.five,q.full,q.price)
    if q.stamp>now-hour then put(minutes,id,10,hour,q.stamp,q.total,q.one,q.five,q.full,q.price) end
    cache[id]=nil
end

local function earlier(a,b) return a.stamp<b.stamp end
local function localSeries(store,id,now,span)
    local out={}
    for _,r in pairs(store[id] or {}) do
        if recent(r[1],now,span) then
            out[#out+1]={stamp=r[1],total=r[2],one=r[3],five=r[4],full=r[5],price=r[6],web=false}
        end
    end
    table.sort(out,earlier)
    return out
end
local function feed(id,now)
    local data=N.WebPrices
    if type(data)~="table" or data.market~="eu-2-111" or not recent(data.generated,now,life)
        or type(data.rows)~="table" or type(data.rows[id])~="table"
        or not N.Trends or not N.Trends.WebStatus or not N.Trends.WebStatus(now) then return end
    return data.rows[id],data.generated
end
local function webSeries(raw,generated,now)
    local hourly,out={},{}
    for _,r in pairs(raw) do
        if type(r)=="table" and recent(r[1],now,life) and r[1]<=generated
            and count(r[2]) and r[2]>0 and (r[3]==1 or r[3]==2)
            and count(r[6]) and r[6]>0 and count(r[7]) and r[6]<=r[7] then
            local h=floor(r[1]/hour)
            if not hourly[h] or hourly[h].stamp<r[1] then
                -- The web book includes our auctions in both figures. It
                -- does not report +1%, so deliberately leave that field nil.
                hourly[h]={stamp=r[1],price=r[2],total=r[7],five=r[6],full=true,web=true}
            end
        end
    end
    for _,q in pairs(hourly) do out[#out+1]=q end
    table.sort(out,earlier)
    return out
end
local function mixed(mine,web)
    local covered,extra,out={},{},{}
    for _,q in ipairs(mine) do
        if q.full then covered[floor(q.stamp/hour)]=true end
    end
    for _,q in ipairs(web) do
        if not covered[floor(q.stamp/hour)] then
            out[#out+1]=q
            extra[q.stamp]=true
        end
    end
    -- Keep partial local observations for the chart, except when an exact
    -- timestamp is already backed by a complete web snapshot.
    for _,q in ipairs(mine) do
        if not extra[q.stamp] then out[#out+1]=q end
    end
    table.sort(out,earlier)
    return out
end

-- Views are read-only and cached per item and server second. A new scan
-- invalidates only its item. A changed market must invalidate web views
-- even if the player changes character within that same second.
local function view(id,now,mode)
    if not cache or not supported(id) then return {rows={}} end
    if mode~="local" and mode~="minutes" and mode~="web" then mode="mixed" end
    local c=cache[id]
    if not c or c.now~=now then
        c={now=now}
        cache[id]=c
    end
    if mode=="minutes" then
        if not c.minutes then c.minutes={rows=localSeries(minutes,id,now,hour)} end
        return c.minutes
    end
    if mode~="web" and not c.mine then c.mine={rows=localSeries(history,id,now,life)} end
    if mode=="local" then return c.mine end
    local raw,generated=feed(id,now)
    if not c.web or c.raw~=raw or c.generated~=generated then
        c.web={rows=raw and webSeries(raw,generated,now) or {}}
        c.raw,c.generated,c.mixed=raw,generated,nil
    end
    if mode=="web" then return c.web end
    if #c.web.rows==0 then return c.mine end
    if not c.mixed then c.mixed={rows=mixed(c.mine.rows,c.web.rows)} end
    return c.mixed
end
function S.Series(id,now,mode)
    return view(id,now or N.Now(),mode).rows
end

function S.Summary(id,now,mode)
    now=now or N.Now()
    local entry=view(id,now,mode)
    if entry.summary then return entry.summary end
    local latest=entry.rows[#entry.rows]
    local out={latest=latest,hours=0,stale=latest and now-latest.stamp>3*hour or false}
    entry.summary=out
    -- A minute graph still compares to the character's local 72h history.
    local rows=mode=="minutes" and S.Series(id,now,"local") or entry.rows
    local values,lastHour={},nil
    local target=latest and latest.full and latest.stamp-3*hour
    local distance=hour/2
    for i=#rows,1,-1 do
        local q=rows[i]
        if q.full then
            -- One vote per UTC hour, always the last complete observation.
            local h=floor(q.stamp/hour)
            if h~=lastHour and #values<72 then
                lastHour=h
                values[#values+1]=q.total
            end
            if target and math.abs(q.stamp-target)<=distance then
                out.prior=q
                distance=math.abs(q.stamp-target)
            end
        end
    end
    local n=#values
    out.hours=n
    if n>=6 then
        table.sort(values)
        out.median=(values[floor((n+1)/2)]+values[floor(n/2)+1])/2
        if latest and latest.full and out.median>0 then out.ratio=100*latest.total/out.median end
    end
    if out.prior and out.prior.total>0 then
        out.delta=100*(latest.total-out.prior.total)/out.prior.total
    end
    return out
end
