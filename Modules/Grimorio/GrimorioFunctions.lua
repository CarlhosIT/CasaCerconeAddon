local TextColor = {
    Normal = "000000",
    Hover = "800000"
}

local Assets = {{"Hoja de la Noche", "CerconeAddon/Assets/Grimoire/NB.dds"}, {"Arcanista", "CerconeAddon/Assets/Grimoire/Arcanista.dds"},
          {"Nigromante", "CerconeAddon/Assets/Grimoire/Necromancer.dds"}, {"Caballero Dragón", "CerconeAddon/Assets/Grimoire/DK.dds"},
          {"Brujo", "CerconeAddon/Assets/Grimoire/Sorcerer.dds"}, {"Templario Oscuro", "CerconeAddon/Assets/Grimoire/Templar.dds"},
          {"Guardián", "CerconeAddon/Assets/Grimoire/Warden.dds"},
          {"Ingeniería de Clockwork", "CerconeAddon/Assets/Grimoire/IngClockwork.dds"},
          {"Sastrería", "CerconeAddon/Assets/Grimoire/Sastreria.dds"}, {"Alquimia", "CerconeAddon/Assets/Grimoire/Alquimia.dds"},
          {"Herrería", "CerconeAddon/Assets/Grimoire/Herreria.dds"},
          {"Arte de la Guerra", "CerconeAddon/Assets/Grimoire/Arte_de_la_Guerra.dds"},
          {"Linaje Indómito", "CerconeAddon/Assets/Grimoire/Linaje_Indomito.dds"},
          {"Monturas Exóticas", "CerconeAddon/Assets/Grimoire/Monturas_Exoticas.dds"},
          {"Linaje Cercone", "CerconeAddon/Assets/Grimoire/Linaje_Cercone.dds"},
          {"Habilidades de la orden", "CerconeAddon/Assets/Grimoire/Habilidades_de_la_Orden.dds"}}

-- Tamaño del grimorio en el XML (el dds es 984x908; se agranda a 1346x1242 manteniendo la proporción, el ancho en el que se diseñó el contenido)
local LIBRO_ANCHO = 1346
local LIBRO_ALTO = 1242

-- Ajusta el grimorio a la pantalla: nunca más grande que su tamaño original,
-- y más pequño solo si no cabe en el 90% de la pantalla
function ValkAddon.AjustarGrimorioAPantalla()
    local margen = 0.9
    local escala = math.min(
        1,
        (GuiRoot:GetWidth() * margen) / LIBRO_ANCHO,
        (GuiRoot:GetHeight() * margen) / LIBRO_ALTO
    )

    for _, nombre in ipairs({ "Grimorio", "GrimorioIndice" }) do
        local ventana = GetControl(nombre)
        if ventana then
            ventana:SetScale(escala)
        end
    end
end

-- Texto de cada cinta inferior del libro (zona del XML -> texto y tamaño de letra).
-- Solo mayúsculas sin acentos: cada letra ocupa un byte.
local CINTAS = {
    Grimorio_CintaIndice   = { texto = "INDICE",   tamLetra = 20 },
    Grimorio_CintaMisiones = { texto = "MISIONES", tamLetra = 16 },
    Indice_CintaIndice     = { texto = "INDICE",   tamLetra = 20 },
    Indice_CintaMisiones   = { texto = "MISIONES", tamLetra = 16 },
}
local FUENTE_CINTAS = "$(STONE_TABLET_FONT)"

-- Crea (la primera vez) una etiqueta por letra y las reparte a lo alto de la zona,
-- así la distancia entre letras es exacta y no depende del interlineado de la fuente
local function EscribirCintas()
    for nombreZona, cinta in pairs(CINTAS) do
        local zona = GetControl(nombreZona)
        if zona then
            local altoLetra = zona:GetHeight() / #cinta.texto
            for i = 1, #cinta.texto do
                local nombreLetra = nombreZona .. "Letra" .. i
                local letra = GetControl(nombreLetra) or WINDOW_MANAGER:CreateControl(nombreLetra, zona, CT_LABEL)
                letra:SetFont(FUENTE_CINTAS .. "|" .. cinta.tamLetra .. "|soft-shadow-thick")
                letra:SetColor(1, 1, 1, 1)
                letra:SetHorizontalAlignment(TEXT_ALIGN_CENTER)
                letra:SetVerticalAlignment(TEXT_ALIGN_CENTER)
                letra:SetDimensions(zona:GetWidth(), altoLetra)
                letra:ClearAnchors()
                letra:SetAnchor(TOP, zona, TOP, 0, (i - 1) * altoLetra)
                letra:SetText(cinta.texto:sub(i, i))
            end
        end
    end
end


-- Función para formatear la descripción en varias líneas
function ValkAddon.FormatDescriptionMultiline(description)
    if not description then
        return ""
    end

    local parts = {}

    -- Dividir por líneas
    for line in description:gmatch("[^\n]+") do
        local formattedLine = line:gsub("^%s*([^:]+):", "|c" .. TextColor.Hover .. "%1:|r")
        -- Procesar cada línea independientemente
        table.insert(parts, formattedLine)
    end

    -- Unir las líneas procesadas
    return table.concat(parts, "\n")
end

function ValkAddon.SelectLogoNTitle(title)
    local logoControl = GetControl("LogoRamas")
    for i = 1, #Assets do
        if title == Assets[i][1] then
            logoControl:SetTexture(Assets[i][2])
            break
        end
    end
    GetControl("GrimorioTitulo"):SetText(title)
end

-- Tamaños de letra de las páginas: deben coincidir con los de Grimorio.xml
local TAM_DESCRIPCION = 21
local TAM_VALORES = 19
-- Espacio libre debajo de cada descripción y de cada bloque de valores
local ESPACIO_DESCRIPCION = 12
local ESPACIO_VALORES = 18

-- Estima la altura que ocupará un texto que se parte en líneas automáticamente.
-- En ANTIQUE_FONT cada carácter mide ~0.43 veces el tamaño de letra y cada línea ~1.25 veces.
local function EstimarAlturaTexto(texto, ancho, tamLetra)
    local caracteresPorLinea = math.max(1, math.floor(ancho / (tamLetra * 0.43)))
    local lineas = 0
    for linea in (texto .. "\n"):gmatch("(.-)\n") do
        lineas = lineas + math.max(1, math.ceil(#linea / caracteresPorLinea))
    end
    return lineas * tamLetra * 1.25
end

function ValkAddon.AssignText(item, i)
    -- Controles
    local subtitleControl = GetControl("GrimorioNombreRama" .. i)
    local descriptionControl = GetControl("GrimorioDescripcion" .. i)
    local valuesControl = GetControl("GrimorioValores" .. i)

    -- Formateamos el texto de la descripción con color
    local description = ValkAddon.FormatDescriptionMultiline(item.Descripcion)

    -- La altura de cada bloque depende del largo de su texto, así el siguiente bloque empieza justo debajo
    local descXmlWidth = descriptionControl:GetWidth()
    local valXmlWidth = valuesControl:GetWidth()

    descriptionControl:SetDimensions(descXmlWidth,
        EstimarAlturaTexto(item.Descripcion or "", descXmlWidth, TAM_DESCRIPCION) + ESPACIO_DESCRIPCION)
    valuesControl:SetDimensions(valXmlWidth,
        EstimarAlturaTexto(item.Valores or "", valXmlWidth, TAM_VALORES) + ESPACIO_VALORES)

    -- Asignamos el texto a los controles
    if i == 1 or i == 4 then
        subtitleControl:SetText(item.NombreRama or "")
    end
    descriptionControl:SetText(description or "")
    valuesControl:SetText(item.Valores or "")
end

local function FilterData(filter, vista)
    local filteredData1 = {}
    local filteredData2 = {}

    -- Filtramos la data por el nombre de la lección
    for _, item in ipairs(ValkGrimoireData) do
        if item.Nombre == filter then
            table.insert(filteredData1, item)
        end
    end

    -- Guardamos el rango de la data filtrada
    ValkAddon.maxFilteredData = #filteredData1

    local subTitle = ""
    local helper = 0
    -- Filtramos la data por bloque
    for _, item in ipairs(filteredData1) do
        if item.NombreRama ~= subTitle then
            helper = helper + 1
            subTitle = item.NombreRama
        end

        if vista[1] == helper or vista[2] == helper then
            table.insert(filteredData2, item)
        end
    end

    return filteredData2
end

function ValkAddon.ShowGrimorioPage(title, vista)
    local i = 1
    local vistaBackup = ValkAddon.currentVista

    ValkAddon.currentVista = vista
    ValkAddon.currentTitle = title
    -- Filtramos la data de acuerdo al titulo
    ValkAddon.filteredData = {}
    ValkAddon.filteredData = FilterData(title, vista)

    if #ValkAddon.filteredData == 0 then
        -- d("No se encontraron más datos para el título: " .. title)
        ValkAddon.currentVista = vistaBackup
        return
    end

    PlaySound("Book_PageTurn")

    -- Limpiar la data del grimorio
    GetControl("GrimorioTitulo"):SetText("")
    GetControl("GrimorioNombreRama1"):SetText("")
    GetControl("GrimorioNombreRama4"):SetText("")
    GetControl("LogoRamas"):SetTexture("EsoUI/Art/Other/transparentPixel.dds")
    for j = 1, 6 do
        GetControl("GrimorioDescripcion" .. j):SetText("")
        GetControl("GrimorioValores" .. j):SetText("")
    end
    local subTitle = ""

    if vista[2] < 2 then
        GetControl("GrimorioTitulo"):SetText(title)
        ValkAddon.SelectLogoNTitle(title)
        -- Datos para la vista principal del titulo
        i = 4
        for _, item in ipairs(ValkAddon.filteredData) do
            if item.Nombre == title then
                if item.NombreRama ~= subTitle and subTitle ~= "" then
                    break
                end
                if i > 6 then
                    break
                end
                ValkAddon.AssignText(item, i)
                subTitle = item.NombreRama
                i = i + 1
            end
        end
    else
        -- Datos en las páginas
        for _, item in ipairs(ValkAddon.filteredData) do
            if item.Nombre == title then
                if i > 6 then
                    break
                end
                if item.NombreRama ~= subTitle and subTitle ~= "" then
                    i = 4
                end
                ValkAddon.AssignText(item, i)
                subTitle = item.NombreRama
                i = i + 1
            end
        end
    end

    local grimoire = GetControl("Grimorio")
    local grimIndex = GetControl("GrimorioIndice")

    -- Colocar la página exactamente donde está el índice, con coordernadas absolutas
    if grimoire:IsHidden() then
        grimoire:ClearAnchors()
        grimoire:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, grimIndex:GetLeft(), grimIndex:GetTop())
    end

    grimoire:SetHidden(false)
end

function ValkAddon.BackToIndex()
    local grimoire = GetControl("Grimorio")
    local grimIndex = GetControl("GrimorioIndice")

    grimIndex:ClearAnchors()
    grimIndex:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, grimoire:GetLeft(), grimoire:GetTop())
    ValkAddon.vars.windows["GrimorioIndice"] = { left = grimoire:GetLeft(), top = grimoire:GetTop() }

    grimoire:SetHidden(true)
    grimIndex:SetHidden(false)
    ValkAddon.ShowGrimorio()
end

-- Cinta MISIONES: cierra el grimorio (índice o página de un tema) y abre el tablón
function ValkAddon.IrAlTablon()
    local grimoire = GetControl("Grimorio")
    local grimIndex = GetControl("GrimorioIndice")

    -- Si estaba en una página, el índice se reabrirá donde quedó la página
    if not grimoire:IsHidden() then
        grimIndex:ClearAnchors()
        grimIndex:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, grimoire:GetLeft(), grimoire:GetTop())
        ValkAddon.vars.windows["GrimorioIndice"] = { left = grimoire:GetLeft(), top = grimoire:GetTop() }
    end

    grimoire:SetHidden(true)
    grimIndex:SetHidden(true)
    PlaySound("BOOK_CLOSE")

    -- ArbriTablon abre o cierra: solo se llama si el tablón está cerrado, para que siempre lo abra
    local tablon = GetControl("Tablon")
    if tablon and tablon:IsHidden() then
        ValkAddon.ArbriTablon()
    end
end

local function CalculatePagesPerTitle(currentTitle)
    local pages = 0
    local currentSubtitle = ""
    for _, item in ipairs(ValkGrimoireData) do
        if item.Nombre == currentTitle then

            if item.NombreRama ~= currentSubtitle or currentSubtitle == "" then
                pages = pages + 1
            end
            currentSubtitle = item.NombreRama
            currentTitle = item.Nombre
        end
    end

    if pages % 2 == 1 then
        pages = pages + 1
    end

    return pages
end

function ValkAddon.ShowGrimorio()
    EscribirCintas()

    local indexData = ValkGrimoireData
    if not indexData or #indexData == 0 then
        d("No hay datos para mostrar en el índice")
        return
    end

    -- Índice
    local tituloControl = GetControl("Indice_Titulo")
    if tituloControl then
        tituloControl:SetText("Índice")
    end

    local usedTitle = ""
    local storedPages = 0
    for i, item in ipairs(indexData) do
        if not item.Z then
            break
        end

        if usedTitle ~= item.Nombre then
            local tituloLabel = GetControl("Indice_Titulo" .. item.Z)
            local paginaLabel = GetControl("Indice_TPagina" .. item.Z)
            local pages = CalculatePagesPerTitle(item.Nombre)

            if tituloLabel and paginaLabel then
                tituloLabel:SetText(item.Nombre or "")
                paginaLabel:SetText(storedPages + pages)
            else
                d("Grimorio: no hay espacio en el índice para la categoría " .. item.Z .. " (" .. (item.Nombre or "") .. ")")
            end

            storedPages = storedPages + pages
            if storedPages % 2 == 1 then
                storedPages = storedPages + 1
            end
        end

        usedTitle = item.Nombre
    end

    -- Agregar efectos de hover a los ítems del índice
    for i = 1, 100 do
        if not GetControl("Indice_Titulo" .. i) then
            break
        end
        ValkAddon.AddHoverEffect(GetControl("Indice_Titulo" .. i):GetName(), TextColor.Normal, TextColor.Hover)
    end
end

function ValkAddon.NavigateGrimorio(direction)

    local newVista = {}

    if direction == 0 then
        newVista[1] = ValkAddon.currentVista[1] - 2
        newVista[2] = ValkAddon.currentVista[2] - 2
    elseif direction == 1 then
        newVista[1] = ValkAddon.currentVista[1] + 2
        newVista[2] = ValkAddon.currentVista[2] + 2
    end

    ValkAddon.ShowGrimorioPage(ValkAddon.currentTitle, newVista)
end

function ValkAddon.AddHoverEffect(label, normalColor, hoverColor)
    local labelControl = GetControl(label)
    if not labelControl then
        d("|cFF0000Error:|r Control no encontrado: " .. label)
        return
    end

    -- Habilitamos el MouseEnabled para el control
    labelControl:SetMouseEnabled(true)

    -- Convertir los colores hexadecimales a formato ZO
    local function ParseColor(hexColor)
        hexColor = hexColor:gsub("#", "")
        local r, g, b = tonumber(hexColor:sub(1, 2), 16), tonumber(hexColor:sub(3, 4), 16),
            tonumber(hexColor:sub(5, 6), 16)
        return r, g, b
    end

    labelControl:SetHandler("OnMouseEnter", function()
        local r, g, b = ParseColor(hoverColor)
        labelControl:SetColor(r / 255, g / 255, b / 255, 1) -- Cambia el color al pasar el mouse
    end)

    labelControl:SetHandler("OnMouseExit", function()
        local r, g, b = ParseColor(normalColor)
        labelControl:SetColor(r / 255, g / 255, b / 255, 1) -- Vuelve al color normal al salir del mouse
    end)

    labelControl:SetHandler("OnMouseUp", function()
        ValkAddon.ShowGrimorioPage(labelControl:GetText(), {0, 1})
        GetControl("GrimorioIndice"):SetHidden(true)
    end)
end
