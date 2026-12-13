--!nocheck
-- App: client core. Holds the last server state, wraps every remote call,
-- owns panel routing, toasts and keyboard shortcuts.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Theme = require(ReplicatedStorage.Shared.Theme)
local UIBuild = require(ReplicatedStorage.UIAssets.UIBuild)

local App = {
	state = nil,
	player = Players.LocalPlayer,
	listeners = {},
	panels = {},
	panelOrder = {},
	currentPanel = nil,
	pending = {},
	ready = false,
}

App.ui = {}
-- Screen controls the tutorial arrow can point at. Controllers fill this in.
App.tutorialTargets = {}
local appliedTextScale = nil

local function playerGui()
	local gui = App.player:WaitForChild("PlayerGui", 5)
	if not gui then
		error("[RelicRush] App: PlayerGui did not appear within 5s.", 0)
	end
	return gui
end
App.playerGui = playerGui()

-- Return a ScreenGui in PlayerGui. The copy from StarterGui is used when it
-- arrives; if it never does, the client creates the ScreenGui so the UI still
-- loads. A missing screen is a loud error, not an endless wait.
function App.ensureGui(name, order, owner, timeout)
	local gui = App.playerGui and App.playerGui:WaitForChild(name, timeout or 2)
	if gui then
		if not gui:IsA("ScreenGui") then
			error(string.format("[RelicRush] %s: PlayerGui.%s exists but is a %s, not a ScreenGui.", owner or "App", name, gui.ClassName), 0)
		end
		return gui
	end
	if not App.playerGui then
		error(string.format("[RelicRush] %s: PlayerGui is missing, so %s cannot be created.", owner or "App", name), 0)
	end
	local created = Instance.new("ScreenGui")
	created.Name = name
	created.ResetOnSpawn = false
	created.IgnoreGuiInset = true
	created.DisplayOrder = order or 10
	created.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	created.Parent = App.playerGui
	return created
end

function App.request(action, payload, silent)
	if App.pending[action] then
		return false, nil
	end
	App.pending[action] = true
	local ok, result = pcall(function()
		return Net.Request:InvokeServer(action, payload or {})
	end)
	App.pending[action] = nil
	if not ok then
		if not silent then
			App.toast("Connection problem. Try again.", "error")
		end
		return false, nil
	end
	if type(result) ~= "table" then
		if not silent then
			App.toast("Unexpected server response.", "error")
		end
		return false, nil
	end
	if not result.ok then
		if result.error and not silent then
			App.toast(result.error, "warn")
		end
		return false, result
	end
	return true, result.data
end

function App.toast(text, kind)
	if App.ui.toast then
		App.ui.toast(text, kind)
	end
end

function App.applyState(state)
	if type(state) ~= "table" then
		return
	end
	App.state = state
	App.ready = true
	for _, listener in ipairs(App.listeners) do
		local ok, err = pcall(listener, state)
		if not ok then
			warn("[RelicRush] state listener error: " .. tostring(err))
		end
	end
	if App.currentPanel then
		local panel = App.panels[App.currentPanel]
		if panel and panel.render then
			panel.render(state)
		end
	end
end

function App.onState(listener)
	table.insert(App.listeners, listener)
	if App.state then
		listener(App.state)
	end
	return {
		disconnect = function()
			for index, candidate in ipairs(App.listeners) do
				if candidate == listener then
					table.remove(App.listeners, index)
					break
				end
			end
		end,
	}
end

function App.registerPanel(name, def)
	def.name = name
	def.gui.Enabled = false
	App.panels[name] = def
	table.insert(App.panelOrder, name)
	if def.modal then
		def.modal.close.Activated:Connect(function()
			App.closePanel()
		end)
		def.modal.root.Backdrop.Activated:Connect(function()
			App.closePanel()
		end)
	end
end

function App.closePanel()
	if not App.currentPanel then
		return
	end
	local panel = App.panels[App.currentPanel]
	if panel then
		panel.gui.Enabled = false
	end
	App.currentPanel = nil
end

function App.openPanel(name)
	local panel = App.panels[name]
	if not panel then
		return
	end
	-- The extraction overlay owns the screen while a dig is running.
	if App.modalBlocked then
		return
	end
	if App.currentPanel == name then
		App.closePanel()
		return
	end
	App.closePanel()
	App.currentPanel = name
	panel.gui.Enabled = true
	if panel.render and App.state then
		panel.render(App.state)
	end
end

function App.start()
	local Loading = require(script.Parent.Loading)
	local HUD = require(script.Parent.HUD)
	local Scanner = require(script.Parent.Scanner)
	local Extraction = require(script.Parent.Extraction)
	local Panels = require(script.Parent.Panels)
	local WorldLabels = require(script.Parent.WorldLabels)
	local PlayerLabels = require(script.Parent.PlayerLabels)
	local TutorialGuide = require(script.Parent.TutorialGuide)
	local CameraIntro = require(script.Parent.CameraIntro)
	local Audio = require(script.Parent.Audio)
	local TextScale = require(script.Parent.TextScale)
	local Atmosphere = require(script.Parent.Atmosphere)
	local Effects = require(script.Parent.Effects)

	-- The cover goes up first, so the empty sky is never visible.
	Loading.init(App)
	HUD.init(App)
	WorldLabels.init(App)
	PlayerLabels.init(App)
	Scanner.init(App)
	Extraction.init(App)
	Panels.init(App)
	TextScale.init(App)
	Audio.init(App)
	TutorialGuide.init(App)
	CameraIntro.init(App)
	Atmosphere.init(App)
	Effects.init(App)

	App.onState(function(state)
		local scale = state.settings and state.settings.textScale
		if scale ~= appliedTextScale then
			appliedTextScale = scale
			TextScale.apply(App.playerGui, state.settings)
		end
	end)

	Net.Push.OnClientEvent:Connect(function(kind, payload)
		if kind == "state" then
			App.applyState(payload)
		elseif kind == "toast" then
			App.toast(payload.text, payload.kind)
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.M then
			App.openPanel("MapUI")
		elseif key == Enum.KeyCode.C then
			App.openPanel("CatalogueUI")
		elseif key == Enum.KeyCode.E then
			App.openPanel("EquipmentUI")
		elseif key == Enum.KeyCode.R then
			App.openPanel("ResearchUI")
		elseif key == Enum.KeyCode.O then
			App.openPanel("OutpostUI")
		elseif key == Enum.KeyCode.K then
			App.openPanel("ContractUI")
		elseif key == Enum.KeyCode.P then
			App.openPanel("ProfileUI")
		elseif key == Enum.KeyCode.S then
			App.openPanel("SettingsUI")
		elseif key == Enum.KeyCode.Escape then
			App.closePanel()
		end
	end)

	task.spawn(function()
		-- The server pushes state on join. If that packet was missed, ask once.
		for _ = 1, 40 do
			if App.ready then
				return
			end
			local ok, data = App.request("Sync", {}, true)
			if ok and data then
				App.applyState(data)
				return
			end
			task.wait(1)
		end
	end)
end

return App
