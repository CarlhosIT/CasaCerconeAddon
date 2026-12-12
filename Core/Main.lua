-- Main.lua
ValkAddon = {}
ValkAddon.name = "CerconeAddon"
ValkAddon.haveDuelUI = false
-- Cargar funciones de otros archivos
--dofile("UIFunctions.lua")
--dofile("SlashCommands.lua")

-- Se carga la biblioteca de mensajes de chat
local LibChatMessage = LibChatMessage

-- Crear una instancia de ChatProxy con etiquetas
local chat = LibChatMessage("|cFF0020Valk Addon|r", "|cFF0020CA|r")  

-- Cursor de mano: al pasar el ratón por un control que se puede pulsar, el cursor cambia a una mano.
-- Se usa un manejador con nombre propio ("ValkCursorMano") para no borrar los efectos
-- que el control ya tenga en OnMouseEnter / OnMouseExit (cambio de color, transparencia...).
function ValkAddon.CursorDeMano(control, activar)
  if not control then return end
  if activar == false then
    control:SetHandler("OnMouseEnter", nil, "ValkCursorMano")
    control:SetHandler("OnMouseExit", nil, "ValkCursorMano")
    control:SetHandler("OnEffectivelyHidden", nil, "ValkCursorMano")
    return
  end
  control:SetHandler("OnMouseEnter", function()
    ValkAddon.controlBajoCursor = control
    WINDOW_MANAGER:SetMouseCursor(MOUSE_CURSOR_UI_HAND)
  end, "ValkCursorMano")
  control:SetHandler("OnMouseExit", function()
    ValkAddon.controlBajoCursor = nil
    WINDOW_MANAGER:SetMouseCursor(MOUSE_CURSOR_DO_NOT_CARE)
  end, "ValkCursorMano")
  -- Si el botón cierra su propia ventana, el ratón nunca "sale" de él: se quita la mano al ocultarse
  control:SetHandler("OnEffectivelyHidden", function()
    if ValkAddon.controlBajoCursor == control then
      ValkAddon.controlBajoCursor = nil
      WINDOW_MANAGER:SetMouseCursor(MOUSE_CURSOR_DO_NOT_CARE)
    end
  end, "ValkCursorMano")
end

-- Todos los botones de los XML que se pueden pulsar (las filas del índice y los botones
-- "Usar" del grimorio los crea el Lua y ponen su propia mano al crearse)
local CONTROLES_CLICABLES = {
  -- Libro: páginas del Grimorio, índice y secciones del Codex
  "Grimorio_BtnPrev", "Grimorio_BtnNext", "Grimorio_BtnIndex", "Grimorio_BtnMisiones",
  "Indice_BtnIndice", "Indice_BtnMisiones",
  "Codex_BtnPrev", "Codex_BtnNext", "Codex_BtnIndice", "Codex_BtnMisiones",
  -- Tablón y misión en grande
  "P1Boton", "P2Boton", "P3Boton", "FlechaIZQ", "FlechaDER", "CerrarMision",
  -- Combate
  "MasHpButton", "MenosHpButton", "MasDefButton", "MenosDefButton", "MasMagButton", "MenosMagButton",
  -- Ficha
  "CerrarPjInfo",
}

-- Método de arranque
function ValkAddon.OnAddOnLoaded(eventCode, addOnName)
  if(addOnName ~= ValkAddon.name) then return end
  EVENT_MANAGER:UnregisterForEvent(ValkAddon.name, EVENT_ADD_ON_LOADED)
  ValkAddon.AjustarGrimorioAPantalla()
  EVENT_MANAGER:RegisterForEvent(ValkAddon.name, EVENT_SCREEN_RESIZED, ValkAddon.AjustarGrimorioAPantalla)
  ValkAddon.AjustarTablonAPantalla()
  -- Otro nombre de registro: ESO solo admite una función por nombre y evento
  EVENT_MANAGER:RegisterForEvent(ValkAddon.name .. "Tablon", EVENT_SCREEN_RESIZED, ValkAddon.AjustarTablonAPantalla)
  ValkAddon.InitWindowPositions()
  ValkAddon.ClosePjUI()
  ValkAddon.haveDuelUI = false
  ValkAddon.InitializeKeybindings()
  ValkAddon.ShowGrimorio()
  ValkAddon.ShowMissionBoard()
  for _, nombre in ipairs(CONTROLES_CLICABLES) do
    ValkAddon.CursorDeMano(GetControl(nombre))
  end
end

function ValkAddon.NB1KeyBindToggle()
    local panel = WINDOW_MANAGER:GetControlByName("CerconePjDuel")
    if panel then
        local isHidden = panel:IsHidden()
        panel:SetHidden(not isHidden)
        if isHidden then
            ValkAddon.OnCombatMenuOpen()
        else
            ValkAddon.OnCombatMenuClose()
        end
    else
        chat:Print("No se encontró el control 'CerconePjDuel'")
    end
end

function ValkAddon.ArbriGrimorio()
    local panel = WINDOW_MANAGER:GetControlByName("GrimorioIndice")
    local panel2 = WINDOW_MANAGER:GetControlByName("Grimorio")
    local panel3 = WINDOW_MANAGER:GetControlByName("Codex")
    if panel then
        panel:SetHidden(not panel:IsHidden())
        -- Si había una página abierta (del Grimorio o del Codex) se cierra todo el libro,
        -- y el índice se queda donde estaba esa página para la próxima vez
        if not panel2:IsHidden() then
            ValkAddon.MoverIndiceA(panel2)
            panel:SetHidden(true)
        elseif panel3 and not panel3:IsHidden() then
            ValkAddon.MoverIndiceA(panel3)
            panel:SetHidden(true)
        end
        panel2:SetHidden(true)
        if panel3 then panel3:SetHidden(true) end
        
        if not panel:IsHidden() then PlaySound("BOOK_OPEN") else PlaySound("BOOK_CLOSE") end
        -- El Codex siempre se abre por su índice principal
        if not panel:IsHidden() then ValkAddon.MostrarIndiceCodex() end
    else
        chat:Print("No se encontró el control 'GrimorioIndice'")
    end

    SetGameCameraUIMode(not panel:IsHidden())
end

function ValkAddon.ArbriTablon()
    local panel = WINDOW_MANAGER:GetControlByName("Tablon")
    if panel then
        local isHidden = panel:IsHidden()
        panel:SetHidden(not isHidden)
        ValkAddon.ShowMissionBoard()
    else
        chat:Print("No se encontró el control 'Tablon'")
    end

    SetGameCameraUIMode(not panel:IsHidden())
end

function ValkAddon.InitializeKeybindings()
    ZO_CreateStringId("SI_BINDING_NAME_CERCONEADDON_NB1TOGGLE", "Valk Addon Combate")
    ZO_CreateStringId("SI_BINDING_NAME_CERCONEADDON_GRIMORIO", "Valk Addon Codex")
    ZO_CreateStringId("SI_BINDING_NAME_CERCONEADDON_TABLON", "Valk Addon Tablon")
    ZO_CreateStringId("SI_BINDING_NAME_CERCONEADDON_PJINFO", "Valk Addon Pergamino")
end
-- Registro del addon
EVENT_MANAGER:RegisterForEvent(ValkAddon.name, EVENT_ADD_ON_LOADED, ValkAddon.OnAddOnLoaded)