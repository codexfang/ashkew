-- A small stand-in for the Roblox engine: instances, signals, a virtual clock, remotes,
-- raycasts. Enough to run the real game scripts, server and one client, at high speed.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local E = {}
local V3, CF, C3 = R.Vector3, R.CFrame, R.Color3
local ROOT = "" -- run from the project folder

-- Virtual time ------------------------------------------------------------------------------
E.now = 0
local queue, seq = {}, 0
local function push(at, thread, ...)
	seq += 1
	local item = { at = at, seq = seq, thread = thread, args = table.pack(...) }
	local i = #queue + 1
	queue[i] = item
	while i > 1 do
		local p = i // 2
		if queue[p].at < item.at or (queue[p].at == item.at and queue[p].seq < item.seq) then break end
		queue[i] = queue[p]; i = p; queue[i] = item
	end
	return item
end
local function pop()
	local top = queue[1]
	local last = table.remove(queue)
	if #queue > 0 then
		local i, n = 1, #queue
		while true do
			local c = i * 2
			if c > n then break end
			if c < n and (queue[c+1].at < queue[c].at or (queue[c+1].at == queue[c].at and queue[c+1].seq < queue[c].seq)) then c += 1 end
			if last.at < queue[c].at or (last.at == queue[c].at and last.seq < queue[c].seq) then break end
			queue[i] = queue[c]; i = c
		end
		queue[i] = last
	end
	return top
end
E.errors = {}
local function resume(thread, ...)
	local ok, err = coroutine.resume(thread, ...)
	if not ok then
		local trace = tostring(err) .. "\n" .. debug.traceback(thread)
		E.errors[tostring(err)] = (E.errors[tostring(err)] or 0) + 1
		if E.errors[tostring(err)] == 1 then print("!! ERROR", trace) end
	end
end
local task = {}
function task.spawn(f, ...)
	local t = if type(f) == "thread" then f else coroutine.create(f)
	resume(t, ...)
	return t
end
function task.defer(f, ...) local t = coroutine.create(f); push(E.now, t, ...); return t end
function task.delay(s, f, ...) local t = coroutine.create(f); push(E.now + (s or 0), t, ...); return t end
function task.wait(s)
	local began = E.now
	push(E.now + math.max(s or 0, 1/60), coroutine.running())
	coroutine.yield()
	return E.now - began
end
function task.cancel(t) for _, q in queue do if q.thread == t then q.dead = true end end end
E.task = task

-- Signals -----------------------------------------------------------------------------------
local function signal()
	local s = { handlers = {} }
	function s:Connect(f)
		local c = { Connected = true, f = f }
		function c.Disconnect() c.Connected = false; local i = table.find(s.handlers, c); if i then table.remove(s.handlers, i) end end
		table.insert(s.handlers, c)
		return c
	end
	function s:Once(f) local c; c = s:Connect(function(...) c.Disconnect(); f(...) end); return c end
	function s:Wait() local t = coroutine.running(); s:Once(function(...) push(E.now, t, ...) end); return coroutine.yield() end
	function s:Fire(...) for _, c in table.clone(s.handlers) do if c.Connected then task.spawn(c.f, ...) end end end
	return s
end
E.signal = signal

-- Instances ---------------------------------------------------------------------------------
local PARENTS = {
	Part = "BasePart", WedgePart = "BasePart", MeshPart = "BasePart", SpawnLocation = "Part", BasePart = "PVInstance", Model = "PVInstance", Workspace = "Model",
	PointLight = "Light", SpotLight = "Light", SurfaceLight = "Light", TextLabel = "GuiObject", TextButton = "GuiObject", Frame = "GuiObject", GuiObject = "GuiBase", ScreenGui = "GuiBase", SurfaceGui = "GuiBase",
	RemoteEvent = "Base", UnreliableRemoteEvent = "Base",
}
local SIGNALS = { "Triggered", "Ended", "Activated", "InputBegan", "InputEnded", "CharacterAdded", "PlayerAdded", "PlayerRemoving", "Heartbeat", "RenderStepped", "Event", "OnServerEvent", "OnClientEvent", "DescendantAdded", "TouchTap", "InputChanged", "ChildAdded" }
local isSignal = {}; for _, n in SIGNALS do isSignal[n] = true end
local DEFAULTS = {
	BasePart = function() return { Size = V3.new(4,1,2), CFrame = CF.identity, Color = C3.new(.6,.6,.6), Transparency = 0, Reflectance = 0, Anchored = false, CanCollide = true, CanQuery = true, CanTouch = true, CastShadow = true, AssemblyLinearVelocity = V3.zero, Material = R.Enum.Material.Plastic } end,
	Light = function() return { Brightness = 1, Color = C3.new(1,1,1), Range = 8, Enabled = true, Shadows = false, Angle = 90 } end,
	GuiObject = function() return { Visible = true, Text = "", TextTransparency = 0, BackgroundTransparency = 0, TextColor3 = C3.new(), Rotation = 0, BackgroundColor3 = C3.new(), Position = R.UDim2.new(), Size = R.UDim2.new() } end,
	ColorCorrectionEffect = function() return { TintColor = C3.new(1,1,1), Brightness = 0, Contrast = 0, Saturation = 0 } end,
	Atmosphere = function() return { Density = 0.3, Color = C3.new(), Decay = C3.new() } end,
	Sound = function() return { Volume = 0.5, PlaybackSpeed = 1, TimePosition = 0 } end,
	Humanoid = function() return { WalkSpeed = 11, MoveDirection = V3.zero, CameraOffset = V3.zero, Health = 100 } end,
	ProximityPrompt = function() return { Enabled = true } end,
	IntValue = function() return { Value = 0 } end,
	Lighting = function() return { Ambient = C3.new(), OutdoorAmbient = C3.new(), ExposureCompensation = 0 } end,
}
local tags, tagSignals = {}, {}
local methods, meta = {}, {}
local function isa(class, want)
	while class do if class == want then return true end; class = PARENTS[class] end
	return want == "Instance"
end
function E.new(class)
	local props = {}
	local c = class
	while c do if DEFAULTS[c] then for k, v in DEFAULTS[c]() do if props[k] == nil then props[k] = v end end end; c = PARENTS[c] end
	local self = setmetatable({ _class = class, _p = props, _kids = {}, _attrs = {}, _sig = {}, _attrSig = {}, _tags = {} }, meta)
	props.Name = class
	return self
end
meta.__tostring = function(s) return s._p.Name end
meta.__index = function(self, key)
	if methods[key] then return methods[key] end
	local p = rawget(self, "_p")
	if key == "Position" and p.CFrame then return p.CFrame.Position end
	if key == "Parent" then return rawget(self, "_parent") end
	if key == "ClassName" then return rawget(self, "_class") end
	if isSignal[key] then
		local sig = rawget(self, "_sig")
		if not sig[key] then sig[key] = signal() end
		return sig[key]
	end
	if p[key] ~= nil then return p[key] end
	for _, k in rawget(self, "_kids") do if k._p.Name == key then return k end end
	if E.strictReads and rawget(self,"_class") == "Folder" then error(key .. " is not a valid member of " .. p.Name, 2) end
	return nil
end
E.tagged = {}
local function announce(inst, root)
	for t in inst._tags do E.tagged[t] = E.tagged[t] or {}; E.tagged[t][inst] = true end
	for t in inst._tags do if tagSignals[t] then tagSignals[t].added:Fire(inst) end end
	if root == E.workspace then E.workspace.DescendantAdded:Fire(inst) end
	for _, k in inst._kids do announce(k, root) end
end
local function withdraw(inst)
	for t in inst._tags do if E.tagged[t] then E.tagged[t][inst] = nil end end
	for t in inst._tags do if tagSignals[t] then tagSignals[t].removed:Fire(inst) end end
	for _, k in inst._kids do withdraw(k) end
end
local function rootOf(i) while i._parent do i = i._parent end; return i end
meta.__newindex = function(self, key, value)
	if key == "Parent" then
		local old = rawget(self, "_parent")
		if old == value then return end
		if old then
			local i = table.find(old._kids, self); if i then table.remove(old._kids, i) end
			if (value == nil) and rootOf(old) == E.game then withdraw(self) end
		end
		rawset(self, "_parent", value)
		if value then
			table.insert(value._kids, self)
			local r = rootOf(value)
			if r == E.game and not (old and rootOf(old) == E.game) then
				local a = value; while a and a ~= E.workspace do a = a._parent end
				announce(self, a or E.game)
			end
		end
		return
	end
	local p = rawget(self, "_p")
	if key == "Position" and p.CFrame then p.CFrame = CF.new(value) * p.CFrame.Rotation; return end
	if type(value) == "number" and value ~= value then error("NaN written to " .. p.Name .. "." .. key, 2) end
	if key == "Name" and rawget(self, "_class") == "MeshPart" and not p.MeshName then p.MeshName = value end
	p[key] = value
end
function methods.IsA(s, c) return isa(s._class, c) end
function methods.GetChildren(s) return table.clone(s._kids) end
function methods.GetDescendants(s) local o = {}; local function w(i) for _, k in i._kids do table.insert(o, k); w(k) end end; w(s); return o end
function methods.FindFirstChild(s, n, deep) for _, k in s._kids do if k._p.Name == n then return k end end; if deep then for _, k in s._kids do local f = k:FindFirstChild(n, true); if f then return f end end end; return nil end
function methods.FindFirstChildOfClass(s, c) for _, k in s._kids do if k._class == c then return k end end; return nil end
function methods.FindFirstChildWhichIsA(s, c, deep) for _, k in s._kids do if isa(k._class, c) then return k end end; if deep then for _, k in s._kids do local f = k:FindFirstChildWhichIsA(c, true); if f then return f end end end; return nil end
function methods.WaitForChild(s, n, t) local e = E.now + (t or 600); while E.now < e do local f = s:FindFirstChild(n); if f then return f end; task.wait(0.05) end; warn("WaitForChild timed out: " .. n); return nil end
function methods.GetAttribute(s, k) return s._attrs[k] end
function methods.SetAttribute(s, k, v) if s._attrs[k] == v then return end; s._attrs[k] = v; if s._attrSig[k] then s._attrSig[k]:Fire() end end
function methods.GetAttributeChangedSignal(s, k) s._attrSig[k] = s._attrSig[k] or signal(); return s._attrSig[k] end
function methods.Destroy(s) s.Parent = nil; for _, k in table.clone(s._kids) do k:Destroy() end; rawset(s, "_dead", true) end
function methods.Clone(s)
	local n = E.new(s._class); for k, v in s._p do n._p[k] = v end; for k, v in s._attrs do n._attrs[k] = v end
	for _, k in s._kids do k:Clone().Parent = n end; return n
end
local function pivotPart(s) return s._p.PrimaryPart or s:FindFirstChildWhichIsA("BasePart", true) end
function methods.GetPivot(s) if s._p.CFrame then return s._p.CFrame end; local p = pivotPart(s); return if p then p.CFrame else CF.identity end
function methods.PivotTo(s, cf) if s._p.CFrame then s.CFrame = cf; return end; local by = cf * s:GetPivot():Inverse(); for _, d in s:GetDescendants() do if d._p.CFrame then d._p.CFrame = by * d._p.CFrame end end end
function methods.Play() end; function methods.Stop() end
function methods.Fire(s, ...) s.Event:Fire(...) end
function methods.FireServer(s, ...) s.OnServerEvent:Fire(E.localPlayer, ...) end
function methods.FireClient(s, player, ...) assert(player and player._class == "Player", "FireClient needs a player"); if player == E.localPlayer then s.OnClientEvent:Fire(...) end; if E.onFire then E.onFire(s._p.Name, player, ...) end end
function methods.FireAllClients(s, ...) if E.localPlayer then s.OnClientEvent:Fire(...) end; if E.onFire then E.onFire(s._p.Name, nil, ...) end end
function methods.GetGuiInset() return R.Vector2.new(0, 36), R.Vector2.zero end

-- Services ----------------------------------------------------------------------------------
E.game = E.new("DataModel")
local services = {}
local function service(name, class) local s = E.new(class or name); s._p.Name = name; s.Parent = E.game; services[name] = s; return s end
E.workspace = service("Workspace")
for _, n in { "Players", "ReplicatedStorage", "ServerStorage", "ServerScriptService", "Lighting", "SoundService", "StarterGui" } do service(n) end
local ws = E.workspace
E.new("Terrain").Parent = ws; ws.Terrain._p.Name = "Terrain"
local camera = E.new("Camera"); camera._p.CFrame = CF.new(0, 5, 60); camera._p.ViewportSize = R.Vector2.new(1920, 1080); camera._p.FieldOfView = 70; camera.Parent = ws; ws._p.CurrentCamera = camera
function methods.ViewportPointToRay(s) return { Origin = s.CFrame.Position, Direction = s.CFrame.LookVector } end
function methods.GetServerTimeNow() return E.now end
function methods.BulkMoveTo(_, parts, frames) assert(#parts == #frames, "BulkMoveTo length mismatch"); for i, p in parts do p._p.CFrame = frames[i] end end
E.rays = 0
function methods.Raycast(_, from, dir, params)
	E.rays += 1
	local ignore = {}
	for _, i in (params and params.FilterDescendantsInstances) or {} do ignore[i] = true end
	local best, bestT = nil, 1
	local len = dir.Magnitude
	local mid = from + dir / 2
	local function test(p)
		local q = p._p
		if not q.CanQuery or ignore[p] or (params and params.RespectCanCollide and not q.CanCollide) then return end
		local size, cf = q.Size, q.CFrame
		if (cf.Position - mid).Magnitude > size.Magnitude / 2 + len / 2 then return end
		local o, d = cf:PointToObjectSpace(from), cf:VectorToObjectSpace(dir)
		local t0, t1 = 0, bestT
		for _, a in { "X", "Y", "Z" } do
			local h, oo, dd = size[a] / 2, o[a], d[a]
			if math.abs(dd) < 1e-9 then if math.abs(oo) > h then return end
			else local x, y = (-h - oo) / dd, (h - oo) / dd; if x > y then x, y = y, x end; t0 = math.max(t0, x); t1 = math.min(t1, y); if t0 > t1 then return end end
		end
		best, bestT = p, t0
	end
	local function walk(i) if ignore[i] then return end; if i._p.CFrame and i._p.Size then test(i) end; for _, k in i._kids do walk(k) end end
	walk(ws)
	return if best then { Instance = best, Position = from + dir * bestT, Distance = len * bestT } else nil
end
function methods.Spherecast() return nil end
local CollectionService = {}
local function ts(t) tagSignals[t] = tagSignals[t] or { added = signal(), removed = signal() }; return tagSignals[t] end
function CollectionService:AddTag(i, t) i._tags[t] = true; if rootOf(i) == E.game then E.tagged[t] = E.tagged[t] or {}; E.tagged[t][i] = true; ts(t).added:Fire(i) end end
function CollectionService:HasTag(i, t) return i._tags[t] == true end
function CollectionService:GetTagged(t) local o = {}; for d in E.tagged[t] or {} do table.insert(o, d) end; return o end
function CollectionService:GetInstanceAddedSignal(t) return ts(t).added end
function CollectionService:GetInstanceRemovedSignal(t) return ts(t).removed end
local Run = E.new("RunService"); local binds = {}
E.isStudio = false
function Run._p.IsStudio() return E.isStudio end
function Run._p.BindToRenderStep(_, name, order, f) binds[name] = { order = order, f = f } end
function Run._p.UnbindFromRenderStep(_, name) binds[name] = nil end
local Input = E.new("UserInputService"); E.keys = {}
Input._p.TouchEnabled, Input._p.KeyboardEnabled, Input._p.MouseEnabled, Input._p.GamepadEnabled = true, true, true, false
function Input._p.IsKeyDown(_, k) return E.keys[k] == true end
function Input._p.IsGamepadButtonDown() return false end
function Input._p.GetMouseDelta() return R.Vector2.new(math.random() * 4 - 2, math.random() * 2 - 1) end
E.input = Input
local Tween = E.new("TweenService")
function Tween._p.Create(_, inst, info, goal) return { Play = function() task.delay(info and info.Time or 1, function() for k, v in goal do inst[k] = v end end) end } end
local Data = E.new("DataStoreService"); E.saved = {}
function Data._p.GetDataStore() return { GetAsync = function(_, k) return E.saved[k] end, SetAsync = function(_, k, v) E.saved[k] = v end } end
local Assets = E.new("AssetService")
E.meshMode = "plain"
function Assets._p.CreateEditableMesh()
	if E.meshMode == "plain" then error("Mesh APIs are not enabled for this experience") end
	local m = { v = 0, f = 0, n = 0, u = 0, c = 0 }
	function m:AddVertex(p) assert(p.X == p.X); self.v += 1; return self.v end
	function m:AddColor(c, a) self.c += 1; return self.c end
	function m:AddNormal(n) assert(n.X == n.X, "NaN normal"); self.n += 1; return self.n end
	function m:AddUV(uv) self.u += 1; return self.u end
	function m:AddTriangle(a, b, c) assert(a <= self.v and b <= self.v and c <= self.v); self.f += 1; return self.f end
	function m:SetFaceNormals(f, t) for _, i in t do assert(i and i <= self.n) end end
	function m:SetFaceColors(f, t) for _, i in t do assert(i and i <= self.c) end end
	function m:SetFaceUVs(f, t) for _, i in t do assert(i and i <= self.u) end end
	function m:Destroy() end
	return m
end
function Assets._p.CreateDataModelContentAsync(_, content) return E.Enum.CreateContentResult.Success, content end
function Assets._p.CreateMeshPartAsync(_, content) return E.new("MeshPart") end
local extra = { CollectionService = CollectionService, RunService = Run, UserInputService = Input, TweenService = Tween, DataStoreService = Data, AssetService = Assets, GuiService = E.new("GuiService") }
function methods.GetService(_, n) return services[n] or extra[n] or error("no service " .. n) end
local Players = services.Players
function Players._p.GetPlayers() local o = {}; for _, k in Players._kids do if k._class == "Player" then table.insert(o, k) end end; return o end
function Players._p.GetPlayerByUserId(_, id) for _, k in Players._kids do if k._p.UserId == id then return k end end; return nil end

function E.character(player)
	if player._p.Character then player._p.Character:Destroy() end
	local c = E.new("Model"); c.Name = player.Name
	local root = E.new("Part"); root.Name = "HumanoidRootPart"; root._p.CFrame = CF.new(0, 100, 0); root._p.Size = V3.new(2, 2, 1); root.Parent = c
	local head = E.new("Part"); head.Name = "Head"; head._p.Size = V3.new(1, 1, 1); head._p.CFrame = CF.new(0, 102, 0); head.Parent = c
	E.new("Humanoid").Parent = c
	c.PrimaryPart = root; c.Parent = ws
	player._p.Character = c
	player.CharacterAdded:Fire(c)
end
function methods.LoadCharacterAsync(p) E.character(p) end
function E.join(name, id)
	local p = E.new("Player"); p._p.Name, p._p.DisplayName, p._p.UserId = name, name, id
	E.new("PlayerGui").Parent = p; p._kids[1]._p.Name = "PlayerGui"
	p.Parent = Players
	Players.PlayerAdded:Fire(p)
	if Players._p.CharacterAutoLoads then E.character(p) end
	return p
end
function E.leave(p) Players.PlayerRemoving:Fire(p); if p._p.Character then p._p.Character:Destroy() end; p.Parent = nil end

-- Script loading ----------------------------------------------------------------------------
E.Enum = setmetatable({}, { __index = function(_, k)
	if k == "CreateContentResult" then return { Success = "Success" } end
	local ok, v = pcall(function() return R.Enum[k] end)
	if ok and v then return v end
	return setmetatable({}, { __index = function(_, n) return k .. "." .. n end })
end })
local loaded = {}
local RandomLib = { new = function(seed)
	local r = { s = seed or E.seed or 1 }
	local function nx() r.s = (r.s * 1103515245 + 12345) % 2147483648; return (r.s // 8) % 1000003 / 1000003 end
	function r:NextNumber(a, b) local x = nx(); return if a then a + (b - a) * x else x end
	function r:NextInteger(a, b) return a + math.floor(nx() * (b - a + 1)) end
	function r:Shuffle(t) for i = #t, 2, -1 do local j = r:NextInteger(1, i); t[i], t[j] = t[j], t[i] end end
	return r
end }
local isClient = false
local function env(script)
	local e = {
		game = E.game, workspace = ws, script = script, task = task, Enum = E.Enum, Instance = { new = E.new }, Random = RandomLib,
		Vector3 = V3, Vector2 = R.Vector2, CFrame = CF, Color3 = C3, UDim2 = R.UDim2, UDim = R.UDim, NumberRange = R.NumberRange, NumberSequence = R.NumberSequence, NumberSequenceKeypoint = R.NumberSequenceKeypoint,
		ColorSequence = R.ColorSequence, Content = { fromObject = function(o) return o end }, TweenInfo = { new = function(t) return { Time = t } end },
		RaycastParams = { new = function() return {} end },
		os = { clock = function() return E.now end, time = os.time, date = os.date }, print = print, warn = function(...) E.warnings = (E.warnings or 0) + 1; print("[warn]", ...) end,
		math = math, table = table, string = string, bit32 = bit32, buffer = buffer, coroutine = coroutine, debug = debug, utf8 = utf8,
		type = type, typeof = function(v) if type(v) == "table" and getmetatable(v) == meta then return "Instance" end; return if type(v) == "userdata" then (typeof(v)) else type(v) end,
		pairs = pairs, ipairs = ipairs, next = next, select = select, tostring = tostring, tonumber = tonumber, pcall = pcall, xpcall = xpcall, error = error, assert = assert,
		setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, unpack = unpack,
	}
	e.require = function(m)
		assert(m and m._source, "require of something that is not a module")
		if loaded[m] == nil then
			loaded[m] = "loading"
			local f = luau.load(m._text, { debugName = m._source, environment = env(m), injectGlobals = false })
			loaded[m] = f()
		end
		assert(loaded[m] ~= "loading", "circular require: " .. m._source)
		return loaded[m]
	end
	return e
end
local function mount(path, parent, name)
	local node
	if fs.isDir(path) then
		node = E.new("Folder"); node.Name = name
		for _, f in fs.readDir(path) do mount(path .. "/" .. f, node, (string.gsub(string.gsub(string.gsub(f, "%.luau$", ""), "%.server$", ""), "%.client$", ""))) end
	else
		node = E.new("ModuleScript"); node.Name = name; rawset(node, "_source", path); rawset(node, "_text", fs.readFile(path))
	end
	node.Parent = parent
	return node
end
mount(ROOT .. "src/shared", services.ReplicatedStorage, "Shared")
local remotes = E.new("Folder"); remotes.Name = "Remotes"; remotes.Parent = services.ReplicatedStorage
local project = require("@lune/serde").decode("json", fs.readFile(ROOT .. "default.project.json"))
for name, def in project.tree.ReplicatedStorage.Remotes do if type(def) == "table" then local r = E.new(def["$className"]); r.Name = name; r.Parent = remotes end end
local server = mount(ROOT .. "src/server", services.ServerScriptService, "Server")
local client = E.new("Folder"); client.Parent = E.game; mount(ROOT .. "src/client", client, "Client")
E.server, E.client, E.services = server, client.Client, services
function E.run(node) task.spawn(luau.load(node._text, { debugName = node._source, environment = env(node), injectGlobals = false })) end
function E.require(node) return env(node).require(node) end

-- Advances virtual time, firing frames at 30 fps.
local nextFrame = 0
function E.step(seconds, onFrame)
	local finish = E.now + seconds
	while E.now < finish do
		while queue[1] and queue[1].at <= math.min(nextFrame, finish) do
			local item = pop()
			if not item.dead then E.now = math.max(E.now, item.at); resume(item.thread, table.unpack(item.args, 1, item.args.n)) end
		end
		E.now = math.max(E.now, math.min(nextFrame, finish))
		if E.now >= nextFrame then
			nextFrame += 1/30
			if onFrame then onFrame(1/30) end
			Run.Heartbeat:Fire(1/30)
			if E.localPlayer then
				local list = {}; for _, b in binds do table.insert(list, b) end
				table.sort(list, function(a, b) return tostring(a.order) < tostring(b.order) end)
				for _, b in list do task.spawn(b.f, 1/30) end
			end
		end
	end
end
return E
