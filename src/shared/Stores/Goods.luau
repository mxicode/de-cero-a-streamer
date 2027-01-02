--[[
  DE CERO A STREAMER - What the stores sell and what it does (server and client read the same numbers)
    PHONES, GEAR   Cell Connect (both sides): the first phone puts a new player EN VIVO, the others bring more people
    MENUS          Michelabs (Texas), Clamatos & Wings and the three carts of the plaza (Sinaloa): eating on stream brings people
                   for a few minutes
    GAMES          the arcade (Texas) and the two little games of the restaurants: what a score pays
    POOL           the billar (Sinaloa)
  Nothing here has alcohol, bets or prizes by chance: with them Roblox would only let people over 18 in.
]]
local rgb = Color3.fromRGB
local Goods = {}

-- crowd = how many people watch, times this
Goods.PHONES = {
	{ name = "Cel Básico", price = 300, crowd = 1, text = "Con este ya sales EN VIVO", color = rgb(90, 170, 255) },
	{ name = "Cel Pro", price = 2500, crowd = 1.15, text = "+15% de gente viéndote", color = rgb(60, 210, 130) },
	{ name = "Cel Max", price = 9000, crowd = 1.35, text = "+35% de gente viéndote", color = rgb(255, 150, 50) },
	{ name = "Cel Ultra", price = 25000, crowd = 1.6, text = "+60% de gente viéndote", color = rgb(190, 110, 255) },
}

-- three levels each. value[level] is what Streaming works with, says[level] what the store shows
Goods.GEAR_ORDER = { "aro", "mic", "estab", "bateria" }
Goods.GEAR = {
	aro = { name = "Aro de luz", icon = "💡", price = { 800, 2500, 7500 }, value = { 1.1, 1.2, 1.3 }, -- followers, times this
		text = "Te ves mejor: te sigue más gente", says = { "+10% seguidores", "+20% seguidores", "+30% seguidores" } },
	mic = { name = "Micrófono", icon = "🎤", price = { 800, 2500, 7500 }, value = { 1.15, 1.3, 1.45 }, -- donations and live bonus, times this
		text = "Te escuchan mejor: donan más", says = { "+15% donaciones", "+30% donaciones", "+45% donaciones" } },
	estab = { name = "Estabilizador", icon = "🤳", price = { 800, 2500, 7500 }, value = { 0.89, 0.93, 0.97 }, -- share of the people who stay after a crash (0.85 without)
		text = "Si chocas, se te va menos gente", says = { "Se te va el 11%, no el 15%", "Se te va solo el 7%", "Se te va solo el 3%" } },
	bateria = { name = "Batería extra", icon = "🔋", price = { 800, 2500, 7500 }, value = { 1.3, 1.1, 0.9 }, -- hype lost per second (1.5 without)
		text = "El HYPE te dura más", says = { "HYPE +15% de tiempo", "HYPE +36% de tiempo", "HYPE +67% de tiempo" } },
}

-- crowd for `seconds`; prop = what one holds in the hand (see Props in Comida)
Goods.MENUS = { -- (the same six things are written on the wall behind each counter: map edit 016, food.luau)
	michelabs = { name = "MICHELABS", color = rgb(196, 26, 30), items = {
		{ id = "clamato", name = "Clamato preparado", icon = "🍅", price = 60, crowd = 1.2, seconds = 180, prop = "vaso", color = rgb(206, 48, 30) },
		{ id = "mangonada", name = "Mangonada", icon = "🍧", price = 80, crowd = 1.3, seconds = 180, prop = "vaso", color = rgb(255, 176, 40) },
		{ id = "jamaica", name = "Agua de jamaica", icon = "🌺", price = 50, crowd = 1.15, seconds = 180, prop = "vaso", color = rgb(150, 20, 60) },
		{ id = "alitas", name = "Alitas", icon = "🍗", price = 120, crowd = 1.4, seconds = 240, prop = "plato", color = rgb(176, 78, 26) },
		{ id = "nachos", name = "Nachos", icon = "🧀", price = 100, crowd = 1.35, seconds = 240, prop = "plato", color = rgb(244, 176, 44) },
		{ id = "papas", name = "Papas con chilito", icon = "🍟", price = 70, crowd = 1.25, seconds = 240, prop = "plato", color = rgb(226, 84, 40) },
	} },
	clamatos = { name = "CLAMATOS & WINGS", color = rgb(200, 34, 28), items = {
		{ id = "clamato", name = "Clamato preparado", icon = "🍅", price = 60, crowd = 1.2, seconds = 180, prop = "vaso", color = rgb(206, 48, 30) },
		{ id = "cebada", name = "Cebada con leche", icon = "🥤", price = 80, crowd = 1.3, seconds = 180, prop = "vaso", color = rgb(232, 196, 180) },
		{ id = "limonada", name = "Limonada", icon = "🍋", price = 50, crowd = 1.15, seconds = 180, prop = "vaso", color = rgb(226, 236, 130) },
		{ id = "alitas", name = "Alitas", icon = "🍗", price = 120, crowd = 1.4, seconds = 240, prop = "plato", color = rgb(176, 78, 26) },
		{ id = "diablo", name = "Alitas del diablo", icon = "🔥", price = 160, crowd = 1.5, seconds = 240, prop = "plato", color = rgb(204, 40, 20) },
		{ id = "aguachile", name = "Aguachile", icon = "🦐", price = 140, crowd = 1.45, seconds = 240, prop = "plato", color = rgb(120, 190, 70) },
	} },
	-- the carts under the old tree of the plaza (map edit 022)
	elotes = { name = "ELOTES", color = rgb(214, 148, 20), items = {
		{ id = "elote", name = "Elote entero", icon = "🌽", price = 50, crowd = 1.15, seconds = 180, prop = "elote", color = rgb(250, 206, 70) },
		{ id = "esquites", name = "Esquites en vaso", icon = "🥣", price = 60, crowd = 1.2, seconds = 180, prop = "vaso", color = rgb(250, 222, 130) },
		{ id = "chicharron", name = "Chicharrón preparado", icon = "🥬", price = 80, crowd = 1.3, seconds = 180, prop = "plato", color = rgb(226, 150, 60) },
	} },
	raspados = { name = "RASPADOS", color = rgb(30, 130, 200), items = {
		{ id = "fresa", name = "Raspado de fresa", icon = "🍓", price = 50, crowd = 1.15, seconds = 180, prop = "vaso", color = rgb(236, 50, 70) },
		{ id = "tamarindo", name = "Tamarindo con chamoy", icon = "🍧", price = 60, crowd = 1.2, seconds = 180, prop = "vaso", color = rgb(150, 74, 30) },
		{ id = "diablito", name = "Diablito", icon = "🌶️", price = 80, crowd = 1.3, seconds = 180, prop = "vaso", color = rgb(200, 24, 24) },
	} },
	churros = { name = "CHURROS", color = rgb(186, 96, 36), items = {
		{ id = "azucar", name = "Churros con azúcar", icon = "🥨", price = 50, crowd = 1.15, seconds = 180, prop = "churros", color = rgb(206, 140, 70) },
		{ id = "cajeta", name = "Rellenos de cajeta", icon = "🍯", price = 60, crowd = 1.2, seconds = 180, prop = "churros", color = rgb(186, 104, 40) },
		{ id = "chocolate", name = "Con chocolate", icon = "🍫", price = 80, crowd = 1.3, seconds = 180, prop = "churros", color = rgb(104, 58, 32) },
	} },
}

-- pay = feria per point, most = the most one game pays, fast = more points per second than anybody can make (the server throws
-- those out), least = seconds a game lasts at the very least before it can end with points
Goods.GAMES = {
	trafico = { module = "Trafico", color = rgb(30, 110, 220), name = "TRAFICAZO", pay = 0.25, most = 120, fast = 14, least = 2 },
	tacos = { module = "Tacos", color = rgb(200, 90, 30), name = "LLUVIA DE TACOS", pay = 0.4, most = 120, fast = 26, least = 3 },
	topos = { module = "Topos", color = rgb(40, 140, 70), name = "¡PÉGALE AL TOPO!", pay = 0.25, most = 120, fast = 14, least = 20 },
	hockey = { module = "Hockey", color = rgb(20, 120, 190), name = "HOCKEY DE AIRE", pay = 0.5, most = 120, fast = 25, least = 8 },
	alitas = { module = "Alitas", color = rgb(196, 40, 24), name = "ALITAS DEL DIABLO", pay = 0.4, most = 120, fast = 14, least = 5 },
	preparado = { module = "Preparado", color = rgb(196, 26, 30), name = "PREPÁRALO TÚ", pay = 0.3, most = 120, fast = 20, least = 10 },
}
Goods.GAMES_A_DAY = 600 -- feria per day from all the games together (the billar too)

-- the billar. miss = how often the house misses, pick = it plays any of its best so many shots, plan = it tries so many out first (see
-- Pool.think); line = how far the line one aims with shows where the ball goes (studs); pay = for winning.
-- Measured with map-edits/driving-tests/pool.luau: somebody who aims well wins about 85, 65 and 45 of 100 games
Goods.POOL = {
	{ id = "facil", name = "FÁCIL", miss = 0.6, pick = 4, line = 20, pay = 40, color = rgb(40, 150, 80), text = "La línea te enseña todo el tiro" },
	{ id = "normal", name = "NORMAL", miss = 0.38, line = 2.4, pay = 80, color = rgb(204, 130, 20), text = "Línea corta y la casa ya sabe jugar" },
	{ id = "dificil", name = "DIFÍCIL", miss = 0.24, plan = 6, line = 1.1, pay = 150, color = rgb(190, 40, 40), text = "Casi sin línea. La casa piensa sus tiros" },
	{ id = "amigo", name = "CON UN AMIGO", friend = true, line = 2.4, pay = 100, color = rgb(30, 100, 200), text = "Los dos en la misma mesa" },
}
Goods.POOL_WIN, Goods.POOL_BALL = 5, 4 -- balls to win; what each of yours pays if you lose

function Goods.money(n)
	local s = tostring(math.floor(n or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if s:sub(1, 1) == "," then s = s:sub(2) end
	return "$" .. s
end

return Goods
