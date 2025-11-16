local CCexpect = require "cc.expect"
local expect, field = CCexpect.expect, CCexpect.field
local utilsTable = require("/library/utils/table")


local configLoader = {}

function configLoader.load(path, arg2, arg3, directory) -- valid arg : path typeData sep directory or path typeData or path sep or path typeData sep
    -- Valide les types des arguments d'entrée.
    expect(1, path, "string")
    expect(2, arg2, "string", "nil")
    expect(3, arg3, "string", "nil")
    expect(4, directory, "string", "nil")

    local typeData, sep
    local defaultType = "string"
    local defaultSep = "="
    local validTypes = {"string", "number", "boolean", "library"}
    local validSeps = {"=", ":"}

    -- Analyse des arguments pour gérer les différentes surcharges de la fonction.
    if arg3 ~= nil or directory ~= nil then
        -- configLoader.load(path, typeData, sep)
        typeData = arg2
        sep = arg3
    elseif arg2 ~= nil then
        -- configLoader.load(path, typeData) or configLoader.load(path, sep)
        if utilsTable.contains(validSeps, arg2) then
            sep = arg2
            typeData = defaultType
        elseif utilsTable.contains(validTypes, arg2) then
            typeData = arg2
            sep = defaultSep
        else
            error("bad argument #2 (invalid typeData or separator)", 2)
        end
    else
        -- configLoader.load(path)
        typeData = defaultType
        sep = defaultSep
    end

    -- Validation finale du type et du séparateur déterminés.
    if directory==nil and typeData=="library" then error("invalid typeData for library config") end
    if not utilsTable.contains(validTypes, typeData) then error("invalid typeData: " .. tostring(typeData), 2) end
    if not utilsTable.contains(validSeps, sep) then error("invalid separator: " .. tostring(sep), 2) end

    if typeData == "library" and directory == nil then
        error("bad argument #4 (directory is required for type 'library')", 2)
    end

    if not fs.exists(path) then
        return nil
    end

    local file = fs.open(path,"r")
    local datas = {}
    local i = 0
    while true do
        local line = file.readLine()
        if line==nil then
            break
        end
        -- Ignore les lignes vides ou celles qui sont des commentaires (commençant par '#' avec ou sans espaces avant).
        if not line:match("^%s*#") and not line:match("^%s*$") then
            local name, valueStr = string.match(line, "^%s*([^" .. sep .. "]+)%s*" .. sep .. "%s*(.*)$")
            if name and valueStr then
                local value
                -- Convertit la valeur (chaîne de caractères) dans le type de données attendu.
                if typeData == "number" then
                    value = tonumber(valueStr)
                elseif typeData == "boolean" then
                    value = valueStr == "true"
                elseif typeData == "library" then
                    if valueStr == "true" then
                        value = require(directory .. "/" .. name)
                    end
                else -- string
                    value = valueStr
                end
                datas[name] = value
            end
            i = i + 1
            if i > 10 then
                i = 0
                coroutine.yield()
            end
        end
    end
    
    file.close()
    return datas
end

return configLoader