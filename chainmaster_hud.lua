-- ChainMaster HUD, GPL v3. Dimensions in design coordinates.
local ui=require('imgui')
local H={scale=.8,count=5}
local fonts={}
local dynamic=(tonumber(IMGUI_VERSION_NUM) or 0)>=19200
local modes={'All','My WS','WS','Magic','Pet/NPC'}
local caption={All='All jobs',WS='Weaponskills',Magic='Magic',['My WS']='My WS',['Pet/NPC']='Pet / NPC'}
local detail={WS='Weaponskill',BLU='Blue Magic  /  Chain Affinity',SCH='Magic  /  Immanence',JA='Job Ability',['Pet/NPC']='Pet / NPC'}
local function rgb(hex,alpha)
    local n=tonumber(hex,16)
    return (alpha or 255)*16777216+n%256*65536+math.floor(n/256)%256*256+math.floor(n/65536)
end
local lavender,cream,muted,white=rgb('dbbcff'),rgb('ffdf95'),rgb('bdb4d4'),rgb('fcf3ff')
local mint,orange=rgb('a1f3d9'),rgb('ffa982')
local color={Light=cream,Radiance=cream,Darkness=rgb('caa6ff'),Umbra=lavender,Fusion=orange,
    Distortion=rgb('92dcff'),Gravitation=rgb('e8b988'),Fragmentation=mint}
local function loadFace(filename,px)
    local path=((os.getenv and os.getenv('WINDIR')) or 'C:/Windows')..'/Fonts/'..filename
    local file=io.open(path,'rb')
    if not file then return nil end
    file:close()
    local ok,f=pcall(ui.AddFontFromFileTTF,path,px)
    if ok then return f end
end
function H.load()
    fonts.body=loadFace('segoeui.ttf',16)
    fonts.strong=loadFace('seguisb.ttf',19) or fonts.body
    fonts.hero=loadFace('georgia.ttf',31) or fonts.strong
end
local function measuredSize(str,size)
    local width=ui.CalcTextSize(str)
    return width,dynamic and size or ui.GetFontSize()
end
local function measure(font,str,size)
    if dynamic then ui.PushFont(font,size) else ui.PushFont(font) end
    local ok,w,base=pcall(measuredSize,str,size)
    ui.PopFont()
    if not ok then error(w) end
    if type(w)=='table' then w=w[1] end
    return w*size/math.max(1,base)
end
local function panel(s,now,rows,page,mode,query,info)
    local k=H.scale
    local x,y=ui.GetWindowPos()
    if type(x)=='table' then x,y=x[1],x[2] end
    local dl=ui.GetWindowDrawList()
    local function pt(a,b)return {x+a*k,y+b*k} end
    local function box(a,b,w,h,r,c,l)
        local p,q=pt(a,b),pt(a+w,b+h)
        if c then dl:AddRectFilled(p,q,c,r*k) end
        if l then dl:AddRect(p,q,l,r*k) end
    end
    local function line(a,b,c,d,col,px)dl:AddLine(pt(a,b),pt(c,d),col,math.max(1,(px or 2)*k)) end
    local function dot(a,b,r,c)dl:AddCircleFilled(pt(a,b),r*k,c,32)end
    local function text(a,b,str,size,c,face,center,maxw)
        local f=fonts[face or 'body'] or ui.GetFont()
        local px=math.floor(size*k+.5)
        if center or maxw then
            local width=measure(f,str,px)
            if maxw and width>maxw*k then
                px=math.max(10,math.floor(px*maxw*k/width))
                width=measure(f,str,px)
                if width>maxw*k then
                    local cut=math.floor(#str*maxw*k/width)-3
                    -- Avoid cutting in the middle of a UTF-8 code point.
                    cut=math.max(1,cut)
                    while cut>0 and (str:byte(cut+1) or 0)>=128 and str:byte(cut+1)<192 do cut=cut-1 end
                    str=str:sub(1,cut)..'...'
                    width=measure(f,str,px)
                end
            end
            if center then a=a-width/(2*k) end
        end
        dl:AddText(f,px,pt(a,b),c,str)
    end
    local function button(id,a,b,w,h)
        ui.SetCursorScreenPos(pt(a,b))
        local hit=ui.InvisibleButton('##chainmaster_'..id,{w*k,h*k})
        return hit,ui.IsItemHovered()
    end
    local function segment(cx,cy,angle,r)
        return pt(cx+math.cos(angle)*r,cy+math.sin(angle)*r)
    end
    local function symbol(cx,cy,c,name,fill)
        if name=='Light' or name=='Radiance' then
            for i=0,3 do
                local a=i*math.pi/2
                dl:AddTriangleFilled(segment(cx,cy,a,15),segment(cx,cy,a+2.35,5),segment(cx,cy,a-2.35,5),c)
            end
        elseif name=='Darkness' or name=='Umbra' then
            -- Mask the disk using the actual row fill, including the highlighted row.
            dot(cx,cy,12,c)
            dot(cx+5.5,cy-5,10.8,fill)
        else
            local n=name=='Fusion' and 5 or 6
            for i=1,n do local a=i*math.pi*2/n-1.57
                dl:AddLine(segment(cx,cy,a,12),segment(cx,cy,a+math.pi*2/n,12),c,2*k)
            end
        end
    end
    local function emblem(a,b,c,tag)
        local function l(x1,y1,x2,y2,w) line(a+x1,b+y1,a+x2,b+y2,c,w)end
        for i=0,3 do
            local t=i*math.pi/2
            dl:AddLine(segment(a,b,t,H.count>3 and 17 or 23),segment(a,b,t+math.pi/2,H.count>3 and 17 or 23),c,1.5*k)
        end
        if tag=='WS' then
            l(-9,9,9,-9,3);l(-8,2,-2,8);l(-11,7,-7,11);l(5,-9,10,-10);l(10,-10,9,-5)
        else
            for i=0,30 do
                local t=i*.32
                dl:AddLine(segment(a,b,t,1+i*.36),segment(a,b,t+.32,1+(i+1)*.36),c,1.8*k)
            end
        end
    end
    local full=s.close>now
    local wait=full and now<s.open
    local limit=wait and s.open or full and s.close or s.burst
    local base=wait and s.start or full and s.open or s.start
    local fraction=math.min(1,math.max(0,(limit-now)/math.max(.01,limit-base)))
    local accent=wait and cream or full and lavender or mint
    local h=H.height
    box(2,2,784,h-4,22,rgb('171328',248),rgb('af88d8'))
    box(8,8,772,h-16,17,nil,rgb('49385e'))
    dot(98,89,66,rgb('130f28'))
    for i=0,95 do
        local a=math.pi*(i/48-.5)
        dl:AddLine(segment(98,89,a,66),segment(98,89,a+.067,66),i<96*fraction and accent or rgb('544268'),6*k)
        if i%2==0 then dl:AddLine(segment(98,89,a,55),segment(98,89,a,59),rgb('9876c5'),1.4*k) end
    end
    text(98,63,('%.1f s'):format(limit-now),31,white,'strong',true,105)
    text(98,96,wait and 'WAIT' or full and 'OPEN' or 'BURST',14,accent,'strong',true)
    text(193,35,('STEP  %02d    /    %s'):format(s.step,s.actorName)..(s.amHint or ''),16,lavender,'strong',false,345)
    text(191,65,s.name,38,white,'hero',false,551)
    text(193,116,s.targetName..'   /   '..(s.bound and 'Chainbound' or table.concat(s.props,' + ')),19,muted,'body',false,546)
    local hit,over=button('filter',555,29,199,39)
    box(555,29,199,39,19,over and rgb('275353') or rgb('193739'),rgb('437273'))
    dot(575,49,4,mint)
    text(653,37,caption[mode],18,mint,'strong',true)
    line(729,46,734,51,mint);line(734,51,739,46,mint)
    local newmode=mode
    if hit then for i,v in ipairs(modes) do if v==mode then newmode=modes[i%#modes+1] end end end
    local mb=s.sc and s.burst>now
    if not full then
        local c=color[s.sc] or mint
        box(31,176,726,160,14,rgb('241d39'),rgb('604e7b'))
        text(394,192,'MAGIC BURST',16,lavender,'strong',true)
        text(394,223,s.sc..'   Lv. '..(s.level or info[s.sc].lvl),34,c,'hero',true)
        text(394,281,table.concat(info[s.sc],'   /   '),22,white,'body',true)
        return page,newmode
    end
    if mb then
        text(41,166,('MB  %.1f s    /    %s  Lv. %d    /    %s'):format(s.burst-now,s.sc,s.level or info[s.sc].lvl,table.concat(info[s.sc],' + ')),18,mint,'strong',false,701)
    else
        text(41,168,'CLOSER',15,muted,'strong')
        text(481,168,'SKILLCHAIN',15,muted,'strong')
        text(696,168,'LEVEL',15,muted,'strong')
    end
    local pages=math.max(1,math.ceil(#rows/H.count))
    page=math.min(page,pages)
    for i=1,H.count do
        local v=rows[(page-1)*H.count+i]
        if v then
            local compact=H.count>3
            local pitch=compact and (246/H.count) or 82
            local height=compact and (pitch-5) or 73
            local b=199+(i-1)*pitch
            local cy=b+height/2
            local c=color[v.result] or mint
            local focus=i==1
            local fill=focus and rgb('40324e') or rgb('2e2644')
            box(31,b,726,height,compact and 9 or 11,fill,focus and c or rgb('554965'))
            emblem(66,cy,c,v.tag)
            if compact then
                local hint=v.tag~='WS' and v.tag or nil
                text(99,cy-12,v.skill,22,white,'strong',false,hint and 211 or 279)
                if hint then text(344,cy-8,hint,15,muted,'strong',true,68) end
            else
                text(109,b+9,v.skill,23,white,'strong',false,266)
                text(109,b+40,detail[v.tag] or v.tag,16,muted,'body',false,266)
            end
            line(391,cy,420,cy,muted);line(413,cy-7,420,cy,muted);line(413,cy+7,420,cy,muted)
            symbol(458,cy,c,v.result,fill)
            text(482,cy-12,v.result,22,c,'strong',false,183)
            box(677,cy-15,60,30,8,rgb('181629'))
            text(707,cy-10,'Lv. '..v.level,18,c,'strong',true)
        end
    end
    if #rows==0 then text(394,224,'No matches  /  Change the filter above',20,muted,'body',true) end
    text(41,h-43,('%d option%s%s'):format(#rows,#rows==1 and '' or 's',query~='' and '   /   '..query or ''),16,muted,'body',false,496)
    text(665,h-44,page..' / '..pages,16,lavender,'strong',true)
    for i=-1,1,2 do
        local cx=665+i*70
        local press,hover=button('step'..i,cx-19,h-50,38,31)
        box(cx-19,h-50,38,31,9,hover and rgb('59436e') or rgb('302744'))
        line(cx-i*3,h-41,cx+i*3,h-35,lavender);line(cx-i*3,h-29,cx+i*3,h-35,lavender)
        if press then page=math.min(pages,math.max(1,page+i)) end
    end
    return page,newmode
end
function H.show(s,now,rows,page,mode,query,info)
    local full=s.close>now
    H.height=full and 248+math.min(3,H.count)*82 or 365
    local flags=ImGuiWindowFlags_NoTitleBar+ImGuiWindowFlags_NoResize+ImGuiWindowFlags_NoScrollbar+ImGuiWindowFlags_NoScrollWithMouse+ImGuiWindowFlags_NoBackground
    ui.SetNextWindowSize({math.ceil(788*H.scale),math.ceil(H.height*H.scale)},ImGuiCond_Always)
    local open=ui.Begin('##ChainMaster_HUD_02',nil,flags)
    local ok,p,m=true,page,mode
    if open then ok,p,m=pcall(panel,s,now,rows,page,mode,query,info) end
    ui.End()
    if not ok then
        if not H.failed then print('[ChainMaster] HUD: '..tostring(p));H.failed=true end
        return page,mode
    end
    H.failed=false
    return p,m
end
return H
