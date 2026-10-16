--!optimize 2
--!native
const getcustomasset = getcustomasset or getsynasset

const setmetatable = setmetatable
const pcall = pcall
const type = type
const osclock = os.clock
const cyield, crunning = coroutine.yield, coroutine.running
const tsort = table.sort
const spawn = task.spawn
const band, bor = bit32.band, bit32.bor
const buffer_create, buffer_copy, buffer_fromstring, buffer_len, buffer_readstring, buffer_writeu8, buffer_writeu32, buffer_readu8, buffer_readu32 = buffer.create, buffer.copy, buffer.fromstring, buffer.len, buffer.readstring, buffer.writeu8, buffer.writeu32, buffer.readu8, buffer.readu32
const gsub = string.gsub
const clamp, floor = math.clamp, math.floor
const Vector2_zero, Vector2_new = Vector2.zero, Vector2.new
const fromObject = Content.fromObject

const global = shared or _G
local ccontainer = rawget(global, "Azurion")
if not ccontainer then
	repeat
		ccontainer = rawget(global, "Azurion")
		wait()
	until ccontainer
end

local azFuncs = rawget(ccontainer, "functions")
local waitForModule = rawget(azFuncs, "waitForModule")

const CreateSignal = waitForModule("Signal")
const Codec = waitForModule("Codec")

local HttpService = game:FindFirstChildOfClass("HttpService")
local AssetService = game:FindFirstChildOfClass("AssetService")
local RunService = game:FindFirstChildOfClass("RunService")

local JSONDecode = HttpService.JSONDecode
local CreateEditableImage = AssetService.CreateEditableImage

local VideoPlayer = {}
VideoPlayer.Settings = {
	IndexFile = "index.bin",
	MetaFile = "meta.json",
	AudioFile = "audio.mp3"
}

local stored = {}
local loadingNames = {}

local join = function(folder: string, name: string): string
	local clean = gsub(folder, "[/\\]+$", "")
	if clean == "" then
		return name
	end
	return `{clean}/{name}`
end

local readAll = function(path: string): string
	if not isfile(path) then
		error(`missing file: {path}`, 0)
	end
	return readfile(path)
end

local readFolder = function(folder: string)
	local S = VideoPlayer.Settings
	local meta = JSONDecode(HttpService, readAll(join(folder, S.MetaFile)))
	local width, height, count = meta.width, meta.height, meta.count

	if meta.format ~= "rgb8-delta3" and meta.format ~= "rgba8-delta3" then
		error("meta.json format must be rgb8-delta3 / rgba8-delta3 (re-convert with the new page)", 0)
	end

	if meta.lz4 and (type(meta.maxRaw) ~= "number" or meta.maxRaw < 1) then
		error("meta.json is missing maxRaw", 0)
	end

	if type(width) ~= "number" or type(height) ~= "number" or type(count) ~= "number" or width < 1 or height < 1 or count < 1 then
		error("meta.json is missing width/height/count", 0)
	end

	local fps = meta.fps
	if type(fps) ~= "number" or fps <= 0 then
		error("meta.json is missing fps", 0)
	end

	local keyEvery = meta.keyEvery
	if type(keyEvery) ~= "number" or keyEvery < 1 then
		error("meta.json is missing keyEvery", 0)
	end

	if type(meta.parts) ~= "table" or #meta.parts < 1 then
		error("meta.json is missing parts", 0)
	end

	local index = buffer_fromstring(readAll(join(folder, S.IndexFile)))
	if buffer_len(index) ~= count * 12 then
		error(("index.bin is %d bytes, expected %d"):format(buffer_len(index), count * 12), 0)
	end

	local parts, partFirst = {}, {}
	for i, p in meta.parts do
		parts[i] = buffer_fromstring(readAll(join(folder, p.name)))
		partFirst[i] = p.firstFrame
		if buffer_len(parts[i]) ~= p.bytes then
			error(`{p.name} size does not match meta.json`, 0)
		end
	end

	local audioPath
	if meta.hasAudio then
		local path = join(folder, S.AudioFile)
		if isfile(path) then
			audioPath = path
		else
			warn("VideoFrame: meta says there is audio but file is missing:", path)
		end
	end

	return {
		width = width,
		height = height,
		count = count,
		fps = fps,
		keyEvery = keyEvery,
		lz4 = meta.lz4 == true,
		maxRaw = meta.maxRaw,
		rgb = meta.rgb == true,
		parts = parts,
		partFirst = partFirst,
		index = index,
		audioPath = audioPath,
	}
end

local resolveDecoder = function(maxRaw: number)
	local S = VideoPlayer.Settings
	if S.Decoder then
		return S.Decoder
	end

	return function(data, start, len, rawLen)
		return Codec.LZ4Decompress(buffer_readstring(data, start, len), rawLen, nil, nil, true)
	end
end

local buildEntry = function(name: string, folder: string, onProgress)
	local data = readFolder(folder)
	local decode = if data.lz4 then resolveDecoder(data.maxRaw) else nil

	local audioAsset
	if data.audioPath then
		local ok, asset = pcall(getcustomasset, data.audioPath)
		if ok and asset then
			audioAsset = asset
		else
			warn("VideoFrame: getcustomasset failed for audio:", asset)
		end
	end

	if onProgress then
		pcall(onProgress, 1, 1)
	end

	local entry = {
		name = name,
		folder = folder,
		width = data.width,
		height = data.height,
		size = Vector2_new(data.width, data.height),
		pixelSize = data.width * data.height * 4,
		count = data.count,
		fps = data.fps,
		keyEvery = data.keyEvery,
		rgb = data.rgb,
		parts = data.parts,
		partFirst = data.partFirst,
		index = data.index,
		decode = decode,
		audioAsset = audioAsset,
		users = {},
	}

	stored[name] = entry
	return entry
end

VideoPlayer.Preload = function(name: string, folder: string?, onProgress: ((number, number) -> ())?)
	assert(type(name) == "string" and name ~= "", "VideoPlayer.Preload expects a name")

	if stored[name] then
		return true
	end

	local waiting = loadingNames[name]
	if waiting then
		waiting[#waiting + 1] = crunning()
		return cyield()
	end

	loadingNames[name] = {}
	local ok, result = pcall(buildEntry, name, folder or name, onProgress)
	local waiters = loadingNames[name]
	loadingNames[name] = nil

	for _, thread in waiters do
		if ok then
			spawn(thread, true)
		else
			spawn(thread, false, result)
		end
	end

	if ok then
		return true
	end

	warn(`VideoFrame: preload "{name}" failed:`, result)
	return false, result
end

VideoPlayer.IsPreloaded = function(name: string): boolean
	return stored[name] ~= nil
end

VideoPlayer.GetPreloaded = function(): { string }
	local names = {}
	for name in stored do
		names[#names + 1] = name
	end
	tsort(names)
	return names
end

VideoPlayer.GetAssetId = function(name: string): string?
	local entry = stored[name]
	return entry and entry.audioAsset
end

local applyFrame = function(entry, pixels: buffer, i: number): number
	local partFirst = entry.partFirst
	local pi = #partFirst
	while partFirst[pi] > i do
		pi -= 1
	end

	local data = entry.parts[pi]
	local index = entry.index
	local pos = buffer_readu32(index, i * 12)
	local packedLen = buffer_readu32(index, i * 12 + 4)
	local rawLen = buffer_readu32(index, i * 12 + 8)
	if packedLen ~= rawLen then
		data = entry.decode(data, pos, packedLen, rawLen)
		pos = 0
	end

	local rgb = entry.rgb
	local ops = buffer_readu32(data, pos)
	pos += 4

	local p = 0
	for _ = 1, ops do
		local skip = buffer_readu32(data, pos)
		local lit = buffer_readu32(data, pos + 4)
		pos += 8
		p += skip

		if rgb then
			local dst = p * 4
			for _ = 1, lit - 1 do
				buffer_writeu32(pixels, dst, bor(band(buffer_readu32(data, pos), 0xFFFFFF), 0xFF000000))
				pos += 3
				dst += 4
			end
			buffer_writeu8(pixels, dst, buffer_readu8(data, pos))
			buffer_writeu8(pixels, dst + 1, buffer_readu8(data, pos + 1))
			buffer_writeu8(pixels, dst + 2, buffer_readu8(data, pos + 2))
			buffer_writeu8(pixels, dst + 3, 255)
			pos += 3
		else
			local bytes = lit * 4
			buffer_copy(pixels, p * 4, data, pos, bytes)
			pos += bytes
		end

		p += lit
	end

	return ops
end

local EVENT_NAMES = { "Loaded", "FrameUpdated", "DidLoop", "Ended", "Paused", "Played" }
local READ_ONLY = {
	ClassName = true, TimeLength = true, IsLoaded = true, Resolution = true, HasAudio = true,
	FrameRate = true, EditableImage = true, AssetId = true, Frame = true,
	Loaded = true, FrameUpdated = true, DidLoop = true, Ended = true, Paused = true, Played = true,
}

local LATE_KEYS = { "Video", "Playing" }
local isLate = {}
for _, key in LATE_KEYS do
	isLate[key] = true
end

local states = setmetatable({}, { __mode = "k" })
local VideoFrame = {}

local showFrame = function(s, index: number)
	local entry = s.entry
	if not entry or not s.image or s.shown == index then
		return
	end

	local target = index - 1

	local partFirst = entry.partFirst
	local pi = #partFirst
	while partFirst[pi] > target do
		pi -= 1
	end
	local key = target - target % entry.keyEvery
	if key < partFirst[pi] then
		key = partFirst[pi]
	end

	local start
	if s.decoded >= key and s.decoded <= target then
		start = s.decoded + 1
	else
		start = key
	end

	local changed = 0
	for i = start, target do
		changed += applyFrame(entry, s.pixels, i)
	end

	if changed > 0 then
		s.image:WritePixelsBuffer(Vector2_zero, entry.size, s.pixels)
	end

	s.decoded = target
	s.shown = index
	s.frame = index

	s.events.FrameUpdated:Fire(s.imagecontent, index)
end

local frameAt = function(s, t: number): number
	return clamp(floor(t * s.fps) + 1, 1, s.count)
end

local stopStepping = function(s)
	if s.connection then
		s.connection:Disconnect()
		s.connection = nil
	end
end

local startStepping = function(s)
	if s.connection or not s.entry then
		return
	end

	s.lastClock = osclock()

	s.connection = RunService.PreRender:Connect(function()
		local now = osclock()
		local t = s.time + (now - s.lastClock)
		s.lastClock = now

		if t >= s.length then
			if s.looped then
				s.time = t % s.length
				showFrame(s, frameAt(s, s.time))
				s.events.DidLoop:Fire()
			else
				s.time = s.length
				s.playing = false
				showFrame(s, frameAt(s, s.length))
				stopStepping(s)
				s.events.Ended:Fire()
			end
			return
		end

		s.time = t
		showFrame(s, frameAt(s, t))
	end)
end

local play = function(s)
	if s.playing and (s.connection or not s.entry) then
		return
	end

	s.playing = true

	if not s.entry then
		return
	end

	if s.time >= s.length then
		s.time = 0
	end

	showFrame(s, frameAt(s, s.time))
	startStepping(s)
	s.events.Played:Fire()
end

local pause = function(s)
	if not s.playing then
		return
	end

	s.playing = false
	stopStepping(s)
	s.events.Paused:Fire()
end

local unload = function(s)
	stopStepping(s)

	if s.entry then
		s.entry.users[s] = nil
		s.entry = nil
	end

	s.count = 0
	s.length = 0
	s.time = 0
	s.shown = nil
	s.frame = 0
	s.decoded = -1
	s.pixels = nil
	s.resolution = Vector2_zero
	s.loaded = false
	s.token += 1

	if s.image then
		s.image:Destroy()
		s.image = nil
	end
end

local destroyState = function(s)
	if s.destroyed then
		return
	end

	s.destroyed = true
	unload(s)

	for _, event in s.events do
		event:Destroy()
	end
end

local attach = function(s, entry, token: number)
	if s.destroyed or token ~= s.token or stored[entry.name] ~= entry then
		return
	end

	local ok, image = pcall(CreateEditableImage, AssetService, {Size = entry.size})
	if not ok then
		return warn("VideoFrame: could not create EditableImage:", image)
	end

	s.entry = entry
	s.image = image
	s.imagecontent = fromObject(image)
	s.pixels = buffer_create(entry.pixelSize)
	s.decoded = -1
	s.shown = nil
	s.count = entry.count
	s.fps = entry.fps
	s.length = entry.count / entry.fps
	s.resolution = entry.size
	s.loaded = true
	entry.users[s] = true

	showFrame(s, frameAt(s, s.time))
	s.events.Loaded:Fire(image)

	if s.playing then
		s.playing = false
		play(s)
	end
end

local beginLoad = function(s)
	unload(s)

	local video = s.video
	if video == "" then
		return
	end

	local token = s.token

	task.defer(function()
		if s.destroyed or token ~= s.token then
			return
		end

		local entry = stored[video]
		if not entry then
			local ok, err = VideoPlayer.Preload(video, video)

			if s.destroyed or token ~= s.token then
				return
			end

			if not ok then
				return warn("VideoFrame: failed to load video:", err)
			end

			entry = stored[video]
			if not entry then
				return
			end
		end

		attach(s, entry, token)
	end)
end

VideoPlayer.Unload = function(name: string): boolean
	local entry = stored[name]
	if not entry then
		return false
	end

	stored[name] = nil

	local users = {}
	for s in entry.users do
		users[#users + 1] = s
	end
	for _, s in users do
		unload(s)
	end

	entry.parts = nil
	entry.index = nil
	return true
end

VideoPlayer.UnloadAll = function()
	for _, name in VideoPlayer.GetPreloaded() do
		VideoPlayer.Unload(name)
	end
end

local methods = {
	Play = function(self) play(states[self]) end,
	Pause = function(self) pause(states[self]) end,
	Destroy = function(self) destroyState(states[self]) end,
}

local getters = {
	ClassName = function() return "VideoFrame" end,
	Video = function(s) return s.video end,
	Looped = function(s) return s.looped end,
	Playing = function(s) return s.playing end,
	TimePosition = function(s) return s.time end,
	TimeLength = function(s) return s.length end,
	IsLoaded = function(s) return s.loaded end,
	Resolution = function(s) return s.resolution end,
	FrameRate = function(s) return s.fps end,
	Frame = function(s) return s.frame end,
	EditableImage = function(s) return s.image end,
	AssetId = function(s) return s.entry and s.entry.audioAsset end,
	HasAudio = function(s) return s.entry ~= nil and s.entry.audioAsset ~= nil end,
	Loaded = function(s) return s.events.Loaded end,
	FrameUpdated = function(s) return s.events.FrameUpdated end,
	DidLoop = function(s) return s.events.DidLoop end,
	Ended = function(s) return s.events.Ended end,
	Paused = function(s) return s.events.Paused end,
	Played = function(s) return s.events.Played end,
}

local setters = {
	Video = function(s, value)
		assert(type(value) == "string", "VideoFrame.Video expects a string (stored name)")
		if value == s.video then
			return
		end

		s.video = value
		beginLoad(s)
	end,
	Looped = function(s, value)
		s.looped = not not value
	end,
	Playing = function(s, value)
		if value then
			play(s)
		else
			pause(s)
		end
	end,
	TimePosition = function(s, value)
		assert(type(value) == "number", "VideoFrame.TimePosition expects a number")
		s.time = clamp(value, 0, s.length)

		if s.entry then
			showFrame(s, frameAt(s, s.time))
		end
	end,
}

VideoFrame.__index = function(self, key)
	local method = methods[key]
	if method then
		return method
	end

	local getter = getters[key]
	if getter then
		return getter(states[self])
	end

	return nil
end

VideoFrame.__newindex = function(self, key, value)
	local s = states[self]

	if READ_ONLY[key] then
		error(`Unable to assign property {key}. Property is read only`, 2)
	end

	local setter = setters[key]
	if not setter then
		error(`{key} is not a valid member of VideoFrame`, 2)
	end

	setter(s, value)
end

VideoFrame.__tostring = function()
	return "VideoFrame"
end

VideoPlayer.new = function(settings: { [string]: any }?)
	local events = {}
	for _, name in EVENT_NAMES do
		events[name] = CreateSignal()
	end

	local self = setmetatable({}, VideoFrame)

	states[self] = {
		events = events,
		video = "",
		looped = false,
		playing = false,
		time = 0,
		length = 0,
		count = 0,
		fps = 30,
		frame = 0,
		decoded = -1,
		loaded = false,
		resolution = Vector2_zero,
		token = 0,
		destroyed = false,
	}

	if settings then
		assert(type(settings) == "table", "VideoPlayer.new expects a table of settings")

		for key, value in settings do
			if not isLate[key] then
				self[key] = value
			end
		end

		for _, key in LATE_KEYS do
			if settings[key] ~= nil then
				self[key] = settings[key]
			end
		end
	end

	return self
end

return VideoPlayer