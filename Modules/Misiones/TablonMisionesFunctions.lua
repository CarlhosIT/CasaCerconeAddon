-- UIFunctions.lua
local LibChatMessage = LibChatMessage
local chat = LibChatMessage("|cFF0020Valk Addon|r", "|cFF0020CA|r")  

local Estilos = {
  ["Cercone"] = "CerconeAddon/Assets/MissionBoard/Pergamino-Cercone.dds",
  ["Indomitus"] = "CerconeAddon/Assets/MissionBoard/Pergamino-Indomitus.dds",
  ["Trevelyan"] = "CerconeAddon/Assets/MissionBoard/Pergamino-Trevelyan.dds",
  ["Valkadian"] = "CerconeAddon/Assets/MissionBoard/Pergamino-Valkadian.dds",
  ["Vathorian"] = "CerconeAddon/Assets/MissionBoard/Pergamino-Vathorian.dds",
  ["Blanco"] = "CerconeAddon/Assets/MissionBoard/Pergamino-en-Blanco.dds",
}

-- Si la hoja usa un estilo que no tiene textura, se muestra el pergamino en blanco
-- en lugar de un cuadro blanco (ESO pinta blanco cuando la textura es nil)
local function TexturaPergamino(estilo)
  return Estilos[estilo] or Estilos["Blanco"]
end

-- Tamaño original de cada ventana del tablón (lo que mide su textura en el XML)
local TAMANOS_TABLON = {
  Tablon = { ancho = 1346, alto = 982 },  -- el tablón completo
  Mision = { ancho = 620,  alto = 892 },  -- el pergamino de la misión en grande
}

-- Igual que el grimorio: nunca más grande que su tamaño original,
-- y más pequeño solo si no cabe en el 90% de la pantalla
function ValkAddon.AjustarTablonAPantalla()
  local margen = 0.9
  for nombre, tam in pairs(TAMANOS_TABLON) do
    local ventana = GetControl(nombre)
    if ventana then
      local escala = math.min(
        1,
        (GuiRoot:GetWidth() * margen) / tam.ancho,
        (GuiRoot:GetHeight() * margen) / tam.alto
      )
      ventana:SetScale(escala)
    end
  end
end

ValkAddon.currentPage = 0
ValkAddon.Missions = {}

function ValkAddon.ShowMissionBoard(page)
  ValkAddon.currentPage = page or 1
  ValkAddon.Missions = {}
  local boardData = ValkTablonMisiones
  if not page then page = 1 end
  if not boardData or #boardData == 0 then
    chat:Print("No hay misiones.")
    return
  end

  local totalPages = 0

  for i, mission in ipairs(boardData) do
    if mission.Texto ~= "" then
      totalPages = mission.Pagina > totalPages and mission.Pagina or totalPages
    end
  end

  for i, mission in ipairs(boardData) do
    if mission.Pagina > page then break end

    local scroll = GetControl("Pergamino" .. mission.Slot)
    local title = GetControl("T" .. mission.Slot)
    local text = GetControl("Texto" .. mission.Slot)
    local requirements = GetControl("Req" .. mission.Slot)
    local button = GetControl("P" .. mission.Slot .. "Boton")

    scroll:SetHidden(true)
    button:SetHidden(true)
    title:SetText("")
    text:SetText("")
    requirements:SetText("")

    if mission.Pagina == page and mission.Texto ~= "" then
      scroll:SetTexture(TexturaPergamino(mission.Estilo))
      title:SetText(mission.Titulo)
      text:SetText(mission.Texto)
      requirements:SetText(mission.Requisitos)

      ValkAddon.Missions[mission.Slot] = {
        Estilo = mission.Estilo,
        Titulo = mission.Titulo,
        Texto = mission.Texto,
        Requisitos = mission.Requisitos,
      }

      scroll:SetHidden(false)
      button:SetHidden(false)
    end
  end

  local nextButton = GetControl("FlechaDER")
  local prevButton = GetControl("FlechaIZQ")

  if totalPages > page then
    nextButton:SetHidden(false)
  else
    nextButton:SetHidden(true)
  end

  if page > 1 then
    prevButton:SetHidden(false)
  else
    prevButton:SetHidden(true)
  end
end

function ValkAddon.ChangePage(value)
  local page = ValkAddon.currentPage + value
  ValkAddon.ShowMissionBoard(page)
end

function ValkAddon.SelectMission(slot)
  local panel = GetControl("Mision")
  local mGrande = GetControl("MGrande")

  local title = GetControl("MisionT")
  local text = GetControl("MisionTexto")
  local requirements = GetControl("MisionReq")

  title:SetText(ValkAddon.Missions[slot].Titulo)
  text:SetText(ValkAddon.Missions[slot].Texto)
  requirements:SetText(ValkAddon.Missions[slot].Requisitos)
  mGrande:SetTexture(TexturaPergamino(ValkAddon.Missions[slot].Estilo))

  panel:SetDrawTier(DT_HIGH)
  PlaySound(SOUNDS.BOOK_PAGE_TURN)
  panel:SetHidden(false)
end

function ValkAddon.CloseMissionPanel()
  local panel = GetControl("Mision")
  panel:SetHidden(true)
  panel:SetDrawTier(DT_LOW)
  
  local title = GetControl("MisionT")
  local text = GetControl("MisionTexto")
  local requirements = GetControl("MisionReq")

  title:SetText("")
  text:SetText("")
  requirements:SetText("")
  PlaySound(SOUNDS.BOOK_PAGE_TURN)
end