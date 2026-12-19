-- Local Aftermath detection. A generic Aftermath icon alone is not enough.
local A={}
local weapons={
    [20515]=15,[20594]=224,[20695]=226,[20843]=93,[20890]=109,
    [20935]=125,[20977]=141,[21025]=157,[21082]=174,[21147]=191,
    [21694]=60,[21753]=77,[22117]=203,[22131]=203,[21485]=221,[22143]=221
}
local function weapon(inv,slot)
    local equipped=inv:GetEquippedItem(slot)
    local index=equipped and tonumber(equipped.Index)
    if not index or index<=0 or index==65535 or index%256==0 or index%256>80 then return end
    local item=inv:GetContainerItem(math.floor(index/256)%256,index%256)
    local ws=item and weapons[tonumber(item.Id)]
    if ws and ((slot==2)==(ws==203 or ws==221)) then return ws end
end
local function read(mm)
    if not mm then return end
    local p=mm:GetPlayer()
    if not p then return end
    local level=0
    local function consider(n)
        local id=tonumber(n)
        if id and id>=270 and id<=272 then level=math.max(level,id-269) end
    end
    local ok,b=pcall(function()return p:GetBuffs()end)
    if ok and type(b)=='table' then
        for _,id in pairs(b) do consider(id) end
    elseif ok and b~=nil and (type(b)=='cdata' or type(b)=='userdata') then
        for i=0,31 do
            local good,val=pcall(function()return b[i] end)
            if good then consider(val) end
        end
    end
    if level==0 then return end
    local inv=mm:GetInventory()
    local main=weapon(inv,0)
    local range=weapon(inv,2)
    if not main and not range then return end
    local actor=mm:GetParty():GetMemberServerId(0)
    if not actor or actor<=0 then return end
    return {actor=actor,level=level,main=main,range=range,
        key=table.concat({actor,level,main or 0,range or 0},'/')}
end
function A.read(mm)
    local ok,ctx=pcall(read,mm)
    if ok then return ctx end
end
return A
