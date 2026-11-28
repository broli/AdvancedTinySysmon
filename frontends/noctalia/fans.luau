noctalia.setUpdateInterval(noctalia.getConfig("poll_interval_ms") or 1000)
barWidget.setGlyph("fan")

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
	local dev = noctalia.getConfig("device") or "hwmon4/fan1"
	local fan = data and data.fans and data.fans[dev]
	if not fan or fan.rpm == nil then
		barWidget.setText("--")
		return
	end

	barWidget.setText(string.format("%d RPM", fan.rpm))
end
