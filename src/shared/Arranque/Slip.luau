--[[
  DE CERO A STREAMER - Slip: "el boleto" of the drag strip (client), the middle of the card that Carrera/Screen shows
  Every strip hands one out behind the line. On this one stands where the time went, mine next to the other one's: how long until
  one moved, what the gear changes cost, what the nitro cost (the strides and the spurs on horseback), and the time at the line.
  Both had the same strength, so these numbers are the whole race. The better one of each row is marked, like with a yellow marker.

    Screen.new(playerGui, on, Slip.STYLE)
    screen:card({ ..., slip = { me, other, unit = "mph", k = 0.621 } })
        me, other = { name, react, missed, nitro, time, speed, red }   a number that is missing is a dash; red = gas before green
]]
local Shared = script.Parent.Parent
local Arrancones = require(Shared.Arrancones)
local Ui = require(Shared.Vehicle.Ui)
local Screen = require(Shared.Carrera.Screen)

local Slip = {}
Slip.__index = Slip

local BLACK, BOLD = Enum.Font.GothamBlack, Enum.Font.GothamBold
local PAPER, INK, FAINT, MARKER, RED = Color3.fromRGB(246, 239, 220), Color3.fromRGB(28, 30, 36), Color3.fromRGB(112, 108, 98), Color3.fromRGB(255, 222, 74), Color3.fromRGB(206, 30, 30)
local LINES = { { nil, "" }, { "react", "REACCIÓN" }, { "missed", "CAMBIOS" }, { "nitro", "NITRO" }, { "time", "META" } }

function Slip.new(card)
	local self = setmetatable({ rows = {} }, Slip)
	local paper = Ui.frame(card, "Boleto", PAPER, 0)
	paper.ClipsDescendants = true
	Ui.corner(paper, 4)
	self.paper = paper
	for i, l in ipairs(LINES) do
		local r = { what = l[1], marks = {}, cells = {} }
		r.label = Screen.fits(Screen.text(paper, "Que" .. i, BOLD, 12, FAINT, Enum.TextXAlignment.Left), 12, 6)
		r.label.Text = l[2]
		for k = 1, 2 do
			r.marks[k] = Ui.frame(paper, "Marca" .. i .. "_" .. k, MARKER, 0)
			r.marks[k].Visible = false
			Ui.corner(r.marks[k], 3)
			local c = Screen.fits(Screen.text(paper, "Dato" .. i .. "_" .. k, BLACK, 14, INK), 14, 6)
			c.ZIndex, c.TextWrapped = 2, false
			r.cells[k] = c
		end
		self.rows[i] = r
	end
	self.fold = Ui.frame(paper, "Doblez", FAINT, 0.5)
	return self
end

-- where it goes on the card -> how much room it takes. On a phone held upright the card is narrow: then each line has its name over
-- its two numbers
function Slip:place(x, y, w, small)
	local narrow = w < 200 and not small
	local row, over = (small and 13) or (narrow and 14) or 15, narrow and 9 or 0
	local first = narrow and 4 or math.max(60, math.floor(w * 0.26))
	local each = math.floor((w - first - (narrow and 8 or 10)) / 2)
	self.each = each
	local top = 2
	for i, r in ipairs(self.rows) do
		r.label.Visible = i > 1
		if narrow and i > 1 then
			Screen.put(r.label, 4, top, w - 8, over)
			top += over
		elseif not narrow then Screen.put(r.label, 7, top, first - 9, row) end
		r.label.TextXAlignment = narrow and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
		for k = 1, 2 do
			Screen.put(r.marks[k], first + (k - 1) * (each + 4), top + 1, each, row - 2)
			Screen.put(r.cells[k], first + (k - 1) * (each + 4) + (narrow and 1 or 3), top, each - (narrow and 2 or 6), row)
		end
		top += row
		if i == 1 then Screen.put(self.fold, 6, top - 1, w - 12, 1) end
	end
	Screen.put(self.paper, x, y, w, top + 4)
	return top + 4 + 6
end

function Slip:show(r)
	local s = r.slip or {}
	local both = { s.me or {}, s.other or {} }
	for i, row in ipairs(self.rows) do
		local a, b = both[1][row.what or ""], both[2][row.what or ""]
		for k, one in ipairs(both) do
			local cell, mark = row.cells[k], row.marks[k]
			local color, better = INK, false
			if not row.what then
				cell.Text = one.name or ""
			elseif row.what == "react" and one.red then
				cell.Text, color = "LUZ ROJA", RED
			else
				local v = one[row.what]
				cell.Text = v and ((row.what == "missed" or row.what == "nitro") and string.format("+%.2f", v) or Arrancones.clock(v)) or "—"
				if v and row.what == "time" and one.speed and self.each >= 104 then
					cell.Text ..= string.format(" · %d %s", math.floor(one.speed * (s.k or 1) + 0.5), s.unit or "km/h")
				end
				local other = k == 1 and b or a
				better = v ~= nil and (other == nil or v < other - 0.0005) and both[2].name ~= nil and not (row.what ~= "time" and other == nil)
			end
			cell.TextColor3, mark.Visible = color, better
		end
	end
end

-- for Screen.new: an asphalt bar with marks at 60 feet and in the middle, the colors of the lanes
Slip.STYLE = {
	hud = "ArranconesHUD", curtain = "ArranconesTelon", road = Color3.fromRGB(58, 60, 68), lines = { Arrancones.SPLITS[1] / Arrancones.LONG, Arrancones.SPLITS[2] / Arrancones.LONG },
	cloth = Arrancones.COLOR, seconds = Arrancones.REVENGE, body = Slip,
}

return Slip
