local httpService = game:GetService("HttpService")

local Lucide = {}

Lucide.CACHE_DIR = "LucideIcons"
Lucide.CDN_BASE = "https://unpkg.com/lucide-static@latest/icons/"
Lucide.SIZE = 64

local loaded = {}
local ensured = false

local function ensureFolder()
	if ensured then return end
	if not isfolder(Lucide.CACHE_DIR) then
		makefolder(Lucide.CACHE_DIR)
	end
	ensured = true
end

local charonVg
local function getCharonVg()
	if charonVg then return charonVg end
	local src = game:HttpGet("https://raw.githubusercontent.com/luau-lang/luau/master/bench/tests/vibemark67/charonvg-dir/main.luau")
	charonVg = loadstring(src, "CharonVG")()
	return charonVg
end

local function rasterize(svgString, outputPath, size)
	local cvg = getCharonVg()
	local ok, doc = pcall(function()
		return cvg.Svg.parse(svgString)
	end)
	if not ok or not doc then
		return false
	end
	local surface = doc:renderToSurface(size, size)
	local bmpPath = outputPath:gsub("%.png$", ".bmp")
	cvg.Bmp.write(surface, bmpPath)
	local data = readfile(bmpPath)
	writefile(outputPath, data)
	delfile(bmpPath)
	return true
end

function Lucide.get(name)
	if loaded[name] then return loaded[name] end
	ensureFolder()
	local svgPath = Lucide.CACHE_DIR .. "/" .. name .. ".svg"
	local pngPath = Lucide.CACHE_DIR .. "/" .. name .. ".png"
	if not isfile(svgPath) then
		local url = Lucide.CDN_BASE .. name .. ".svg"
		local ok, body = pcall(game.HttpGet, game, url)
		if not ok or not body or #body == 0 then
			warn("[Lucide] download failed: " .. name)
			return nil
		end
		writefile(svgPath, body)
	end
  if not isfile(pngPath) then
		if not rasterize(readfile(svgPath), pngPath, Lucide.SIZE) then
			warn("[Lucide] rasterize failed: " .. name)
			return nil
		end
	end
	local assetId = getcustomasset(pngPath)
	loaded[name] = assetId
	return assetId
end

function Lucide.preload(names)
	for _, n in ipairs(names) do
		task.spawn(Lucide.get, n)
	end
end

function Lucide.invalidate(name)
	if name then loaded[name] = nil else loaded = {} end
end

return Lucide
