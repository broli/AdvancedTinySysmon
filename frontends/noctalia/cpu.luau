noctalia.setUpdateInterval(noctalia.getConfig("poll_interval_ms") or 1000)
barWidget.setGlyph("cpu")

local function resolveStatusPath()
	local cfg = noctalia.getConfig("status_file")
	if cfg and cfg ~= "" then
		return cfg
	end
	local xdg = type(os) == "table" and type(os.getenv) == "function" and os.getenv("XDG_RUNTIME_DIR")
	if xdg and xdg ~= "" then
		return xdg .. "/adsymon/status.json"
	end
	return "/dev/shm/adsymon/status.json"
end

function update()
	local path = resolveStatusPath()
	local raw = noctalia.readFile(path)
	if not raw then
		barWidget.setText("--")
		return
	end

	local data = noctalia.json.decode(raw)
	local cpu = data and data.cpu
	if not cpu then
		barWidget.setText("--")
		return
	end

	local parts = {}
	if cpu.usage_pct ~= nil then
		table.insert(parts, string.format("%.0f%%", cpu.usage_pct))
	end
	if noctalia.getConfig("show_temp") and cpu.temp_c ~= nil then
		table.insert(parts, string.format("%.0f°C", cpu.temp_c))
	end
	if #parts == 0 then
		barWidget.setText("--")
	else
		barWidget.setText(table.concat(parts, " "))
	end
end
