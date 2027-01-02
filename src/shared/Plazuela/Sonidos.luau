--[[
  DE CERO A STREAMER - What one hears in the plaza (client; map edit 022)
  Recordings from Roblox's licensed library: Pro Sound Effects, and for the music APM. How they were chosen and measured:
  map-edits/022_plaza/README.md, "Sounds". After a change run map-edits/driving-tests/cloud/recordings.luau.
]]
local function id(n) return "rbxassetid://" .. n end

local Sonidos = {}
-- what the banda plays, one piece after the other, everybody hears the same one (server time):
-- { recording, seconds, volume (so that all are equally loud), beats per second }
Sonidos.BANDA = {
	{ id(1836352468), 110, 0.50, 2.02 }, -- Viva México
	{ id(1845966840), 115, 0.20, 2.00 }, -- a danzón: what kioskos were built for
	{ id(1836888993), 86, 0.34, 1.96 },  -- La Cucaracha
	{ id(1845873862), 148, 0.33, 1.67 }, -- Jarabe Tapatío
}
Sonidos.PAUSE = 12 -- seconds between two pieces: they clap, the musicians take a breath
-- as in Carrera/Noise: { recording, from, to (seconds), volume, heard fully up to, heard at all up to }
Sonidos.LIST = {
	aplauso = { id(9113137529), 0.55, 6.0, 0.55, 30, 190 },
	campana = { id(9113804175), 0, 8.5, 3.2, 110, 950 },
	agua = { id(9120591631), 0.7, 9, 0.75, 13, 100, loop = true },
	parque = { id(9112841549), 15, 29.5, 0.7, 60, 240, loop = true },   -- children who play
	voces = { id(9112780027), 1, 54, 0.45, 60, 240, loop = true },      -- people who talk
	fanfarria = { id(1836352587), 0.35, 7.4, 0.5, 45, 320 },            -- somebody has given something
	moneda = { id(9113849651), 0, 0.9, 0.75, 12, 90 },
	chapuzon = { id(9119293555), 0, 0.85, 3.2, 12, 80 },                -- a coin falls into the water
}
return Sonidos
