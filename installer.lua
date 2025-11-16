--[[
  GitHub Multi-File Downloader
  
  Ce script telecharge une structure de dossiers complete depuis un depot GitHub
  en utilisant l'API GitHub pour lister tous les fichiers.
]]

-- Fonction utilitaire pour poser une question avec une valeur par defaut
local function prompt(message, default)
  term.write(message .. " ")
  if default and default ~= "" then
    term.write("[" .. default .. "]")
  end
  term.write(": ")
  
  local input = read()
  if input == "" and default then
    return default
  end
  return input
end

-- Fonction pour extraire "user/repo" depuis une URL GitHub
local function parseRepoUrl(url)
  local userRepo = url:match("github.com/([^/]+/[^/]+)")
  if userRepo then
    -- Nettoyer un eventuel .git a la fin
    return userRepo:gsub("%.git$", "")
  end
  return nil
end

-- Fonction pour s'assurer qu'un chemin de dossier existe
local function ensureDir(path)
  local dir = fs.getDir(path)
  if not fs.exists(dir) then
    fs.makeDir(dir)
  end
end

-- Fonction pour telecharger un fichier
local function download(url, path)
  print("Telechargement de: " .. path)
  local ok, err = pcall(function()
    local response = http.get(url)
    if not response then
      error("Echec de la requete: " .. url)
    end
    
    local content = response.readAll()
    response.close()
    
    if content then
      ensureDir(path)
      local file = fs.open(path, "w")
      file.write(content)
      file.close()
    else
      error("Aucun contenu recu de: " .. url)
    end
  end)
  
  if not ok then
    printError("Erreur: " .. err)
  end
  return ok
end

-- Fonction principale
local function main()
  term.clear()
  term.setCursorPos(1, 1)
  print("--- Installateur de Programme GitHub ---")
  
  -- 1. Obtenir l'URL du depot
  local repoUrl = ""
  local userRepo = nil
  while not userRepo do
    repoUrl = prompt("URL du depot GitHub (ex: https://github.com/user/repo)", "")
    userRepo = parseRepoUrl(repoUrl)
    if not userRepo then
      printError("URL invalide. Doit etre de la forme https://github.com/user/repo")
    end
  end
  
  -- 2. Obtenir les autres informations
  local branch = prompt("Branche", "main")
  local sourceDir = prompt("Dossier source dans le depot (laisser vide pour la racine)", "")
  local destDir = ""
  while destDir == "" do
    destDir = prompt("Dossier de destination local (ex: /mon_app)", "")
    if destDir == "" then
      printError("La destination ne peut pas etre vide.")
    end
  end
  
  print("\n--- Resume ---")
  print("Depot: " .. userRepo)
  print("Branche: " .. branch)
  print("Source: " .. (sourceDir == "" and "/" or sourceDir))
  print("Destination: " .. destDir)
  print("--------------\n")
  
  -- 3. Construire l'URL de l'API GitHub
  -- ?recursive=1 est crucial pour obtenir tous les fichiers dans tous les sous-dossiers
  local apiUrl = string.format(
    "https://api.github.com/repos/%s/git/trees/%s?recursive=1",
    userRepo,
    branch
  )
  
  print("Contact de l'API GitHub...")
  local apiResponse, err = http.get(apiUrl, {
    -- L'API GitHub necessite un User-Agent
    ["User-Agent"] = "CC-Tweaked Installer"
  })
  
  if not apiResponse then
    printError("Echec de la connexion a l'API GitHub: " .. (err or "Inconnu"))
    return
  end
  
  local jsonContent = apiResponse.readAll()
  apiResponse.close()
  
  -- 4. Parser la reponse JSON
  local ok, data = pcall(textutils.unserializeJSON, jsonContent)
  if not ok or not data then
    printError("Echec du decodage de la reponse de l'API. La branche existe-t-elle ?")
    printError(data) -- 'data' contiendra le message d'erreur
    return
  end
  
  if not data.tree then
    printError("Reponse inattendue de l'API:")
    print(textutils.serialize(data, { compact = false }))
    return
  end
  
  -- 5. Preparer le filtrage
  -- Si sourceDir n'est pas vide, on ajoute un '/' pour le filtre
  local pathPrefix = ""
  if sourceDir ~= "" then
    pathPrefix = sourceDir .. "/"
  end
  
  local filesToDownload = {}
  
  -- 6. Filtrer la liste des fichiers
  for _, item in ipairs(data.tree) do
    -- On ne veut que les fichiers ("blob")
    -- et ceux qui commencent par notre pathPrefix
    if item.type == "blob" and item.path:sub(1, #pathPrefix) == pathPrefix then
      table.insert(filesToDownload, item)
    end
  end
  
  if #filesToDownload == 0 then
    printError("Aucun fichier trouve dans le dossier '" .. sourceDir .. "'. Verifiez le nom.")
    return
  end
  
  print("Trouve " .. #filesToDownload .. " fichier(s) a telecharger.")
  
  -- 7. Telecharger les fichiers
  local filesOK = 0
  local filesFailed = 0
  
  for _, item in ipairs(filesToDownload) do
    -- item.path = "src/mon_programme/lib/utils.lua"
    -- pathPrefix = "src/mon_programme/"
    -- relativePath = "lib/utils.lua"
    local relativePath = item.path:sub(#pathPrefix + 1)
    
    -- localPath = "/mon_app/lib/utils.lua"
    local localPath = fs.combine(destDir, relativePath)
    
    -- URL de telechargement brute
    local downloadUrl = string.format(
      "https://raw.githubusercontent.com/%s/%s/%s",
      userRepo,
      branch,
      item.path
    )
    
    if download(downloadUrl, localPath) then
      filesOK = filesOK + 1
    else
      filesFailed = filesFailed + 1
    end
  end
  
  print("\n--- Installation Terminee ---")
  print(filesOK .. " fichier(s) telecharge(s) avec succes.")
  if filesFailed > 0 then
    print(filesFailed .. " echec(s).")
  end
  print("Programme installe dans: " .. destDir)
  
end

-- Lancer le programme
main()