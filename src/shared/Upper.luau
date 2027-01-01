--[[
  DE CERO A STREAMER - Upper: a text in capital letters, the Spanish ones too (string.upper leaves á é í ó ú ü ñ small)
    Upper("El Güero") -> "EL GÜERO"
]]
local BIG = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ü"] = "Ü", ["ñ"] = "Ñ" }

return function(text)
	text = string.upper(text)
	for small, big in pairs(BIG) do text = string.gsub(text, small, big) end
	return text
end
