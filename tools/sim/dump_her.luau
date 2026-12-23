-- usage: lune run tools/sim/dump_her <out.json>   The Housekeeper in each of her poses, from the real rig.
local E = require("./engine")
local R = require("@lune/roblox")
local process = require("@lune/process")
local fs, serde = require("@lune/fs"), require("@lune/serde")
E.meshMode = "mesh"
E.localPlayer = E.join("Ava", 1); E.services.Players._p.LocalPlayer = E.localPlayer
E.task.spawn(function() E.require(E.server.MeshLibrary).load() end); E.step(3)
local Rig = E.require(E.client.HerRig)
local rig = Rig.new("Her")
local out = {}
for name, pose in {
	walk = { lean = 0.12, reach = 0, tilt = 0.35, stride = 1.1, tremble = 0.15, crouch = 0.1 },
	held = { lean = 0.05, reach = 0.05, tilt = 0.75, stride = 0.4, tremble = 1.4, crouch = 0 },
	hunt = { lean = 0.55, reach = 1, tilt = 0.1, stride = 1.6, tremble = 0.5, crouch = 0.5 },
	scare = { lean = 0.3, reach = 1.1, tilt = 0.25, stride = 0, tremble = 3, crouch = 0 },
} do
	local head = rig:pose(R.CFrame.identity, pose, 3.21)
	local parts = {}
	for _, d in rig.model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, { n = d.Name, mesh = d._p.MeshName, c = { d.CFrame:GetComponents() }, s = { d.Size.X, d.Size.Y, d.Size.Z }, m = d.Material.Name or tostring(d.Material), col = { d.Color.R, d.Color.G, d.Color.B }, t = 0, shape = "Ball" })
		end
	end
	out[name] = { parts = parts, head = { head:GetComponents() } }
end
fs.writeFile(process.args[1], serde.encode("json", out))
