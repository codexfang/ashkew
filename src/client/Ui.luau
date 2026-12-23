--!strict
-- Tiny helpers and the shared look: typewriter print, brass and paper, neon for danger.

local Ui = {}

Ui.PAPER = Color3.fromRGB(226, 214, 182)
Ui.INK = Color3.fromRGB(44, 34, 28)
Ui.TEXT = Color3.fromRGB(236, 228, 208)
Ui.DIM = Color3.fromRGB(158, 148, 130)
Ui.DARK = Color3.fromRGB(14, 12, 12)
Ui.BRASS = Color3.fromRGB(214, 172, 92)
Ui.RED = Color3.fromRGB(255, 62, 48)
Ui.GREEN = Color3.fromRGB(124, 236, 150)

Ui.TYPE = Enum.Font.SpecialElite
Ui.SIGN = Enum.Font.GothamBlack

function Ui.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Ui.label(props: { [string]: any }, children: { Instance }?): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Ui.TYPE,
		TextSize = 20,
		TextColor3 = Ui.TEXT,
		Text = "",
	}
	for key, value in props do
		base[key] = value
	end
	return Ui.new("TextLabel", base, children)
end

function Ui.stroke(thickness: number, transparency: number?): UIStroke
	return Ui.new("UIStroke", { Thickness = thickness * 0.55, Color = Color3.new(0, 0, 0), Transparency = transparency or 0.45 })
end

function Ui.corner(radius: number): UICorner
	return Ui.new("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Ui.screen(name: string, order: number, parent: Instance): ScreenGui
	return Ui.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = parent,
	})
end

return Ui
