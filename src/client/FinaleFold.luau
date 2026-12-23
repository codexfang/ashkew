--!strict
-- The last hallway folding up behind you: each slice buckles and swallows its lights as
-- the Housekeeper passes through it. Visual only; the floor you stand on never moves.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attr = require(ReplicatedStorage.Shared.Attr)
local HerClient = require(script.Parent.HerClient)

local FinaleFold = {}

type Slice = { model: Model, s: number, home: CFrame, twist: number, lit: boolean, lights: { Light } }
local slices: { [Instance]: Slice } = {}

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local lights = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Light") then
			table.insert(lights, d)
		end
	end
	local s = Attr.number(model, "S")
	slices[model] = { model = model, s = s, home = model:GetPivot(), twist = if (s // 20) % 2 == 0 then 1 else -1, lit = true, lights = lights }
end

function FinaleFold.start()
	for _, model in CollectionService:GetTagged("FoldSlice") do
		add(model)
	end
	CollectionService:GetInstanceAddedSignal("FoldSlice"):Connect(function(model)
		task.defer(add, model)
	end)
	CollectionService:GetInstanceRemovedSignal("FoldSlice"):Connect(function(model)
		slices[model] = nil
	end)
	RunService.Heartbeat:Connect(function()
		if ReplicatedStorage:GetAttribute("Phase") ~= "Chase" then
			return
		end
		local at = HerClient.folding
		for _, slice in slices do
			local past = at - slice.s
			if past > 8 and past < 70 then
				local t = math.clamp((past - 8) / 45, 0, 1)
				local ease = t * t
				slice.model:PivotTo(slice.home * CFrame.new(0, 9 * ease, 0) * CFrame.Angles(ease * 0.7, 0, slice.twist * ease * 2.4))
			end
			if slice.lit and past > -6 then
				slice.lit = false
				for _, light in slice.lights do
					light.Brightness = 0
				end
			end
		end
	end)
end

return FinaleFold
