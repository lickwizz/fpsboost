-- Локальный FPS Boost (Luau) с возможностью отката
local Lighting = game:GetService("Lighting")

local FpsBoost = {
	enabled = false,
	saved = {},
}

local function captureAndApply()
	local saved = {
		quality = nil,
		globalShadows = Lighting.GlobalShadows,
		descendants = {},
	}

	pcall(function()
		saved.quality = settings().Rendering.QualityLevel
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
	end)

	pcall(function()
		Lighting.GlobalShadows = false
	end)

	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
			saved.descendants[obj] = obj.Enabled
			obj.Enabled = false
		elseif obj:IsA("Decal") or obj:IsA("Texture") then
			saved.descendants[obj] = obj.Transparency
			obj.Transparency = 1
		elseif obj:IsA("BasePart") then
			saved.descendants[obj] = obj.CastShadow
			obj.CastShadow = false
		end
	end

	-- Подхват новых эффектов/деталей при активном бусте
	if not FpsBoost.conn then
		FpsBoost.conn = workspace.DescendantAdded:Connect(function(obj)
			if not FpsBoost.enabled then return end
			if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
				FpsBoost.saved.descendants[obj] = obj.Enabled
				obj.Enabled = false
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				FpsBoost.saved.descendants[obj] = obj.Transparency
				obj.Transparency = 1
			elseif obj:IsA("BasePart") then
				FpsBoost.saved.descendants[obj] = obj.CastShadow
				obj.CastShadow = false
			end
		end)
	end

	FpsBoost.saved = saved
end

local function restore()
	if FpsBoost.conn then
		FpsBoost.conn:Disconnect()
		FpsBoost.conn = nil
	end

	local saved = FpsBoost.saved
	if not saved or not saved.descendants then return end

	if saved.quality ~= nil then
		pcall(function()
			settings().Rendering.QualityLevel = saved.quality
		end)
	end

	if saved.globalShadows ~= nil then
		pcall(function()
			Lighting.GlobalShadows = saved.globalShadows
		end)
	end

	for obj, prev in pairs(saved.descendants) do
		if obj and obj.Parent then
			pcall(function()
				if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
					obj.Enabled = prev
				elseif obj:IsA("Decal") or obj:IsA("Texture") then
					obj.Transparency = prev
				elseif obj:IsA("BasePart") then
					obj.CastShadow = prev
				end
			end)
		end
	end

	FpsBoost.saved = {}
end

function FpsBoost.set(state: boolean)
	FpsBoost.enabled = state
	if state then
		captureAndApply()
	else
		restore()
	end
end

-- Пример вызова:
-- FpsBoost.set(true)  -- включить буст
-- FpsBoost.set(false) -- вернуть как было
