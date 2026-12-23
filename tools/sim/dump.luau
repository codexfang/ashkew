-- usage: lune run tools/sim/dump <out.json> <seed> [plain] [AnomalyId=strength ...]
local E = require("./engine")
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
E.meshMode = "mesh"; E.seed = tonumber(process.args[2]) or 1
if process.args[3] == "plain" then E.meshMode = "plain" end
E.run(E.server.Main); E.step(14)
-- Extra arguments of the form AnomalyId=0.8 are applied to the level before it is dumped.
for i = 3, #process.args do
	local id, t = string.match(process.args[i], "^(%w+)=([%d%.]+)$")
	if id then
		local a = E.require(E.services.ReplicatedStorage.Shared.Anomalies).byId[id]
		for _, room in E.workspace.Level:GetChildren() do
			local objects = room:FindFirstChild("Objects")
			for _, b in if objects then E.require(E.services.ReplicatedStorage.Shared.Anomalies).forRoom(room:GetAttribute("RoomId")) else {} do
				if b.id == id then a.apply(objects:FindFirstChild(a.objectId), tonumber(t)) end
			end
		end
	end
end
local out = {}
local function group(folder)
	local g = { name = folder.Name, parts = {}, room = folder:GetAttribute("RoomId") }
	for _, d in folder:GetDescendants() do
		local p = d._p
		if p.CFrame and p.Size then
			local item = { n = p.Name, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.CFrame:GetComponents() }, col = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, r = p.Reflectance, shape = if d._class == "Part" and p.Shape then p.Shape.Name else d._class, mesh = p.MeshName }
			for _, k in d._kids do
				if k:IsA("Light") then item.light = { k = k._class, b = k.Brightness, r = k.Range, col = { k.Color.R, k.Color.G, k.Color.B }, a = k.Angle, f = k._p.Face and k._p.Face.Name, sh = k.Shadows } end
				if k._class == "Decal" then item.stain = { 1 - k.Transparency, k.Color3.R, k.Color3.G, k.Color3.B, k.Face.Name } end
				if k._class == "SurfaceGui" then local l = k._kids[1]; item.text = { l.Text, k.Face.Name, l.TextColor3.R, l.TextColor3.G, l.TextColor3.B, k.LightInfluence, l.Rotation } end
			end
			table.insert(g.parts, item)
		end
	end
	return g
end
table.insert(out, group(E.workspace.Lot))
for _, f in E.workspace.Level:GetChildren() do table.insert(out, group(f)) end
fs.writeFile(process.args[1], serde.encode("json", out))
