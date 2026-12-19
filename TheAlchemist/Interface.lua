local _, N = ...
local ui, win, mini, dialog = {}, nil, nil, nil
local A=N.Auction
local ahVisit,awaiting=0,false
local W,H,RAIL=948,578,88
local money=N.Money
-- Dark glass, jade tincture and brass. Keep profit, loss and web data distinct.
local ink,panel,edge,jade,gold,white="101C19","1A2D26","40594B","8AE2B0","F2CE85","F4F3E8"
local dim,muted,red,green,blue="BCD0C2","A0B4A7","FF9586","B2EC81","ACCAFF"
local colors={
    primary="1B4939", button="283C34", input="0A1512",
    shadow="050E0B", lab="24352A", stripe="14241F",
    custom="503B24", rim="7D764F", tooltip="0F1E19",
    section="243930", raid="372F50", raidTop="AE92DE",
    plot="0F201C", grid="243831", raidKey="584470",
    raidText="D8BFFD", average="CCA45E", webLine="87B3F4",
    ahLine="68C99E", costLine="E8B364", column="253F35",
    row="214537", activeTab="284737", tab="1A3028",
    masthead="142A22",
    brass="BE965A", unlearned="502528", unlearnedAlt="452125",
}
local function col(c) return tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255 end
local function tint(t,c) t:SetTextColor(col(c)) end
local function paint(t,c) t:SetColorTexture(col(c)) end
local function sign(n) return n and (n>0 and green or n<0 and red or white) or muted end
local function point(f,p,x,y,w,h)
    f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    f:SetSize(w,h)
    return f
end
local function rect(p,x,y,w,h,c,layer,subLevel)
    local f=point(p:CreateTexture(nil,layer or "BACKGROUND",nil,subLevel or 0),p,x,y,w,h)
    paint(f,c)
    return f
end
local function label(p,x,y,w,h,text,color,size,align)
    local f=point(p:CreateFontString(nil,"OVERLAY","GameFontHighlight"),p,x,y,w,h)
    local path=f:GetFont()
    if path then f:SetFont(path,size or 12,"") end
    f:SetJustifyH(align or "LEFT")
    f:SetWordWrap(false)
    f:SetText(text or "")
    tint(f,color or white)
    return f
end
local function set(t,s,c)
    t:SetText(s or "")
    if c then tint(t,c) end
end
local function tip(b,fn)
    local function draw(self)
        GameTooltip:ClearLines()
        local head,info=fn(self)
        if not head then return end
        GameTooltip:AddLine(head,.95,.81,.52,true)
        if info then GameTooltip:AddLine(info,.85,.91,.84,true) end
        GameTooltip:Show()
    end
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        draw(self)
    end)
    b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    return draw
end
local function button(p,x,y,w,h,str,click,accent,alchemy)
    local b
    if alchemy then
        local ok,action=pcall(CreateFrame,"Button",nil,p,"InsecureActionButtonTemplate")
        if ok and action then
            b=action
            b:SetAttribute("useOnKeyDown",false)
            b:SetAttribute("type1","spell")
            b:SetAttribute("spell1",N.Craft.AlchemyName())
            b:RegisterForClicks("LeftButtonUp")
        else
            alchemy=false
            click=N.Craft.OpenProfession
        end
    end
    b=point(b or CreateFrame("Button",nil,p),p,x,y,w,h)
    b.bg=rect(b,0,0,w,h,accent and colors.primary or colors.button)
    b.txt=label(b,2,0,w-4,h,str,accent and jade or white,12,"CENTER")
    b.rule=rect(b,0,h-2,w,2,accent and jade or edge,"BORDER")
    local over=b:CreateTexture(nil,"HIGHLIGHT")
    over:SetAllPoints(b)
    over:SetColorTexture(.51,.89,.69,.22)
    b:SetScript(alchemy and "PostClick" or "OnClick",function(self,mouse)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        if ui.focus then
            local field=ui.focus
            field:ClearFocus()
            if self.purchase and field.invalid then return end
        end
        click(self,mouse)
    end)
    return b
end
local function openTrend(id)
    if ui.focus then ui.focus:ClearFocus() end
    N.Trends.Select(id)
    N.Show("trends")
end
local function icon(p,x,y,id,size,click)
    local f=point(CreateFrame(click and "Button" or "Frame",nil,p),p,x,y,size,size)
    f:EnableMouse(true)
    if click then f:SetScript("OnClick",function(self) GameTooltip:Hide();click(self.id) end) end
    local t=f:CreateTexture(nil,"ARTWORK")
    t:SetAllPoints(f); t:SetTexCoord(.07,.93,.07,.93)
    f.update=function(new)
        f.id=new
        local get=C_Item and C_Item.GetItemIconByID or GetItemIcon
        t:SetTexture((get and get(new)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    end
    f.update(id)
    f:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.id)
        else GameTooltip:SetHyperlink("item:"..self.id) end
        if click==openTrend then GameTooltip:AddLine("Klick für Preistrends",.54,.89,.69) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return f
end
local function header(p,y,cols)
    for _,v in ipairs(cols) do label(p,v[1],y,v[2],20,v[3],dim,11,v[4] or "RIGHT") end
end
local function num(p,x,y,w) return label(p,x,y,w,21,"",white,12,"RIGHT") end
local function feedback(s)
    N.status=s
    if ui.status then set(ui.status,s,dim) end
end
local function edit(p,x,y,w,apply,limit,errorText)
    local b=point(CreateFrame("EditBox",nil,p),p,x,y,w,23)
    b:SetAutoFocus(false)
    b:SetFontObject(GameFontHighlight)
    b:SetJustifyH("RIGHT")
    b:SetTextInsets(3,6,0,0)
    b:SetMaxLetters(limit or 16)
    rect(b,0,0,w,23,colors.input)
    b.line=rect(b,0,22,w,1,edge,"BORDER")
    b:SetScript("OnEditFocusGained",function(self)
        ui.focus=self
        self.invalid=false
        if ui.syncKey then ui.syncKey() end
        paint(self.line,gold)
        self:HighlightText()
    end)
    b:SetScript("OnTextChanged",function(self,user) if user then self.dirty=true end end)
    b:SetScript("OnEscapePressed",function(self)
        self.dirty=false
        self:SetText(self.last or "")
        self:ClearFocus()
    end)
    b:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    b:SetScript("OnEditFocusLost",function(self)
        if ui.focus==self then ui.focus=nil end
        paint(self.line,edge)
        self:HighlightText(0,0)
        if self.dirty and apply then
            self.dirty=false
            if apply(self:GetText())==false then
                self.invalid=true
                self:SetText(self.last or "")
                feedback(errorText or "Ungültige Eingabe. Preise in Gold eingeben, etwa 0,254 oder 25s40c.")
            end
            N.Refresh()
        end
        if ui.syncKey then N.Refresh() end
    end)
    return b
end
local function populate(b,s,c)
    if not b:HasFocus() then
        b.last=s or ""
        b:SetText(b.last)
        b:SetCursorPosition(0)
        tint(b,c or gold)
    end
end
local function sourceText(id)
    local price,kind,q=N.Price(id)
    local msg=kind
    if q and q.stamp then msg=msg.."  "..date("%d.%m. %H:%M",q.stamp) end
    if q and q.days then msg=msg.."  ("..q.days.." Tage)" end
    if q and q.quantity then msg=msg.."\n"..q.quantity.." Stück auf dem günstigsten Preisniveau." end
    if not N.Items[id].product then
        local b=N.Basket(id,N.Missing(id))
        msg=N.BasketText(b)
        if b.parts and b.unit then msg=msg.."\nDas Feld zeigt den durchschnittlichen Stückpreis." end
    end
    if kind=="Vorlage" then msg=msg.."\nStartwert aus deiner Excel-Tabelle, kein aktuelles Angebot." end
    if kind=="Manuell" then
        msg=msg.."\nFixiert. Zum Entsperren Feld leeren und Enter drücken."
        local actual=N.db.quotes[id]
        if actual and actual.price then msg=msg.."\nLetzter AH-Preis: "..money(actual.price).." g" end
    end
    return N.Name(id),msg.."\nStückpreis in Gold. Enter übernimmt, Esc verwirft."
end
local function priceBox(p,x,y,w,id,aim,sniper)
    local field=edit(p,x,y,w,function(text)
        local price=N.Parse(text)
        if price==false then return false end
        local t=aim and N.db.aim or N.db.manual
        t[id]=price
        if sniper and price and N.Sniper.Mode(id)=="percent" then N.Sniper.SetMode(id,"fixed") end
        if not N.Items[id].product and not N.Items[id].vendor then N.CheckLimits() end
        feedback(aim and "Zielpreis aktualisiert." or (price and "Manueller Preis fixiert. Zum Entsperren Feld leeren." or "Automatischer Preis wieder aktiv."))
    end)
    tip(field,function()
        if sniper then return "Festpreis pro Stück in Gold","Entspricht dem Ziel im Einkauf. Die Eingabe wechselt von Prozent zu Fest. Beides bleibt aktiv. Leer nutzt einen manuellen Preis, falls vorhanden." end
        if aim then return "Zielpreis in Gold","Leer übernimmt den aktuellen Preis. 0 bedeutet kostenlos." end
        return sourceText(id)
    end)
    field.update=function(basket)
        local price=aim and N.db.aim[id] or nil
        if not aim then
            if basket and basket.qty>0 then price=basket.unit else price=N.Price(id) end
        end
        local color=aim and blue or (N.db.manual[id]~=nil and gold or white)
        populate(field,price and money(price) or "",color)
    end
    return field
end
local function drag(f,key)
    f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local x,y=self:GetCenter()
        if x and y then
            local s=self:GetScale()
            N.db.points[key]={x*s/UIParent:GetWidth(),y*s/UIParent:GetHeight()}
        end
    end)
end
local function place(f,key)
    local pos=N.db.points[key]
    f:ClearAllPoints()
    if pos then
        f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",pos[1]*UIParent:GetWidth()/f:GetScale(),pos[2]*UIParent:GetHeight()/f:GetScale())
    elseif key=="mini" then f:SetPoint("RIGHT",UIParent,"RIGHT",-38,10)
    else f:SetPoint("CENTER",UIParent,"CENTER",0,15) end
end
local function panelFrame(p,x,y,w,h)
    local f=point(CreateFrame("Frame",nil,p),p,x,y,w,h)
    rect(f,0,0,w,h,panel)
    return f
end
local function openSearch(id,qty)
    if A.IsBusy() then A.Stop() end
    local ok,reason
    if id then ok,reason=A.Search(id,qty and qty>0 and qty or nil,N.Deal(id) and N.Limit(id) or nil)
    else ok,reason=A.Shopping(N.List(true)) end
    if ok then N.PauseWatch() end
    feedback(ok and "Suche in Auctionator geöffnet. TheAlchemist bleibt offen." or reason)
    N.Refresh()
end
local scanScopes={
    group={label="Kategorie",next="plan"},
    plan={label="Plan",next="all"},
    all={label="Alles",next="group"},
}
local function scan()
    if A.IsBusy() then N.PauseWatch();A.Stop(); return end
    local mode=IsShiftKeyDown and IsShiftKeyDown() and "plan" or N.ScanScope()
    local ok,reason=A.Scan(N.MarketIDs(mode))
    if not ok then feedback(reason) end
end
local function moneyOrDash(n)
    return n and (money(n).." g") or "–"
end
local function shortPct(v,signed)
    if not v then return "–" end
    if v~=0 and math.abs(v)<.005 then return (signed and (v<0 and "-" or "+") or "").."<0,01 %" end
    local fmt=signed and v~=0 and "%+.2f" or "%.2f"
    return (fmt:format(v):gsub("%.",",")).." %"
end
local function newPage(key)
    local page=point(CreateFrame("Frame",nil,win),win,RAIL+16,101,W-32,439)
    ui.pages[key]=page
    page:Hide()
    return page
end

-- Modal entry for receipts and corrections. Nothing is saved on cancellation.
local function closeDialog()
    if dialog then dialog:Hide() end
end
local function entry(title,fields,save,note,alternate)
    if not dialog then
        dialog=panelFrame(win,250+RAIL/2,104,448,322)
        local shield=point(CreateFrame("Frame",nil,win),win,0,0,W+RAIL,H)
        shield:EnableMouse(true);shield:SetFrameLevel(win:GetFrameLevel()+28)
        local overlay=rect(shield,0,0,W+RAIL,H,colors.shadow);overlay:SetAlpha(.70)
        dialog.shield=shield
        dialog:SetFrameLevel(win:GetFrameLevel()+32)
        dialog:EnableMouse(true)
        rect(dialog,0,0,448,3,jade,"BORDER")
        dialog.heading=label(dialog,18,12,412,30,"",gold,16)
        dialog.note=label(dialog,18,45,414,48,"",dim,12)
        dialog.note:SetWordWrap(true)
        dialog.fields={}
        for i=1,3 do
            local y=91+(i-1)*40
            dialog.fields[i]={caption=label(dialog,18,y,216,25,""),input=edit(dialog,234,y,194,nil,22)}
        end
        dialog.error=label(dialog,18,210,412,32,"",red,12)
        button(dialog,18,266,104,33,"Abbrechen",closeDialog)
        local function submit(only)
            local vals={}
            for i,f in ipairs(dialog.spec) do
                local raw=dialog.fields[i].input:GetText()
                local v
                if f.qty then
                    v=tonumber(raw)
                    if not v or v<0 or v>999999 or v~=math.floor(v) then v=false end
                else v=N.Parse(raw) end
                if v==false or (not f.optional and v==nil) then
                    set(dialog.error,"Bitte prüfen: "..f[1]);return
                end
                vals[i]=v
            end
            local issue=dialog.apply(vals,only)
            if issue then set(dialog.error,issue);return end
            closeDialog(); N.Refresh()
        end
        dialog.alternate=button(dialog,129,266,156,33,"Nur diese Sorte",function() submit(true) end)
        button(dialog,292,266,136,33,"Übernehmen",function() submit(false) end,true)
        dialog:SetScript("OnHide",function(self)
            self.shield:Hide()
            for _,f in ipairs(self.fields) do f.input:ClearFocus() end
        end)
    end
    set(dialog.heading,title);set(dialog.note,note);set(dialog.error,"")
    dialog.alternate:SetShown(alternate==true)
    dialog.spec,dialog.apply=fields,save
    for i,slot in ipairs(dialog.fields) do
        local spec=fields[i]
        slot.caption:SetShown(spec~=nil);slot.input:SetShown(spec~=nil)
        if spec then
            set(slot.caption,spec[1]);slot.input:ClearFocus()
            populate(slot.input,spec[2] or "")
        end
    end
    dialog.shield:Show();dialog:Show()
    if ui.updateVendor then ui.updateVendor();ui.updateStrip() end
    if #fields>0 then dialog.fields[1].input:SetFocus() end
end

local function openTree(id)
    if not N.InGroup(id) then return end
    ui.treeId=id
    ui.treePlan=false
    N.Show("tree")
end
local function recipeLink(p,x,y,w,h,id)
    local b=point(CreateFrame("Button",nil,p),p,x,y,w,h)
    local hover=b:CreateTexture(nil,"HIGHLIGHT")
    hover:SetAllPoints(b);hover:SetColorTexture(.51,.89,.69,.14)
    b:SetScript("OnClick",function()
        if ui.focus then ui.focus:ClearFocus() end
        GameTooltip:Hide()
        openTree(id)
    end)
    tip(b,function()
        local known=N.Craft.Learned(id)
        local text=known==false and "|cffff9586Nicht erlernt|r" or known and "Rezept erlernt" or "Lernstatus offen. Öffne deine Alchemie zum Abgleich."
        return N.Name(id),text.."\nKlick öffnet den Rezeptbaum mit Mengen, Preisstaffeln und Kosten."
    end)
end
local groupOrder={"flasks","elixirs","potions","protections"}
local groupTitle={flasks="Flasks",elixirs="Elixiere",potions="Potions",protections="Protections"}
local function groupRail(p)
    local tabs={}
    for i,key in ipairs(groupOrder) do
        local b=button(p,9,60+(i-1)*121,86,117,groupTitle[key],function()
            N.SwitchCategory(key)
        end)
        b.txt:ClearAllPoints()
        b.txt:SetPoint("TOPLEFT",b,"TOPLEFT",1,-58)
        b.txt:SetSize(84,23)
        b.mark=rect(b,0,0,3,117,gold,"BORDER")
        b.badge=point(b:CreateTexture(nil,"ARTWORK"),b,25,17,36,36)
        b.badge:SetTexCoord(.07,.93,.07,.93)
        b.amount=label(b,1,80,84,20,"",dim,11,"CENTER")
        tabs[key]=b
        tip(b,function()
            return groupTitle[key],"Wechselt die Kategorie im aktuellen Fenster. Nur ihr Plan zählt für Preise, Einkauf und Sniper. Mengen und Fortschritt der anderen Kategorien bleiben erhalten."
        end)
    end
    return function()
        for key,b in pairs(tabs) do
            local on=key==N.db.group
            local get=C_Item and C_Item.GetItemIconByID or GetItemIcon
            b.badge:SetTexture((get and get(N.Groups[key][1])) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local n=0
            for _,id in ipairs(N.Groups[key]) do n=n+N.SavedRemaining(id) end
            set(b.amount,n>0 and (n.." offen") or "–",n>0 and jade or muted)
            b.mark:SetShown(on)
            paint(b.bg,on and colors.activeTab or colors.tab)
            paint(b.rule,on and colors.brass or edge)
            tint(b.txt,on and gold or dim)
        end
    end
end

local function profitTip(id,aim)
    local a=N.Calc(id,aim)
    local lines={
        (aim and "Ziel" or "Aktuell").."   ·   "..moneyOrDash(a.profit).." / Stück   ·   Rendite "..shortPct(a.profit and a.cost and a.cost>0 and a.profit/a.cost*100 or nil,true),
        not a.cost and "Preis oder Menge fehlt." or a.estimated and "Einkauf geschätzt. Details unter Kosten." or "Einkauf durch Preisstaffeln und Händlerpreise belegt.",
        "Marktverlauf   ·   "..N.db.fee.." % AH   ·   inkl. Phiolen"
    }
    local data=N.Trends.Profitability(id)
    for _,h in ipairs({24,72}) do
        local t=data and data[h]
        if t and t.count>0 then
            lines[#lines+1]=("\n%d h   ·   %d Stundenwerte"):format(h,t.count)..
                (t.estimated>0 and ("   ·   %d geschätzt"):format(t.estimated) or "")
            lines[#lines+1]="Median   "..moneyOrDash(t.medianProfit).." / Stück   ·   "..shortPct(t.medianROI,true)
            lines[#lines+1]="Im Plus   "..shortPct(t.positive).."   ·   Ab 5 % Rendite   "..shortPct(t.above5)
        else
            lines[#lines+1]="\n"..h.." h   ·   Keine vergleichbaren Preise."
        end
    end
    lines[#lines+1]="\nHistorische Marktpreise ohne manuelle Ziele. Fehlende Stunden zählen nicht. Gebuchte Gewinne stehen unter Verkäufe."
    return N.Name(id),table.concat(lines,"\n")
end

-- A high number of listed units is competition, not a count of sales.
-- Grey keeps missing, incomplete and old observations out of the signal.
local function supplyState(s)
    if not s.latest or not s.latest.full or s.stale or not s.ratio then
        return "Angebot unklar","778B80"
    end
    if s.ratio<80 then return "Geringes Angebot","61DC85" end
    if s.ratio<=120 then return "Mittleres Angebot","FFDF57" end
    return "Hohes Angebot",red
end
local function supplyCount(q,key)
    if not q or q[key]==nil then return "–" end
    return (q.full and "" or "mind. ")..q[key]
end
local function supplyTime(q,seconds)
    if not q then return "Kein Scan" end
    return (q.web and "Web " or "AH ")..date(seconds and "%H:%M:%S" or "%d.%m. %H:%M",q.stamp)
end
local function supplyTip(id)
    local text=supplyState(N.Supply.Summary(id,N.Now()))
    return text
end
local function supplyLight(layer,y,id)
    local b=point(CreateFrame("Button",nil,layer),layer,137,y+3,20,22)
    rect(b,4,5,12,12,ink)
    local lamp=rect(b,5,6,10,10,muted,"BORDER")
    for _,offset in ipairs({{5,6},{13,6},{5,14},{13,14}}) do
        rect(b,offset[1],offset[2],2,2,ink,"ARTWORK")
    end
    rect(b,3,4,14,14,jade,"HIGHLIGHT"):SetAlpha(.25)
    b:SetScript("OnClick",function() GameTooltip:Hide();openTrend(id) end)
    local draw=tip(b,function() return supplyTip(id) end)
    return function(now)
        local _,c=supplyState(N.Supply.Summary(id,now))
        paint(lamp,c)
        if GameTooltip:IsOwned(b) then draw(b) end
    end
end
local function overview()
    local p=newPage("overview")
    label(p,6,0,128,25,"Rot · Nicht erlernt",red,11)
    label(p,134,0,632,25,"Punkt · Angebot     ~ Einkauf geschätzt     – Wert fehlt     ·     Maus über Gewinn für 24 und 72 h",dim,11)
    local check=button(p,773,0,143,25,"Rezepte prüfen",function()
        N.Craft.CheckRecipes()
    end,false,true)
    tip(check,function()
        return "Rezeptstatus prüfen","Öffnet deine Alchemie zum Abgleich aller vier Kategorien. Ungeprüfte Rezepte bleiben neutral. Fehlende Zutaten ändern die Farbe nicht."
    end)
    local recheck=button(p,773,0,143,25,"Erneut prüfen",N.Craft.CheckRecipes)
    tip(recheck,function() return "Rezeptstatus prüfen","Liest die geöffnete Alchemie erneut aus. Deine Berufsfilter bleiben erhalten." end)
    local sums,groups={},{}
    rect(p,0,30,916,70,panel)
    local sumTitle=label(p,12,30,150,20,"",dim,11)
    header(p,30,{{158,55,"Menge"},{220,120,"Einkauf"},{348,105,"AH-Abzug"},{467,126,"Nettoerlös"},{604,129,"Gewinn gesamt"},{745,149,"Mehrgewinn"}})
    for i=1,2 do
        local y=51+(i-1)*23
        label(p,12,y,144,21,i==1 and "Aktuell" or "Zielpreise",i==1 and jade or blue,13)
        sums[i]={num(p,158,y,55),num(p,220,y,120),num(p,348,y,105),num(p,467,y,126),num(p,604,y,129),num(p,745,y,149)}
    end
    header(p,101,{{9,146,"Produkt","LEFT"},{162,52,"Plan"},{224,67,"Preis","LEFT"},{286,90,"Verkauf"},{388,88,"Kosten"},{484,96,"Break-even"},{588,86,"AH-Gebühr"},{686,96,"Gewinn/Stk."},{794,110,"Gesamt"}})
    local function build(key)
        local rows={}
        local layer=point(CreateFrame("Frame",nil,p),p,0,0,916,439)
        layer:Hide()
        groups[key]={layer=layer,rows=rows}
        for i,id in ipairs(N.Groups[key]) do
            local r={lines={}}
            rows[i]=r
            local y=122+(i-1)*53
            r.base=id==N.Lab and colors.lab or i%2==1 and panel or colors.stripe
            r.bg=rect(layer,0,y,916,51,r.base)
            r.mark=rect(layer,0,y,3,51,gold,"BORDER")
            r.ic=icon(layer,8,y+12,id,26,openTree)
            local name=N.Items[id].short
            r.title=label(layer,39,y+3,99,22,name,jade,#name>=15 and 11 or 12)
            recipeLink(layer,37,y,100,51,id)
            r.supply=supplyLight(layer,y,id)
            r.src=label(layer,40,y+26,119,20,"",dim,11)
            r.qty=edit(layer,161,y+14,54,function(text)
                local q=tonumber(text) or (text=="" and 0)
                if not q or q<0 or q>9999 or q~=math.floor(q) then return false end
                N.db.qty[id]=q
                N.db.done[id]=math.min(q,N.db.done[id] or 0)
            end,4,"Gib eine ganze Menge von 0 bis 9999 ein.")
            r.qty:SetScript("OnTabPressed",function(self)
                local step=IsShiftKeyDown() and -1 or 1
                self:ClearFocus()
                if self.invalid then self:SetFocus();return end
                rows[(i-1+step)%#rows+1].qty:SetFocus()
            end)
            tip(r.qty,function()
                return N.Name(id), (id==N.Lab and "Das Labor bleibt aus der Flask-Summe ausgenommen.\n" or "")..
                    "Ganze Menge von 0 bis 9999. Tab und Umschalt+Tab wechseln die Zeile. Der Einkauf berücksichtigt den Herstellungsfortschritt."
            end)
            for j=1,2 do
                local ty=y+1+(j-1)*25
                label(layer,225,ty,64,22,j==1 and "Aktuell" or "Ziel",j==1 and jade or blue,11)
                r.lines[j]={price=priceBox(layer,285,ty,92,id,j==2),cost=num(layer,388,ty,88),be=num(layer,484,ty,96),
                    fee=num(layer,588,ty,86),unit=num(layer,686,ty,96),total=num(layer,794,ty,110)}
                local costHint=point(CreateFrame("Frame",nil,layer),layer,386,ty,92,23)
                costHint:EnableMouse(true)
                tip(costHint,function()
                    local a=N.Calc(id,j==2)
                    local estimated,items=N.CostEvidence(a.recipe,true)
                    local title=not a.cost and "Einkauf unvollständig" or estimated and "Einkauf geschätzt" or "Einkauf zum Scanzeitpunkt belegt"
                    local goal=a.qty>0 and ("Plan für "..a.qty.." Stück. Gemeinsame Zutaten zählen innerhalb dieser Kategorie.") or "Planmenge 0. Die Vorschau gilt für ein Stück."
                    return title,goal.."\n\n"..table.concat(items,"\n").."\n\nAngebote sind nicht reserviert. Der Verkaufspreis ist eine Annahme."
                end)
                local hover=point(CreateFrame("Frame",nil,layer),layer,484,ty,96,23)
                hover:EnableMouse(true)
                tip(hover,function()
                    local a=N.Calc(id,j==2)
                    local n=a.required
                    local note=n and ("Zur Deckung der Charge musst du "..n.." von "..a.qty.." Stück verkaufen.") or "Menge, Kosten und Verkaufspreis prüfen."
                    if n and n>a.qty then note="Bei diesem Preis deckt selbst der Verkauf aller "..a.qty.." Stück die Kosten nicht." end
                    return "Break-even   /   "..(j==1 and "Aktuell" or "Ziel"),"Mindestpreis pro Stück: "..moneyOrDash(a.be).."\n"..note
                end)
                local history=point(CreateFrame("Button",nil,layer),layer,682,ty,227,23)
                history:SetScript("OnClick",function() GameTooltip:Hide();openTrend(id) end)
                tip(history,function() return profitTip(id,j==2) end)
            end
        end
    end
    for _,key in ipairs(groupOrder) do build(key) end
    p.update=function()
        local key=N.db.group
        local open=N.Craft.Mode()~=nil
        check:SetShown(not open)
        recheck:SetShown(open)
        for k,g in pairs(groups) do g.layer:SetShown(k==key) end
        set(sumTitle,groupTitle[key].." gesamt")
        local current=N.Totals(false,key)
        for j,f in ipairs(sums) do
            local a=j==1 and current or N.Totals(true,key)
            set(f[1],a.qty);set(f[2],(a.cost and a.estimated and "~ " or "")..money(a.cost));set(f[3],money(a.cut));set(f[4],money(a.net))
            set(f[5],money(a.profit),sign(a.profit))
            local diff=j==2 and a.profit and current.profit and a.profit-current.profit or nil
            set(f[6],money(diff),sign(diff))
        end
        local now=N.Now()
        for i,id in ipairs(N.Groups[key]) do
            local r=groups[key].rows[i]
            r.ic.update(id)
            r.supply(now)
            local missing=N.Craft.Learned(id)==false
            paint(r.bg,missing and (i%2==1 and colors.unlearned or colors.unlearnedAlt) or r.base)
            r.mark:SetShown(missing or id==N.Lab)
            paint(r.mark,missing and red or gold)
            tint(r.title,missing and "FFD1C8" or jade)
            local _,src=N.Price(id)
            set(r.src,src,src=="Manuell" and gold or dim)
            populate(r.qty,tostring(N.db.qty[id] or 0))
            for j,line in ipairs(r.lines) do
                local a=N.Calc(id,j==2)
                line.price.update()
                set(line.cost,(a.cost and a.estimated and "~ " or "")..money(a.cost),a.cost and a.estimated and gold or white)
                set(line.fee,money(a.cut))
                set(line.be,money(a.be),gold);set(line.unit,money(a.profit),sign(a.profit));set(line.total,money(a.total),sign(a.total))
            end
        end
    end
end

local treeOrder={
    [13510]={8846,13423,13468,8925},
    [13512]={13463,13465,13468,8925},
    [13511]={13463,13467,13468,8925},
    [274276]={248823,13467,248822,18256},
    [279990]={273125,13463,8925},
    [13459]={13463,3824,8925},
}
for _,id in ipairs(N.Products) do
    if not treeOrder[id] then
        local order={}
        for mat in pairs(N.Items[id].recipe) do order[#order+1]=mat end
        table.sort(order,function(a,b)
            local x,y=N.Items[a],N.Items[b]
            if x.vendor~=y.vendor then return not x.vendor end
            local qa,qb=N.Items[id].recipe[a],N.Items[id].recipe[b]
            if qa~=qb then return qa>qb end
            return a<b
        end)
        treeOrder[id]=order
    end
end
local function tree()
    local p=newPage("tree")
    button(p,0,0,142,27,"< Übersicht",function() N.Show("overview") end)
    local single=button(p,152,0,102,27,"1 Flask",function() ui.treePlan=false;N.Refresh() end)
    local plan=button(p,260,0,118,27,"Plan",function() ui.treePlan=true;N.Refresh() end)
    local hint=label(p,389,0,391,27,"",dim,11,"CENTER")
    button(p,790,0,126,27,"Herstellen",function() N.Show("craft") end)
    local top=panelFrame(p,256,37,404,76)
    rect(top,0,0,404,2,jade,"BORDER")
    local root=icon(top,13,16,13510,43)
    local title=label(top,68,6,329,22,"",gold,14)
    local unit=label(top,68,28,330,20,"",white,12)
    local gain=label(top,68,49,330,20,"",jade,12)
    local costTag=label(p,5,45,239,24,"HERSTELLUNGSKOSTEN",dim,11,"RIGHT")
    local cost=label(p,5,70,239,30,"",gold,18,"RIGHT")
    label(p,673,45,240,24,"VERKAUF NACH AH-GEBÜHR",dim,11)
    local net=label(p,673,70,240,30,"",white,18)
    rect(p,457,113,2,14,edge)
    local four=rect(p,110,126,696,2,edge)
    local three=rect(p,226,126,464,2,edge)
    local two=rect(p,342,126,232,2,edge)
    local function node(x,y,h)
        local l=panelFrame(p,x,y,220,h)
        local r={frame=l,bar=rect(l,0,0,220,2,edge,"BORDER")}
        r.ic=icon(l,96,7,13463,28)
        r.name=label(l,3,36,214,21,"",white,12,"CENTER")
        r.count=label(l,3,57,214,19,"",dim,12,"CENTER")
        r.value=label(l,3,76,214,23,"",gold,14,"CENTER")
        if h>108 then r.src=label(l,3,99,214,20,"",dim,11,"CENTER") end
        l:EnableMouse(true)
        tip(l,function() return N.Name(r.id),r.tooltip end)
        return r
    end
    local mid={}
    for i=1,4 do
        local x=(i-1)*232
        mid[i]=node(x,140,123)
        mid[i].link=rect(p,x+109,126,2,14,edge)
    end
    local split=point(CreateFrame("Frame",nil,p),p,0,263,576,31)
    rect(split,341,0,2,15,jade)
    rect(split,225,14,234,2,jade)
    rect(split,225,15,2,16,jade)
    rect(split,457,15,2,16,jade)
    local eel,vial=node(116,294,104),node(348,294,104)
    local shadowDetail=point(CreateFrame("Frame",nil,p),p,0,264,916,138)
    local shadowChildren={node(0,294,104),node(232,294,104),node(464,294,104)}
    rect(shadowDetail,457,0,2,15,jade)
    rect(shadowDetail,109,14,466,2,jade)
    for i=0,2 do rect(shadowDetail,109+i*232,15,2,15,jade) end
    local shadowMode=button(p,696,294,220,27,"",function()
        N.db.shadowMode=({auto="craft",craft="buy",buy="auto"})[N.db.shadowMode] or "auto"
        N.CheckLimits()
        N.Refresh()
    end)
    tip(shadowMode,function()
        return "Schattenöl planen","Auto vergleicht Kauf und Herstellung. Wenn das Rezept fehlt, wähle Kaufen. Vier Fadeleaf, vier Grave Moss und eine Leaded Vial ergeben zwei Öl. Überschüssiges Öl bleibt im Bestand."
    end)
    local shadowNote=label(p,696,324,220,75,"",dim,12)
    shadowNote:SetWordWrap(true)
    local extra=panelFrame(p,0,282,916,116)
    local side=panelFrame(p,581,282,335,116)
    local oilInfo=label(side,13,7,310,24,"",jade,13)
    local oilHint=label(side,13,35,310,73,"",dim,12)
    oilHint:SetWordWrap(true)
    label(extra,14,6,879,23,"Preisstaffeln der Hauptzutat",jade,13)
    local tiers=label(extra,14,33,889,45,"",white,13)
    tiers:SetWordWrap(true)
    local explanation=label(extra,14,80,889,26,"",dim,12)
    local status=button(p,0,406,916,28,"",function() N.Discounts.Cycle() end)
    tip(status,N.Discounts.Status)
    local function draw(r,v)
        r.id=v.id
        r.ic.update(v.id)
        set(r.name,N.Name(v.id))
        local b=v.basket
        local price=moneyOrDash(v.unit)
        if b and b.size and v.unit and v.unit~=math.floor(v.unit) then
            price=(("%.5f"):format(v.unit/10000):gsub("%.",",")).." g"
        end
        set(r.count,v.qty.." × "..price.." / Stk.")
        set(r.value,v.cost and moneyOrDash(v.cost) or (b and b.source=="Kein Preis" and "Preis fehlt" or "Menge fehlt"),v.cost and gold or red)
        if b then
            r.tooltip=N.BasketText(b)
            if b.qty~=v.qty then
                r.tooltip=r.tooltip.."\nAnteil dieser Sorte: "..v.qty.." Stück für "..moneyOrDash(v.cost)
            end
        else
            r.tooltip="Je Ansatz 1 Aal und 1 Leaded Vial für 2 Öl. Beide Zutaten sind im Ölpreis enthalten."
        end
        if r.src then set(r.src,b and (b.source=="Kein Preis" and "Im AH scannen" or b.short and (b.amount.." / "..b.qty.." verfügbar") or b.source) or "Selbst hergestellt",b and b.short and red or dim) end
        paint(r.bar,v.cost and (b and edge or jade) or red)
    end
    p.update=function()
        local id=ui.treeId or 13510
        local lab=id==N.Lab
        local nmat=#treeOrder[id]
        two:SetShown(nmat==2);three:SetShown(nmat==3);four:SetShown(nmat==4)
        for i,node in ipairs(mid) do
            local left=(i-1)*232+(4-nmat)*116
            node.frame:SetShown(i<=nmat)
            node.link:SetShown(i<=nmat)
            node.frame:ClearAllPoints()
            node.frame:SetPoint("TOPLEFT",p,"TOPLEFT",left,-140)
            node.link:ClearAllPoints()
            node.link:SetPoint("TOPLEFT",p,"TOPLEFT",left+109,-126)
        end
        local q=N.db.qty[id] or 0
        local usePlan=ui.treePlan and q>0
        local r=N.Recipe(id,false,usePlan)
        local price=N.Price(id)
        local take=price and (price-N.Cut(price))*r.qty
        local profit=take and r.cost and take-r.cost
        set(plan.txt,"Plan ("..q..")",usePlan and jade or dim)
        set(single.txt,lab and "1 Labor" or N.Items[id].flask and "1 Flask" or "1 Stück",usePlan and dim or jade)
        paint(single.bg,usePlan and colors.button or colors.primary)
        paint(plan.bg,usePlan and colors.primary or colors.button)
        set(hint,lab and (usePlan and "Zusatzbedarf nach den geplanten Rezepten." or "Labor separat kalkuliert. Keine Umlage auf Flasks.") or usePlan and "Gemeinsame Zutaten anteilig zum Planpreis." or "Einzelrezept mit den günstigsten verfügbaren Mengen.")
        set(cost,moneyOrDash(r.cost))
        set(net,moneyOrDash(take))
        root.update(id)
        set(title,r.qty.." × "..N.Name(id))
        set(unit,"Verkauf   "..moneyOrDash(price).." je Stück")
        set(gain,"Gewinn   "..moneyOrDash(profit),sign(profit))
        local oil=id==13510
        local shadow=id==13459 and r.shadow
        extra:SetShown(not oil and not shadow)
        shadowMode:SetShown(not not shadow)
        shadowNote:SetShown(not not shadow)
        local brewed=shadow and shadow.craft>0 or false
        shadowDetail:SetShown(brewed)
        for _,child in ipairs(shadowChildren) do child.frame:SetShown(brewed) end
        for _,f in ipairs({split,side,eel.frame,vial.frame}) do f:SetShown(oil) end
        if oil then
            local a,b=r.materials[13422],r.materials[3372]
            local subtotal=a.cost and b.cost and a.cost+b.cost
            local n=r.qty*6
            r.materials[13423]={id=13423,qty=n,unit=subtotal and subtotal/n,cost=subtotal}
            draw(eel,a);draw(vial,b)
            set(oilInfo,(n/2).." Ansätze ergeben "..n.." Öl")
            set(oilHint,"Je Ansatz 1 Aal und 1 Leaded Vial.\nBeide Zutaten stecken bereits im Ölpreis.\n"..(N.UsesBags() and "Vorhandenes Öl mindert den Einkauf." or "Dein Öl vom Einkaufsstart bleibt reserviert."))
        elseif shadow then
            local names={auto="Auto",craft="Brauen",buy="Kaufen"}
            set(shadowMode.txt,"Shadow Oil   ·   "..names[N.db.shadowMode],jade)
            set(shadowNote,("%d %s · %d kaufen\nNur Kauf   %s\nNur Brauen   %s"):format(
                shadow.craft,shadow.craft==1 and "Ansatz" or "Ansätze",shadow.buy,
                moneyOrDash(shadow.buyCost),moneyOrDash(shadow.craftSpend or shadow.craftCost)))
            if brewed then
                for i,mat in ipairs({3818,3369,3372}) do draw(shadowChildren[i],shadow.materials[mat]) end
            end
        else
            local main=r.materials[treeOrder[id][1]]
            local b,items=main.basket,{}
            for i,t in ipairs(b.parts or {}) do
                if i>6 then items[#items+1]="weitere Stufen im Tooltip";break end
                items[i]=t.qty.." × "..moneyOrDash(t.total/t.qty)
            end
            local line=#items>0 and table.concat(items,"   +   ") or b.source
            local paid=b.amount>b.qty and ("Einkauf "..moneyOrDash(b.cash).."   ·   Verbrauch "..moneyOrDash(b.cost)) or moneyOrDash(b.cost)
            set(tiers,b.qty.." × "..N.Name(main.id).."     "..line.."     =     "..paid)
            set(explanation,b.source=="Kein Preis" and "Im AH scannen oder den Stückpreis im Einkauf eingeben." or b.short and ("Nur "..b.amount.." von "..b.qty.." erfasst. Kein Gesamtpreis bis zur nächsten ausreichenden Abfrage.") or
                lab and "Der Einkauf fasst Dreamfoil und Crystal Vials zusammen. Die Kosten des Labors bleiben separat." or
                "Zeige auf eine Zutatenkarte für die Preisstaffeln. Die Herstellung bewertet verbrauchte Phiolen, der Einkauf ganze Packungen.",b.short and red or dim)
        end
        for i,mat in ipairs(treeOrder[id]) do draw(mid[i],r.materials[mat]) end
        set(status.txt,(N.Discounts.Status()),dim)
    end
end

local function planRecipe(id)
    if not id then feedback("Wähle in Alchemie zuerst ein unterstütztes Rezept aus.");return end
    local q=math.max(1,N.db.qty[id] or 0)
    entry("Plan   /   "..N.Items[id].short,{{"Menge",tostring(q),qty=true}},function(v,only)
        if v[1]>9999 then return "Bitte höchstens 9999 Stück planen." end
        if only then
            for _,other in ipairs(N.Groups[N.Items[id].group]) do
                if other~=id then N.SetPlan(other,0) end
            end
        end
        N.SwitchCategory(N.Items[id].group)
        N.SetPlan(id,v[1]); feedback("Rezept übernommen. Die Einkaufsliste ist aktualisiert.")
    end,"„Übernehmen“ öffnet die zugehörige Kategorie. „Nur diese Sorte“ setzt dort die anderen Planmengen und ihren Fortschritt auf 0.",true)
end
-- Each row keeps its own item handlers. Only reposition when the active
-- category changes, never under a purchase button during a scan.
local function activeRows(p,rows,y,step,productGap)
    if p.rowsFor~=N.db.group then
        local active={}
        for _,r in ipairs(rows) do
            local visible=N.InGroup(r.id)
            r.frame:SetShown(visible)
            if visible then
                local top=y+#active*step+(N.Items[r.id].product and (productGap or 0) or 0)
                r.frame:ClearAllPoints()
                r.frame:SetPoint("TOPLEFT",p,"TOPLEFT",0,-top)
                active[#active+1]=r
                r.base=#active%2==1 and panel or colors.stripe
                if r.stripe then paint(r.stripe,r.base) end
            end
        end
        p.rowsFor,p.active=N.db.group,active
    end
    return p.active
end
local function materialInfo(id)
    local counted,total=N.Pending(id),N.Transit.Pending(id)
    local lines={
        "Bedarf: "..N.Need(id),
        "In der Tasche: "..N.Count(id),
        "Davon reserviert: "..N.Reserved(id),
    }
    if not N.Items[id].vendor then
        lines[#lines+1]="Unterwegs: "..total
        if total>0 then
            lines[#lines+1]="Davon angerechnet: "..counted
            for _,group in ipairs(groupOrder) do
                local n=N.Transit.Pending(id,group)
                if n>0 then lines[#lines+1]="   "..groupTitle[group].."   ·   "..n end
            end
        end
    end
    lines[#lines+1]="Noch fehlend: "..N.Missing(id)
    return N.Name(id),table.concat(lines,"\n")
end
local function shopping()
    local p=newPage("shopping")
    local rows={}
    local top=label(p,4,0,176,26,"",white,12)
    local bags=button(p,184,0,154,27,"",function()
        local use=N.ToggleBags()
        N.CheckLimits()
        feedback(use and "Die Einkaufsliste berücksichtigt alle Materialien in deinen Taschen." or
            "Dein aktueller Vorrat bleibt reserviert. Neue Zugänge zählen weiter. Für die Post gilt der separate Schalter.")
        N.Refresh()
    end)
    tip(bags,function()
        return "Eigene Materialien berücksichtigen","An zieht den Inhalt deiner Taschen ab, auch fertiges Öl und Phiolen. Aus reserviert deinen jetzigen Vorrat für andere Zwecke. Neue Einkäufe und frisch gebrautes Öl zählen weiter. Die Gewinnrechnung bleibt unverändert."
    end)
    local mail=button(p,344,0,132,27,"",function()
        local shared=N.ToggleSharedMail()
        N.CheckLimits()
        feedback(shared and "Offene AH-Käufe zählen für alle Reiter." or
            "Offene AH-Käufe zählen nur für den Reiter, in dem du sie getätigt hast.")
        N.Refresh()
    end)
    tip(mail,function()
        return "Noch nicht abgeholte AH-Käufe",
            "Bei „Alle Reiter“ zählt jeder passende Kauf. Bei „Dieser Reiter“ bleibt z. B. Traumblatt für Elixiere beim Planen von Tränken außen vor.\n\nDas Addon merkt sich Käufe bis zum Neuladen oder Ausloggen. Nach dem Abholen gilt der Schalter für eigene Materialien."
    end)
    local recipe=button(p,482,0,140,27,"Rezept übernehmen",function() planRecipe(N.Selected()) end)
    tip(recipe,function() return "Alchemie-Rezept übernehmen","Wähle ein unterstütztes Rezept in Alchemie und plane direkt die benötigte Menge." end)
    local restart=button(p,628,0,108,27,"Neuer Einkauf",function()
        entry("Neuer Einkauf",{},function()
            for _,id in ipairs(N.ActiveProducts()) do N.db.done[id]=0 end
            N.ResetReserve(true);N.CheckLimits()
        end,"Setzt den Fortschritt dieser Kategorie zurück. Bei ausgeschalteten eigenen Materialien wird ihr jetziger Vorrat neu reserviert. Preise und Verkäufe bleiben erhalten.")
    end)
    tip(restart,function() return "Herstellungsfortschritt zurücksetzen","Die Planmengen aus der Übersicht gelten erneut vollständig. Bei ausgeschalteten eigenen Materialien wird der aktuelle Vorrat neu reserviert." end)
    button(p,742,0,174,27,"Fehlendes in Auctionator",function() openSearch() end)
    header(p,32,{{8,170,"Zutat","LEFT"},{176,53,"Bedarf"},{236,50,"Tasche"},{291,50,"Fehlt"},{350,84,"Ø aktuell"},{442,84,"Zielpreis"},{536,91,"Einkauf"},{634,95,"Zum Ziel"},{740,104,"Preisquelle","LEFT"},{851,57,"Suche"}})
    for i,id in ipairs(N.Materials) do
        local p=point(CreateFrame("Frame",nil,p),p,0,55,916,26)
        local y=0
        local r={id=id,frame=p,stripe=rect(p,0,y,916,26,panel),ic=icon(p,5,y+4,id,21,not N.Items[id].vendor and openTrend or nil),name=label(p,32,y+4,145,21,"",white,12),
          need=num(p,176,y+4,53),bag=num(p,236,y+4,50),miss=num(p,291,y+4,50),
          price=priceBox(p,350,y+3,84,id,false),target=priceBox(p,442,y+3,84,id,true),
          now=num(p,535,y+4,92),aim=num(p,634,y+4,95),src=label(p,740,y+4,105,21,"",dim,11)}
        local amounts=point(CreateFrame("Frame",nil,p),p,176,y,166,26)
        amounts:EnableMouse(true)
        tip(amounts,function()
            return materialInfo(id)
        end)
        if not N.Items[id].vendor then
            button(p,856,y+3,52,23,"AH",function() openSearch(id,N.Missing(id)) end)
        else r.packs=label(p,849,y+3,60,23,"Händler",dim,11,"RIGHT") end
        rows[i]=r
    end
    local total=label(p,5,380,754,24,"",gold,12)
    local checkVials=button(p,767,379,149,23,"Phiolen prüfen",function()
        ui.reopenVendor()
        local cart=N.Vendor.Rescan()
        local note=cart and (cart.reason or (cart.spaceLimited and "Teilkauf möglich. Ein Taschenplatz bleibt frei.") or "Phiolen bereit. Bitte Mengen und Preis prüfen.") or
            "Öffne einen Händler für Alchemiebedarf."
        feedback(groupTitle[N.db.group].."   ·   "..note)
        N.Refresh()
    end)
    tip(checkVials,function()
        return "Phiolen prüfen","Liest die Händlerangebote erneut und öffnet die Leiste bei Bedarf. Erst „Phiolen kaufen“ gibt Gold aus."
    end)
    local detail=button(p,0,405,714,30,"",function() N.Discounts.Cycle() end)
    tip(detail,N.Discounts.Status)
    local start=button(p,726,405,190,30,"Einkauf starten",function()
        if N.db.trip then N.EndTrip()
        else N.BeginTrip() end
    end,true)
    tip(start,function()
        if N.db.trip then return "Einkauf beenden","Stoppt den Sniper und beendet die temporäre Einkaufsliste. Dein Plan bleibt erhalten." end
        return "Einkauf starten","Bei geöffnetem AH startet der Sniper sofort. Außerhalb des AH bereitest du den Einkauf vor und startest den Sniper vor Ort. Auctionator erhält bei Bedarf eine temporäre Liste."
    end)
    p.update=function()
        local active=activeRows(p,rows,55,27)
        set(start.txt,N.db.trip and "Einkauf beenden" or "Einkauf starten")
        local left,all,total1,total2=0,0,0,0
        for _,id in ipairs(N.ActiveProducts()) do
            left=left+N.Remaining(id);all=all+(N.db.qty[id] or 0)
        end
        local oil=N.InGroup(13423) and 13423 or N.InGroup(3824) and 3824
        local demand=oil and (oil==3824 and N.Remaining(13459) or N.Need(oil)) or 0
        local note=demand>0 and ("  ·  Öl %d/%d"):format(N.Count(oil)-N.Reserved(oil),demand) or ""
        set(top,("%d/%d fertig"):format(all-left,all)..note)
        set(bags.txt,"Eigene Materialien: "..(N.UsesBags() and "an" or "aus"),N.UsesBags() and jade or gold)
        paint(bags.bg,N.UsesBags() and colors.primary or colors.custom)
        local shared=N.UsesSharedMail()
        set(mail.txt,shared and "Post · Alle Reiter" or "Post · Dieser Reiter",shared and jade or gold)
        paint(mail.bg,shared and colors.primary or colors.custom)
        local thin=0
        for _,r in ipairs(active) do
            local id=r.id
            local need,bag,n=N.Need(id),N.Count(id),N.Missing(id)
            local a,b=N.Basket(id,n),N.Basket(id,n,true)
            local src=a.source
            r.ic.update(id)
            set(r.name,N.Name(id));set(r.need,need)
            set(r.bag,bag,N.Reserved(id)>0 and muted or dim);set(r.miss,n,n>0 and gold or green)
            r.price.update(a);r.target.update()
            local missing=a.short or b.short
            if missing then thin=thin+1 end
            if missing and a.source=="Kein Preis" then src="Preis fehlt"
            elseif missing then src=a.amount.."/"..n.." im AH"
            elseif a.approx then src="AH ca."
            elseif a.parts and #a.parts>1 then src="Ø "..src end
            if r.packs then set(r.packs,n>0 and (a.amount/a.size.." × "..a.size) or "Händler") end
            set(r.src,src,missing and red or (src=="Manuell" and gold or dim))
            local cost,goal=a.cash,b.cash
            set(r.now,money(cost),n>0 and white or muted);set(r.aim,money(goal),n>0 and blue or muted)
            total1=total1 and cost and total1+cost;total2=total2 and goal and total2+goal
        end
        set(total,"Offener Einkauf     "..moneyOrDash(total1).." aktuell       "..moneyOrDash(total2).." zum Ziel       Ersparnis  "..moneyOrDash(total1 and total2 and total1-total2))
        if thin>0 then set(total,"Preis oder Menge für "..thin.." Zutaten offen. Im AH scannen oder Preis manuell setzen.",red)
        else tint(total,gold) end
        set(detail.txt,(N.Discounts.Status()),dim)
    end
end
local function crafting()
    local p=newPage("craft")
    local craft=N.Craft
    local rows={flasks={},elixirs={},potions={},protections={}}
    local heading=label(p,3,0,295,27,"",gold,15)
    local shortcut=label(p,304,0,608,27,"",dim,12,"RIGHT")
    local title=label(p,3,32,550,27,"",gold,14)
    local open=button(p,559,32,208,27,"Berufsfenster öffnen",craft.OpenProfession)
    tip(open,function() return "Alchemie direkt aufrufen","Alternativer Aufruf des Berufsfensters, falls der Rezeptknopf die Alchemie nicht öffnet." end)
    button(p,775,32,141,27,"Zum Einkauf",function() N.Show("shopping") end)
    header(p,61,{{9,312,"Rezept","LEFT"},{339,74,"Im Beutel"},{422,75,"Plan offen"},{505,73,"Möglich"},
        {592,68,"Ansätze"},{662,91,"Ergebnis"},{767,142,"Aktion","CENTER"}})
    -- Keep edits and secure opener targets tied to the recipe, even across tabs.
    for _,id in ipairs(craft.order) do
        local group=N.Items[id].group or (id==3824 and "protections" or "flasks")
        local bucket=rows[group]
        local line=panelFrame(p,0,83+#bucket*54,916,51)
        local r={line=line,id=id}
        bucket[#bucket+1]=r
        line:Hide()
        r.bar=rect(line,0,0,3,51,edge,"BORDER")
        r.ic=icon(line,12,10,id,32,N.Items[id].product and openTree or nil)
        if N.Items[id].product then recipeLink(line,51,2,277,25,id) end
        r.title=label(line,55,3,275,23,"",white,13)
        r.note=label(line,55,26,517,21,"",dim,11)
        r.bags=num(line,339,7,74)
        r.left=num(line,422,7,75)
        r.can=num(line,505,7,73)
        r.output=num(line,663,15,90)
        r.amount=edit(line,594,14,65,function(text)
            if text=="" then r.custom=nil;r.invalid=nil;return end
            local n=tonumber(text)
            if not n or n<1 or n>9999 or n~=math.floor(n) then
                r.invalid=true
                return false
            end
            r.invalid=nil
            r.custom=n
        end,4,"Gib eine ganze Zahl von 1 bis 9999 ein. Ein leeres Feld stellt die Automatik wieder her.")
        tip(r.amount,function()
            return "Anzahl der Ansätze","Automatisch wird der offene Plan auf das verfügbare Material begrenzt. Ohne offenen Plan ist ein Ansatz voreingestellt. Leeren stellt die Automatik wieder her."
        end)
        r.opener=button(line,766,10,140,31,"Alchemie öffnen",function()
            craft.Opened(id)
        end,true,true)
        tip(r.opener,function() return "Alchemie öffnen","Öffnet den Beruf. Danach stellst du "..N.Name(id).." mit einem weiteren Klick direkt hier her." end)
        r.submit=function(count)
            if not N.InGroup(id) then N.Refresh();return end
            if r.invalid then
                r.invalid=nil
                feedback("Ungültige Menge. Bitte die angezeigte Anzahl vor dem Start prüfen.")
                return
            end
            local ok,note=craft.Start(id,count)
            if ok then r.custom=nil end
            feedback(note)
            N.Refresh()
        end
        r.start=button(line,766,10,140,31,"Herstellen",function()
            -- Use the amount shown at click time, never an unseen larger batch.
            r.submit(r.custom or tonumber(r.amount:GetText()) or 0)
        end,true)
        tip(r.start,function()
            local state=craft.State(id)
            local mats={}
            for mat,n in pairs(N.Items[id].reagents) do mats[#mats+1]=n.." × "..N.Name(mat) end
            table.sort(mats)
            return "Pro Ansatz   /   "..N.Name(id),table.concat(mats,"\n").."\n\n"..(state.reason or "Die Herstellung verbraucht die Zutaten aus deinen Taschen.")
        end)
    end
    -- Keep planned amounts when switching tabs. Only the visible crafting
    -- table can also authorize a manually entered, unplanned batch.
    local function candidate(r,s,visible)
        if s.left==0 and not (visible and r.custom) then return end
        local count=r.custom or s.suggested
        if count>0 and count<=s.can then return count end
    end
    local preview
    ui.nextCraft=function()
        local book=craft.Book()
        local visible=ui.page=="craft"
        local waiting
        for _,r in ipairs(rows[N.db.group]) do
            local s=craft.State(r.id,book)
            local count=candidate(r,s,visible)
            if count then
                if visible and (preview~=r.id or tonumber(r.amount:GetText())~=count) then
                    feedback("Auftrag geändert. Bitte prüfen und F erneut drücken.")
                    N.Refresh()
                    return
                end
                r.submit(count)
                return
            elseif s.left>0 or (visible and r.custom) then
                waiting=waiting or s.reason or "Zu wenig Material für die eingetragene Menge."
            end
        end
        feedback(waiting or "Kein offener Herstellungsauftrag in dieser Kategorie.")
    end
    local foot=label(p,5,410,908,23,"",dim,12)
    local active
    p.update=function()
        local group=N.db.group
        if active~=group then
            set(heading,"Herstellen   /   "..groupTitle[group])
            local oil=group=="flasks" or group=="protections"
            set(foot,"Goldene Mengen sind manuell gesetzt. Feld leeren und Enter drücken für die Planmenge."..(oil and " Ein Ölansatz ergibt 2 Stück." or ""))
            for key,lines in pairs(rows) do
                for _,r in ipairs(lines) do r.line:SetShown(key==group) end
            end
            active=group
        end
        local book=craft.Book()
        local fight=InCombatLockdown()
        local hint
        preview=nil
        set(title,fight and "Herstellung im Kampf gesperrt" or book.mode and "Alchemie ist geöffnet   /   Menge prüfen und herstellen" or
            "Öffne Alchemie direkt beim gewünschten Rezept.",fight and red or book.mode and jade or gold)
        open:SetShown(not book.mode and not fight and craft.alternate==true)
        for _,r in ipairs(rows[group]) do
            local id=r.id
            local s=craft.State(id,book)
            local count=r.custom or s.suggested
            local ready=not fight and count>0 and count<=s.can
            if not hint and candidate(r,s,true) then
                preview=id
                hint=count.." × "..(N.Items[id].short or N.Name(id))
            end
            local info=s.reason
            if count>s.can and not info then info="Zu wenig Material für die eingetragene Menge." end
            if not info then
                if id==13423 then info=("Je 1 Aal und 1 Leaded Vial   /   %d Öl für Titans noch nötig"):format(N.Missing(13423))
                elseif id==3824 then info="Je 4 Fadeleaf, 4 Grave Moss und 1 Leaded Vial für 2 Shadow Oil"
                else info=("Im Plan hergestellt   %d / %d"):format(N.db.done[id] or 0,N.db.qty[id] or 0) end
            end
            r.ic.update(id)
            set(r.title,N.Name(id))
            set(r.note,info,not ready and gold or dim)
            set(r.bags,N.Count(id),dim)
            set(r.left,s.left,s.left>0 and white or muted)
            set(r.can,s.can,s.can>0 and green or muted)
            populate(r.amount,count>0 and tostring(count) or "",r.custom and gold or jade)
            set(r.output,count>0 and ((count*s.yield)..(s.yield>1 and " Öl" or " Stk.")) or "–",ready and white or muted)
            r.opener:SetShown(not book.mode and not fight)
            r.start:SetShown(book.mode~=nil or fight)
            paint(r.bar,craft.focus==id and gold or (ready and s.left>0 and jade or edge))
            paint(r.start.bg,ready and colors.primary or colors.button)
            set(r.start.txt,ready and (count.." × herstellen") or fight and "Im Kampf" or "Nicht bereit",ready and jade or dim)
        end
        local openerHint=C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill and "F   ·   Alchemie öffnen" or ""
        set(shortcut,not ui.craftBound and "" or mini:IsVisible() and "F   ·   Auswahl im Mini" or
            craft.BatchPending() and "Auftrag läuft" or not book.mode and openerHint or
            hint and "F   ·   "..hint or "Kein Auftrag bereit",dim)
    end
end

local function pageControls(p,nav,amount)
    local pos=label(p,378,408,158,24,"",dim,12,"CENTER")
    button(p,332,407,38,25,"<",function() nav.page=math.max(1,nav.page-1); N.Refresh() end)
    button(p,544,407,38,25,">",function() nav.page=math.min(nav.pages,nav.page+1); N.Refresh() end)
    return function(count)
        nav.pages=math.max(1,math.ceil(count/amount))
        nav.page=math.min(nav.page,nav.pages)
        set(pos,"Seite "..nav.page.." / "..nav.pages)
        return (nav.page-1)*amount
    end
end
-- A separate page keeps listing stock and recording an already completed
-- sale distinct. All prices on the review are a snapshot of one search.
local function listing()
    local L=N.Listing
    local p=newPage("listing")
    local selected,group,qty,duration,shown=nil,nil,1,1
    local rows={}
    local function choose(id)
        if not id then return end
        L.Cancel()
        selected,group,qty,shown=id,N.db.group,1,nil
        N.Refresh()
    end
    ui.listProduct=function(id)
        local ids=N.ActiveProducts()
        if not id then
            for _,item in ipairs(ids) do if N.Count(item)>0 then id=item;break end end
        end
        choose(id or ids[1])
        N.Show("listing")
    end
    button(p,0,0,140,28,"‹  Verkaufsbuch",function() N.Show("sales") end)
    label(p,153,0,315,28,"Auktion einstellen",gold,16)
    label(p,460,0,454,28,"Stückpreis in Gold   ·   1 Kupfer unter dem günstigsten Angebot",dim,12,"RIGHT")
    header(p,40,{{8,170,"Produkt","LEFT"},{189,63,"Tasche"}})
    for i=1,6 do
        local row={}
        local b=button(p,0,63+(i-1)*31,264,29,"",function() choose(row.id) end)
        row.btn=b
        row.logo=icon(b,10,4,13510,21)
        row.logo:EnableMouse(false)
        row.name=label(b,41,0,159,29,"",white,12)
        row.have=label(b,202,0,50,29,"",dim,13,"RIGHT")
        rows[i]=row
    end
    local market=point(CreateFrame("Button",nil,p),p,0,253,264,98)
    rect(market,0,0,264,98,panel)
    rect(market,0,0,264,23,colors.section,"BORDER")
    local indicator=rect(market,10,8,7,7,muted,"ARTWORK")
    label(market,23,0,95,23,"AH-Angebot",jade,12)
    local asOf=label(market,114,0,139,23,"",dim,11,"RIGHT")
    local figures={}
    for i,caption in ipairs({"Gesamt","Bis +1 %","Bis +5 %","Änderung 3 h"}) do
        local y=24+(i-1)*18
        label(market,11,y,123,18,caption,dim,12)
        figures[i]=label(market,134,y,119,18,"",white,12,"RIGHT")
    end
    market:SetScript("OnClick",function() GameTooltip:Hide();openTrend(selected) end)
    local tooltip=tip(market,function() return supplyTip(selected) end)
    local function updateSupply()
        if not selected then return end
        local s=N.Supply.Summary(selected,N.Now())
        local q=s.latest
        local _,c=supplyState(s)
        paint(indicator,c)
        set(asOf,supplyTime(q),s.stale and gold or dim)
        set(figures[1],supplyCount(q,"total"),c)
        set(figures[2],supplyCount(q,"one"))
        set(figures[3],supplyCount(q,"five")..(q and q.web and q.five and " *" or ""))
        set(figures[4],shortPct(s.delta,true),s.delta and (s.delta>0 and gold or s.delta<0 and jade or white) or muted)
        if GameTooltip:IsOwned(market) then tooltip(market) end
    end
    rect(p,0,357,264,74,colors.section)
    label(p,11,362,243,21,"Warnschwelle je Stück   ·   −1 %",gold,12)
    local threshold=label(p,11,385,243,20,"",white,13)
    local reference=label(p,11,405,243,20,"",dim,11)
    rect(p,280,41,636,390,panel)
    rect(p,280,41,636,2,jade,"BORDER")
    local title=label(p,297,50,446,28,"",white,16)
    local expiry=label(p,747,50,151,28,"",dim,12,"RIGHT")
    local function countdown()
        local sec=shown and shown.expires and math.max(0,math.ceil(shown.expires-GetTime()))
        set(expiry,sec and ("Noch "..sec.." s gültig") or "",sec and sec<=5 and gold or dim)
        updateSupply()
    end
    ui.listCountdown=countdown
    label(p,297,90,64,23,"Menge",dim,12)
    local amount=edit(p,359,90,69,function(text)
        L.Cancel()
        shown=nil
        if not text:match("^%d+$") or tonumber(text)<1 then qty=nil;return false end
        qty=tonumber(text)
    end,6,"Gib eine ganze Menge ab 1 ein.")
    button(p,436,88,68,27,"Alle",function()
        L.Cancel();shown=nil;qty=math.max(1,N.Count(selected));N.Refresh()
    end)
    local time=button(p,515,88,122,27,"",function()
        L.Cancel();shown=nil;duration=duration%3+1;N.Refresh()
    end)
    tip(time,function() return "Laufzeit wählen","Klick wechselt zwischen 2, 8 und 24 Stunden." end)
    local check=button(p,666,84,232,34,"AH-Preis prüfen",function()
        if not qty or amount:GetText()=="" then feedback("Bitte die Verkaufsmenge eingeben.");return end
        local ok,reason=L.Prepare(selected,qty,duration)
        if not ok then feedback(reason) end
    end,true)
    check.purchase=true
    rect(p,297,131,601,1,edge)
    local values={}
    local captions={"Günstigstes fremdes Angebot","Dein Stückpreis","Gesamtpreis","Voraussichtlicher Nettoerlös","Kaution beim Einstellen"}
    for i,caption in ipairs(captions) do
        local y=136+(i-1)*28
        if i==2 then rect(p,291,y,613,28,colors.section) end
        label(p,298,y,298,28,caption,i==2 and jade or dim,12)
        values[i]=label(p,593,y,302,28,"",white,i==2 and 15 or 13,"RIGHT")
    end
    local flag=rect(p,291,286,613,63,colors.section)
    local head=label(p,302,290,589,25,"",white,13)
    local note=label(p,302,315,589,28,"",dim,12)
    note:SetWordWrap(true)
    local cancel=button(p,297,372,136,37,"Abbrechen",function() L.Cancel();shown=nil;N.Refresh() end)
    local function submit(warning)
        local v=shown
        if not v or not p:IsVisible() or ui.page~="listing" or selected~=v.id or qty~=v.qty
           or tonumber(amount:GetText())~=v.qty or v.duration~=duration then return end
        local ok,reason=L.Submit(v,warning)
        if not ok then feedback(reason) end
    end
    local post=button(p,663,372,235,37,"Auktion einstellen",function() submit(false) end,true)
    -- Different location: a double click on the ordinary button cannot
    -- confirm an underpriced listing.
    local confirm=button(p,449,372,198,37,"Trotzdem einstellen",function() submit(true) end)
    paint(confirm.bg,colors.unlearned);paint(confirm.rule,red);tint(confirm.txt,red)
    p.update=function()
        if group~=N.db.group or not selected then choose(N.ActiveProducts()[1]) end
        for i,r in ipairs(rows) do
            local id=N.ActiveProducts()[i]
            r.id=id;r.btn:SetShown(id~=nil)
            if id then
                local have=N.Count(id)
                r.logo.update(id)
                set(r.name,N.Items[id].short,selected==id and jade or have>0 and white or muted)
                set(r.have,tostring(have),have>0 and gold or muted)
                paint(r.btn.bg,selected==id and colors.activeTab or panel)
                paint(r.btn.rule,selected==id and jade or edge)
            end
        end
        local v=L.Current()
        local ref,source=L.Reference(selected)
        if v and v.id==selected then ref,source=v.reference,v.source end
        set(threshold,ref and ("Warnung unter "..moneyOrDash(L.WarningFloor(ref))) or "Rückfrage immer aktiv",ref and white or gold)
        set(reference,ref and (source.."   ·   "..moneyOrDash(ref)) or "Zielpreis in der Übersicht festlegen")
        set(title,N.Name(selected),gold)
        populate(amount,qty and tostring(qty) or "",white)
        set(time.txt,"Dauer   "..({2,8,24})[duration].." h")
        local state=v and v.state
        local review=state=="ready" or state=="warning"
        local warn=state=="warning"
        shown=review and v or nil
        countdown()
        check:SetShown(not v)
        post:SetShown(state=="ready")
        confirm:SetShown(warn)
        cancel:SetShown(review or state=="search")
        set(values[1],review and (v.available.." ×   "..moneyOrDash(v.ask)) or "–")
        set(values[2],review and moneyOrDash(v.price) or "–",review and v.warning and red or jade)
        set(values[3],review and moneyOrDash(v.total) or "–")
        set(values[4],review and (moneyOrDash(v.net).."   ·   "..v.fee.." % AH") or "–")
        set(values[5],review and moneyOrDash(v.deposit) or "–")
        paint(flag,review and v.warning and colors.unlearnedAlt or colors.section)
        if review then
            local line=v.qty.." × "..N.Items[v.id].short.." zu je "..moneyOrDash(v.price)
            set(head,warn and ("Wirklich "..line.." einstellen?") or line, v.warning and red or jade)
            local why=v.match and "Eigenes Angebot ist vorn. Gleicher Preis." or "Ein Kupfer unter dem günstigsten fremden Angebot."
            if v.warning then
                why=(v.floor and ("Unter der Warnschwelle von "..moneyOrDash(v.floor)..".") or "Kein Vergleichspreis hinterlegt.")..
                    " Gesamt "..moneyOrDash(v.total)..(v.match and " · Eigener Preis gehalten." or "")
            end
            set(note,why,v.warning and gold or dim)
        elseif state=="search" then
            set(head,"AH-Preis wird geprüft …",jade);set(note,"Nur für dieses Produkt. Keine Auktion wird automatisch eingestellt.")
        elseif state=="sent" then
            set(head,"Anfrage beim Auktionshaus",gold);set(note,L.Notice() or "")
        else
            set(head,L.Notice() or (A.IsOpen() and "Wähle die Menge und prüfe den aktuellen Preis." or "Öffne zuerst das Auktionshaus."),L.Notice() and gold or dim)
            set(note,"Erst der AH-Brief zählt als Verkauf. Die Kaution wird bei Verkauf erstattet.")
        end
    end
end
local function sales()
    local p=newPage("sales")
    local nav={page=1}
    local paged=pageControls(p,nav,7)
    local periods={0,1,7,30}
    local period,focus,group=1,0
    local cyc=button(p,0,0,227,27,"",function(_,mouse)
        focus=(focus+(mouse=="RightButton" and -1 or 1))%(#N.ActiveProducts()+1)
        nav.page=1;N.Refresh()
    end)
    cyc:RegisterForClicks("LeftButtonUp","RightButtonUp")
    tip(cyc,function() return "Produkt wechseln","Linksklick wählt das nächste Produkt der Kategorie, Rechtsklick das vorherige. Für manuelle Verkäufe eine Sorte wählen." end)
    local reset=button(p,235,0,139,27,"Alle anzeigen",function()
        focus,nav.page=0,1;N.Refresh()
    end)
    tip(reset,function() return "Produktauswahl zurücksetzen","Zeigt alle Verkäufe der aktiven Kategorie im gewählten Zeitraum." end)
    button(p,382,0,140,27,"Alle Tage",function(self)
        period=period%4+1
        set(self.txt,({"Alle Tage","24 Stunden","7 Tage","30 Tage"})[period])
        nav.page=1;N.Refresh()
    end)
    button(p,530,0,148,27,"Briefkasten prüfen",function()
        local count,note=N.Mail.Scan()
        feedback(count.." neue Belege. "..(note or "Die Briefe bleiben unverändert."))
    end)
    button(p,686,0,95,27,"+ Verkauf",function()
        local id=group==N.db.group and N.ActiveProducts()[focus]
        if not id then feedback("Wähle oben links ein Produkt für den Verkauf.");return end
        entry("Verkauf   /   "..N.Items[id].short,{{"Anzahl","1",qty=true},{"Netto gesamt in Gold"},{"Kosten gesamt in Gold","",optional=true}},function(v)
            if v[1]==0 then return "Bitte mindestens ein Stück eintragen." end
            N.ManualSale(id,v[1],v[2],v[3])
            nav.page=1
        end,"Nur für Verkäufe ohne AH-Brief. Gib den erhaltenen Betrag nach Gebühren ein. Ohne Kostenangabe gilt der Kostenbestand.")
    end)
    button(p,789,0,127,27,"AH einstellen",function()
        ui.listProduct(group==N.db.group and N.ActiveProducts()[focus] or nil)
    end,true)
    local totals,titles={},{}
    local tags={"Verkauft","Netto aus Verkäufen","","","Gesamtgewinn · Alchemie"}
    local x=0
    for i,width in ipairs({120,176,184,199,217}) do
        rect(p,x,37,width,59,i>=4 and colors.section or panel)
        titles[i]=label(p,x+9,41,width-16,20,tags[i],i>=4 and gold or dim,12)
        totals[i]=label(p,x+9,64,width-16,26,"",white,15)
        x=x+width+5
    end
    local function realised(slot,rpt)
        local value=rpt.known>0 and rpt.real or nil
        set(totals[slot],moneyOrDash(value),sign(value))
    end
    local info=label(p,4,99,910,22,"",dim,11)
    header(p,124,{{5,94,"Eingang","LEFT"},{102,152,"Produkt","LEFT"},{251,39,"Stk."},{301,102,"Netto"},{407,100,"Kosten"},{515,102,"Gewinn"},{631,100,"Basis","LEFT"}})
    local rows={}
    for i=1,7 do
        local row=panelFrame(p,0,146+(i-1)*36,916,34)
        local r={frame=row,date=label(row,5,6,95,21,"",dim,11),title=label(row,102,6,150,21,"",white,12),
          qty=num(row,251,6,39),net=num(row,301,6,102),cost=num(row,407,6,100),profit=num(row,515,6,102),
          state=label(row,631,6,101,21,"",dim,11)}
        local fix=button(row,734,5,82,24,"Kosten",function()
            local rec=r.rec
            local cost=N.Basis(rec)
            entry("Einstand   /   "..N.Items[rec.id].short,{{"Kosten gesamt in Gold",rec.override and money(rec.override) or "",optional=true}},function(v)
                rec.override=v[1]
            end,"Für "..rec.qty.." Stück. Bisher "..moneyOrDash(cost)..". Nur tatsächlich gezahlte Gesamtkosten bestätigen. Leer stellt die ursprüngliche Zuordnung wieder her.")
        end)
        tip(fix,function()
            local s=r.rec
            return s.manual and "Manueller Verkauf" or "AH-Abrechnung",
                "Verkauf: "..moneyOrDash(s.gross).."\nAH-Abzug: "..moneyOrDash(s.fee).."\nKosten für die ganze Rechnung korrigieren."
        end)
        r.mute=button(row,821,5,90,24,"Ausblenden",function()
            r.rec.excluded=not r.rec.excluded
            N.Refresh()
        end)
        tip(r.mute,function() return "Auswertung umschalten","Nimmt die Buchung nur aus den Summen. Der Kostenbestand bleibt unverändert." end)
        rows[i]=r
    end
    local empty=label(p,20,186,876,42,"Keine Verkäufe im gewählten Zeitraum. Öffne den Briefkasten mit deinen AH-Abrechnungen.",dim,13,"CENTER")
    p.update=function()
        if group~=N.db.group then group,focus,nav.page=N.db.group,0,1 end
        local id=N.ActiveProducts()[focus]
        set(cyc.txt,id and N.Items[id].short or ("Alle "..groupTitle[group]))
        local rpt=N.Report(periods[period],id or group)
        local offset=paged(#rpt.rows)
        set(totals[1],rpt.sold.." Stück")
        set(totals[2],moneyOrDash(rpt.net))
        local estimate=moneyOrDash(rpt.approx>0 and rpt.estimated or nil)
        set(titles[3],id and "Gewinn · Einzelprodukt" or "Geschätzter Gewinn")
        if id then realised(3,rpt) else set(totals[3],estimate,gold) end
        set(titles[4],"Gewinn · "..groupTitle[group])
        realised(4,rpt.category)
        realised(5,rpt.overall)
        local extra=id and rpt.approx>0 and (" ("..estimate..")") or ""
        set(info,("Auswahl   ·   %d Stück belegt, %d geschätzt%s, %d offen.   Nur Verkäufe mit belegten Kosten zählen zum realisierten Gewinn."):format(rpt.known,rpt.approx,extra,rpt.unknown))
        empty:SetShown(#rpt.rows==0)
        for i,r in ipairs(rows) do
            local v=rpt.rows[offset+i]
            r.rec=v
            r.frame:SetShown(v~=nil)
            if v then
                local cost,level,basis=N.Basis(v)
                local gain=cost and v.net-cost
                set(r.date,date("%d.%m. %H:%M",v.stamp))
                set(r.title,N.Items[v.id].short..(v.manual and " *" or ""))
                set(r.qty,v.qty);set(r.net,money(v.net));set(r.cost,money(cost))
                set(r.profit,money(gain),sign(gain))
                set(r.state,v.excluded and "Ausgeblendet" or basis,level==0 and jade or gold)
                set(r.mute.txt,v.excluded and "Einbeziehen" or "Ausblenden")
                r.frame:SetAlpha(v.excluded and .56 or 1)
            end
        end
    end
end

local function stock()
    local p=newPage("stock")
    local all,group,nav={},nil,{page=1}
    local paged=pageControls(p,nav,9)
    local title=label(p,4,1,910,22,"",gold,14)
    label(p,4,24,910,22,"AH-Belege, bestätigte Phiolen-Käufe und Herstellung werden automatisch gebucht. Eigene Vorräte hier ergänzen. Älteste Kosten zuerst.",dim,12)
    header(p,54,{{8,186,"Artikel","LEFT"},{192,75,"Tasche"},{275,80,"Erfasst"},{363,116,"Gesamtwert"},{485,102,"Ø pro Stück"},{602,110,"Kostenbasis","LEFT"},{701,106,"Letzter Kauf"}})
    local rows={}
    for i=1,9 do
        local line=panelFrame(p,0,78+(i-1)*35,916,33)
        local r={frame=line,icon=icon(line,6,5,13510,23),name=label(line,36,6,157,21,"",white,12),
          bag=num(line,192,6,75),amt=num(line,275,6,80),total=num(line,363,6,116),avg=num(line,485,6,102),
          quality=label(line,602,6,100,21,"",dim,12),last=num(line,701,6,106)}
        button(line,818,4,92,25,"Abgleichen",function()
            local id=r.id
            local amount,amountValue=N.Stock(id)
            entry("Bestand   /   "..(N.Items[id].short or N.Name(id)),{{"Stückzahl",tostring(amount),qty=true},{"Gesamtwert in Gold",amountValue and money(amountValue) or "",optional=true}},function(v)
                if v[1]>0 and not v[2] then return "Gesamtwert fehlt. Für kostenlose Vorräte 0 eingeben." end
                N.SetStock(id,v[1],v[2])
            end,"Ersetzt den Kostenbestand dieses Artikels für künftige Buchungen. 0 Stück leert den Eintrag. Bestehende Verkäufe bleiben erhalten.")
        end)
        rows[i]=r
    end
    p.update=function()
        if group~=N.db.group then
            group,nav.page,all=N.db.group,1,{}
            set(title,"Kostenbestand   /   "..groupTitle[group].." und Zutaten")
            for _,id in ipairs(N.ActiveProducts()) do all[#all+1]=id end
            -- Stonescale Oil is crafted only, so it has no shopping row.
            if N.InGroup(13423) then all[#all+1]=13423 end
            for _,id in ipairs(N.ActiveMaterials()) do
                if id~=13423 then all[#all+1]=id end
            end
        end
        local offset=paged(#all)
        for i,r in ipairs(rows) do
            local id=all[i+offset]
            r.frame:SetShown(id~=nil)
            r.id=id
            if id then
                local qty,total,level=N.Stock(id)
                local last=N.db.lastBuy and N.db.lastBuy[id]
                r.icon.update(id);set(r.name,N.Items[id].short or N.Name(id))
                set(r.bag,N.Count(id));set(r.amt,qty);set(r.total,money(qty>0 and total or nil))
                set(r.avg,money(qty>0 and total and total/qty or nil));set(r.last,money(last and last.net/last.qty))
                set(r.quality,qty==0 and "–" or (level==0 and "Belegt" or level==1 and "Schätzung" or "Offen"),qty==0 and muted or level==0 and jade or gold)
            end
        end
    end
end
function N.WatchVisible()
    return ui.page=="watch" and win and win:IsVisible() and ui.pages.watch:IsVisible() or false
end

-- Only bind a currently displayed order. Do not change the player's saved
-- bindings or take a key currently claimed by another temporary override.
local function makeBuyKey()
    local name="TheAlchemistBuyKey"
    local key=CreateFrame("Button",name,UIParent)
    key:SetSize(1,1)
    key:EnableMouse(false)
    key:RegisterForClicks("LeftButtonDown","LeftButtonUp")
    local bound,down=false,false
    local function release()
        down=false
        if bound and not InCombatLockdown() and pcall(ClearOverrideBindings,key) then bound=false end
    end
    local function action(override)
        if not GetBindingAction then return end
        local ok,value=pcall(GetBindingAction,"SPACE",override)
        if ok and not (issecretvalue and issecretvalue(value)) then return value end
    end
    local function ours(value)
        return value=="CLICK "..name..":LeftButton" or value=="CLICK "..name
    end
    local function occupied()
        local fas=ForeverAuctionSniper
        return fas and fas.QuickBuy and fas.QuickBuy.bound=="SPACE"
    end
    local function eligible()
        local on,paused=N.WatchState()
        if not on or paused or not N.WatchVisible() or not A.IsOpen() or InCombatLockdown()
           or ui.focus or (dialog and dialog:IsShown()) or A.Competing() then return false end
        if (GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus())
           or (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()) then return false end
        return true
    end
    local function sync()
        local possible=eligible()
        local target=possible and (ui.keyReview or ui.keyDeal)
        local note
        if not possible or not (target or down) then
            release()
        elseif occupied() then
            release()
            note="Leertaste belegt"
        elseif not SetOverrideBindingClick or not ClearOverrideBindings or not GetBindingAction then
            note="Leertaste nicht verfügbar"
        else
            local active=action(true)
            if bound and not ours(active) then release() end
            if not bound and active and active==action(false) then
                bound=pcall(SetOverrideBindingClick,key,false,"SPACE",name,"LeftButton")
            end
            if not bound or not ours(action(true)) then
                release()
                note="Leertaste belegt"
            end
        end
        local enabled=bound and target and not down and not note
        if ui.keyHint then set(ui.keyHint,enabled and "Leertaste · Sofortkauf" or note or "",enabled and jade or gold) end
        if ui.reviewHint then set(ui.reviewHint,enabled and "Leertaste" or "",jade) end
        if ui.keyReview and ui.keyReview.state=="waiting" then
            set(ui.reviewNote,enabled and "Leertaste gibt den Kauf zum angezeigten Preis sofort frei." or
                "Anfrage läuft. Bitte auf den bestätigten Preis warten.")
        end
    end
    key:SetScript("OnClick",function(_,button,isDown)
        if not isDown then down=false;sync();return end
        if button~="LeftButton" or down or not bound or not ours(action(true)) then return end
        down=true
        if not eligible() or occupied() or (IsModifierKeyDown and IsModifierKeyDown()) then return end
        if ui.keyReview then
            local ok,reason=N.Purchase.ConfirmShown(ui.keyReview,true)
            if not ok then N.Purchase.Feedback(reason) end
        elseif ui.keyDeal and not N.Purchase.Busy() then
            ui.keyDeal()
        end
        N.Refresh()
    end)
    key:RegisterEvent("PLAYER_REGEN_DISABLED")
    key:RegisterEvent("PLAYER_REGEN_ENABLED")
    key:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" then release() else sync() end
    end)
    ui.syncKey,ui.releaseKey=sync,release
    N.ReleaseBuyKey=release
end

local function buyPanel(p)
    local f=point(CreateFrame("Frame",nil,p),p,-16,-101,W,H)
    f:SetFrameLevel(win:GetFrameLevel()+35)
    f:EnableMouse(true)
    rect(f,0,0,W,H,colors.shadow):SetAlpha(.8)
    local box=panelFrame(f,237,157,474,264)
    rect(box,0,0,474,3,jade,"BORDER")
    local head=label(box,18,12,438,27,"",gold,17)
    local ic=icon(box,20,54,8846,32)
    local item=label(box,66,50,391,37,"",white,16)
    local costs=label(box,20,94,434,22,"",dim,13)
    local total=label(box,20,119,434,31,"",jade,18)
    local note=label(box,20,157,434,33,"",dim,12)
    ui.reviewNote=note
    note:SetWordWrap(true)
    local cancel=button(box,20,206,132,34,"Abbrechen",function() N.Purchase.Cancel() end)
    local confirm=button(box,238,206,216,34,"Kauf bestätigen",function()
        local ok,reason=N.Purchase.ConfirmShown(ui.keyReview)
        if not ok then N.Purchase.Feedback(reason) end
    end,true)
    ui.reviewHint=label(box,153,206,84,34,"",jade,11,"CENTER")
    f:Hide()
    return function()
        local v=N.Purchase.Current()
        ui.keyReview=v and not v.direct and v.state~="sent" and v or nil
        f:SetShown(v~=nil)
        if not v then return end
        local sent,ready=v.state=="sent",v.state=="ready"
        local sec=math.max(0,math.ceil(v.expires-GetTime()))
        ic.update(v.id)
        set(head,sent and "Kauf gesendet" or v.direct and "Direktkauf · Preis wird geprüft …" or ready and "Angebot bestätigen" or "AH-Preis wird geprüft …")
        set(item,v.qty.." × "..N.Name(v.id))
        set(costs,"Stückpreis   "..moneyOrDash(v.unit).."       Obergrenze   "..moneyOrDash(N.Limit(v.id)))
        set(total,(v.total and "Gesamt   " or "Erwartet   ")..moneyOrDash(v.total or v.expected))
        set(note,sent and "Warte auf die Bestätigung des Auktionshauses." or v.direct and
            "Der Kauf wird nur zum angezeigten Preis ausgeführt." or ready and
            ("Preis bestätigt. Du kannst noch bis zu "..sec.." s lang kaufen.") or
            "Preis angefragt. Noch kein Kauf. Freigabe gilt nur für diese Summe.")
        cancel:SetShown(not sent)
        confirm:SetShown(ready)
    end
end

local function watch()
    local p=newPage("watch")
    local rows,S={},N.Sniper
    local labels={auto="Auto",fixed="Fest",percent="Prozent",both="Beides"}
    local cycle={fixed="percent",percent="both",both="fixed"}
    local function percentText(n) return (tostring(n):gsub("%.",",")) end
    local function percentValue(s)
        local text=s:gsub("%s",""):gsub(",","."):gsub("%%$",""):gsub("^%-",""):gsub("^−","")
        if not text:match("^%d%d?%.?%d?$") then return end
        local v=tonumber(text)
        if v and v>=0 and v<=99.9 then return v end
    end
    local function monitorTip()
        return "Gezielter Sniper","Beim Verlassen dieses Reiters oder des AH endet die Überwachung. Nur im aktiven, sichtbaren Sniper gibt die Leertaste den angezeigten Kauf frei."
    end
    local run=button(p,0,0,138,28,"Sniper starten",function()
        local running,paused=N.WatchState()
        N.Watch(not running or paused)
    end,true)
    tip(run,monitorTip)
    local scanNow=button(p,144,0,113,28,"Jetzt prüfen",N.ScanMissing)
    tip(scanNow,function() return "Fehlende Zutaten prüfen","Ein Durchlauf für die aktuell noch fehlenden AH-Zutaten. Funktioniert auch bei gestopptem Sniper." end)
    local rate=button(p,263,0,94,28,"",N.ChangeInterval)
    rate:RegisterForClicks("LeftButtonUp","RightButtonUp")
    tip(rate,function() return "Mindestabstand zwischen Scanstarts","Linksklick erhöht den Taktabstand, Rechtsklick verkürzt ihn. Wählbar sind 1, 2, 3, 5, 10, 15, 30, 45 und 60 Sekunden. Bei mehreren Zutaten wartet der Sniper auf jede AH-Antwort." end)
    local sound=button(p,363,0,79,28,"",function() N.db.mute=not N.db.mute;N.Refresh() end)
    tip(sound,function() return "Trefferton","Spielt bei einem neuen oder günstigeren Treffer einen Ton. Der Chathinweis bleibt aktiv." end)
    local auto=button(p,448,0,161,28,"",N.ToggleAutoAH)
    tip(auto,function() return "Automatisch öffnen","Blendet das Fenster beim Öffnen des Auktionshauses ein. Der Sniper bleibt bis zum manuellen Start aus." end)
    local matches=button(p,615,0,156,28,"Treffer suchen",function() N.BuyDeals() end)
    tip(matches,function() return "Treffer in Auctionator","Öffnet nur passende Artikel in Auctionator. In den Zeilen kannst du auch ohne Auctionator direkt kaufen." end)
    local all=button(p,777,0,139,28,"Alle im AH",function() openSearch() end)
    tip(all,function() return "Alle Fehlmengen","Öffnet alle fehlenden AH-Zutaten in Auctionator, auch ohne Preisgrenze." end)
    local stateLabel=label(p,3,31,719,22,"",dim,12)
    ui.keyHint=label(p,725,31,188,22,"",jade,12,"RIGHT")
    header(p,54,{{6,159,"Zutat","LEFT"},{166,40,"Fehlt"},{212,70,"AH-Preis"},{286,69,"Referenz"},
        {365,74,"Modus","CENTER"},{445,71,"Fest (g)"},{522,48,"− %"},{575,69,"Limit"},{648,53,"Treffer"},{705,49,"Rabatt"},{758,152,"Aktion","CENTER"}})
    local ids={}
    for _,id in ipairs(N.Materials) do if not N.Items[id].vendor then ids[#ids+1]=id end end
    for i,id in ipairs(ids) do
        local line=panelFrame(p,0,76,916,30)
        local r={id=id,ic=icon(line,5,6,id,22,openTrend),name=label(line,32,6,134,21,"",white,11),
            miss=num(line,166,6,40),price=num(line,212,6,70),ref=num(line,286,6,69),
            target=priceBox(line,445,5,71,id,true,true),cap=num(line,575,6,69),hit=num(line,648,6,53),discount=num(line,705,6,49)}
        local amounts=point(CreateFrame("Frame",nil,line),line,31,0,177,30)
        amounts:EnableMouse(true)
        tip(amounts,function()
            return materialInfo(id)
        end)
        local reference=point(CreateFrame("Frame",nil,line),line,210,0,149,30)
        reference:EnableMouse(true)
        r.reference=reference
        r.showReference=tip(reference,function()
            local value,source=S.Reference(id)
            local q=N.db.quotes[id]
            local last=q and ("Letzter AH-Check: "..date("%d.%m. %H:%M:%S",q.stamp)) or "Noch kein AH-Check."
            if q and q.quantity then last=last.."\n"..q.quantity.." Stück am günstigsten Preis." end
            local w=N.Trends.ReadMinutes(id).windows[5]
            if w.count>1 then
                last=last.."\n\n5 Min. · "..w.count.." Messwerte · Spanne "..shortPct(w.spread)..
                    "\nTief  "..moneyOrDash(w.min).."   Hoch  "..moneyOrDash(w.max).."\n"
            end
            return N.Name(id),last.."\nReferenz: "..moneyOrDash(value).."\n"..source.."\nDie Referenz bleibt für diesen AH-Besuch konstant."
        end)
        r.mode=button(line,365,5,74,24,"",function(_,mouse)
            if mouse=="RightButton" then
                S.SetMode(id,nil)
                S.SetPercent(id,nil)
            else S.SetMode(id,cycle[S.Mode(id)]) end
            N.CheckLimits()
            feedback(N.Name(id).."   /   "..labels[S.Mode(id)].."   /   Limit "..moneyOrDash(N.Limit(id)))
            N.Refresh()
        end)
        r.mode:RegisterForClicks("LeftButtonUp","RightButtonUp")
        tip(r.mode,function()
            return "Klick wechselt den Modus","Fest nutzt den Zielpreis, ersatzweise den fixierten Preis.\nProzent zieht den Abschlag von der Referenz ab.\nBeides nimmt das niedrigere Limit.\nRechtsklick übernimmt wieder den globalen Modus und Abschlag."
        end)
        r.percent=edit(line,522,5,48,function(s)
            if not s:find("%S") then
                S.SetPercent(id,nil)
                N.CheckLimits()
                feedback(N.Name(id).." übernimmt wieder den globalen Abschlag.")
                return
            end
            local n=percentValue(s)
            if not n or not S.SetPercent(id,n) then return false end
            if S.Mode(id)=="fixed" then S.SetMode(id,"percent") end
            N.CheckLimits()
            feedback(N.Name(id).."   /   "..percentText(n).." % unter der Referenz.")
        end,7,"Als Abschlag 0 bis 99,9 % eintragen, zum Beispiel 10.")
        tip(r.percent,function()
            return "Persönliche Ausnahme","10 oder -10 bedeutet mindestens 10 % unter der Referenz. Gold markiert einen eigenen Abschlag. Feld leeren und Enter drücken, um wieder den globalen Wert zu nutzen."
        end)
        r.action=button(line,761,5,100,24,"",function()
            if N.Missing(id)<=0 then feedback("Für diese Zutat ist der Bedarf gedeckt.");return end
            if N.Deal(id) then
                if A.IsBusy() then A.Stop() end
                local ok,msg=N.Purchase.Begin(id)
                if not ok then N.Purchase.Feedback(msg) end
            else
                local ok,msg=A.Scan({id})
                if not ok then feedback(msg) end
            end
        end)
        r.action.purchase=true
        tip(r.action,function()
            local qty,cost=N.Deal(id)
            if qty then
                A.HoldForClick()
                return "Kauf prüfen",qty.." Stück für "..moneyOrDash(cost)..". Hier bestätigst du den Kauf separat. Für einen Klick nutze „Sofort kaufen“ in der Trefferleiste."
            end
            return "Einzelpreis prüfen","Fragt diesen Artikel direkt im AH ab. Treffer erfordern ein gültiges Limit und eine Messung aus diesem AH-Besuch."
        end)
        r.search=button(line,867,5,42,24,"AH",function()
            if N.Missing(id)==0 then feedback("Der Bedarf ist bereits gedeckt.");return end
            openSearch(id,N.Deal(id) or N.Missing(id))
        end)
        tip(r.search,function() return "Auctionator","Diese Zutat in Auctionator öffnen. Der Sniper pausiert bei der Übergabe." end)
        r.frame=line
        rows[i]=r
    end
    local info=label(p,3,367,780,24,"",gold,12)
    label(p,3,401,76,26,"Standard",dim,12)
    local globalCycle={auto="percent",percent="both",both="fixed",fixed="auto"}
    local globalMode=button(p,80,401,113,26,"",function()
        S.SetGlobalMode(globalCycle[S.GlobalMode()])
        N.CheckLimits()
        feedback("Standardmodus "..labels[S.GlobalMode()]..". Individuelle Regeln bleiben erhalten.")
        N.Refresh()
    end)
    tip(globalMode,function()
        return "Standard für alle AH-Zutaten","Klick wechselt zwischen Auto, Prozent, Beides und Fest. Auto nutzt die bisherigen Startregeln. Gold hinterlegte Modi sind Ausnahmen. Rechtsklick auf den jeweiligen Modus setzt die Zeile zurück."
    end)
    label(p,204,401,166,26,"Globaler Abschlag  −",white,12,"RIGHT")
    local global=edit(p,377,403,54,function(text)
        local n=percentValue(text)
        if not n or not S.SetGlobalPercent(n) then return false end
        if S.GlobalMode()=="auto" or S.GlobalMode()=="fixed" then S.SetGlobalMode("percent") end
        N.CheckLimits()
        feedback("Globaler Abschlag "..percentText(n).." %. Individuelle Ausnahmen bleiben erhalten.")
    end,7,"Als Abschlag 0 bis 99,9 % eintragen, zum Beispiel 10.")
    tip(global,function()
        return "Globaler Abschlag","10 oder -10 eingeben und Enter drücken. Wechselt von Auto oder Fest auf Prozent. Beides bleibt aktiv. Individuelle Werte und Modi bleiben erhalten."
    end)
    label(p,435,401,21,26,"%",jade,12)
    local clear=button(p,463,401,185,26,"",function()
        entry("Ausnahmen löschen",{},function()
            S.ResetOverrides(true)
            N.CheckLimits()
        end,"Die Zutaten dieser Kategorie übernehmen den Standardmodus und den globalen Abschlag. Gemeinsame Zutaten ändern sich überall. Die Zielpreise bleiben erhalten.")
    end)
    tip(clear,function() return "Individuelle Einstellungen","Setzt alle eigenen Modi und Abschläge zurück. Für eine einzelne Zutat genügt ein Rechtsklick auf deren Modus." end)
    local test=button(p,655,401,87,26,"Testton",function() N.Chime(true) end)
    tip(test,function() return "Trefferton testen","Spielt den Dreiklang einmal über den WoW-Masterkanal. Deine Lautstärkeeinstellungen bleiben unverändert." end)
    button(p,750,401,166,26,"Unterwegs leeren",function()
        entry("Vorgemerkte Einkäufe",{},function() N.Transit.Reset(true) end,
            N.UsesSharedMail() and "Löscht alle Vormerkungen für Zutaten dieser Kategorie, auch aus anderen Reitern. Deine Belege bleiben erhalten."
            or "Löscht nur die Vormerkungen dieses Reiters. Andere Reiter und deine Belege bleiben erhalten.")
    end)
    local updatePurchase=buyPanel(p)
    p.update=function()
        local running,paused=N.WatchState()
        local status=not running and "Sniper aus" or paused and "Pausiert" or not A.IsOpen() and "Warte auf AH" or
            N.Purchase.Busy() and "Kaufanfrage" or InCombatLockdown() and "Pause im Kampf" or A.Progress() or
            A.Competing() and "Andere AH-Suche aktiv" or N.WatchIdle() and "Keine offene Suche" or
            (N.WatchDelay()==0 and "Scan bereit" or "Nächster Scan in "..N.WatchDelay().." s")
        set(run.txt,paused and "Fortsetzen" or running and "Sniper stoppen" or "Sniper starten")
        set(rate.txt,"Takt "..N.db.interval.." s")
        set(sound.txt,N.db.mute and "Ton aus" or "Ton an")
        set(auto.txt,N.db.autoAH and "Im AH öffnen: an" or "Im AH öffnen: aus")
        local count=#N.Deals()
        set(matches.txt,"Treffer suchen ("..count..")")
        set(stateLabel,status.."     ·     "..count.." Treffer     ·     "..(N.db.trip and ("Auctionator   /   "..(N.tripLabel or "Einkauf aktiv")) or
            "Rechtsklick auf den Modus setzt die Ausnahme zurück."),count>0 and green or dim)
        local unknown,underway,exceptions=0,0,0
        for _,r in ipairs(activeRows(p,rows,76,32)) do
            local id=r.id
            local q=N.db.quotes[id]
            local limit,ref,deal,missing=N.Limit(id),S.Reference(id),N.Deal(id),N.Missing(id)
            local mode=S.Mode(id)
            local special,customMode=S.Overrides(id)
            if special or customMode then exceptions=exceptions+1 end
            local live=q and A.Offer(id) and N.Now()-q.stamp<=90
            if not limit and missing>0 then unknown=unknown+1 end
            underway=underway+N.Pending(id)
            r.ic.update(id)
            set(r.name,N.Name(id),missing>0 and white or muted)
            set(r.miss,missing,missing>0 and gold or muted)
            set(r.price,money(q and q.price),deal and green or live and white or muted)
            set(r.ref,money(ref),dim)
            if GameTooltip:IsOwned(r.reference) and (r.tipStamp~=N.Now() or r.tipQuote~=q) then
                r.tipStamp,r.tipQuote=N.Now(),q
                r.showReference(r.reference)
            end
            set(r.mode.txt,labels[mode],mode=="both" and gold or mode=="percent" and jade or blue)
            paint(r.mode.bg,customMode and colors.custom or colors.button)
            r.target.update()
            if N.db.aim[id]==nil and N.db.manual[id]~=nil then populate(r.target,money(N.db.manual[id]),gold) end
            populate(r.percent,percentText(S.Percent(id)),special and gold or mode=="fixed" and muted or jade)
            set(r.cap,money(limit),limit and gold or muted)
            set(r.hit,deal and tostring(deal) or "–",deal and green or muted)
            local pct=live and q.price and ref and ref>0 and math.floor((ref-q.price)*1000/ref)/10
            set(r.discount,pct and (percentText(pct).."%") or "–",pct and pct>0 and green or dim)
            set(r.action.txt,deal and "Kauf prüfen" or missing>0 and "Preis prüfen" or "Gedeckt",deal and green or missing>0 and white or muted)
            paint(r.action.bg,deal and colors.primary or colors.button)
        end
        populate(global,percentText(S.GlobalPercent()),jade)
        set(globalMode.txt,labels[S.GlobalMode()],jade)
        set(clear.txt,"Ausnahmen löschen ("..exceptions..")",exceptions>0 and gold or dim)
        set(info,underway.." unterwegs   ·   Post für "..(N.UsesSharedMail() and "alle Reiter" or "diesen Reiter").."   ·   "..unknown.." Zutaten ohne Limit   ·   Eigene Materialien: "..(N.UsesBags() and "an" or "aus").."   ·   Referenz aus früheren AH-Preisen.")
        updatePurchase()
    end
end

function N.BuyDeals()
    local rows=N.Deals()
    if #rows==0 then feedback("Noch keine frischen Treffer zu deinen Preisgrenzen.");return end
    if A.IsBusy() then A.Stop() end
    local ok,reason=A.Shopping(rows)
    if ok then N.PauseWatch() end
    feedback(ok and "Treffer an Auctionator übergeben. Zum Weitersuchen auf Fortsetzen klicken." or reason)
    N.Refresh()
end

local function emblem(parent,x,y,size)
    local mark=point(parent:CreateTexture(nil,"ARTWORK"),parent,x,y,size,size)
    mark:SetTexture(N.Emblem)
end

-- Auction house and profession windows load on demand, even before our main frame.
function N.StyleLauncher(b)
    b:SetSize(164,24)
    rect(b,0,0,164,24,colors.brass)
    rect(b,1,1,162,22,colors.masthead,"BORDER")
    emblem(b,4,2,20)
    rect(b,1,1,162,22,jade,"HIGHLIGHT"):SetAlpha(.14)
    return label(b,26,0,133,24,"TheAlchemist",gold,12,"CENTER")
end

-- The two windows share a single temporary binding, independent of SPACE.
-- Only a physical down edge may submit a batch. Window events just reconcile F.
local function makeCraftKey()
    local name="TheAlchemistCraftKey"
    local key=CreateFrame("Button",name,UIParent)
    key:SetSize(1,1)
    key:EnableMouse(false)
    key:RegisterForClicks("LeftButtonDown","LeftButtonUp")
    local owner,down,syncing
    local function visible()
        return (win and win:IsVisible()) or (mini and mini:IsVisible())
    end
    local function binding(overrides)
        if not GetBindingAction then return end
        local ok,value=pcall(GetBindingAction,"F",overrides)
        if ok and not (issecretvalue and issecretvalue(value)) then return value end
    end
    local function ours(action)
        return action=="CLICK "..name..":LeftButton" or action=="CLICK "..name
    end
    local function prepare()
        if owner then return true end
        if not (RegisterStateDriver and SetOverrideBindingClick and ClearOverrideBindings) then return end
        -- A secure owner can give F back at combat start even after lockdown.
        -- Keep it off the movable, ordinary UI frames.
        local ok,f=pcall(CreateFrame,"Frame",nil,UIParent,"SecureHandlerStateTemplate")
        if not ok or not f then return end
        f:SetAttribute("_onstate-combat",[[if newstate == "1" or newstate == 1 then self:ClearBindings() end]])
        local registered,result=pcall(RegisterStateDriver,f,"combat","[combat] 1; 0")
        if not registered or result==false then return end
        owner=f
        return true
    end
    local function sync()
        if syncing then return end
        if InCombatLockdown() then
            ui.craftBound,down=false,false
            return
        end
        syncing=true
        local active=binding(true)
        if not visible() then
            down=false
            if owner and (ui.craftBound or ours(active)) then pcall(ClearOverrideBindings,owner) end
            ui.craftBound=false
        elseif active and prepare() then
            if not ours(active) then
                down=false
                if ui.craftBound then pcall(ClearOverrideBindings,owner) end
                if active==binding(false) then
                    pcall(SetOverrideBindingClick,owner,false,"F",name,"LeftButton")
                end
            end
            ui.craftBound=ours(binding(true))
        end
        syncing=false
    end
    key:SetScript("OnClick",function(_,button,isDown)
        if not isDown then down=false;return end
        if button~="LeftButton" or down or not ui.craftBound or not visible() or InCombatLockdown()
            or not ours(binding(true)) then return end
        down=true
        if ui.focus or (dialog and dialog:IsVisible()) or ui.miniMenuOpen()
            or (GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus())
            or (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow())
            or (IsModifierKeyDown and IsModifierKeyDown()) then return end
        if N.Craft.BatchPending() then return end
        if not N.Craft.Mode() then
            local opened=N.Craft.OpenProfession()
            if mini:IsVisible() then ui.miniNotice(opened and "Alchemie angefordert." or "Bitte auf „Alchemie öffnen“ klicken.") end
        elseif mini:IsVisible() then ui.miniCraft()
        else ui.nextCraft() end
    end)
    key:RegisterEvent("PLAYER_REGEN_DISABLED")
    key:RegisterEvent("PLAYER_REGEN_ENABLED")
    key:RegisterEvent("UPDATE_BINDINGS")
    key:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" then
            ui.craftBound,down=false,false
        else sync() end
    end)
    ui.syncCraftKey=sync
end

local function miniTime(parent,selection)
    local face=point(CreateFrame("Frame",nil,parent),parent,294,94,24,25)
    face:EnableMouse(true)
    local bg=rect(face,0,0,24,25,ink)
    -- Draw the face and the hands without relying on a clock font glyph.
    for i,span in ipairs({3,5,6,7,8,8,9}) do
        rect(face,12-span,2+i,2*span,20-2*i,gold,"BORDER")
        rect(face,14-span,4+i,2*span-4,16-2*i,ink,"ARTWORK")
    end
    rect(face,11,7,2,6,gold,"OVERLAY")
    rect(face,11,11,5,2,gold,"OVERLAY")
    local function clock(ms)
        local seconds=math.ceil(ms/1000)
        return ("%d Min %02d Sek"):format(math.floor(seconds/60),seconds%60)
    end
    local function draw(opening)
        if not opening and not GameTooltip:IsOwned(face) then return end
        local estimate=N.Craft.TimeLeft(selection())
        local job=estimate.job
        -- Keep the time in the primary text even when the tooltip skin
        -- hides a secondary column. The quantity is already in the edit box.
        local line=job and ("Auftrag   ·   "..clock(job.ms)) or "Kein Auftrag"
        GameTooltip:ClearLines()
        GameTooltip:AddLine(line,.95,.81,.52)
        GameTooltip:AddLine(groupTitle[estimate.group].." gesamt   ·   "..clock(estimate.ms),.54,.89,.69)
        GameTooltip:Show()
    end
    face:SetScript("OnEnter",function(self)
        paint(bg,colors.activeTab)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        draw(true)
    end)
    local function leave(self)
        paint(bg,ink)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    face:SetScript("OnLeave",leave)
    face:SetScript("OnHide",leave)
    return draw
end
local function miniVials(parent)
    rect(parent,10,185,308,1,edge)
    label(parent,10,186,159,18,"Fehlende Phiolen",white,11)
    label(parent,170,186,148,18,"Alle 4 Kategorien",dim,11,"RIGHT")
    local names=GetLocale and GetLocale()=="deDE" and {"Kristall","Magie","Blei"} or {"Crystal","Imbued","Leaded"}
    local cards={}
    for i,id in ipairs({8925,18256,3372}) do
        local card=panelFrame(parent,10+(i-1)*104,205,100,36)
        local pic=icon(card,6,6,id,24)
        pic:EnableMouse(false)
        card:EnableMouse(true)
        label(card,36,1,61,16,names[i],dim,11)
        local count=label(card,36,16,61,19,"",gold,14)
        tip(card,function()
            local v=N.VialSummary(id)
            local lines={}
            for _,group in ipairs(groupOrder) do
                lines[#lines+1]=groupTitle[group].."   ·   "..v.groups[group]
            end
            lines[#lines+1]=("Gesamtbedarf %d   ·   Verfügbar %d"):format(v.need,v.available)
            if v.reserved>0 then lines[#lines+1]="Reserviert   ·   "..v.reserved end
            lines[#lines+1]="Es fehlen "..v.missing.." Stück über alle Reiter."
            lines[#lines+1]="\nDer Händlerkauf gilt nur für "..groupTitle[N.db.group].."."
            return N.Name(id),table.concat(lines,"\n")
        end)
        cards[i]={id=id,count=count,pic=pic}
    end
    return function()
        for _,c in ipairs(cards) do
            local missing=N.VialSummary(c.id).missing
            c.pic.update(c.id)
            set(c.count,missing,missing>0 and gold or jade)
        end
    end
end
local function miniFrame()
    local craft=N.Craft
    mini=CreateFrame("Frame","TheAlchemistMini",UIParent)
    mini:SetFrameStrata("MEDIUM")
    mini:SetSize(328,249)
    mini:Hide()
    drag(mini,"mini")
    rect(mini,0,0,328,249,ink)
    rect(mini,0,0,328,2,colors.brass,"BORDER")
    emblem(mini,9,6,22)
    label(mini,37,5,126,23,"TheAlchemist",gold,14)
    local menu
    local categories=point(CreateFrame("Frame",nil,mini),mini,8,32,312,149)
    categories:SetFrameStrata("DIALOG")
    categories:SetFrameLevel(mini:GetFrameLevel()+15)
    categories:EnableMouse(true)
    categories:Hide()
    rect(categories,0,0,312,149,ink)
    local category=button(mini,165,5,121,23,"",function()
        menu:Hide()
        categories:SetShown(not categories:IsShown())
    end)
    for i=0,3 do rect(category,105+i,9+i,7-2*i,1,gold,"ARTWORK") end
    tip(category,function() return "Kategorie wechseln","Die Auswahl gilt auch im Hauptfenster." end)
    button(mini,293,6,25,21,"x",function() N.ToggleMini() end)
    local status=label(mini,10,162,308,22,"",dim,11,"CENTER")
    local updateVials=miniVials(mini)
    local message,untilTime
    local function notice(text)
        message,untilTime=text,GetTime()+4
        set(status,text,gold)
    end
    local function texture(parent,x,y,w)
        local pic=point(parent:CreateTexture(nil,"ARTWORK"),parent,x,y,w,w)
        pic:SetTexCoord(.07,.93,.07,.93)
        return function(id)
            local get=C_Item and C_Item.GetItemIconByID or GetItemIcon
            pic:SetTexture((get and get(id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end

    -- The client owns targeting, range checks and placement. No macro, timer
    -- or inventory event uses an item. Right-click only selects the next kit.
    local kits={279981,279961,279974}
    local kitNames={[279981]="Basis",[279961]="Geselle",[279974]="Experte"}
    local orange="FFAD44"
    local function kit()
        local preferred=kitNames[N.db.campKit] and N.db.campKit
        local chosen,count,unknown
        for _,id in ipairs(kits) do
            local n=N.ReadBagCount(id)
            if not n then unknown=true
            elseif n>0 and (not chosen or id==preferred) then chosen,count=id,n end
        end
        if chosen then return chosen,count end
        if unknown then return preferred or kits[1],nil end
        return preferred or kits[1],0
    end
    local function cooldown(id)
        local get=C_Item and C_Item.GetItemCooldown or GetItemCooldown
        if not get then return end
        local ok,start,duration,enabled=pcall(get,id)
        if not ok or issecretvalue and (issecretvalue(start) or issecretvalue(duration) or issecretvalue(enabled)) then return end
        if type(start)~="number" or type(duration)~="number" then return end
        if enabled==0 or enabled==false then return "gesperrt" end
        local left=math.ceil(start+duration-GetTime())
        if left>0 then return ("%d:%02d"):format(math.floor(left/60),left%60) end
        return "bereit"
    end
    local options={}
    for i,key in ipairs(groupOrder) do
        local b=button(categories,2,2+(i-1)*37,308,34,"",function()
            categories:Hide()
            N.SwitchCategory(key)
        end)
        b.miniGroup=key
        texture(b,7,5,24)(N.Groups[key][1])
        b.title=label(b,41,0,139,33,groupTitle[key],white,13)
        b.left=label(b,185,0,112,33,"",dim,12,"RIGHT")
        options[key]=b
    end
    local function drawCategories()
        for key,b in pairs(options) do
            local left=0
            for _,id in ipairs(N.Groups[key]) do left=left+N.SavedRemaining(id) end
            local active=key==N.db.group
            paint(b.bg,active and colors.primary or colors.tab)
            paint(b.rule,active and gold or edge)
            tint(b.title,active and gold or white)
            set(b.left,left>0 and left.." offen" or "–",left>0 and jade or muted)
        end
    end
    categories:SetScript("OnShow",drawCategories)
    local function camp(x,fire)
        local b=point(CreateFrame("Button",nil,mini,"InsecureActionButtonTemplate"),mini,x,35,150,49)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetAttribute("useOnKeyDown",false)
        b:SetAttribute("type1","item")
        -- Concentric translucent edges keep the warning visible even over
        -- a dark item icon. They do not intercept the placement click.
        local halo=rect(b,-3,-3,156,55,"FF382D","BACKGROUND",-3)
        local glow=rect(b,-1,-1,152,51,"FF4B38","BACKGROUND",-2)
        local rim=rect(b,0,0,150,49,"FF604E","BACKGROUND",-1)
        local face=rect(b,2,2,146,45,panel)
        halo:SetAlpha(.17)
        glow:SetAlpha(.50)
        rect(b,0,0,150,49,jade,"HIGHLIGHT"):SetAlpha(.12)
        local pic=texture(b,7,9,31)
        label(b,45,4,103,20,fire and "Lagerfeuer" or "Alchemy Lab",white,12)
        local detail=label(b,45,24,103,20,"",dim,11)
        local higherKit
        tip(b,function()
            local name=C_Item and C_Item.GetItemNameByID or GetItemInfo
            local title=(name and name(b.itemID)) or (fire and "Lagerfeuer · "..kitNames[b.itemID] or "Alchemy Lab")
            if fire then
                local warning=higherKit and "|cffffad44Ein Linksklick verbraucht dieses höherwertige Kit. Für das Labor reicht ein Basis-Kit.|r\n\n" or ""
                return title,warning.."Linksklick stellt das ausgewählte Feuer auf. Rechtsklick wechselt zwischen vorhandenen Kits.\nBasis, Geselle und Experte benötigen Kochkunst 1, 90 bzw. 220."
            end
            return title,"Linksklick stellt das Labor an einem nahen Lagerfeuer auf. Ein vorhandenes Feuer genügt.\nBenötigt Alchemie 300. Eine Stunde gemeinsame Abklingzeit für Lagererweiterungen."
        end)
        local function update()
            local id,n
            if fire then id,n=kit() else id,n=N.Lab,N.ReadBagCount(N.Lab) end
            if b.itemID~=id then
                b.itemID=id
                b:SetAttribute("item1","item:"..id)
                if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID,id) end
            end
            pic(id)
            local missing=n==0
            -- Warn for the kit actually bound to left-click, including an
            -- automatic fallback. A remembered but empty kit is not a cost.
            local higher=fire and id~=kits[1] and n~=nil and n>0
            if higherKit~=higher then
                higherKit=higher
                paint(halo,higher and "FF850D" or "FF382D")
                paint(glow,higher and "FF901C" or "FF4B38")
                paint(rim,higher and "FF9F2A" or "FF604E")
            end
            halo:SetShown(missing or higher)
            glow:SetShown(missing or higher)
            rim:SetShown(missing or higher)
            paint(face,missing and colors.unlearned or higher and colors.custom or panel)
            if not n then set(detail,"Bestand offen",muted);return end
            if missing then set(detail,"0   ·   fehlt",red);return end
            local state=InCombatLockdown() and "Im Kampf" or cooldown(id)
            local caption=fire and (n.." × "..kitNames[id]) or (n.." × Labor")
            if state and state~="bereit" then caption=n.."   ·   "..state
            elseif not fire and state then caption=n.."   ·   "..state end
            set(detail,caption,higher and orange or (not state or state=="bereit") and jade or dim)
        end
        b:SetScript("PostClick",function(self,mouse)
            if ui.focus then ui.focus:ClearFocus() end
            menu:Hide()
            if InCombatLockdown() then notice("Erst nach dem Kampf verfügbar.");return end
            if fire and mouse=="RightButton" then
                local index=1
                for i,id in ipairs(kits) do if self.itemID==id then index=i end end
                for step=1,#kits do
                    local id=kits[(index+step-1)%#kits+1]
                    if id~=self.itemID and N.Count(id)>0 then
                        N.db.campKit=id
                        update()
                        notice("Bevorzugtes Kit · "..kitNames[id])
                        return
                    end
                end
                notice("Kein weiteres Kit in der Tasche.")
            elseif mouse=="LeftButton" then
                if N.Count(self.itemID)==0 then notice(fire and "Kein Lagerfeuer-Kit in der Tasche." or "Kein Labor in der Tasche.")
                else notice(fire and "Lagerfeuer · Standort im Spiel prüfen." or "Das Labor benötigt ein Lagerfeuer in der Nähe.") end
            end
        end)
        return update
    end
    local updateFire,updateLab=camp(10,true),camp(168,false)

    -- Freeze the order while the menu is open. Bag updates may change how
    -- much can be made, but can never replace a recipe under the pointer.
    local selected,custom,invalid,requested,advance,profile,group,picked
    local function choices(book)
        local ready,waiting,other={},{},{}
        for _,id in ipairs(craft.order) do
            if N.InGroup(id) then
                local s=craft.State(id,book)
                local list=s.left==0 and other or s.can>0 and ready or waiting
                list[#list+1]=s
            end
        end
        for _,s in ipairs(waiting) do ready[#ready+1]=s end
        for _,s in ipairs(other) do ready[#ready+1]=s end
        return ready
    end
    local function choose(id,explicit)
        selected,picked=id,explicit
        custom,invalid,advance,message,requested=nil,nil,nil,nil,nil
        menu:Hide()
    end
    local function short(id) return N.Items[id].short or N.Name(id) end
    local function formatName(id)
        local name=N.Name(id)
        return #name>28 and short(id) or name
    end
    local buttons={}
    menu=point(CreateFrame("Frame",nil,mini),mini,0,250,328,207)
    menu:SetFrameStrata("DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:Hide()
    rect(menu,0,0,328,207,ink)
    rect(menu,0,0,328,2,colors.brass,"BORDER")
    local pageLabel=label(menu,8,6,277,23,"",gold,12)
    local function drawMenu()
        local options=choices(craft.Book())
        set(pageLabel,groupTitle[group].."   ·   Offene zuerst")
        for i,b in ipairs(buttons) do
            local s=options[i]
            b:SetShown(s~=nil)
            if s then
                b.recipe=s.id
                b.pic(s.id)
                set(b.name,formatName(s.id),s.id==selected and gold or white)
                set(b.count,s.left>0 and (s.left.." offen") or "–",s.can>0 and jade or dim)
                paint(b.bg,s.id==selected and colors.activeTab or colors.tab)
            end
        end
    end
    button(menu,292,6,26,22,"x",function() menu:Hide() end)
    for i=1,6 do
        local b=button(menu,8,33+(i-1)*28,312,26,"",function(self)
            if N.InGroup(self.recipe) then choose(self.recipe,true) end
            N.Refresh()
        end)
        b.pic=texture(b,4,3,20)
        b.name=label(b,30,1,196,24,"",white,12)
        b.count=label(b,227,1,79,24,"",jade,11,"RIGHT")
        tip(b,function() return N.Name(b.recipe),"Klick übernimmt das Rezept und schlägt die offene Menge vor." end)
        buttons[i]=b
    end
    local pick=button(mini,10,92,225,29,"",function()
        if menu:IsShown() then menu:Hide();return end
        if group~=N.db.group then N.Refresh();return end
        drawMenu()
        menu:Show()
    end)
    local selectedIcon=texture(pick,4,4,21)
    local recipeName=label(pick,31,1,172,27,"",white,12)
    label(pick,202,1,20,27,"v",gold,12,"CENTER")
    tip(pick,function() return N.Name(selected),"Rezept wählen. Oben stehen offene und sofort herstellbare Ansätze." end)
    local amount=edit(mini,241,95,47,function(text)
        local n=tonumber(text)
        if text~="" and (not n or n<1 or n>9999 or n~=math.floor(n)) then
            invalid=true
            notice("Gib 1 bis 9999 ganze Ansätze ein.")
            return false
        end
        custom,invalid,message=n,nil,nil
    end,4,"Gib eine ganze Zahl von 1 bis 9999 ein.")
    tip(amount,function()
        local oil=selected and N.Items[selected].yield==2
        return "Anzahl der Ansätze","Zum Zurücksetzen Feld leeren."..(oil and " Pro Ölansatz entstehen zwei Stück." or "")
    end)
    local planned
    local updateTime=miniTime(mini,function()
        -- Ignore the automatic "1" shown when no order is selected.
        if not invalid and (planned or picked or custom or amount:HasFocus()) then
            return selected,tonumber(amount:GetText())
        end
    end)
    local opener=button(mini,10,129,308,31,"Alchemie öffnen",function()
        menu:Hide()
        if not InCombatLockdown() then craft.Opened(selected) end
    end,true,true)
    local alternate=button(mini,10,129,308,31,"Berufsfenster öffnen",function()
        menu:Hide()
        craft.alternate=false
        craft.OpenProfession()
        N.Refresh()
    end,true)
    local function submit()
        menu:Hide()
        if not N.InGroup(selected) then N.Refresh();return end
        if invalid then invalid=nil;notice("Ungültige Menge. Bitte erneut prüfen.");return end
        local count=tonumber(amount:GetText()) or 0
        local ok,reason=craft.Start(selected,count)
        if ok then
            requested=selected
            custom,advance,message,picked=nil,nil,nil,nil
        else
            notice(reason)
        end
        feedback(reason)
        N.Refresh()
    end
    local start=button(mini,10,129,308,31,"Herstellen",submit,true)
    local hotkey=label(start,267,0,33,31,"F",gold,12,"CENTER")
    ui.miniNotice=notice
    ui.miniMenuOpen=function() return menu:IsVisible() or categories:IsVisible() end
    ui.miniCraft=function()
        if not selected or group~=N.db.group or profile~=N.db or not N.InGroup(selected) then
            mini.update()
            notice("Auswahl aktualisiert. Bitte erneut prüfen.")
            return
        end
        local s=craft.State(selected)
        if not custom and not picked then
            if s.left==0 then notice("Kein offener Auftrag für dieses Rezept.");return end
            if s.can>0 and tonumber(amount:GetText())~=s.suggested then
                mini.update()
                notice("Menge geändert. Bitte erneut prüfen.")
                return
            end
        end
        submit()
    end
    tip(start,function()
        local s=craft.State(selected)
        return N.Name(selected),s.reason or "Startet die angezeigte Menge. Mit F gibst du jeweils einen Auftrag frei."
    end)
    tip(opener,function() return "Alchemie öffnen","Wähle die Menge und starte die Herstellung anschließend mit einem weiteren Klick." end)
    tip(alternate,function() return "Alchemie öffnen","Alternativer Aufruf, wenn der erste Klick den Beruf nicht öffnen konnte." end)
    -- Only a confirmed last cast may advance a Mini batch. No BAG event,
    -- recipe change, timer or other UI action can start the next recipe.
    craft.BatchEnded=function(id,complete)
        if requested~=id or selected~=id or not N.InGroup(id) then return end
        requested=nil
        if complete then
            advance=GetTime()+3
            message=nil
            -- Crafted oils reach the bags just after the spell succeeds.
            C_Timer.After(.3,N.Refresh)
        else
            notice("Herstellung unterbrochen. Menge prüfen.")
        end
        N.Refresh()
    end
    mini.update=function()
        updateFire()
        updateLab()
        updateVials()
        local book=craft.Book()
        if not selected or profile~=N.db or group~=N.db.group then
            if amount:HasFocus() then amount:ClearFocus() end
            profile,group=N.db,N.db.group
            categories:Hide()
            set(category.txt,groupTitle[group],gold)
            local first=choices(book)[1]
            choose(first.left>0 and first.id or N.ActiveProducts()[1])
        end
        if categories:IsShown() then drawCategories() end
        local s=craft.State(selected,book)
        if advance and (GetTime()>advance or custom) then advance=nil end
        if advance and not amount:HasFocus() and not menu:IsShown() then
            if s.left==0 then
                local first=choices(book)[1]
                if first.left>0 then choose(first.id);s=first end
                advance=nil
            elseif s.yield==1 then
                advance=nil
            end
        end
        -- A pinned Mini may have been open before the user created a plan.
        -- Keep a deliberate selection, an edit or a pending batch in place.
        if (s.left==0 or s.can==0) and not (picked or custom or invalid or requested or advance
                or amount:HasFocus() or ui.miniMenuOpen() or start:IsMouseOver()) then
            local first=choices(book)[1]
            if first.left>0 and first.id~=s.id and (s.left==0 or first.can>0) then
                choose(first.id)
                s=first
            end
        end
        local fight=InCombatLockdown()
        local count=custom or (s.suggested>0 and s.suggested or math.min(9999,math.max(1,s.left)))
        local ready=not fight and s.mode and count<=s.can
        selectedIcon(selected)
        set(recipeName,formatName(selected))
        populate(amount,tostring(count),custom and gold or jade)
        planned=s.left>0
        updateTime()
        opener:SetShown(not fight and not s.mode and not craft.alternate)
        alternate:SetShown(not fight and not s.mode and craft.alternate==true)
        start:SetShown(fight or s.mode~=nil)
        hotkey:SetShown(ui.craftBound and ready and not craft.BatchPending() and
            (s.left>0 or picked or custom~=nil))
        paint(start.bg,ready and colors.primary or colors.button)
        local text=s.yield>1 and ("%d × brauen   ·   %d Öl"):format(count,count*s.yield) or (count.." × herstellen")
        set(start.txt,fight and "Im Kampf" or ready and text or "Nicht bereit",ready and jade or dim)
        local hint=("%d offen   ·   %d möglich"):format(s.left,s.can)
        if s.yield>1 then hint=hint.."   ·   2 Öl je Ansatz" end
        if requested==selected then hint="Angefordert   ·   "..hint end
        if message and GetTime()<untilTime then set(status,message,gold)
        elseif fight then set(status,"Herstellung und Aufbau im Kampf gesperrt.",dim)
        elseif s.mode and (s.reason or count>s.can) then
            set(status,s.reason or (s.can.." möglich   ·   Menge reduzieren."),gold)
        else set(status,hint,dim) end
    end
    local elapsed,tick=0,0
    mini:SetScript("OnUpdate",function(_,dt)
        -- Refresh only the clock between bag and spell events. Never rebuild
        -- the profession list or change the selected recipe on a timer tick.
        tick=tick+dt
        if tick>=.25 then tick=0;updateTime() end
        elapsed=elapsed+dt
        if elapsed<1 then return end
        elapsed=0
        if message and GetTime()>=untilTime then
            message=nil
            mini.update()
        else
            updateFire()
            updateLab()
        end
    end)
    mini:SetScript("OnShow",function()
        ui.syncCraftKey()
        if not custom and not requested then selected=nil end
        mini.update()
    end)
    mini:SetScript("OnHide",function()
        ui.syncCraftKey()
        categories:Hide()
        menu:Hide()
        if amount:HasFocus() then amount:ClearFocus() end
    end)
    place(mini,"mini")
end

-- Keep the latest opportunity visible on every tab. Never move a different
-- auction under a pointer that is already over the action button.
local function dealStrip()
    local bar=panelFrame(win,0,H+5,W,58)
    bar:EnableMouse(true)
    bar:SetClampedToScreen(true)
    bar:Hide()
    rect(bar,0,0,W,2,jade,"BORDER")
    local ic=icon(bar,12,11,8846,36)
    local name=label(bar,59,5,220,26,"",green,15)
    local limit=label(bar,59,29,220,21,"",dim,12)
    label(bar,278,5,66,20,"MENGE",dim,11)
    label(bar,350,5,120,20,"STÜCKPREIS",dim,11)
    label(bar,475,5,128,20,"GESAMT",dim,11)
    local amount=label(bar,278,24,66,27,"",white,15)
    local unit=label(bar,350,24,120,27,"",white,15)
    local total=label(bar,475,24,128,27,"",gold,15)
    local index=label(bar,635,14,48,30,"",dim,12,"CENTER")
    local id,shown,seen,locked,pressed
    local nextClick=0
    ui.clearDeal=function()
        id,shown,seen,locked,pressed=nil,nil,nil,nil,nil
        bar:Hide()
    end
    local function same(a,b)
        return a and b and a.id==b.id and a.qty==b.qty and a.unit==b.unit
           and a.total==b.total and a.auctionID==b.auctionID
    end
    local function move(step)
        local list=N.Deals()
        for i,row in ipairs(list) do
            if row.id==id then
                id=list[(i-1+step)%#list+1].id
                seen=N.dealSerial
                ui.updateStrip()
                return
            end
        end
    end
    local back=button(bar,606,14,28,30,"<",function() move(-1) end)
    local nextOne=button(bar,684,14,28,30,">",function() move(1) end)
    local function order(direct,keyboard)
        local _,paused=N.WatchState()
        if paused or locked or not shown or not bar:IsVisible() or N.Deal(id)~=shown.qty or
            (direct and not keyboard and (not same(pressed,shown) or GetTime()<nextClick)) or
            N.Purchase.Busy() or (dialog and dialog:IsShown()) then
            N.Purchase.Feedback("Der Treffer hat sich geändert. Bitte das neue Angebot prüfen.")
            return
        end
        local offer=shown
        if N.db.quotes[id]~=shown.quote then
            local qty,cost,auctionID=N.Deal(id)
            local q=N.db.quotes[id]
            offer={id=id,qty=qty,total=cost,unit=q.price,auctionID=auctionID,quote=q}
            if not same(offer,shown) then
                N.Purchase.Feedback("Angebot geändert. Bitte neuen Preis prüfen.")
                return
            end
        end
        if A.IsBusy() then A.Stop() end
        local ok,reason
        if direct then
            ok,reason=N.Purchase.Direct(offer,keyboard)
            if ok then nextClick=GetTime()+0.5 end
        else
            if ui.page~="watch" then N.Show("watch") end
            if A.IsBusy() then A.Stop() end
            ok,reason=N.Purchase.Begin(id)
        end
        if not ok then N.Purchase.Feedback(reason) end
        N.Refresh()
    end
    local function keyboardOrder() order(true,true) end
    local review=button(bar,720,11,84,36,"Prüfen",function() order(false) end)
    review.purchase=true
    tip(review,function()
        A.HoldForClick()
        return "Kauf prüfen","Fordert den verbindlichen Preis an. Klicke anschließend auf „Kauf bestätigen“. Die Leertaste funktioniert nur im aktiven Sniper."
    end)
    local buy=button(bar,811,11,125,36,"Sofort kaufen",function()
        order(true)
        pressed=nil
    end,true)
    buy.purchase=true
    buy:SetScript("OnMouseDown",function(_,key)
        pressed=key=="LeftButton" and not locked and shown or nil
    end)
    buy:SetScript("OnHide",function() pressed=nil end)
    tip(buy,function()
        A.HoldForClick()
        return "Sofort kaufen · ein Klick","Gibt den angezeigten Gesamtbetrag ohne weitere Bestätigung aus. Bei geändertem Preis oder geänderter Menge wird der Kauf abgebrochen. Das AH muss geöffnet bleiben."
    end)
    return function()
        ui.keyDeal=nil
        local _,paused=N.WatchState()
        if ui.page=="listing" or paused or not A.IsOpen() or N.Purchase.Busy() or (dialog and dialog:IsShown()) then
            shown,locked,pressed=nil,nil,nil
            bar:Hide()
            return
        end
        local list=N.Deals()
        local hold=bar:IsShown() and buy.IsMouseOver and (buy:IsMouseOver() or review:IsMouseOver())
        local selected,latest
        for i,row in ipairs(list) do
            if row.id==id then selected=i end
            if row.id==N.latestDeal then latest=i end
        end
        if not hold and seen~=N.dealSerial then
            selected=latest or selected
            seen=N.dealSerial
        end
        selected=selected or latest or 1
        local row=list[selected]
        local q=row and N.db.quotes[row.id]
        local candidate=row and {id=row.id,qty=row.qty,total=row.total,unit=q.price,auctionID=row.auctionID,quote=q}
        if hold and (locked or not same(shown,candidate)) then
            locked=true
            set(buy.txt,"Geändert",gold)
            set(review.txt,"Gesperrt",muted)
            set(limit,"Maus kurz wegbewegen",gold)
            return
        end
        locked,shown=false,candidate
        if not row then bar:Hide();id=nil;return end
        id=row.id
        set(buy.txt,"Sofort kaufen",jade)
        set(review.txt,"Prüfen",white)
        ic.update(id)
        set(name,N.Name(id))
        set(limit,"Limit   "..moneyOrDash(row.limit),dim)
        set(amount,row.qty)
        set(unit,moneyOrDash(q.price))
        set(total,moneyOrDash(row.total))
        set(index,selected.." / "..#list)
        back:SetShown(#list>1);nextOne:SetShown(#list>1)
        local above=win.GetBottom and (win:GetBottom() or 64)<63
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT",win,"TOPLEFT",RAIL,above and 63 or -H-5)
        bar:Show()
        if N.WatchVisible() then ui.keyDeal=keyboardOrder end
    end
end

function N.ShowDealNow()
    if not N.WatchVisible() or not ui.updateStrip then return end
    A.HoldForClick(0.35)
    ui.updateStrip()
    ui.syncKey()
end

-- An independent merchant bar also works when the planner is closed.
local function vendorPanel()
    local bar=CreateFrame("Frame","TheAlchemistMerchant",UIParent)
    bar:SetSize(W,88)
    bar:SetFrameStrata("DIALOG")
    bar:SetClampedToScreen(true)
    bar:EnableMouse(true)
    bar:Hide()
    rect(bar,0,0,W,88,ink)
    rect(bar,0,0,W,2,colors.brass,"BORDER")
    emblem(bar,10,5,22)
    label(bar,39,4,204,24,"TheAlchemist · Phiolen",gold,14)
    local message=label(bar,245,4,658,24,"",dim,12,"RIGHT")
    local displayed,dismissed
    ui.reopenVendor=function() dismissed=nil end
    button(bar,910,5,28,21,"X",function()
        dismissed=displayed and displayed.visit
        bar:Hide()
    end)
    local slots={}
    for i=1,3 do
        local card=panelFrame(bar,10+(i-1)*206,30,200,50)
        slots[i]={card=card,ic=icon(card,7,10,8925,30),
            name=label(card,44,3,155,22,"",white,12),note=label(card,44,24,155,21,"",dim,11)}
    end
    local summary=label(bar,633,29,133,19,"GESAMT",dim,11,"RIGHT")
    local total=label(bar,625,46,141,33,"",gold,16,"RIGHT")
    local purchase=button(bar,781,35,155,40,"Phiolen kaufen",function()
        local ok,reason=N.Vendor.Buy(displayed)
        feedback(reason)
        if not ok then N.Print(reason) end
        N.Refresh()
    end,true)
    tip(purchase,function()
        local plan=displayed
        if not plan then return end
        local detail={groupTitle[plan.group].."   ·   Dieser Klick gibt direkt "..moneyOrDash(plan.total).." beim Händler aus."}
        if plan.freeSlots then
            detail[#detail+1]=("Freie Taschenplätze vorher %d   ·   danach %d"):format(plan.freeSlots,plan.freeSlots-plan.slotsUsed)
        end
        for _,r in ipairs(plan.rows) do
            detail[#detail+1]=N.Name(r.id)..": "..r.need.." fehlen, "..r.qty.." kaufen ("..r.qty/r.size.." × "..r.size..")."
        end
        if #plan.missing>0 then detail[#detail+1]="Danach noch offen: "..table.concat(plan.missing,", ") end
        return "Fehlende Phiolen kaufen",plan.reason or table.concat(detail,"\n")
    end)
    return function()
        local plan=N.Vendor.Plan()
        if not N.Vendor.ShowPanel(plan) or dismissed==plan.visit or (dialog and dialog:IsShown()) then
            bar:Hide()
            return
        end
        displayed=plan
        local partial=#plan.missing>0
        local note=plan.reason or (plan.spaceLimited and "Teilkauf   ·   Ein Taschenplatz bleibt frei. Den Rest später kaufen.")
            or (partial and "Teilkauf. Offen bleibt "..table.concat(plan.missing,", ")..".")
            or "Ein Taschenplatz bleibt frei. Ein Klick kauft die angezeigten Mengen."
        note=groupTitle[plan.group].."   ·   "..note
        set(message,note,(plan.reason or partial) and gold or dim)
        for i,v in ipairs(slots) do
            local row=plan.rows[i]
            v.card:SetShown(row~=nil)
            if row then
                v.ic.update(row.id)
                set(v.name,row.qty.." × "..N.Name(row.id))
                set(v.note,row.qty/row.size.." × "..row.size.."   ·   "..moneyOrDash(row.cost))
            end
        end
        set(summary,partial and "TEILKAUF" or "GESAMT")
        set(total,moneyOrDash(plan.total))
        set(purchase.txt,plan.busy and "Kauf läuft …" or plan.reason and "Gesperrt" or partial and "Teilkauf" or "Phiolen kaufen",plan.reason and muted or jade)
        paint(purchase.bg,plan.reason and colors.button or colors.primary)
        bar:ClearAllPoints()
        bar:SetScale(win:GetScale())
        if win:IsShown() then
            local above=win.GetBottom and (win:GetBottom() or 94)<93
            bar:SetPoint("TOPLEFT",win,"TOPLEFT",RAIL,above and 93 or -H-5)
        else
            bar:SetPoint("BOTTOM",UIParent,"BOTTOM",0,134)
        end
        bar:Show()
    end
end

local function trendAge(sec)
    if not sec then return "–" end
    if sec<60 then return "< 1 Min." end
    if sec<3600 then return math.floor(sec/60).." Min." end
    return (("%.1f"):format(sec/3600):gsub("%.",",")).." h"
end
local function trendPct(v)
    if not v then return "–" end
    if math.abs(v)<.05 then return "0,0 %" end
    return (("%+.1f"):format(v):gsub("%.",",")).." %"
end
local function trendColor(v)
    if not v then return muted end
    if math.abs(v)<.05 then return dim end
    return v<0 and jade or gold
end

-- A fixed-size card above the chart keeps the cursor and both curves free.
-- Reuse it for every point. It is not interactive and never takes focus.
local function flaskCard(board)
    local width,height=416,290
    local card=CreateFrame("Frame",nil,board)
    card:SetSize(width,height)
    card:SetFrameLevel(board:GetFrameLevel()+15)
    card:EnableMouse(false)
    card:Hide()
    rect(card,0,0,width,height,colors.rim)
    rect(card,1,1,width-2,height-2,colors.tooltip)
    rect(card,1,1,width-2,2,jade,"BORDER")
    local name=label(card,14,7,215,22,"",jade,14)
    local when=label(card,230,7,172,22,"",white,12,"RIGHT")
    local ask=label(card,14,30,219,20,"",dim,12)
    local net=label(card,233,30,169,20,"",white,12,"RIGHT")
    local function row(y,color,size)
        return {key=label(card,14,y,142,21,"",color,size),
            cost=label(card,158,y,120,21,"",color,size,"RIGHT"),
            gain=label(card,280,y,122,21,"",color,size,"RIGHT")}
    end
    local function heading(y,a,b,c)
        rect(card,1,y,width-2,21,colors.section,"BORDER")
        local labels=row(y,dim,11)
        set(labels.key,a);set(labels.cost,b);set(labels.gain,c)
    end
    heading(55,"Einkauf","Kosten inkl. Phiolen","Gewinn je Stück")
    label(card,89,55,80,21,"Messzeit",dim,11,"CENTER")
    local offsets={0,3,6,9}
    local lines={}
    for i,h in ipairs(offsets) do
        local line=row(78+(i-1)*21,white,12)
        line.time=label(card,89,78+(i-1)*21,80,21,"",dim,11,"CENTER")
        set(line.key,h==0 and "Zeitgleich" or h.." h vorher",h==0 and white or dim)
        lines[i]=line
    end
    local detail=label(card,14,163,388,20,"",dim,11)
    heading(188,"Realisiert · belegt","Ø je Stück","Gesamt")
    local hour,total=row(211,white,12),row(232,white,12)
    local source=label(card,14,259,388,21,"",dim,11)
    local function signed(n)
        return (n and n>0 and "+" or "")..moneyOrDash(n)
    end
    local function realized(line,title,s)
        local qty=s and s.known or 0
        local profit=qty>0 and s.real or nil
        set(line.key,title.."  ·  "..qty.." Stk.",dim)
        set(line.cost,signed(profit and profit/qty),sign(profit))
        set(line.gain,signed(profit),sign(profit))
    end
    return function(model,index,x)
        if not model or not index then card:Hide();return end
        local p=model.points[index]
        local d=model:Detail(index)
        set(name,model.name)
        set(when,date("%d.%m.   %H:%M:%S",p.stamp))
        set(ask,"AH  "..moneyOrDash(p.price).."    ·    "..N.db.fee.." % Gebühr")
        set(net,"Netto  "..moneyOrDash(d.net))
        local estimate,unusual,corrected=false,false,false
        for i,h in ipairs(offsets) do
            local value=h==0 and d or d.lag[h]
            local sample=h==0 and p or value
            local mark=(sample.corrected and "* " or "")..(sample.estimate and "~ " or "")
            local stamp=sample.first and date("%H:%M",sample.first) or "–"
            if model.mode=="minutes" and h==0 and sample.first then stamp=date("%H:%M:%S",sample.first) end
            if sample.last and math.floor(sample.first/60)~=math.floor(sample.last/60) then
                stamp=date("%H:%M",sample.first).."–"..date("%H:%M",sample.last)
            end
            set(lines[i].time,stamp)
            if sample.estimate then estimate=true end
            if sample.corrected then corrected=true end
            if sample.unusual then unusual=true end
            set(lines[i].cost,mark..moneyOrDash(value.cost),not value.cost and muted or sample.unusual and red or gold)
            set(lines[i].gain,(value.profit and mark or "")..signed(value.profit),sign(value.profit))
        end
        local info=estimate and "~ Mindestpreis oder Teilscan" or "Nach erfassten Preisstufen"
        if corrected then info="* Stufe 2 bei Zutaten"..(estimate and " · ~ Schätzung" or "")
        elseif p.missing then info="Fehlt hier · "..N.Name(p.missing)
        elseif unusual then info="Roter Wert · auffällige Zutat" end
        local vials=model.vials
        if p.craftedOil and model.oil then vials=vials+model.oil.vials/N.Items[3824].yield end
        set(detail,(p.craftedOil and "Phiolen inkl. Öl  " or "Phiolen heute  ")..moneyOrDash(vials).."    ·    "..info,unusual and red or dim)
        realized(hour,date("%H Uhr",p.stamp),d.sale)
        realized(total,model.period,model.summary)
        local other=model.summary.unknown+model.summary.approx
        set(source,"Buchungszeit · nur belegte Kosten"..(other>0 and (" · "..other.." Stk. ausgenommen") or " · Post oder Eintrag"))
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT",board,"TOPLEFT",math.max(0,math.min(916-width,x-width/2)),height+4)
        card:Show()
    end
end

-- Use the same local clock as the tooltip. Stepping from one local hour
-- boundary to the next handles 23/25-hour days without assuming UTC offsets.
local function raidShading(plot,w,h)
    local bands={}
    local left,right
    return function(first,last,position)
        if first==left and last==right then return end
        left,right=first,last
        local used=0
        local function band(x,endX)
            used=used+1
            local b=bands[used]
            if not b then
                -- The client can batch BACKGROUND textures in either order.
                -- Reserve BORDER levels above the canvas and below ARTWORK.
                b={rect(plot,0,0,1,h,colors.raid,"BORDER",-4),
                   rect(plot,0,0,1,2,colors.raidTop,"BORDER",-2)}
                bands[used]=b
            end
            for i,t in ipairs(b) do
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT",plot,"TOPLEFT",x,0)
                t:SetSize(math.max(1,endX-x),i==1 and h or 2)
                t:Show()
            end
        end
        if first and first==last then
            local hour=date("*t",first).hour
            if hour>=16 and hour<20 then band(w/2-6,w/2+6) end
        elseif first then
            local cursor,start=first,nil
            while cursor<last do
                local clock=date("*t",cursor)
                if clock.hour>=16 and clock.hour<20 then start=start or cursor
                elseif start then band(position(start),position(cursor));start=nil end
                cursor=cursor+3600-clock.min*60-clock.sec
            end
            if start then band(position(start),position(last)) end
        end
        for i=used+1,#bands do bands[i][1]:Hide();bands[i][2]:Hide() end
    end
end

-- A separate zero-based scale shares the price chart's time axis. Each
-- pixel column represents one observation, never a sum of repeated scans.
local function supplyGraph(board,x,w)
    local h=40
    local plot=point(CreateFrame("Frame",nil,board),board,x,106,w,h)
    plot:EnableMouse(true)
    rect(plot,0,0,w,h,colors.plot)
    local shade=raidShading(plot,w,h)
    for i=1,3 do rect(plot,w*i/4,0,1,h,colors.grid,"BORDER",-3) end
    local empty=label(plot,8,0,w-16,h,"Noch keine Angebotsmengen im gewählten Zeitraum",muted,11,"CENTER")
    local marker=rect(plot,0,0,1,h,white,"OVERLAY")
    local dashed={}
    for j=0,w-6,11 do dashed[#dashed+1]=rect(plot,j,0,6,1,gold,"ARTWORK",3) end
    local sky,teal="638AC2","4EBA98"
    rect(board,12,104,211,1,edge,"BORDER")
    local heading=label(board,12,107,213,19,"",white,12)
    rect(board,12,132,7,7,sky,"BORDER")
    local total=label(board,24,126,102,19,"",white,11)
    rect(board,127,132,7,7,teal,"BORDER")
    local five=label(board,139,126,94,19,"",jade,11)
    rect(board,12,155,9,1,gold,"BORDER")
    local typical=label(board,25,146,205,19,"",dim,11)
    local help=point(CreateFrame("Frame",nil,board),board,7,105,222,62)
    help:EnableMouse(true)
    tip(help,function()
        return "Angebot in Stück","Blau zeigt das Gesamtangebot einschließlich eigener Stücke. Grün markiert den Anteil bis 5 % über dem günstigsten Fremdpreis. Webdaten enthalten auch dort eigene Angebote.\n\nGold gestrichelt zeigt den 72-h-Median ab sechs vollständigen Stunden. Orange markiert Teilscans mit Mindestmengen. Lücken sind fehlende Messungen."
    end)
    local pool,visible,used={}, {},0
    local function move(t,left,top,width,height)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",plot,"TOPLEFT",left,-top)
        t:SetSize(width,height)
        t:Show()
    end
    local previous
    local function describe(q)
        if q==previous then return end
        previous=q
        set(heading,q and ("Angebot  ·  "..supplyTime(q,N.db.showMinutes)) or "Angebot   ·   keine Messung",q and not q.full and gold or white)
        local mark=q and not q.full and "≥" or ""
        set(total,"Gesamt  "..mark..(q and q.total or "–"))
        set(five,"+5 %  "..mark..(q and q.five or "–"))
    end
    local api={frame=plot}
    function api.draw(rows,begin,median,first,last,position)
        local n=#rows
        local peak=math.max(1,median or 0)
        local count=0
        if first then
            for i=begin,n do
                local q=rows[i]
                local px=math.floor(position(q.stamp)+.5)
                if count==0 or visible[count].x<px then count=count+1 end
                local b=pool[count]
                if not b then
                    b={body=rect(plot,0,0,1,1,sky,"ARTWORK"),
                       base=rect(plot,0,0,1,1,teal,"ARTWORK",1)}
                    pool[count]=b
                end
                b.x,b.q=px,q
                visible[count]=b
                peak=math.max(peak,q.total)
            end
        end
        for i=count+1,used do
            pool[i].body:Hide();pool[i].base:Hide()
            visible[i]=nil
        end
        used=count
        for i,b in ipairs(visible) do
            local q=b.q
            local gap=math.min(i>1 and b.x-visible[i-1].x or 12,i<count and visible[i+1].x-b.x or 12)
            local width=math.max(1,math.min(10,gap-1))
            local left=b.x-math.floor(width/2)
            local height=math.max(1,math.floor(q.total*(h-2)/peak+.5))
            paint(b.body,q.full and sky or "E9A05B")
            move(b.body,left,h-height,width,height)
            if q.five and q.five>0 and q.full then
                local near=math.max(1,math.floor(q.five*(h-2)/peak+.5))
                move(b.base,left,h-near,width,near)
            else b.base:Hide() end
        end
        for j,t in ipairs(dashed) do
            if count>0 and median then
                move(t,(j-1)*11,math.min(h-1,h-math.floor((h-2)*median/peak+.5)),6,1)
            else t:Hide() end
        end
        shade(count>0 and first or nil,count>0 and last or nil,position)
        set(typical,"Median 72 h    "..(median and tostring(median):gsub("%.",",").." Stk." or "–"))
        empty:SetShown(count==0)
        previous=false
        api.select()
    end
    function api.select(px)
        if not px or used==0 then
            marker:Hide()
            describe(used>0 and visible[used].q or nil)
            return
        end
        local lo,hi=1,used
        while lo<hi do
            local mid=math.floor((lo+hi)/2)
            if visible[mid].x<px then lo=mid+1 else hi=mid end
        end
        if lo>1 and px-visible[lo-1].x<visible[lo].x-px then lo=lo-1 end
        local b=visible[lo]
        if math.abs(b.x-px)>6 then
            marker:Hide();describe(nil);return
        end
        move(marker,b.x,0,1,h)
        describe(b.q)
        return b.x
    end
    return api
end

local function trendGraph(board)
    local x,y,w,h=252,26,650,74
    local supply=supplyGraph(board,x,w)
    local plot=point(CreateFrame("Frame",nil,board),board,x,y,w,h)
    plot:EnableMouse(true)
    rect(plot,0,0,w,h,colors.plot)
    local shade=raidShading(plot,w,h)
    for i=1,3 do rect(plot,w*i/4,0,1,h,colors.grid,"BORDER",-3) end
    local range=label(board,x,3,w,24,"",dim,12,"CENTER")
    local full=false
    local scaleButton=button(board,x+w-122,3,122,24,"",function()
        full=not full
        N.Refresh()
    end)
    tip(scaleButton,function()
        return full and "Skala anpassen" or "Alle Werte anzeigen",
            "Die automatische Skala markiert einzelne Ausreißer rot am oberen oder unteren Rand. Fahre mit der Maus darüber, um den echten Wert zu sehen. Alle Messungen zählen weiter zum Mittelwert."
    end)
    local start=label(board,x,148,86,20,"",dim,11)
    local note=label(board,x+88,148,318,20,"",dim,11,"CENTER")
    local finish=label(board,x+w-86,148,86,20,"",dim,11,"RIGHT")
    local raid=point(CreateFrame("Frame",nil,board),board,x+420,148,142,20)
    rect(raid,0,5,12,10,colors.raidKey)
    rect(raid,0,5,12,2,colors.raidTop,"BORDER")
    label(raid,17,0,125,20,"Raid 16–20 Uhr",colors.raidText,11)
    local legend=point(CreateFrame("Frame",nil,board),board,x+92,148,326,20)
    local function key(parent,offset,width,name,color)
        rect(parent,offset,9,13,2,color)
        label(parent,offset+18,0,width-18,20,name,color,11)
    end
    key(legend,0,46,"AH",jade);key(legend,46,53,"Web",blue)
    key(legend,99,76,"Auffällig",red);key(legend,175,151,"Kosten inkl. Phiolen",gold)
    local minutesLegend=point(CreateFrame("Frame",nil,board),board,x+92,148,326,20)
    key(minutesLegend,0,82,"AH-Preis",jade);key(minutesLegend,82,84,"Auffällig",red)
    key(minutesLegend,166,160,"Kosten inkl. Phiolen",gold)
    local empty=label(plot,8,7,w-16,h-14,"",dim,12,"CENTER")
    local average=rect(plot,0,0,w,1,colors.average,"BORDER")
    local marker=rect(plot,0,0,1,h,white,"OVERLAY")
    local highlight=rect(plot,0,0,7,7,white,"OVERLAY")
    local costMark=rect(plot,0,0,7,7,gold,"OVERLAY")
    local card=flaskCard(board)
    local dots,lines={},{}
    local active,count,hover,measure,previous=0,0,false,nil,nil
    local model,probe
    local function move(t,px,py)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",plot,"TOPLEFT",px,-py)
        t:Show()
    end
    local function hint(i)
        if i and i==previous then return end
        previous=i
        local dot=i and (probe and probe.dot(i) or dots[i])
        if not dot then
            marker:Hide();highlight:Hide();costMark:Hide();card(nil)
            set(range,measure,dim)
            return
        end
        move(marker,dot.x,0)
        local function highlightAt(t,py,edgeY,c)
            if not (py or edgeY) then t:Hide();return end
            paint(t,edgeY and red or c)
            move(t,dot.x-3,(py or edgeY)-3)
        end
        highlightAt(highlight,dot.y,dot.out,white)
        highlightAt(costMark,dot.cy,dot.costOut,gold)
        local q=dot.q
        local source=not q and "Nur Zutaten" or not q.web and "Eigener Scan" or q.checked and "Web · gegengeprüft" or "Web · TK.GG"
        local function outside(edgeY)
            if not edgeY then return "" end
            return edgeY<h/2 and " (über Skala)" or " (unter Skala)"
        end
        if q and q.raw then
            source=(q.web and "Web" or "AH").."  ·  "..q.near.."/"..q.total.." zu "..moneyOrDash(q.raw).."  ·  Stufe 2"
        elseif probe and i>1 then
            local old=probe.row(i-1)
            source=shortPct((q.price-old.price)*100/old.price,true).." seit dem Scan vor "..(q.stamp-old.stamp).." s"
        elseif q and q.unusual and not dot.out then source=source.." · auffällig" end
        if model then
            local cost=model.points[i].cost
            local prices="Markt  "..moneyOrDash(q and q.price)..outside(dot.out).."    ·    Kosten  "..moneyOrDash(cost)..outside(dot.costOut)
            set(range,prices.."    ·    "..source,white)
            card(model,i,x+dot.x)
        else
            local info=date("%d.%m.   %H:%M:%S",q.stamp).."     ·     "
            if q.raw then
                info=info..source.."  "..moneyOrDash(q.price)..outside(dot.out)
            else
                info=info..moneyOrDash(q.price).." je Stück"..outside(dot.out).."     ·     "..source
            end
            set(range,info,white)
        end
    end
    local function focus()
        if not hover or not GetCursorPosition then return end
        local left=plot:GetLeft()
        if not left then return end
        local mouseX=GetCursorPosition()/plot:GetEffectiveScale()-left
        if hover==supply.frame then
            mouseX=supply.select(mouseX)
            if not mouseX or count==0 then hint(nil);return end
        elseif count==0 then return end
        local low,high=1,probe and probe.n or count
        local function xAt(i) return probe and probe.x(i) or dots[i].x end
        while low<high do
            local mid=math.floor((low+high)/2)
            if xAt(mid)<mouseX then low=mid+1 else high=mid end
        end
        if low>1 and mouseX-xAt(low-1)<xAt(low)-mouseX then low=low-1 end
        if hover==supply.frame then
            if math.abs(mouseX-xAt(low))>2 then hint(nil);return end
        else supply.select(xAt(low)) end
        hint(low)
    end
    local function enter(self)
        hover=self
        self:SetScript("OnUpdate",focus)
        focus()
    end
    local function leave(self)
        self:SetScript("OnUpdate",nil)
        if hover~=self then return end
        hover=false
        supply.select()
        hint(nil)
    end
    for _,f in ipairs({plot,supply.frame}) do
        f:SetScript("OnEnter",enter)
        f:SetScript("OnLeave",leave)
        f:SetScript("OnHide",leave)
    end
    local function connect(x1,y1,x2,y2,c)
        if not (y1 and y2 and plot.CreateLine) then return end
        active=active+1
        local line=lines[active]
        if not line then
            line=plot:CreateLine(nil,"ARTWORK")
            line:SetThickness(1.7)
            lines[active]=line
        end
        paint(line,c)
        line:SetStartPoint("TOPLEFT",plot,x1,-y1)
        line:SetEndPoint("TOPLEFT",plot,x2,-y2)
        line:Show()
    end
    local lastFull,lastHours,lastID,lastMode,lastRaw,lastSupply
    return function(id,r,hours,now)
        local short=r.mode=="minutes"
        local a=r.windows[hours]
        local rows=r.rows
        local same=id==lastID and hours==lastHours and lastMode==r.mode and lastRaw==r.raw
        if not same then full=false end
        local stock=N.Supply.Series(id,now,r.mode)
        local stable=stock==lastSupply
        lastSupply=stock
        -- Ingredient scans, corrected sales, vial discounts and AH fees can
        -- all change a flask view while the actual asking price stays put.
        if same and stable and not N.Items[id].product and lastFull==full and probe and probe.n==a.count then
            local unchanged=true
            for i=1,a.count do
                if probe.row(i)~=rows[a.start+i-1] then unchanged=false;break end
            end
            if unchanged then return end
        elseif same and stable and not N.Items[id].product and lastFull==full and count==a.count then
            local unchanged=true
            for i=1,count do
                if dots[i].q~=rows[a.start+i-1] then unchanged=false;break end
            end
            if unchanged then return end
        end
        lastID,lastHours,lastMode,lastRaw=id,hours,r.mode,r.raw
        model=N.Trends.Flask(id,r,hours,now)
        local low,high,clipped,rawLow,rawHigh=N.Trends.PlotRange(r,hours,model)
        if clipped==0 then full=false end
        lastFull=full
        if full then low,high=rawLow,rawHigh end
        scaleButton:SetShown(clipped>0)
        set(scaleButton.txt,full and "Auto-Skala" or "Alle Werte")
        range:SetSize(clipped>0 and w-130 or w,24)
        local old=count
        probe=nil
        local all=model and model.points or rows
        local firstIndex=model and 1 or a.start
        local endIndex=model and #all or r.stop
        local trace=short and N.Trends.MinuteTrace(all,firstIndex,endIndex)
        count=trace and #trace or endIndex-firstIndex+1
        for i=count+1,old do
            dots[i].texture:Hide()
            if dots[i].cost then dots[i].cost:Hide() end
        end
        for i=1,active do lines[i]:Hide() end
        active=0
        average:Hide()
        raid:SetShown(count>0)
        legend:SetShown(not short and model~=nil and count>0)
        minutesLegend:SetShown(short and model~=nil and count>0)
        note:SetShown(not model or count==0)
        empty:SetShown(count==0)
        -- Selling checks collect supply only. They can extend the time
        -- range without creating a synthetic price point or price history.
        local first,last=a.first,a.last
        if model and count>0 then
            first,last=model.points[1].stamp,model.points[#model.points].stamp
        end
        local begin,cutoff=1,now-hours*(short and 60 or 3600)
        while stock[begin] and stock[begin].stamp<=cutoff do begin=begin+1 end
        if stock[begin] then
            first=math.min(first or now,stock[begin].stamp)
            last=math.max(last or 0,stock[#stock].stamp)
        end
        local span=first and last-first or 0
        local function position(stamp)
            return span>0 and 5+(w-10)*(stamp-first)/span or w/2
        end
        supply.draw(stock,begin,N.Supply.Summary(id,now,r.mode).median,first,last,position)
        local stampFormat=short and "%H:%M:%S" or "%d.%m.  %H:%M"
        set(start,first and date(stampFormat,first) or "")
        set(finish,span>0 and date(stampFormat,last) or "")
        if count==0 then
            shade(nil,nil)
            measure=short and ("Keine eigenen AH-Preise · "..hours.." Min.") or ("Noch keine Messung in den letzten "..hours.." Stunden")
            set(empty,r.mode=="web" and "Für diese Stunden fehlen Webdaten. Quelle wechseln oder Preisupdate starten." or
                "Im Auktionshaus oben „Scannen“ oder links „Artikel prüfen“ wählen.")
            set(note,short and "Hier zählen nur eigene AH-Scans." or "Ein Klick auf den Ø-Wert wählt das Zeitfenster.")
            hint(nil)
            focus()
            return
        end
        shade(first,last,position)
        local function height(price)
            if not price then return end
            -- A clipped price has no on-curve coordinate. Its second
            -- return value anchors an isolated marker just inside the plot.
            if price<low then return nil,h-4 end
            if price>high then return nil,4 end
            if high==low then return h/2 end
            return 6+(h-12)*(high-price)/(high-low)
        end
        if model then
            local cost=model.mean and ("Ø Kosten  "..moneyOrDash(model.mean)) or "Zutatenpreise fehlen"
            measure="Ø Markt  "..moneyOrDash(a.mean).."      ·      "..cost
            if clipped==0 then measure=measure.."      ·      Maus über Kurve für Gewinn" end
        else
            measure="Tief   "..moneyOrDash(a.min).."      ·      Ø "..hours.." h   "..moneyOrDash(a.mean).."      ·      Hoch   "..moneyOrDash(a.max)
            if clipped>0 then
                measure="Skala  "..money(low).." – "..moneyOrDash(high).."     ·     Ø "..hours.." h  "..moneyOrDash(a.mean)
            end
            if count>1 then
                local avgY=height(a.mean)
                if avgY then move(average,0,avgY) end
                set(note,not avgY and "Mittelwert außerhalb der Skala" or r.mode=="local" and ("Erfasst über "..trendAge(span).."     ·     Goldene Linie = Mittelwert") or
                    "Jade · AH     Blau · Web     Rot · Auffällig     Gold · Ø")
            else
                set(note,"Ein Messpunkt. Für den Vergleich fehlt ein zweiter.")
            end
        end
        if short then
            -- The cursor reads every original second, including samples
            -- between compressed chart vertices on very dense traces.
            local function at(i) return all[firstIndex+i-1] end
            probe={n=a.count,row=at,x=function(i) return position(at(i).stamp) end,
                dot=function(i)
                    local p=at(i)
                    local py,out=height(p.price)
                    local cy,costOut=height(model and p.cost)
                    return {x=position(p.stamp),y=py,cy=cy,out=out,costOut=costOut,q=p.quote or p}
                end}
            measure="Tief  "..moneyOrDash(a.min).."    ·    Hoch  "..moneyOrDash(a.max)..
                "    ·    Spanne  "..shortPct(a.spread).."    ·    Streuung  "..shortPct(a.cv)
            if not model then
                set(note,a.count==1 and "Für Schwankungen fehlt ein zweiter Preis." or a.jump==0 and "Preis bei allen Messungen gleich" or
                    ("Größter Sprung  "..shortPct(a.jump,true).." in "..a.jumpGap.." s"))
            end
        end
        if clipped>0 then
            if short then measure="Spanne  "..shortPct(a.spread).."    ·    Streuung  "..shortPct(a.cv) end
            measure=measure.."     ·     "..(full and "Volle Skala" or clipped.." Ausreißer am Rand")
        end
        local lastQuote
        local function adjacent(prev,stamp)
            if not prev then return false end
            if short then return stamp-prev.stamp<=60 end
            if r.mode=="local" then return stamp-prev.stamp<=35*60 end
            return math.floor(stamp/3600)==math.floor(prev.stamp/3600)+1
        end
        for k=1,count do
            local idx=trace and trace[k] or firstIndex+k-1
            local p=all[idx]
            local q=p
            if model then q=p.quote end
            local px=position(p.stamp)
            local py,out=height(p.price)
            local cy,costOut=height(model and p.cost)
            local dot=dots[k]
            if not dot then
                dot={texture=rect(plot,0,0,4,4,jade,"ARTWORK")}
                dots[k]=dot
            end
            local prev=dots[k-1]
            -- A cost-only scan should not split the existing market line.
            -- Missing costs never connect across an incomplete recipe.
            if q and adjacent(lastQuote,p.stamp) then
                local web=q.web or lastQuote.q.web
                connect(lastQuote.x,lastQuote.y,px,py,web and colors.webLine or colors.ahLine)
            end
            if prev and prev.cy and cy and adjacent(prev,p.stamp) then
                local complete=true
                if trace then
                    for j=prev.index+1,idx-1 do
                        if not all[j].cost then complete=false;break end
                    end
                end
                if complete then connect(prev.x,prev.cy,px,cy,colors.costLine) end
            end
            dot.index=idx
            dot.x,dot.y,dot.cy,dot.q,dot.stamp=px,py,cy,q,p.stamp
            dot.out,dot.costOut=out,costOut
            if q then lastQuote=dot end
            local size=k==count and 6 or count>=150 and 2 or 4
            if py or out then
                local width=out and 8 or size
                local tall=out and 4 or size
                dot.texture:SetSize(width,tall)
                paint(dot.texture,(out or q.unusual or q.raw) and red or q.web and blue or not model and r.mode=="local" and k==count and white or jade)
                move(dot.texture,px-width/2,(py or out)-tall/2)
            else dot.texture:Hide() end
            if cy or costOut then
                if not dot.cost then dot.cost=rect(plot,0,0,4,4,gold,"ARTWORK") end
                local width=costOut and 8 or size
                local tall=costOut and 4 or size
                dot.cost:SetSize(width,tall)
                paint(dot.cost,(costOut or p.unusual) and red or gold)
                move(dot.cost,px-width/2,(cy or costOut)-tall/2)
            elseif dot.cost then dot.cost:Hide() end
        end
        hint(nil)
        focus()
    end
end

local function trendTick(now)
    return math.floor(now/(N.db.showMinutes and 1 or 10))
end
local function trends()
    local T=N.Trends
    local p=newPage("trends")
    local rows,headers={},{}
    local metrics={spread="Spanne %",cv="Streuung %",mean="Ø Preis"}
    local metricNext={spread="cv",cv="mean",mean="spread"}
    local function choose(id,j)
        if N.db.showMinutes then T.SelectMinutes(id,T.minutes[j])
        else T.Select(id,T.hours[j]) end
        N.Refresh()
    end
    local function position(i) return 332+(i-1)*88 end
    local byHour=button(p,0,0,65,23,"Stunden",function() N.db.showMinutes=false;N.Refresh() end)
    local byMinute=button(p,68,0,65,23,"Minuten",function() T.SelectMinutes();N.Refresh() end)
    local summary=label(p,139,0,109,23,"",dim,11,"CENTER")
    tip(byHour,function() return "3 bis 72 Stunden","Durchschnittliche Stückpreise in Gold. Die Datenquelle wählst du unten links." end)
    tip(byMinute,function()
        return "1 bis 60 Minuten","Nur eigene AH-Scans, je Artikel ein Preis pro gemessener Sekunde. Unten links wechselst du zwischen Spanne, Streuung und Ø Preis. Alle Preise in Gold je Stück."
    end)
    local priceTitle=label(p,241,0,83,23,"Preis / Alter",dim,11,"RIGHT")
    local deltaTitle=label(p,773,0,89,23,"",dim,11,"RIGHT")
    label(p,867,0,43,23,"Werte",dim,11,"RIGHT")
    for j,hours in ipairs(T.hours) do
        local b=button(p,position(j),0,85,23,"Ø "..hours.." h",function() choose(nil,j) end)
        tip(b,function()
            if N.db.showMinutes then
                return T.minutes[j].." Min.   ·   "..metrics[N.db.minuteMetric],
                    "Klick wählt das Zeitfenster für die Kurve, die Änderung vom ersten zum letzten Preis und die Anzahl der Messwerte. Für Schwankungen sind zwei Werte nötig."
            end
            return "Letzte "..hours.." Stunden","Klick wählt den Zeitraum für die Kurve, die Anzahl und den Prozentvergleich. "..(T.Mode()=="local" and
                "Pro fünf Minuten zählt der letzte eigene Scan." or "Ein Wert je belegter Stunde. Im Mischmodus haben eigene Scans Vorrang.").." Fehlende Stunden bleiben offen."
        end)
        headers[j]=b
    end
    -- Reserve a separate scale below the price chart without changing
    -- the overall window size, even in the 15-row potions category.
    local rowH=16
    for i,id in ipairs(T.ids) do
        local item=N.Items[id]
        local top=26
        local line=point(CreateFrame("Button",nil,p),p,0,top,916,rowH)
        local row={id=id,frame=line,base=i%2==1 and panel or colors.stripe,cells={}}
        row.bg=rect(line,0,0,916,rowH,row.base)
        row.bar=rect(line,0,0,3,rowH,jade,"BORDER")
        row.ic=icon(line,7,1,id,rowH-2,openTrend)
        row.name=label(line,27,0,155,rowH,"",white,12)
        row.last=label(line,184,0,78,rowH,"",white,12,"RIGHT")
        row.age=label(line,267,0,56,rowH,"",dim,11,"RIGHT")
        row.delta=label(line,773,0,89,rowH,"",dim,12,"RIGHT")
        row.count=label(line,867,0,43,rowH,"",dim,11,"RIGHT")
        rect(line,0,0,916,rowH,jade,"HIGHLIGHT"):SetAlpha(.1)
        line:SetScript("OnClick",function() GameTooltip:Hide();choose(id) end)
        tip(line,function()
            local r=row.data
            if not r then return end
            if not r.stamp and r.mode=="minutes" then
                return N.Name(id),"Kein eigener AH-Preis in den letzten 60 Minuten. Scanne den Artikel im Auktionshaus."
            end
            local latest=r.stamp and date("%d.%m. %H:%M:%S",r.stamp) or "Noch kein Scan in 72 Stunden"
            local note=r.empty and "Beim letzten Scan gab es kein Angebot." or r.web and
                "Web · günstigster Stückpreis zum Messzeitpunkt. Keine aktuelle Kaufzusage." or "Eigener AH-Scan · günstigster Stückpreis."
            local q=r.rows[r.stop]
            if r.price and q and q.raw then
                note=(q.web and "Web" or "AH").." · "..q.near.." von "..q.total.." Stück zu "..moneyOrDash(q.raw)..
                    ". Trend mit zweiter Stufe "..moneyOrDash(q.price).."."
            end
            local desc=r.mode=="minutes" and "Änderung vom ersten zum letzten Preis im markierten Zeitraum." or
                "Die Prozentzahl vergleicht den letzten Preis mit dem markierten Mittelwert."
            return N.Name(id),latest.."\n"..note.."\n"..desc.." Klick zeigt den Verlauf."
        end)
        for j,hours in ipairs(T.hours) do
            local b=point(CreateFrame("Button",nil,line),line,position(j),0,85,rowH)
            b.shade=rect(b,0,0,85,rowH,colors.column)
            rect(b,0,0,85,rowH,jade,"HIGHLIGHT"):SetAlpha(.18)
            b.value=label(b,1,0,78,rowH,"",dim,12,"RIGHT")
            b:SetScript("OnClick",function() GameTooltip:Hide();choose(id,j) end)
            b.showTrend=tip(b,function()
                if not row.data then return end
                if row.data.mode=="minutes" then
                    local m=T.minutes[j]
                    local w=row.data.windows[m]
                    local head=N.Name(id).."   /   "..m.." Min.   ·   "..w.count.." AH-Werte"
                    if w.count==0 then return head,"Keine eigenen Preiswerte in diesem Zeitraum." end
                    if w.count==1 then return head,date("%H:%M:%S",w.first).."   "..moneyOrDash(w.mean).."\nFür Schwankungen fehlt ein zweiter Preis." end
                    return head,date("%H:%M:%S",w.first).." – "..date("%H:%M:%S",w.last).."    Ø "..moneyOrDash(w.mean)..
                        "\nTief   "..moneyOrDash(w.min).."     Hoch   "..moneyOrDash(w.max)..
                        "\nSpanne   "..shortPct(w.spread).."     Streuung   "..shortPct(w.cv)..
                        "\nErster bis letzter Preis   "..shortPct(w.change,true)..
                        (w.jump==0 and "\nPreis bei allen Messungen gleich" or
                            ("\nGrößter Sprung   "..shortPct(w.jump,true).." in "..w.jumpGap.." s um "..date("%H:%M:%S",w.jumpAt)))..
                        (w.corrected>0 and ("\nZweite Preisstufe bei "..w.corrected.." Werten") or "")..
                        "\nKlick zeigt diesen Artikel und Zeitraum."
                end
                local w=row.data.windows[hours]
                local head=N.Name(id).."   /   "..hours.." h"
                if w.count==0 then return head,"Keine Messung in diesem Zeitraum. Klicke für die Detailansicht." end
                return head,"Mittelwert   "..moneyOrDash(w.mean).."\nTief   "..moneyOrDash(w.min).."     Hoch   "..moneyOrDash(w.max)..
                    (w.corrected>0 and ("\nZweite Preisstufe bei "..w.corrected.." von "..w.count.." Werten") or "")..
                    "\nEigene Werte   "..(w.count-w.web).."     Web   "..w.web.."     Davon gegengeprüft   "..w.checked..
                    "\nErster Wert   "..date("%d.%m. %H:%M",w.first).."\nLetzter Wert   "..date("%d.%m. %H:%M",w.last)..
                    "\nKlick zeigt diesen Artikel und Zeitraum."
            end)
            row.cells[j]=b
        end
        rows[i]=row
    end
    local detail=panelFrame(p,0,268,916,170)
    rect(detail,0,0,916,2,edge,"BORDER")
    rect(detail,236,8,1,154,edge,"BORDER")
    local ic=icon(detail,12,6,13463,23)
    local title=label(detail,43,5,186,25,"",jade,14)
    local value=label(detail,12,30,136,22,"",white,14)
    local filter=button(detail,151,29,72,23,"",function()
        N.db.trendRaw=not N.db.trendRaw
        N.Refresh()
    end)
    tip(filter,function()
        return "Einzelne Tiefpreise prüfen",
            "Filter an · Stufe 2 nur bei mindestens 15 % Abstand, höchstens 5 Stück und höchstens 1 % des Angebots auf Stufe 1. Die zweite Stufe muss durch das Angebot oder frühere Scans gestützt sein."..
            "\n\nFilter aus · immer das gemessene Minimum. Klick wechselt alle Trends und die zugehörigen Kosten. Live-Einkauf, Sniper und Verkaufsbuch bleiben gleich."
    end)
    local count=label(detail,12,52,215,19,"",dim,11)
    local source=button(detail,12,74,100,24,"",function()
        if N.db.showMinutes then
            N.db.minuteMetric=metricNext[N.db.minuteMetric]
        else
            local ok,reason=T.CycleMode()
            if not ok then feedback(reason) end
        end
        N.Refresh()
    end)
    tip(source,function()
        if N.db.showMinutes then
            return "Tabellenwerte wechseln","Spanne · Abstand vom Tief zum Hoch in Prozent des Tiefs.\nStreuung · Standardabweichung der Preise in Prozent ihres Mittelwerts.\nØ Preis · Mittelwert in Gold je Stück.\n\nJede Sekunde mit eigenem AH-Preis zählt einmal. Lücken bleiben offen.\nKlick wechselt zu "..metrics[metricNext[N.db.minuteMetric]].."."
        end
        local stamp,reason=T.WebStatus()
        if not stamp then return "Nur eigene Scans",reason end
        return "Datenquelle wechseln","AH + Web · letzter eigener Scan je Stunde, sonst Web.\nNur AH · eigene Fünf-Minuten-Werte.\nNur Web · stündliche Momentaufnahmen.\n\nEU Normal · Allianz · AH 111\nLetzte Webmessung   "..date("%d.%m. %H:%M",stamp)..
            "\nTK.GG und Forever AH über Blizzard Battle.net.\nWebdaten ändern keine Preislimits oder Käufe."
    end)
    local scanOne=button(detail,118,74,105,24,"Artikel prüfen",function()
        local ok,s=A.Scan({N.db.trendItem})
        if not ok then feedback(s) end
    end,true)
    tip(scanOne,function()
        return "Nur diesen Artikel scannen","Startet im Auktionshaus eine gezielte Abfrage. Für alle Zutaten und Produkte dieser Kategorie oben „Kategorie“ und „Scannen“ wählen."
    end)
    local graph=trendGraph(detail)
    p.update=function()
        local now=N.Now()
        ui.trendTick=trendTick(now)
        local short,metric=N.db.showMinutes,N.db.minuteMetric
        local periods=short and T.minutes or T.hours
        local selected,h=N.db.trendItem,short and N.db.trendMinutes or N.db.trendHours
        local mode=short and "local" or T.Mode(now)
        paint(byHour.bg,short and colors.button or colors.primary)
        paint(byMinute.bg,short and colors.primary or colors.button)
        tint(byHour.txt,short and dim or jade)
        tint(byMinute.txt,short and jade or dim)
        set(filter.txt,N.db.trendRaw and "Filter aus" or "Filter an",N.db.trendRaw and dim or jade)
        paint(filter.bg,N.db.trendRaw and colors.button or colors.primary)
        set(priceTitle,N.db.trendRaw and "Preis / Alter" or "Trend / Alter")
        set(source.txt,short and metrics[metric] or mode=="mixed" and "AH + Web" or mode=="web" and "Nur Web" or "Nur AH",mode=="local" and jade or blue)
        set(deltaTitle,short and "Änderung" or "zu Ø "..h.." h")
        for j,b in ipairs(headers) do
            local on=periods[j]==h
            paint(b.bg,on and colors.primary or colors.button)
            set(b.txt,short and (periods[j].." Min.") or ("Ø "..periods[j].." h"),on and jade or dim)
        end
        local dense=N.db.group=="potions"
        local step=dense and 16 or N.db.group=="protections" and 18 or 17
        local active=activeRows(p,rows,25,step,dense and 0 or 2)
        set(summary,#active.." Artikel")
        if not N.InGroup(selected) or N.Items[selected].vendor or selected==13423 then
            selected=N.ActiveProducts()[1]
            N.db.trendItem=selected
        end
        for _,row in ipairs(active) do
            local id=row.id
            local r=short and T.ReadMinutes(id,now) or T.Read(id,now)
            row.data=r
            local a=r.windows[h]
            local isSelected=id==selected
            local name=N.Items[id].short or N.Name(id)
            row.ic.update(id)
            row.bar:SetShown(isSelected)
            paint(row.bg,isSelected and colors.row or row.base)
            set(row.name,name,isSelected and jade or N.Items[id].product and blue or white)
            set(row.last,r.empty and "Leer" or money(r.price),r.empty and red or r.web and blue or r.price and white or muted)
            local age=r.stamp and now-r.stamp
            set(row.age,short and age and age<60 and (age.." s") or trendAge(age),age and age<(short and 60 or 300) and green or dim)
            for j,b in ipairs(row.cells) do
                local window=r.windows[periods[j]]
                local active=periods[j]==h
                b.shade:SetShown(active and not isSelected)
                local pct=short and metric~="mean"
                local v=pct and shortPct(window[metric]) or money(window.mean)
                set(b.value,v,window.count<(pct and 2 or 1) and muted or active and jade or dim)
                if short and GameTooltip:IsOwned(b) then b.showTrend(b) end
            end
            set(row.delta,short and shortPct(a.change,true) or trendPct(a.delta),trendColor(short and a.change or a.delta))
            set(row.count,a.count,a.count>1 and white or muted)
            if isSelected then
                ic.update(id)
                set(title,name)
                local text=r.empty and "Kein Angebot" or r.price and moneyOrDash(r.price) or "Kein Preis"
                set(value,text..(a.delta and ("  "..trendPct(a.delta)) or ""))
                local stats=h..(short and " Min." or " h").."   ·   "..(a.count-a.web).." AH"
                if mode~="local" then stats=stats.."   ·   "..a.web.." Web" end
                if a.corrected>0 then stats=stats.."   ·   "..a.corrected.." ersetzt" end
                set(count,stats)
                graph(id,r,h,now)
            end
        end
    end
end

local keys={"overview","shopping","watch","trends","craft","sales","stock"}
local function leaveWatch()
    ui.keyReview,ui.keyDeal=nil,nil
    N.WatchVisibility()
end
local function show(key)
    if ui.focus then ui.focus:ClearFocus() end
    if not ui.pages[key] then key="overview" end
    local leaving=ui.page=="watch" and key~="watch"
    if ui.page=="listing" and key~="listing" then N.Listing.Cancel() end
    closeDialog()
    ui.page=key
    if leaving then leaveWatch() end
    if key=="shopping" and ui.reopenVendor then ui.reopenVendor() end
    for name,p in pairs(ui.pages) do
        p:SetShown(key==name)
        if ui.tabs[name] then
            local selected=key==name or (key=="tree" and name=="overview") or (key=="listing" and name=="sales")
            paint(ui.tabs[name].bg,selected and colors.activeTab or colors.tab)
            tint(ui.tabs[name].txt,selected and gold or dim)
            paint(ui.tabs[name].rule,selected and gold or edge)
        end
    end
    win:Show()
    if key=="watch" then N.WatchVisibility() end
    N.Refresh()
end
function N.SwitchCategory(key)
    if not N.Groups[key] or key==N.db.group then return end
    if ui.focus then ui.focus:ClearFocus() end
    if ui.page=="listing" then N.Listing.Cancel() end
    GameTooltip:Hide()
    closeDialog()
    ui.keyReview,ui.keyDeal=nil,nil
    if ui.releaseKey then ui.releaseKey() end
    if ui.clearDeal then ui.clearDeal() end
    local db=N.db
    if type(db.trendSelection)~="table" then db.trendSelection={} end
    if N.InGroup(db.trendItem) then db.trendSelection[db.group]=db.trendItem end
    N.status=nil
    N.SetGroup(key)
    local saved=db.trendSelection[key]
    db.trendItem=N.InGroup(saved) and saved or N.ActiveProducts()[1]
    if ui.page=="tree" then
        ui.treeId,ui.treePlan=nil,false
        if win:IsShown() then show("overview") else ui.page="overview" end
    end
    if ui.reopenVendor then ui.reopenVendor() end
    N.Refresh()
end
function N.Show(key,anchor)
    if not N.db then return end
    if not win then N.MakeUI() end
    show(key or ui.page or "overview")
    if key=="shopping" and anchor and (anchor==TradeSkillFrame or anchor==ProfessionsFrame) then
        local id=N.Selected()
        if id then planRecipe(id) end
    end
end
function N.ToggleAutoAH()
    N.db.autoAH=not N.db.autoAH
    if not N.db.autoAH then awaiting=false end
    local note=N.db.autoAH and "TheAlchemist öffnet sich beim Betreten des AH." or "Automatisches Öffnen im AH ist ausgeschaltet."
    feedback(note);N.Print(note);N.Refresh()
end
function N.ResumeAHWindow()
    if not awaiting or not N.db or not N.db.autoAH or not A.IsOpen() or InCombatLockdown() then return end
    awaiting=false
    -- Do not discard an edit or a receipt, even if a profession or mail window
    -- was already open before the player spoke to the auctioneer.
    if ui.focus or (dialog and dialog:IsShown()) then return end
    N.Show("watch")
end
function N.AHWindow(open)
    ahVisit=ahVisit+1
    awaiting=open and N.db and N.db.autoAH or false
    if not open then
        ui.keyReview,ui.keyDeal=nil,nil
        if ui.releaseKey then ui.releaseKey() end
        N.Purchase.Cancel()
    elseif awaiting then
        local ticket=ahVisit
        C_Timer.After(0,function()
            if ticket==ahVisit then N.ResumeAHWindow() end
        end)
    end
end
function N.Toggle()
    if win and win:IsShown() then win:Hide() else N.Show() end
end
function N.ToggleMini()
    if not win then N.MakeUI() end
    N.db.pin=not N.db.pin
    mini:SetShown(N.db.pin)
    N.Refresh()
end
function N.ResetPosition()
    N.db.points={}
    if not win then N.MakeUI() end
    N.db.windowSize=100
    ui.resize()
    place(win,"main");place(mini,"mini");show("overview")
end
function N.Draw()
    if not win then
        local cart=N.Vendor.Plan()
        if N.Vendor.ShowPanel(cart) then N.MakeUI() end
        return
    end
    ui.updateVendor()
    if win:IsShown() and ui.page then
        ui.updateRail()
        set(ui.groupName,groupTitle[N.db.group])
        ui.pages[ui.page].update()
        ui.updateStrip()
        ui.syncKey()
        set(ui.scanScope.txt,scanScopes[N.ScanScope()].label.."  >")
        set(ui.scan.txt,A.IsBusy() and "Stoppen" or "Scannen")
        set(ui.fee.txt,"AH  "..N.db.fee.." %")
        set(ui.pin.txt,N.db.pin and "Mini aus" or "Mini an")
        local txt=N.status or "Manuelle Preise in Gold. Für eine Live-Abfrage das AH öffnen."
        set(ui.status,txt)
        set(ui.ah,A.IsOpen() and "AH offen" or "AH geschlossen",A.IsOpen() and jade or muted)
    end
    if mini:IsShown() then mini.update() end
end
function N.MakeUI()
    if win then return end
    ui.pages,ui.tabs={},{}
    win=CreateFrame("Frame","TheAlchemistWindow",UIParent)
    win:Hide()
    win:SetFrameStrata("DIALOG")
    win:SetSize(W+RAIL,H)
    local sizes={[100]=85,[85]=70,[70]=100}
    ui.resize=function()
        local n=sizes[N.db.windowSize] and N.db.windowSize or 100
        win:SetScale(math.min(n/100,(UIParent:GetWidth()-22)/(W+RAIL),(UIParent:GetHeight()-100)/H))
        if ui.size then set(ui.size.txt,"Größe "..n.." %") end
        place(win,"main")
    end
    drag(win,"main")
    -- Keep this independent of Blizzard's CloseAllWindows, including Escape
    -- while leaving the AH. Only X, the minimap or /alch toggle this window.
    rect(win,0,0,W+RAIL,H,ink)
    rect(win,0,0,W+RAIL,55,colors.masthead,"BORDER",-4)
    rect(win,0,0,W+RAIL,2,colors.brass,"BORDER")
    rect(win,0,54,W+RAIL,1,edge,"BORDER")
    emblem(win,14,7,42)
    label(win,65,9,201,36,"TheAlchemist",gold,22)
    ui.groupName=label(win,280,10,99,35,"",jade,14,"CENTER")
    ui.updateRail=groupRail(win)
    -- Thin brass divider, with a diamond at its centre.
    rect(win,268,13,1,29,colors.brass,"BORDER")
    for d=-2,2 do
        local r=3-math.abs(d)
        rect(win,268+d,27-r,1,2*r+1,gold,"ARTWORK")
    end
    ui.size=button(win,RAIL+295,13,94,29,"",function()
        N.db.windowSize=sizes[N.db.windowSize] or 85
        ui.resize()
    end)
    tip(ui.size,function() return "Fenstergröße","Wechselt zwischen 100, 85 und 70 %. Ziehe die Kopfzeile, um das Fenster neben dem AH zu platzieren." end)
    ui.resize()
    ui.ah=label(win,RAIL+390,11,107,32,"",dim,11,"RIGHT")
    ui.fee=button(win,RAIL+506,13,77,29,"",function()
        N.db.fee=N.db.fee==5 and 15 or 5; N.Refresh()
    end)
    tip(ui.fee,function() return "AH-Gebühr wechseln","Zwischen 5 % und 15 % für die Kalkulation wechseln. Die Abrechnung im Briefkasten zählt separat." end)
    ui.pin=button(win,RAIL+589,13,79,29,"",function() N.ToggleMini() end)
    tip(ui.pin,function() return "Mini-Herstellung","Lagerfeuer, Labor, Herstellung und fehlende Phiolen aller vier Kategorien. Bleibt nach dem Schließen des Hauptfensters sichtbar." end)
    ui.scanScope=button(win,RAIL+676,13,111,29,"",function()
        N.db.scanMode=scanScopes[N.ScanScope()].next
        N.Refresh()
    end)
    tip(ui.scanScope,function()
        return "Scan-Auswahl wechseln","Kategorie prüft die aktive Gruppe.\nPlan prüft nur geplante Produkte und ihre AH-Zutaten.\nAlles prüft alle vier Kategorien samt AH-Zutaten. Gemeinsame Zutaten werden nur einmal abgefragt."
    end)
    ui.scan=button(win,RAIL+790,13,91,29,"Scannen",scan,true)
    tip(ui.scan,function()
        return "AH-Preise scannen",#N.MarketIDs(N.ScanScope()).." Artikel in der Auswahl. Umschalt+Klick prüft direkt den Plan. Manuell fixierte Preise bleiben erhalten."
    end)
    button(win,RAIL+889,13,43,29,"X",function() win:Hide() end)
    local titles={"Übersicht","Einkauf","Sniper","Preistrends","Herstellen","Verkäufe","Kostenbestand"}
    for i,key in ipairs(keys) do
        ui.tabs[key]=button(win,RAIL+16+(i-1)*131,60,129,30,titles[i],function() show(key) end)
    end
    overview(); tree(); shopping(); watch(); trends(); crafting(); listing(); sales(); stock()
    ui.updateStrip=dealStrip()
    makeBuyKey()
    ui.updateVendor=vendorPanel()
    rect(win,9,546,W+RAIL-25,1,edge,"BORDER")
    ui.status=label(win,16,548,868,26,"",dim,11)
    label(win,RAIL+802,548,128,26,"/alch   v1.16.4",muted,11,"RIGHT")
    win:SetScript("OnShow",function()
        ui.syncCraftKey()
        if ui.page=="watch" then N.WatchVisibility() end
    end)
    win:SetScript("OnHide",function()
        ui.syncCraftKey()
        awaiting=false
        if ui.page=="listing" then N.Listing.Cancel() end
        if ui.page=="watch" then leaveWatch() else N.Purchase.Cancel() end
        if ui.focus then ui.focus:ClearFocus() end
        closeDialog()
        N.Refresh()
    end)
    makeCraftKey()
    miniFrame()
    if N.db.pin then mini:Show() end
    -- Only tick while this window is actually open.
    local elapsed,lastEvidence=0,0
    win:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then
            elapsed=0
            if ui.page=="watch" then N.Draw() else
                ui.updateStrip();ui.updateVendor()
                if ui.page=="listing" then ui.listCountdown() end
                if ui.page=="trends" and ui.trendTick~=trendTick(N.Now()) then ui.pages.trends.update() end
                if ui.page=="overview" and not ui.focus and N.Now()>=lastEvidence+5 then
                    lastEvidence=N.Now()
                    ui.pages.overview.update()
                end
            end
        end
    end)
    N.Draw()
end
