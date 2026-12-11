-- UIFunctions.lua
local LibChatMessage = LibChatMessage
local chat = LibChatMessage("|cFF0020Valk Addon|r", "|cFF0020CA|r")  

local Siglas = {
  ["X"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaX.dds",
  ["AG"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaAG.dds",
  ["AL"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaAL.dds",
  ["AR"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaAR.dds",
  ["DK"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaDK.dds",
  ["HE"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaHE.dds",
  ["IC"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaIC.dds",
  ["LC"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaLC.dds",
  ["LI"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaLI.dds",
  ["NB"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaNB.dds",
  ["NE"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaNE.dds",
  ["SA"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaSA.dds",
  ["SO"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaSO.dds",
  ["TE"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaTE.dds",
  ["WA"] = "CerconeAddon/Assets/Scroll/Academy/AcademiaWA.dds",
  ["SAN"] = "CerconeAddon/Assets/Scroll/Academy/Sanguinaris.dds",
  ["CUS"] = "CerconeAddon/Assets/Scroll/Academy/Custode.dds",
  ["INQ"] = "CerconeAddon/Assets/Scroll/Academy/Inquisidores.dds",
  ["FRU"] = "CerconeAddon/Assets/Scroll/Academy/Frumentari.dds",
}

function ValkAddon.AcademyInfo()
    local academyTexs = {
      "MarkClass1", "MarkClass2", "MarkClass3", "MarkClass4", "MarkClass5", "MarkClass6", "MarkClass7", "MarkClass8", "MarkClass9",
      "MarkWar1", "MarkWar2", "MarkWar3", "MarkWar4", "MarkWar5", "MarkWar6", "MarkWar7", "MarkWar8", "MarkWar9",
      "MarkProf1", "MarkProf2", "MarkProf3",
      "MarkL1", "MarkL2", "MarkL3",
      "MarkOrden1",
    }

    local insigniaTexs = {
      "Insignia1", "Insignia2", "Insignia3", "Insignia4", "Insignia5", "Insignia6", "Insignia7", "Insignia8",
    }

    for _, textureName in ipairs(academyTexs) do
      local texture = WINDOW_MANAGER:GetControlByName(textureName)
      if texture then
        texture:SetTexture("CerconeAddon/Assets/Scroll/Academy/AcademiaVacio.dds")
      end
    end

    for _, textureName in ipairs(insigniaTexs) do
      local texture = WINDOW_MANAGER:GetControlByName(textureName)
      if texture then
        texture:SetHidden(true)
      end
    end
  end
  
  function ValkAddon.ClosePjUI()
    local panel = WINDOW_MANAGER:GetControlByName("CerconePjSimpleUI")
    if panel then
      ValkAddon.AcademyInfo()
      panel:SetHidden(true)
    else
      chat:Print("No se encontró el control 'CerconePjSimpleUI'")
    end
  end

  local function SetLabel(controlName, prefix, value)
    local control = GetControl(controlName)
    if control then
      control:SetText(prefix .. tostring(value or ""))
    end
  end

  local function ShowInsignia(insignias)
    for i, item in ipairs(insignias) do
      local insigniaControl = WINDOW_MANAGER:GetControlByName("Insignia"..i)
      if item ~= "" then
        insigniaControl:SetHidden(false)
      end
    end
  end
  
  local function SetAcademyTexture(classSkills, textureName)
    for i, item in ipairs(classSkills) do
      local mark = WINDOW_MANAGER:GetControlByName(textureName .. i)
      if item ~= "" then
          local ucItem = string.upper(item)
          mark:SetTexture(Siglas[ucItem])
      end
    end
  end

  local function SetOrderTexture(orderName)
    local mark = WINDOW_MANAGER:GetControlByName("MarkOrden1")
    if orderName ~= "" then
      local ucItem = string.upper(orderName)
      local texturePath = Siglas[ucItem]

      if texturePath then
        mark:SetTexture(texturePath)
      end

    end
  end
  
  function ValkAddon.SearchpjByName(namePj)
    local searchTerm = string.lower(namePj)
    for index, pjInfo in ipairs(ValkPjData) do
      local pjName = string.lower(pjInfo.Personaje)
      if string.find(pjName, searchTerm, 1, true) then
        return index
      end
    end
    chat:Print("No se encontraron coincidencias para el término de búsqueda: " .. namePj)
  end
  
  function ValkAddon.ShowSimpleData(name)
    local scroll = WINDOW_MANAGER:GetControlByName("CerconePjSimpleUI")
    
    if not name and not scroll:IsHidden() then return scroll:SetHidden(true) end
    if not name then name = GetUnitName("player") end 

    local numPj = ValkAddon.SearchpjByName(name)
    local index = tonumber(numPj)
    ValkAddon.AcademyInfo()
    if index and index >= 1 and index <= #ValkPjData then
      local pj = ValkPjData[index]
      local panel = WINDOW_MANAGER:GetControlByName("CerconePjSimpleUI")
      if panel then
        SetLabel("PjName",              "",                         pj.Personaje)
        SetLabel("PjRaza",              "Raza: ",                   pj.DataGeneral.Raza)
        SetLabel("PjRango",             "Rango: ",                  pj.DataGeneral.Rango)
        SetLabel("PjNacimiento",        "Nacimiento: ",             pj.DataGeneral.Nacimiento)
        SetLabel("PjOrden",             "Casa: ",                   pj.DataGeneral.NombreCasaNobiliaria) -- cambiar a casa
        SetLabel("PjConvertido",        "Convertido: ",             pj.DataGeneral.FechaConvercion)
        SetLabel("PjArma",              "Arma: ",                   pj.DataGeneral.Arma)
        SetLabel("PjSire",              "Sire: ",                   pj.DataGeneral.Sire)
        SetLabel("PjMeritos",           "Valkens: ",                pj.Valkens.Total) -- cambiar a valkens
        SetLabel("PjArmadura",          "Armadura: ",               pj.DataGeneral.Armadura)
        SetLabel("PjHP",                "HP: ",                     pj.HP)
        SetLabel("PjDef",               "Defensa: ",                pj.Defensa)
        SetLabel("PjMagicka",           "Magicka: ",                pj.Magicka)
        SetLabel("PjExploracion",       "Exploracion: +",            pj.HabilidadesNOCombatientes.Exploracion)
        SetLabel("PjInvestigacion",     "Investigacion: +",          pj.HabilidadesNOCombatientes.Investigacion)
        SetLabel("PjInutilizar",        "Inutilizar Mecanismo: +",   pj.HabilidadesNOCombatientes.InutilizarM)
        SetLabel("PjSigilo",            "Sigilo: +",                pj.HabilidadesNOCombatientes.Sigilo)
        SetLabel("PjPersuacion",        "Persuacion: +",             pj.HabilidadesNOCombatientes.Persuacion)
        SetLabel("PjIntimidacion",      "Intimidacion: +",           pj.HabilidadesNOCombatientes.Intimidacion)
        SetLabel("PjVoluntad",          "Voluntad: +",               pj.HabilidadesNOCombatientes.Voluntad)
        SetLabel("PjPercepcion",        "Percepcion: +",             pj.HabilidadesNOCombatientes.Percepcion)
        SetLabel("PjFuerza",            "Fuerza: +",                 pj.HabilidadesNOCombatientes.Fuerza)
        SetAcademyTexture(pj.HabilidadesCombatientes.LeccionesClase, "MarkClass")
        SetLabel("PjClaseAc",           "",                         pj.DataGeneral.Clase)
        SetLabel("PjProfesion",         "",                         pj.DataGeneral.Profesion)
        SetAcademyTexture(pj.HabilidadesCombatientes.ArteDeGuerra, "MarkWar")
        -- SetAcademyTexture(pj.ProfLevel, "MarkProf")
        SetAcademyTexture(pj.HabilidadesCombatientes.Linaje, "MarkL")
        -- SetOrderTexture(pj.EliteOrden)
        -- ShowInsignia(pj.Insignias)
        panel:SetHidden(false)
      else
        chat:Print("No se encontró el control 'CerconePjSimpleUI'")
      end
    else
      chat:Print("Sin resultados")
    end
  end
