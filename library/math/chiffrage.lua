local mathCompl = require("/library/math/mathComplement")  

local function getClesRSA()
    local NbP,p,q,phi,NbPdePhi,e,d,n,rng

    NbP = mathCompl.getListNbPremier(500)
    repeat
        rng=math.random(1,#NbP)
        p=NbP[rng] -- 1er nombre premier
        rng=math.random(1,#NbP)
        q=NbP[rng] -- 2e nombre premier
        n=p*q
        phi=(p-1)*(q-1)
        NbPdePhi = mathCompl.getListPremierAvec(phi)
    until #NbPdePhi>=1
    e=NbPdePhi[math.random(0,#NbPdePhi-1)]
    d=mathCompl.pgcd(e,phi).u
    return {public={n,e},private={n,d}}
end

local function chiffrage(cle,data)
    local n
    local chiffrer = {}
    local msg = textutils.serialiseJSON(data)
    for i = 1, #msg, 1 do
        n=string.byte(msg,i)
        n=mathCompl.puissanceracourcit(n,cle[2],cle[1])
        chiffrer[i]=n
    end
    return chiffrer
end

local function dechiffrage(cle,chiffrer)
    local n
    local msg = ""
    for i = 1, #chiffrer, 1 do
        n=chiffrer[i]
        n=mathCompl.puissanceracourcit(n,cle[2],cle[1])
        if n>=0 and n<=255 then
            msg=msg..(string.char(n))
        else
            return false
        end
    end
    return textutils.unserialiseJSON(msg)
end

return {
    getClesRSA=getClesRSA,
    chiffrage=chiffrage,
    dechiffrage=dechiffrage
}