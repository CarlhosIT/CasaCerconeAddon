-- CodexFunctions.lua
-- Secciones del Codex con contenido: Información de Personaje y Características.
-- Se dibujan en la ventana "Codex" (Codex.xml), que es el mismo libro que el Grimorio.
-- Todas las posiciones son coordenadas sobre el libro (1346x1242), igual que en Grimorio.xml.

local LibChatMessage = LibChatMessage
local chat = LibChatMessage("|cFF0020Valk Addon|r", "|cFF0020CA|r")

local FUENTE = "CerconeAddon/Assets/Fonts/Chiller.slug"
local ROJO = { 0.56, 0, 0, 1 }  -- 900000, el rojo de los títulos del índice
local NEGRO = { 0, 0, 0, 1 }
local SIN_DATO = "-"

-- Centro de cada página del pergamino y ancho de texto que cabe en ella
local PAGINA_IZQ = 418
local PAGINA_DER = 927
local ANCHO_PAGINA = 415

-- Barras de los Campos de Entrenamiento (la imagen es 56x20)
local BARRA_APRENDIDA = "CerconeAddon/Assets/Codex/Aprendido.dds"
local BARRA_SIN_APRENDER = "CerconeAddon/Assets/Codex/Sin_Aprender.dds"
local BARRA_ANCHO = 78
local BARRA_ALTO = 28
local BARRA_SEPARACION_X = 105
local BARRA_SEPARACION_Y = 32

-- Corona de cada título nobiliario: primera palabra del título (sin acentos) -> imagen
local CORONAS = {
    lord = "Lord-Lady",
    baron = "Baron-Baronesa",
    vizconde = "Vizconde-Vizcondesa",
    conde = "Conde-Condesa",
    marques = "Marques-Marquesa",
    duque = "Duque-Duquesa",
    regente = "Regente",
}
local CARPETA_CORONAS = "CerconeAddon/Assets/Codex/Coronas/"

-- ================= Ayudantes =================

-- Valor para mostrar: los huecos y errores de la hoja salen como "-"
local function Valor(valor)
    if valor == nil then return SIN_DATO end
    valor = tostring(valor)
    -- "Profesión" es el texto que trae la hoja cuando el personaje no tiene profesión
    if valor == "" or valor == "#N/A" or valor == "Profesión" then return SIN_DATO end
    return valor
end

-- Una lección cuenta como aprendida si su casilla tiene cualquier contenido (menos FALSE o 0)
local function Aprendida(valor)
    valor = tostring(valor or "")
    return valor ~= "" and valor ~= "FALSE" and valor ~= "0"
end

-- Contenedor de una sección: al ocultarlo se oculta todo lo que tiene dentro
local function Contenedor(nombre)
    local contenedor = GetControl(nombre)
    if not contenedor then
        contenedor = WINDOW_MANAGER:CreateControl(nombre, GetControl("Codex"), CT_CONTROL)
        contenedor:SetAnchorFill(GetControl("Codex_Libro"))
    end
    return contenedor
end

-- Etiqueta de texto (se crea la primera vez y se reutiliza).
-- Centrada en (x, y); con alinearIzquierda, su borde izquierdo queda en x.
local function Texto(contenedor, nombre, x, y, tamLetra, color, ancho, alinearIzquierda)
    local etiqueta = GetControl(nombre)
    if not etiqueta then
        etiqueta = WINDOW_MANAGER:CreateControl(nombre, contenedor, CT_LABEL)
        etiqueta:SetFont(FUENTE .. "|" .. tamLetra)
        etiqueta:SetColor(unpack(color))
        etiqueta:SetDimensions(ancho or ANCHO_PAGINA, tamLetra * 1.4)
        etiqueta:SetVerticalAlignment(TEXT_ALIGN_CENTER)
        if alinearIzquierda then
            etiqueta:SetHorizontalAlignment(TEXT_ALIGN_LEFT)
            etiqueta:SetAnchor(LEFT, GetControl("Codex_Libro"), TOPLEFT, x, y)
        else
            etiqueta:SetHorizontalAlignment(TEXT_ALIGN_CENTER)
            etiqueta:SetAnchor(CENTER, GetControl("Codex_Libro"), TOPLEFT, x, y)
        end
    end
    return etiqueta
end

-- Imagen centrada en (x, y)
local function Imagen(contenedor, nombre, x, y, ancho, alto)
    local imagen = GetControl(nombre)
    if not imagen then
        imagen = WINDOW_MANAGER:CreateControl(nombre, contenedor, CT_TEXTURE)
        imagen:SetDimensions(ancho, alto)
        imagen:SetAnchor(CENTER, GetControl("Codex_Libro"), TOPLEFT, x, y)
    end
    return imagen
end

-- Cuadrícula de barras de lecciones centrada en x, con la primera fila en y.
-- Cada columna es una rama y cada fila una lección: la casilla de la hoja de la
-- columna c y fila f es la (c - 1) * filas + f, en el mismo orden que el ROSTER (1, 2, 3, 1, 2, 3...).
local function Barras(contenedor, prefijo, x, y, casillas, columnas, filas)
    for c = 1, columnas do
        for f = 1, filas do
            local i = (c - 1) * filas + f
            local barra = Imagen(contenedor, prefijo .. i,
                x + (c - (columnas + 1) / 2) * BARRA_SEPARACION_X,
                y + (f - 1) * BARRA_SEPARACION_Y,
                BARRA_ANCHO, BARRA_ALTO)
            barra:SetTexture(Aprendida(casillas and casillas[i]) and BARRA_APRENDIDA or BARRA_SIN_APRENDER)
        end
    end
end

-- Corona del título nobiliario ("Conde/Condesa" -> Conde-Condesa.dds); nil si no tiene título
local function Corona(titulo)
    local primera = (titulo or ""):lower():gsub("ó", "o"):gsub("é", "e"):match("^%a+")
    local archivo = primera and CORONAS[primera]
    return archivo and (CARPETA_CORONAS .. archivo .. ".dds")
end

-- Datos de la Casa Nobiliaria (pestaña "Casas Nobiliarias", cuando el cliente la genere)
local function DatosCasa(nombreCasa)
    for _, casa in ipairs(ValkCasasData or {}) do
        if casa.Nombre == nombreCasa then
            return casa
        end
    end
    return {}
end

-- Personaje del jugador conectado, buscado igual que en la ficha
local function PersonajeDelJugador()
    -- SearchpjByName no devuelve nada si no lo encuentra (y tonumber() sin valor da error)
    local indice = tonumber(ValkAddon.SearchpjByName(GetUnitName("player")) or "")
    return indice and ValkPjData[indice]
end

-- ================= Secciones =================

-- Información de Personaje: datos a la izquierda, Casa Nobiliaria a la derecha
local function DibujarInformacion(pj)
    local p = "Codex_Info"
    local c = Contenedor(p)
    local datos = pj.DataGeneral or {}
    local casa = DatosCasa(datos.NombreCasaNobiliaria)

    -- Página izquierda
    Texto(c, p .. "Nombre", PAGINA_IZQ, 215, 52, ROJO):SetText(Valor(pj.Personaje))
    Texto(c, p .. "TituloDatos", PAGINA_IZQ, 320, 44, ROJO):SetText("Datos")
    local filas = {
        { "Raza", datos.Raza },
        { "Nacimiento", datos.Nacimiento },
        { "Condición", datos.Condicion },
        { "Convertido", datos.FechaConvercion },
        { "Sire", datos.Sire },
        { "Rango", datos.Rango },
        { "Profesión", datos.Profesion },
    }
    for i, fila in ipairs(filas) do
        Texto(c, p .. "Dato" .. i, PAGINA_IZQ, 390 + (i - 1) * 46, 34, NEGRO):SetText(fila[1] .. ": " .. Valor(fila[2]))
    end

    -- Página derecha
    Texto(c, p .. "TituloCasa", PAGINA_DER, 215, 44, ROJO):SetText("Casa Nobiliaria")
    local corona = Imagen(c, p .. "Corona", PAGINA_DER, 325, 200, 130)
    local archivoCorona = Corona(datos.TituloNobiliario)
    corona:SetHidden(archivoCorona == nil)
    if archivoCorona then corona:SetTexture(archivoCorona) end

    local filasCasa = {
        { "Casa Nobiliaria", datos.NombreCasaNobiliaria },
        { "Título", datos.TituloNobiliario },
        { "Enfoque de la Casa", datos.EspecializacionCasaNobiliaria },
        { "Fundación", casa.Fundacion },
        { "Hueste", casa.Hueste },
        { "Mantenimiento Territorios", casa.MantenimientoTerritorios },
        { "Mantenimiento Hueste", casa.MantenimientoHueste },
        { "Mantenimiento Guarnición", casa.MantenimientoGuarnicion },
    }
    for i, fila in ipairs(filasCasa) do
        Texto(c, p .. "Casa" .. i, PAGINA_DER, 425 + (i - 1) * 40, 34, NEGRO):SetText(fila[1] .. ": " .. Valor(fila[2]))
    end
end

-- Características: estadísticas y atributos a la izquierda, Campos de Entrenamiento a la derecha
local function DibujarCaracteristicas(pj)
    local p = "Codex_Caract"
    local c = Contenedor(p)
    local datos = pj.DataGeneral or {}
    local atributos = pj.HabilidadesNOCombatientes or {}
    local combate = pj.HabilidadesCombatientes or {}

    -- Página izquierda: estadísticas en dos columnas
    Texto(c, p .. "Titulo", PAGINA_IZQ, 215, 52, ROJO):SetText("Características")
    Texto(c, p .. "HP", 230, 285, 34, NEGRO, 180, true):SetText("HP: " .. Valor(pj.HP))
    Texto(c, p .. "Def", 230, 329, 34, NEGRO, 180, true):SetText("Def: " .. Valor(pj.Defensa))
    Texto(c, p .. "Magicka", 230, 373, 34, NEGRO, 180, true):SetText("Magicka: " .. Valor(pj.Magicka))
    Texto(c, p .. "Arma", 405, 285, 32, NEGRO, 230, true):SetText("Arma: " .. Valor(datos.Arma))
    Texto(c, p .. "Armadura", 405, 329, 32, NEGRO, 230, true):SetText("Armadura: " .. Valor(datos.Armadura))

    -- Atributos: cuatro por columna y "Inutilizar Mecanismo" centrado debajo
    Texto(c, p .. "TituloAtributos", PAGINA_IZQ, 460, 44, ROJO):SetText("Atributos")
    local columnas = {
        { x = 215, { "Exploración", atributos.Exploracion }, { "Investigación", atributos.Investigacion },
                   { "Sigilo", atributos.Sigilo }, { "Persuasión", atributos.Persuacion } },
        { x = 425, { "Intimidación", atributos.Intimidacion }, { "Voluntad", atributos.Voluntad },
                   { "Percepción", atributos.Percepcion }, { "Fuerza", atributos.Fuerza } },
    }
    for col, columna in ipairs(columnas) do
        for i, atributo in ipairs(columna) do
            Texto(c, p .. "Atributo" .. col .. "_" .. i, columna.x, 520 + (i - 1) * 44, 32, NEGRO, 210, true)
                :SetText(atributo[1] .. ": +" .. Valor(atributo[2]))
        end
    end
    Texto(c, p .. "Inutilizar", PAGINA_IZQ, 705, 32, NEGRO)
        :SetText("Inutilizar Mecanismo: +" .. Valor(atributos.InutilizarM))

    -- Página derecha: Campos de Entrenamiento
    Texto(c, p .. "TituloCampos", PAGINA_DER, 215, 44, ROJO):SetText("Campos de Entrenamiento")

    Texto(c, p .. "Clase", PAGINA_DER, 278, 32, NEGRO):SetText(Valor(datos.Clase) .. ":")
    Barras(c, p .. "BarraClase", PAGINA_DER, 315, combate.LeccionesClase, 3, 3)

    Texto(c, p .. "Arte", PAGINA_DER, 425, 32, NEGRO):SetText("Arte de la Guerra:")
    Barras(c, p .. "BarraArte", PAGINA_DER, 462, combate.ArteDeGuerra, 3, 3)

    -- Una sola casilla: la de "Especialización de Casa Nobiliaria" del ROSTER (EspCasaNob)
    Texto(c, p .. "EspCasa", PAGINA_DER, 570, 32, NEGRO):SetText("Especialización de Casa Nobiliaria:")
    Barras(c, p .. "BarraEspCasa", PAGINA_DER, 607, combate.EspCasaNob, 1, 1)

    Texto(c, p .. "Linaje", PAGINA_DER, 650, 32, NEGRO):SetText("Linaje Valkadian:")
    Barras(c, p .. "BarraLinaje", PAGINA_DER, 687, combate.Linaje, 3, 1)
end

-- Líneas que caben en la página del inventario; si hay más, la última dice "..."
local MAX_LINEAS_INVENTARIO = 9

-- El inventario es un solo texto en la hoja: cada objeto va en su línea,
-- separado por saltos de línea, comas o punto y coma ("5 Pociones, 25 Flechas")
local function LineasInventario(texto)
    local lineas = {}
    for parte in tostring(texto or ""):gsub("\r", ""):gmatch("[^\n,;]+") do
        parte = parte:match("^%s*(.-)%s*$")
        if parte ~= "" then
            table.insert(lineas, parte)
        end
    end
    return lineas
end

-- Recursos: una celda vacía o que aún no existe (Resina, Carbón) se ve como 0, igual que las demás
local function ValorRecurso(v)
    local valor = Valor(v)
    if valor == SIN_DATO then return "0" end
    return valor
end

-- Inventario y Recursos: objetos y Valkens a la izquierda, recursos en dos columnas a la derecha
local function DibujarInventario(pj)
    local p = "Codex_Inv"
    local c = Contenedor(p)

    -- Página izquierda
    Texto(c, p .. "Titulo", PAGINA_IZQ, 215, 52, ROJO):SetText("Inventario")
    local lineas = LineasInventario(pj.Inventario)
    if #lineas == 0 then
        lineas = { "Vacío" }
    elseif #lineas > MAX_LINEAS_INVENTARIO then
        lineas[MAX_LINEAS_INVENTARIO] = "..."
    end
    for i = 1, MAX_LINEAS_INVENTARIO do
        Texto(c, p .. "Objeto" .. i, 250, 300 + (i - 1) * 44, 34, NEGRO, 360, true):SetText(lineas[i] or "")
    end
    Texto(c, p .. "Valkens", PAGINA_IZQ, 705, 44, ROJO):SetText("Valkens: " .. Valor((pj.Valkens or {}).Total))

    -- Página derecha: Resina y Carbón aún no están en la hoja (salen 0)
    local recursos = pj.Recursos or {}
    Texto(c, p .. "TituloRecursos", PAGINA_DER, 215, 52, ROJO):SetText("Recursos")
    local columnas = {
        { x = 755, { "Madera", recursos.Madera }, { "Resina", recursos.Resina }, { "Minerales", recursos.Minerales },
                   { "Carbón", recursos.Carbon }, { "Telas", recursos.Telas }, { "Pieles", recursos.Pieles } },
        { x = 955, { "Gemas", recursos.Gemas }, { "Chatarra", recursos.Chatarra }, { "Solventes", recursos.Solventes },
                   { "Plantas", recursos.Plantas }, { "Alimentos", recursos.Alimentos }, { "Bebidas", recursos.Bebidas } },
    }
    for col, columna in ipairs(columnas) do
        for i, recurso in ipairs(columna) do
            Texto(c, p .. "Recurso" .. col .. "_" .. i, columna.x, 330 + (i - 1) * 46, 34, NEGRO, 190, true)
                :SetText(recurso[1] .. " " .. ValorRecurso(recurso[2]))
        end
    end
end

-- ================= Navegación =================

-- Secciones con contenido, en el orden del Codex (las flechas pasan de una a otra)
local SECCIONES = {
    { id = "info", contenedor = "Codex_Info", dibujar = DibujarInformacion },
    { id = "caracteristicas", contenedor = "Codex_Caract", dibujar = DibujarCaracteristicas },
    { id = "inventario", contenedor = "Codex_Inv", dibujar = DibujarInventario },
}

-- Personaje que se está viendo: nil es el del jugador; /pjinfo Nombre pone otro.
-- Se recuerda mientras el libro siga abierto (índice, Grimorio o Codex) y se olvida
-- al cerrarlo del todo
local pjMostrado = nil

-- Abre una sección del Codex. Sin otroPj sigue con el personaje que se estaba viendo
-- (el de /pjinfo Nombre o, si no hay ninguno, el tuyo)
function ValkAddon.AbrirSeccionCodex(id, otroPj)
    if otroPj then pjMostrado = otroPj end
    local pj = pjMostrado or PersonajeDelJugador()
    if not pj then
        chat:Print("No se encontró tu personaje en los datos del Codex")
        return
    end

    for _, seccion in ipairs(SECCIONES) do
        if seccion.id == id then
            seccion.dibujar(pj)
        end
    end
    for _, seccion in ipairs(SECCIONES) do
        local contenedor = GetControl(seccion.contenedor)
        if contenedor then contenedor:SetHidden(seccion.id ~= id) end
    end

    -- La primera vez se coloca exactamente donde estaba el índice
    local codex = GetControl("Codex")
    local indice = GetControl("GrimorioIndice")
    if codex:IsHidden() then
        codex:ClearAnchors()
        codex:SetAnchor(TOPLEFT, GuiRoot, TOPLEFT, indice:GetLeft(), indice:GetTop())
    end
    indice:SetHidden(true)
    codex:SetHidden(false)
    PlaySound("Book_PageTurn")
    ValkAddon.seccionCodex = id
end

-- Flechas: -1 sección anterior, 1 siguiente (en los extremos no hace nada)
function ValkAddon.NavegarCodex(direccion)
    for i, seccion in ipairs(SECCIONES) do
        if seccion.id == ValkAddon.seccionCodex then
            local destino = SECCIONES[i + direccion]
            if destino then ValkAddon.AbrirSeccionCodex(destino.id) end
            return
        end
    end
end

-- Cinta INDICE: vuelve al índice del Codex, en el mismo sitio donde está el libro
function ValkAddon.VolverDelCodexAlIndice()
    local codex = GetControl("Codex")
    ValkAddon.MoverIndiceA(codex)
    codex:SetHidden(true)
    GetControl("GrimorioIndice"):SetHidden(false)
    PlaySound("Book_PageTurn")
    ValkAddon.MostrarIndiceCodex()
end

-- Cierra el Codex abierto en una sección; el índice se queda donde estaba el libro
function ValkAddon.CerrarCodex()
    local codex = GetControl("Codex")
    if codex:IsHidden() then return end
    ValkAddon.MoverIndiceA(codex)
    codex:SetHidden(true)
    PlaySound("BOOK_CLOSE")
    SetGameCameraUIMode(false)
end

-- /pjinfo y el atajo de la ficha: abren el Codex en "Información de Personaje".
--   /pjinfo Nombre -> la ficha de ese personaje (desde ahí las flechas siguen con él)
--   /pjinfo solo o el atajo -> abre o cierra tu propia ficha
function ValkAddon.VerPersonajeEnCodex(nombre)
    local pj = nil
    if nombre and nombre ~= "" then
        local indice = tonumber(ValkAddon.SearchpjByName(nombre) or "")
        if not indice then return end -- SearchpjByName ya avisa por el chat
        pj = ValkPjData[indice]
    elseif not GetControl("Codex"):IsHidden() then
        return ValkAddon.CerrarCodex()
    else
        pjMostrado = nil -- /pjinfo solo o el atajo: vuelve a tu propia ficha
    end

    -- Si el libro estaba abierto en el índice o en el Grimorio, se cambia a la ficha en el mismo sitio
    local grimorio = GetControl("Grimorio")
    if not grimorio:IsHidden() then
        ValkAddon.MoverIndiceA(grimorio)
        grimorio:SetHidden(true)
    end
    ValkAddon.AbrirSeccionCodex("info", pj)
    SetGameCameraUIMode(true)
end

-- Al cerrar el libro del todo (no queda abierto ni el índice, ni el Grimorio, ni el Codex)
-- se olvida el personaje de /pjinfo. Se espera un momento porque al pasar de una página
-- a otra se oculta una antes de mostrar la siguiente
local PAGINAS_LIBRO = { "GrimorioIndice", "Grimorio", "Codex" }

local function OlvidarPjSiSeCerroElLibro()
    zo_callLater(function()
        for _, nombre in ipairs(PAGINAS_LIBRO) do
            if not GetControl(nombre):IsHidden() then return end
        end
        pjMostrado = nil
    end, 1)
end

function ValkAddon.IniciarPjDelCodex()
    for _, nombre in ipairs(PAGINAS_LIBRO) do
        GetControl(nombre):SetHandler("OnHide", OlvidarPjSiSeCerroElLibro, "ValkPjMostrado")
    end
end
