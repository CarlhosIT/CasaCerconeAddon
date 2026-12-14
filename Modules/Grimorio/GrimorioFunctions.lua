-- Fuente de todo el addon (convertida de CHILLER.TTF con slugfont.exe de ESO)
local FUENTE_ADDON = "CerconeAddon/Assets/Fonts/Chiller.slug"

local TextColor = {
    Normal = "000000",
    Hover = "800000"
}

-- Icono de cada categoría del Grimorio (el nombre tal como viene en la hoja)
local Assets = {
    {"Hoja de la Noche", "CerconeAddon/Assets/Grimoire/NB.dds"},
    {"Nigromante", "CerconeAddon/Assets/Grimoire/Necromancer.dds"},
    {"Arcanista", "CerconeAddon/Assets/Grimoire/Arcanista.dds"},
    {"Caballero Dragón", "CerconeAddon/Assets/Grimoire/DK.dds"},
    {"Brujo", "CerconeAddon/Assets/Grimoire/Sorcerer.dds"},
    {"Guardián", "CerconeAddon/Assets/Grimoire/Warden.dds"},
    {"Templario Oscuro", "CerconeAddon/Assets/Grimoire/Templar.dds"},
    {"Arte de la Guerra", "CerconeAddon/Assets/Grimoire/Arte_de_la_Guerra.dds"},
    {"Linaje Valken", "CerconeAddon/Assets/Grimoire/Linaje-Valken.dds"},
    {"Linaje Kadian", "CerconeAddon/Assets/Grimoire/Linaje-Kadian.dds"},
    {"Habilidades de Casa Nobiliaria", "CerconeAddon/Assets/Grimoire/Casa-Nobiliaria.dds"},
    {"Herrería", "CerconeAddon/Assets/Grimoire/Herreria.dds"},
    {"Ingeniería Dwemer", "CerconeAddon/Assets/Grimoire/Ing-Dwemer.dds"},
    {"Sastrería", "CerconeAddon/Assets/Grimoire/Sastreria.dds"},
    {"Alquimia", "CerconeAddon/Assets/Grimoire/Alquimia.dds"},
    {"Carpintería", "CerconeAddon/Assets/Grimoire/Carpinteria.dds"},
}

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

    for _, nombre in ipairs({ "Grimorio", "GrimorioIndice", "Codex" }) do
        local ventana = GetControl(nombre)
        if ventana then
            ventana:SetScale(escala)
        end
    end
end

-- Texto de cada cinta inferior del libro y su tamaño de letra.
-- Solo mayúsculas sin acentos: cada letra ocupa un byte.
local CINTAS = {
    CintaIndice   = { texto = "INDICE",   tamLetra = 20 },
    CintaMisiones = { texto = "MISIONES", tamLetra = 16 },
}
-- Las cintas están dibujadas en las dos ventanas del libro (la página y el índice);
-- (y en la ventana del Codex); en el XML cada zona se llama prefijo + nombre de la cinta, p. ej. "Indice_CintaMisiones"
local VENTANAS_CON_CINTAS = { "Grimorio_", "Indice_", "Codex_" }
-- Las cintas usan la letra romana de ESO (tipo Trajan), parecida a la del diseño; el resto del libro, Chiller
local FUENTE_CINTAS = "$(STONE_TABLET_FONT)"

-- Crea (la primera vez) una etiqueta por letra y las reparte a lo alto de la zona,
-- así la distancia entre letras es exacta y no depende del interlineado de la fuente
local function EscribirCintas()
    for _, prefijo in ipairs(VENTANAS_CON_CINTAS) do
        for nombreCinta, cinta in pairs(CINTAS) do
            local nombreZona = prefijo .. nombreCinta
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
local TAM_DESCRIPCION = 26
local TAM_VALORES = 23
-- Espacio libre debajo de cada descripción y de cada bloque de valores
local ESPACIO_DESCRIPCION = 12
local ESPACIO_VALORES = 18

-- Estima la altura que ocupará un texto que se parte en líneas automáticamente.
-- En Chiller cada carácter mide ~0.30 veces el tamaño de letra (medido en el .ttf) y cada línea ~1.2 veces.
local ANCHO_LETRA = 0.30
local ALTO_LINEA = 1.2
local function EstimarAlturaTexto(texto, ancho, tamLetra)
    local caracteresPorLinea = math.max(1, math.floor(ancho / (tamLetra * ANCHO_LETRA)))
    local lineas = 0
    for linea in (texto .. "\n"):gmatch("(.-)\n") do
        lineas = lineas + math.max(1, math.ceil(#linea / caracteresPorLinea))
    end
    return lineas * tamLetra * ALTO_LINEA
end

-- Botón "Usar" junto al nombre de cada habilidad
local BOTON_USAR_TEXTURA = "CerconeAddon/Assets/Grimoire/Boton-Usar.dds"
local BOTON_USAR_ANCHO = 80  -- la imagen es 120x60, se mantiene la proporción 2:1
local BOTON_USAR_ALTO = 40
local BOTON_USAR_MARGEN = 4  -- separación entre el botón y el texto, a cada lado
local LARGO_MAX_CHAT = 350   -- ESO no deja escribir mensajes más largos
local FUENTE_DESCRIPCION = FUENTE_ADDON .. "|" .. TAM_DESCRIPCION
-- Ancho de las etiquetas de descripción y valores (Dimensions x="415" en Grimorio.xml)
local ANCHO_TEXTO_PAGINA = 415

-- Habilidad que hay en cada casilla de la página (1 a 6), para saber qué escribir al pulsar "Usar"
ValkAddon.habilidadesEnPagina = {}

-- Nombre de la habilidad: lo que va antes de los primeros dos puntos ("Empalamiento: ...")
local function NombreHabilidad(descripcion)
    local nombre = (descripcion or ""):match("^%s*([^:\n]+):")
    return nombre
end

-- Etiqueta invisible que se usa solo para medir cuánto ocupa un texto con la letra de la descripción
local function AnchoTexto(texto)
    local medidor = GetControl("GrimorioMedidorTexto")
    if not medidor then
        medidor = WINDOW_MANAGER:CreateControl("GrimorioMedidorTexto", GetControl("Grimorio"), CT_LABEL)
        -- Transparente en vez de oculta: así ESO sí calcula el ancho del texto
        medidor:SetAlpha(0)
        medidor:SetFont(FUENTE_DESCRIPCION)
    end
    medidor:SetText(texto)
    return medidor:GetTextWidth()
end

-- Crea el botón de la casilla i la primera vez; las siguientes lo reutiliza
local function BotonUsar(i)
    local nombre = "GrimorioUsar" .. i
    local boton = GetControl(nombre)
    if not boton then
        boton = WINDOW_MANAGER:CreateControl(nombre, GetControl("Grimorio"), CT_BUTTON)
        boton:SetDimensions(BOTON_USAR_ANCHO, BOTON_USAR_ALTO)
        boton:SetNormalTexture(BOTON_USAR_TEXTURA)
        boton:SetPressedTexture(BOTON_USAR_TEXTURA)
        boton:SetMouseOverTexture(BOTON_USAR_TEXTURA)
        -- Al pasar el ratón se aclara un poco, para que se note que es un botón
        boton:SetHandler("OnMouseEnter", function(self) self:SetAlpha(0.75) end)
        boton:SetHandler("OnMouseExit", function(self) self:SetAlpha(1) end)
        boton:SetHandler("OnClicked", function() ValkAddon.UsarHabilidad(i) end)
        ValkAddon.CursorDeMano(boton)
    end
    return boton
end

-- Blasón de la casa debajo de su especialización (solo en "Habilidades de Casa Nobiliaria").
-- Se dibuja en la parte de abajo de la página donde está la especialización:
-- casilla 1 = página izquierda, casilla 4 = página derecha
local CATEGORIA_CASAS = "Habilidades de Casa Nobiliaria"
local BLASONES = {
    ["Especialización Cercone"] = "CerconeAddon/Assets/Grimoire/Blasones/Blazon-Completo-Cercone.dds",
    ["Especialización Indomitus"] = "CerconeAddon/Assets/Grimoire/Blasones/Blazon-Completo-Indomitus.dds",
    ["Especialización Trevelyan"] = "CerconeAddon/Assets/Grimoire/Blasones/Blazon-Completo-Trevelyan.dds",
    ["Especialización Vathorian"] = "CerconeAddon/Assets/Grimoire/Blasones/Blazon-Completo-Vathorian.dds",
}
local BLASON_TAM = 340                          -- la imagen es 1500x1500 (cuadrada)
local BLASON_CENTRO_X = { [1] = 418, [4] = 927 } -- centro de cada página sobre el libro (1346x1242)
local BLASON_CENTRO_Y = 610

-- Crea el blasón de la casilla 1 o 4 la primera vez; las siguientes lo reutiliza
local function Blason(i)
    local nombre = "GrimorioBlason" .. i
    local blason = GetControl(nombre)
    if not blason then
        blason = WINDOW_MANAGER:CreateControl(nombre, GetControl("Grimorio"), CT_TEXTURE)
        blason:SetDimensions(BLASON_TAM, BLASON_TAM)
        blason:SetAnchor(CENTER, GetControl("Grimorio"), TOPLEFT, BLASON_CENTRO_X[i], BLASON_CENTRO_Y)
        blason:SetHidden(true)
    end
    return blason
end

-- Deja escrita en el chat de grupo la mecánica de la habilidad, terminando en [OBJETIVO: ---].
-- Un addon no puede enviar mensajes por sí solo: el jugador cambia [OBJETIVO: ---] y pulsa Enter.
function ValkAddon.UsarHabilidad(i)
    local item = ValkAddon.habilidadesEnPagina[i]
    if not item then return end

    local nombre = NombreHabilidad(item.Descripcion) or ""
    local valores = (item.Valores or ""):gsub("%s*\n%s*", " ")
    local final = " [OBJETIVO: ---]"

    -- Si no cabe en el chat, se recorta la mecánica (nunca el nombre ni [OBJETIVO: ---])
    local espacio = LARGO_MAX_CHAT - #nombre - 2 - #final
    if #valores > espacio then
        local corte = espacio - 3
        -- No partir una letra con acento (en UTF-8 ocupa 2 bytes; los bytes 128-191 son su continuación)
        while corte > 0 and valores:byte(corte + 1) and valores:byte(corte + 1) >= 128 and valores:byte(corte + 1) < 192 do
            corte = corte - 1
        end
        valores = valores:sub(1, corte) .. "..."
    end

    CHAT_SYSTEM:StartTextEntry(nombre .. ": " .. valores .. final, CHAT_CHANNEL_PARTY)
end

-- Categorías de la hoja que son profesiones: no van en el Grimorio, sino en el Recetario de profesiones,
-- y sus recetas no llevan botón "Usar"
local PROFESIONES = {
    ["Alquimia"] = true,
    ["Carpintería"] = true,
    ["Herrería"] = true,
    ["Ingeniería Dwemer"] = true,
    ["Sastrería"] = true,
}

function ValkAddon.AssignText(item, i)
    -- Controles
    local subtitleControl = GetControl("GrimorioNombreRama" .. i)
    local descriptionControl = GetControl("GrimorioDescripcion" .. i)
    local valuesControl = GetControl("GrimorioValores" .. i)

    -- Formateamos el texto de la descripción con color
    local description = ValkAddon.FormatDescriptionMultiline(item.Descripcion)
    local textoParaAltura = item.Descripcion or ""

    -- Botón "Usar": solo si la habilidad tiene nombre ("Nombre: ...") y mecánica, y no es una receta
    local nombreHabilidad = NombreHabilidad(item.Descripcion)
    local boton = BotonUsar(i)
    if nombreHabilidad and (item.Valores or "") ~= "" and not PROFESIONES[item.Nombre] then
        -- Hueco de espacios después de "Nombre:" donde se coloca el botón
        local anchoEspacio = math.max(1, AnchoTexto("a a") - AnchoTexto("aa"))
        local espacios = string.rep(" ", math.ceil((BOTON_USAR_ANCHO + BOTON_USAR_MARGEN * 2) / anchoEspacio))
        description = description:gsub("|r", "|r" .. espacios, 1)
        textoParaAltura = textoParaAltura .. espacios

        boton:ClearAnchors()
        boton:SetAnchor(TOPLEFT, descriptionControl, TOPLEFT,
            AnchoTexto(nombreHabilidad .. ":") + BOTON_USAR_MARGEN,
            -- Centrado verticalmente con la primera línea, aunque el botón sea más alto que ella
            (TAM_DESCRIPCION * ALTO_LINEA - BOTON_USAR_ALTO) / 2)
        boton:SetHidden(false)
        ValkAddon.habilidadesEnPagina[i] = item
    else
        boton:SetHidden(true)
        ValkAddon.habilidadesEnPagina[i] = nil
    end

    -- La altura de cada bloque depende del largo de su texto, así el siguiente bloque empieza justo debajo
    -- Ancho fijo del XML: GetWidth() devuelve el ancho ya escalado al tamaño de la pantalla, y
    -- volver a fijarlo con SetDimensions encogía la etiqueta en cada consulta (cabían menos palabras)
    local descXmlWidth = ANCHO_TEXTO_PAGINA
    local valXmlWidth = ANCHO_TEXTO_PAGINA

    descriptionControl:SetDimensions(descXmlWidth,
        EstimarAlturaTexto(textoParaAltura, descXmlWidth, TAM_DESCRIPCION) + ESPACIO_DESCRIPCION)
    valuesControl:SetDimensions(valXmlWidth,
        EstimarAlturaTexto(item.Valores or "", valXmlWidth, TAM_VALORES) + ESPACIO_VALORES)

    -- Asignamos el texto a los controles
    if i == 1 or i == 4 then
        subtitleControl:SetText(item.NombreRama or "")
        local textura = item.Nombre == CATEGORIA_CASAS and BLASONES[item.NombreRama]
        if textura then
            local blason = Blason(i)
            blason:SetTexture(textura)
            blason:SetHidden(false)
        end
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
        -- Los botones "Usar" de la página anterior se ocultan; AssignText vuelve a mostrar los que toquen
        local boton = GetControl("GrimorioUsar" .. j)
        if boton then boton:SetHidden(true) end
        ValkAddon.habilidadesEnPagina[j] = nil
    end
    -- Los blasones de la página anterior también se ocultan; AssignText muestra el que toque
    for _, j in ipairs({ 1, 4 }) do
        local blason = GetControl("GrimorioBlason" .. j)
        if blason then blason:SetHidden(true) end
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

-- Coloca el índice exactamente donde está otra ventana del libro (páginas del Grimorio o del Codex)
-- y guarda esa posición, para que al volver al índice el libro no salte de sitio
function ValkAddon.MoverIndiceA(ventana)
    local grimIndex = GetControl("GrimorioIndice")
    grimIndex:ClearAnchors()
    grimIndex:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, ventana:GetLeft(), ventana:GetTop())
    ValkAddon.vars.windows["GrimorioIndice"] = { left = ventana:GetLeft(), top = ventana:GetTop() }
end

function ValkAddon.BackToIndex()
    local grimoire = GetControl("Grimorio")
    local grimIndex = GetControl("GrimorioIndice")

    ValkAddon.MoverIndiceA(grimoire)

    grimoire:SetHidden(true)
    grimIndex:SetHidden(false)
    -- Se vuelve al índice del que se vino: el del Recetario o el del Grimorio
    if ValkAddon.indiceActual == "recetario" then
        ValkAddon.MostrarIndiceRecetario()
    else
        ValkAddon.MostrarIndiceGrimorio()
    end
end

-- Cinta MISIONES: cierra el grimorio (índice o página de un tema) y abre el tablón
function ValkAddon.IrAlTablon()
    local grimoire = GetControl("Grimorio")
    local grimIndex = GetControl("GrimorioIndice")
    local codex = GetControl("Codex")

    -- Si estaba en una página (del Grimorio o del Codex), el índice se reabrirá donde quedó
    if not grimoire:IsHidden() then
        ValkAddon.MoverIndiceA(grimoire)
    elseif codex and not codex:IsHidden() then
        ValkAddon.MoverIndiceA(codex)
    end

    grimoire:SetHidden(true)
    grimIndex:SetHidden(true)
    if codex then codex:SetHidden(true) end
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

-- ================= Índices del Codex =================
-- El libro (Codex) tiene dos índices que se dibujan en la misma ventana "GrimorioIndice":
--   * el índice del Codex: sus secciones (solo "Grimorio" tiene contenido por ahora)
--   * el índice del Grimorio: las categorías de habilidades, que abren sus páginas
--   * el índice del Recetario: las profesiones, que abren sus páginas igual que el Grimorio

-- (PROFESIONES está más arriba, antes de AssignText, que también la usa)

-- Medidas de las filas del índice (sobre la página izquierda del libro, ver GrimorioIndice.xml)
local FILA_X = 230          -- donde empieza el nombre
local FILA_Y = 240          -- altura de la primera fila
local FILA_SEPARACION = 46  -- distancia entre filas
local FILA_ANCHO = 340      -- ancho del nombre
local PAGINA_X = 575        -- donde empieza el número de página
local PAGINA_ANCHO = 50
local FUENTE_FILAS = FUENTE_ADDON .. "|32"

-- Categorías de la hoja en su orden, con las páginas que ocupa cada una.
-- Sin parámetro: las del Grimorio; con profesiones = true: las del Recetario
local function CategoriasGrimorio(profesiones)
    local categorias = {}
    local vistas = {}
    for _, item in ipairs(ValkGrimoireData or {}) do
        local nombre = item.Nombre
        if nombre and not vistas[nombre] and (PROFESIONES[nombre] == true) == (profesiones == true) then
            vistas[nombre] = true
            table.insert(categorias, { nombre = nombre, paginas = CalculatePagesPerTitle(nombre) })
        end
    end
    return categorias
end

-- Escribe un índice: el título y una fila por entrada ({ texto, pagina, alPulsar }).
-- Las filas se crean la primera vez y se reutilizan; las que sobran se ocultan.
local function EscribirIndice(titulo, entradas)
    local ventana = GetControl("GrimorioIndice")
    local libro = GetControl("LibroIndice")
    GetControl("Indice_Titulo"):SetText(titulo)

    local i = 1
    while true do
        local fila = GetControl("Indice_Fila" .. i)
        local pagina = GetControl("Indice_FilaPagina" .. i)
        local entrada = entradas[i]
        if not entrada and not fila then break end

        if not fila then
            fila = WINDOW_MANAGER:CreateControl("Indice_Fila" .. i, ventana, CT_LABEL)
            fila:SetFont(FUENTE_FILAS)
            fila:SetDimensions(FILA_ANCHO, FILA_SEPARACION)
            fila:SetAnchor(TOPLEFT, libro, TOPLEFT, FILA_X, FILA_Y + (i - 1) * FILA_SEPARACION)

            pagina = WINDOW_MANAGER:CreateControl("Indice_FilaPagina" .. i, ventana, CT_LABEL)
            pagina:SetFont(FUENTE_FILAS)
            pagina:SetDimensions(PAGINA_ANCHO, FILA_SEPARACION)
            pagina:SetHorizontalAlignment(TEXT_ALIGN_RIGHT)
            pagina:SetAnchor(TOPLEFT, libro, TOPLEFT, PAGINA_X, FILA_Y + (i - 1) * FILA_SEPARACION)
            pagina:SetColor(0, 0, 0, 1)
        end

        if entrada then
            fila:SetText(entrada.texto)
            pagina:SetText(entrada.pagina or "")
            fila:SetColor(0, 0, 0, 1)
            ValkAddon.AddHoverEffect(fila:GetName(), TextColor.Normal, TextColor.Hover, entrada.alPulsar)
        end
        fila:SetHidden(entrada == nil)
        pagina:SetHidden(entrada == nil)
        i = i + 1
    end
end

-- Escribe el índice de unas categorías (Grimorio o Recetario): cada fila abre sus páginas.
-- El número es la página en la que termina cada categoría, contando desde el principio de ese índice.
local function MostrarIndiceCategorias(id, titulo, profesiones)
    local entradas = {}
    local acumuladas = 0
    for _, categoria in ipairs(CategoriasGrimorio(profesiones)) do
        acumuladas = acumuladas + categoria.paginas
        local nombre = categoria.nombre
        table.insert(entradas, {
            texto = nombre,
            pagina = acumuladas,
            alPulsar = function()
                ValkAddon.ShowGrimorioPage(nombre, { 0, 1 })
                GetControl("GrimorioIndice"):SetHidden(true)
            end,
        })
    end
    ValkAddon.indiceActual = id
    EscribirIndice(titulo, entradas)
end

-- Índice del Grimorio: las habilidades de combate
function ValkAddon.MostrarIndiceGrimorio()
    MostrarIndiceCategorias("grimorio", "Grimorio")
end

-- Índice del Recetario: las profesiones (Herrería, Alquimia...)
function ValkAddon.MostrarIndiceRecetario()
    MostrarIndiceCategorias("recetario", "Recetarios de Profesión", true)
end

-- Índice del Codex: sus secciones. El número es la página donde empieza cada una.
-- Las secciones que aún no tienen contenido ocupan 2 páginas y no se pueden pulsar.
function ValkAddon.MostrarIndiceCodex()
    local paginasGrimorio = 0
    for _, categoria in ipairs(CategoriasGrimorio()) do
        paginasGrimorio = paginasGrimorio + categoria.paginas
    end
    local paginasRecetario = 0
    for _, categoria in ipairs(CategoriasGrimorio(true)) do
        paginasRecetario = paginasRecetario + categoria.paginas
    end

    -- Las que tienen alPulsar ya tienen contenido (Información, Características e Inventario están en CodexFunctions.lua;
    -- Grimorio y Recetario abren su propio índice)
    local secciones = {
        { texto = "Información de Personaje", paginas = 2, alPulsar = function() ValkAddon.AbrirSeccionCodex("info") end },
        { texto = "Características", paginas = 2, alPulsar = function() ValkAddon.AbrirSeccionCodex("caracteristicas") end },
        { texto = "Inventario y Recursos", paginas = 2, alPulsar = function() ValkAddon.AbrirSeccionCodex("inventario") end },
        { texto = "Territorios", paginas = 2 },
        { texto = "Mapa", paginas = 2 },
        { texto = "Hueste de la Casa Nobiliaria", paginas = 2 },
        { texto = "Grimorio", paginas = paginasGrimorio, alPulsar = ValkAddon.MostrarIndiceGrimorio },
        { texto = "Recetario de profesiones", paginas = paginasRecetario, alPulsar = ValkAddon.MostrarIndiceRecetario },
    }

    local pagina = 2
    for _, seccion in ipairs(secciones) do
        seccion.pagina = pagina
        pagina = pagina + seccion.paginas
    end

    ValkAddon.indiceActual = "codex"
    EscribirIndice("Índice", secciones)
end

-- Cinta INDICE de la ventana del índice: desde el índice del Grimorio vuelve al del Codex
function ValkAddon.VolverAlIndiceCodex()
    if ValkAddon.indiceActual ~= "codex" then
        PlaySound("Book_PageTurn")
        ValkAddon.MostrarIndiceCodex()
    end
end

-- Se llama al cargar el addon y al abrir el libro: escribe las cintas y muestra el índice del Codex
function ValkAddon.ShowGrimorio()
    EscribirCintas()

    if not ValkGrimoireData or #ValkGrimoireData == 0 then
        d("No hay datos para mostrar en el índice")
        return
    end

    ValkAddon.MostrarIndiceCodex()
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

-- Resalta una fila del índice al pasar el ratón y ejecuta alPulsar al hacer clic.
-- Sin alPulsar la fila queda como texto normal (sección sin contenido todavía).
function ValkAddon.AddHoverEffect(label, normalColor, hoverColor, alPulsar)
    local labelControl = GetControl(label)
    if not labelControl then
        d("|cFF0000Error:|r Control no encontrado: " .. label)
        return
    end

    labelControl:SetMouseEnabled(alPulsar ~= nil)
    if not alPulsar then
        ValkAddon.CursorDeMano(labelControl, false)
        labelControl:SetHandler("OnMouseEnter", nil)
        labelControl:SetHandler("OnMouseExit", nil)
        labelControl:SetHandler("OnMouseUp", nil)
        return
    end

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
        -- Al cambiar de índice la fila se queda bajo el ratón: se devuelve a su color normal
        local r, g, b = ParseColor(normalColor)
        labelControl:SetColor(r / 255, g / 255, b / 255, 1)
        alPulsar()
    end)

    -- Al final: los manejadores con nombre de la mano conviven con los de color de arriba
    ValkAddon.CursorDeMano(labelControl)
end
