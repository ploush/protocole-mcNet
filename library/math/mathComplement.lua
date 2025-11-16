local function decimalToBinary(decimal)
    if decimal == 0 then
        return "0"  -- Cas spécial pour 0
    end
  
    local binary = ""
    while decimal > 0 do
        local remainder = decimal % 2
        binary = remainder .. binary  -- Ajoute le reste au début de la chaîne
        decimal = math.floor(decimal / 2)
    end
  
    return binary
end

local function puissanceracourcit(base,expo,modulo)
    local expoBits=decimalToBinary(expo)
    S=1
    for i = 0, #expoBits-1, 1 do
        if expoBits:sub(#expoBits-i,#expoBits-i)=="1" then
            P=base
            for j = 1, i, 1 do
                P=(P*P)%modulo
            end
            S=(S*P)%modulo
        end
    end
    return S
end

local function pgcd(a,b)
    local r=a
    local rp=b
    local u=1
    local v=0
    local up=0
    local vp=1
    local q
    local rs
    local us
    local vs

    while rp~=0 do
        q=math.floor(r/rp)
        rs=r;us=u;vs=v
        r=rp;u=up;v=vp
        rp=rs-q*rp;up=us-q*up;vp=vs-q*vp
    end
    if u<0 then
        u=u+b
    end
    return {r=r,u=u,v=v}
end

local function getListNbPremier(max)
    local numPremiers={2}

    for n = 3, max, 1 do
        local estPremier=true
        local divMax=math.floor(math.sqrt(n))
        for _,value in ipairs(numPremiers) do
            if value>divMax then
                break
            end
            if n%value==0 then
                estPremier=false
                break
            end
        end

        if estPremier then
            numPremiers[#numPremiers+1]=n
        end
    end

    return numPremiers
end

local function getListPremierAvec(n)
    local numPremiers={}
    
    for i = 2, n, 1 do
        if pgcd(n,i).r==1 then
            numPremiers[#numPremiers+1]=i
        end
    end

    return numPremiers
end

return {
    decimalToBinary=decimalToBinary,
    puissanceracourcit=puissanceracourcit,
    getListNbPremier=getListNbPremier,
    getListPremierAvec=getListPremierAvec,
    pgcd=pgcd
}