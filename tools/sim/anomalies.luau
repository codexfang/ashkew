local E = require("./engine")
local R = require("@lune/roblox")
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
E.meshMode = process.args[1] or "mesh"
local RS = E.services.ReplicatedStorage
E.localPlayer = E.join("Ava", 1); E.services.Players._p.LocalPlayer = E.localPlayer
E.require(E.server.MeshLibrary)
E.task.spawn(function() E.require(E.server.MeshLibrary).load() end); E.step(3)
local Kit = E.require(RS.Shared.RoomKit)
local Rooms = E.require(RS.Shared.RoomRegistry)
local Anomalies = E.require(RS.Shared.Anomalies)
local Perception = E.require(E.client.Perception)
local level = E.new("Folder"); level.Name = "Level"; level.Parent = E.workspace
local total, problems = 0, 0
local function snap(m) local o = {}; for _, d in m:GetDescendants() do local p = d._p
	o[d] = { p.CFrame, p.Size, p.Color, p.Transparency, p.Text, p.Brightness, p.TextColor3, p.CanCollide, p.Range } end; return o end
local function diff(a, b) -- roughly how visible the change is
	local score = 0
	for d, x in a do local y = b[d]
		local solid = d:IsA("BasePart") and ((x[4] or 0) < .98 or (y[4] or 0) < .98)
		if solid then
			local size = math.min(3, x[2].Magnitude)
			score += (x[1].Position - y[1].Position).Magnitude * 1 + (x[2] - y[2]).Magnitude * .7
			score += (1 - x[1].LookVector:Dot(y[1].LookVector) + 1 - x[1].UpVector:Dot(y[1].UpVector)) * size
			score += (math.abs(x[3].R - y[3].R) + math.abs(x[3].G - y[3].G) + math.abs(x[3].B - y[3].B)) * size * .5 + math.abs(x[4] - y[4]) * size * .6
		end
		if x[5] and x[5] ~= y[5] then score += 1 end
		if x[6] and d:IsA("Light") then score += math.abs(x[6] - y[6]) * .8 end
	end
	return score
end
for index, def in Rooms.list do
	local origin = R.CFrame.new(100 * index, 0, -300 * index)
	local f = E.new("Folder"); f.Name = "T_" .. def.id; f:SetAttribute("RoomId", def.id)
	local shell, objects = E.new("Folder"), E.new("Folder"); shell.Name, objects.Name = "Shell", "Objects"; shell.Parent = f; objects.Parent = f
	Kit.setOrigin(origin); def.build(shell, objects); f.Parent = level
	local perObject = {}
	for _, a in def.anomalies do
		total += 1; perObject[a.objectId] = (perObject[a.objectId] or 0) + 1
		local model = objects:FindFirstChild(a.objectId)
		if not model then print("NO OBJECT", def.id, a.id, a.objectId); problems += 1; continue end
		local before = snap(model)
		local seen = {}
		for _, t in { .3, .65, 1 } do
			Perception.apply(f.Name, { { id = a.id, intensity = t } })
			local s = diff(before, snap(model)); table.insert(seen, s)
			for _, d in model:GetDescendants() do if d:IsA("BasePart") and d._p.Transparency < .9 then
				local p = origin:PointToObjectSpace(d._p.CFrame.Position); local h = def.size / 2
				if math.abs(p.X) > h.X + .6 or math.abs(p.Z) > h.Z + .6 or p.Y > def.size.Y + 1 or p.Y < -4.2 then print("OUT OF ROOM", a.id, t, d.Name, p); problems += 1; break end
			end end
			Perception.apply(f.Name, {})
		end
		local left = diff(before, snap(model))
		if left > 0.02 then print("NOT RESTORED", a.id, left); problems += 1 end
		if seen[1] < .22 then print(string.format("TOO FAINT %s  %.2f %.2f %.2f", a.id, seen[1], seen[2], seen[3])); problems += 1 end
		if seen[3] < seen[1] * 1.25 + .2 then print(string.format("DOESN'T GROW %s  %.2f %.2f %.2f", a.id, seen[1], seen[2], seen[3])); problems += 1 end
	end
	local n = 0; for _ in perObject do n += 1 end
	print(string.format("%-9s %2d anomalies on %2d objects of %d, %d instances", def.id, #def.anomalies, n, #objects:GetChildren(), #f:GetDescendants()))
	for _, o in objects:GetChildren() do if not perObject[o.Name] then print("  no anomaly for", o.Name) end end
end
print("TOTAL", total, "problems", problems)
