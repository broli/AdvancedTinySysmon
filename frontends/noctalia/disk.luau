noctalia.setUpdateInterval(noctalia.getConfig("poll_interval_ms") or 1000)
barWidget.setGlyph("hard-drive")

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
	local dev = noctalia.getConfig("device") or "nvme0n1"
	local disk = data and data.disk and data.disk[dev]
	if not disk then
		barWidget.setText("--")
		return
	end

	local text = string.format("%s", dev)
	if disk.temp_c ~= nil then
		text = text .. string.format(" %.0f°C", disk.temp_c)
	elseif disk.io_ticks_ms ~= nil then
		text = text .. string.format(" %dms", disk.io_ticks_ms)
	end
	barWidget.setText(text)
end
