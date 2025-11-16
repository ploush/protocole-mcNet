-- fonction utilitaires
local function contains(t,v)
    for _, value in pairs(t) do
    if value == v then
      return true
    end
  end
  return false
end

local function len(t)
    local c=0
    for key, value in pairs(t) do
        c=c+1
    end
    return c
end

return {
    contains=contains,
    len=len
}