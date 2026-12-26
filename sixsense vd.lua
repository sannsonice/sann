-- SixSense (rebuilt) loader, wave 1
-- Runs the features that were recovered and rebuilt as plain Luau inside the public Obsidian UI library.
--
--   * The original sixsense UI library is fetched from the author's server behind the licence flow and is wrapped by the original's
--     obfuscator in the capture, so it is NOT used here. This file uses stock Obsidian (deivid's open source library) instead.
--     To use another copy of the library, set getgenv().SixSenseUILib to the library table (or a function returning it) before running.
--   * No licence / HWID / key code is part of this file and nothing here talks to the author's servers.
--   * Premium gates removed: all controls are free. Some visuals/stubs may still lack full behaviour.
--   * Waves 1-3 = features whose helpers are only Roblox services plus a few host helpers that were read from the original
--     (role detection, killer check, the speed lock). Aim / parry / skill check features that need the game's own helper tables come next.
--
-- Menu key: End (same as the original). Everything starts OFF.

-- ============================================================================================
-- Place gate (custom — not recovered from deobfuscation)
-- Only loads on Violence District place IDs below. Added by hand for safety, not from the original.
-- ============================================================================================
do
	local ALLOWED_PLACES = {
		[93978595733734] = true, -- Violence District (main)
		[9245727061] = true,     -- Violence District (alt / testing)
	}
	local placeId = game.PlaceId
	if not ALLOWED_PLACES[placeId] then
		warn(("[SixSense] blocked: place %s is not supported (allowed: 93978595733734, 9245727061)"):format(tostring(placeId)))
		return
	end
end

-- bundled by build.py: each recovered module is wrapped in a function that returns its table (M)
local Modules = {}
Modules.AntiKnockeddown = function()
-- Anti-Knockeddown ("god mode", survivor)
--   toggle SurvivorGodMode "Anti-Knockeddown", default off, tooltip: survive longer in tight situations
--   (no Premium flag on it)
--
-- Rebuilt from lifted proto 481 (toggle callback), native 1895 (the per-frame callback) and proto 100496 (restore).
-- While on, every Heartbeat: the local humanoid is topped up to MaxHealth and the game's SpectateEvent remote is fired with true.
-- Turning it off disconnects, fires SpectateEvent with false and shows a notification.
--
-- D: RunService, LocalPlayer, ReplicatedStorage, library (:Notify), state (the shared VDSurvivorState table that keeps the connection
--    as clientGodModeConn2), guard(fn) optional wrapper applied to the Heartbeat callback (the original passes an unnamed one)

local M = {}

M.Defaults = { SurvivorGodMode = false }
M.Tooltip = "survive longer in tight situations"
M.EnabledMessage = "god mode: enabled"
M.DisabledMessage = "god mode: disabled"
M.NotifySeconds = 2

local function fireSpectate(ReplicatedStorage, value)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes then
		local game = remotes:FindFirstChild("Game")
		if game then
			local event = game:FindFirstChild("SpectateEvent")
			if event then
				event:FireServer(value)
			end
		end
	end
end

function M.new(D)
	local state = D.state
	local F = {}
	if not state.clientGodModeConn2 then
		state.clientGodModeConn2 = nil
	end

	-- per-frame callback (native 1895)
	function F.onHeartbeat()
		local character = D.LocalPlayer.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Health = humanoid.MaxHealth
			end
			pcall(function()
				fireSpectate(D.ReplicatedStorage, true)
			end)
		end
	end

	-- toggle callback (proto 481)
	function F.setEnabled(value)
		if value then
			local callback = D.guard and D.guard(F.onHeartbeat) or F.onHeartbeat
			state.clientGodModeConn2 = D.RunService.Heartbeat:Connect(callback)
			D.library:Notify(M.EnabledMessage, M.NotifySeconds)
			return
		end
		local connection = state.clientGodModeConn2
		if connection then
			connection:Disconnect()
			state.clientGodModeConn2 = nil
		end
		pcall(function()
			fireSpectate(D.ReplicatedStorage, false)
		end)
		D.library:Notify(M.DisabledMessage, M.NotifySeconds)
	end

	return F
end

return M

end

Modules.NoSlowdown = function()
-- No Slowdown (two separate toggles)
--   Survivor: SurvivorNoSlowdown "No Slowdown", default off, tooltip: removes speed penalties from various effects
--   Killer:   KillerNoSlowdown   "No Slowdown", default off, tooltip: remove killer movement slowdown effects
--   (no Premium flag on either)
--
-- Rebuilt from lifted protos 489 + 100561 (survivor) and 349 + 100362 + 102894 (killer).
-- Both toggles start a loop that runs every 0.1 s until the toggle is off again.
--   Survivor loop: unless Chained / ChainReeling, and unless the host's _isSpeedLocked() says the speed is locked, clears the
--     Hindered / Exhausted / Slowed / Stunned / IsSlowed attributes, sets SpeedPenalty to 0, lifts WalkSpeed to 16
--     (not while FakeKnockEnabled), and raises a SpeedMultiplier attribute below 1 back to 1.
--   Killer loop: lifts WalkSpeed to at least 16 (inside a pcall).
--
-- D: LocalPlayer, library (:Notify), toggles (the UI toggle table: toggles.SurvivorNoSlowdown.Value / toggles.KillerNoSlowdown.Value),
--    hub (shared table: SurvivorNoSlowdownEnabled / KillerNoSlowdownEnabled flags, optional _isSpeedLocked(), FakeKnockEnabled)

local M = {}

M.Defaults = { SurvivorNoSlowdown = false, KillerNoSlowdown = false }
M.SurvivorTooltip = "removes speed penalties from various effects"
M.KillerTooltip = "remove killer movement slowdown effects"
M.Interval = 0.1
M.MinWalkSpeed = 16
M.NotifySeconds = 2
M.ClearedFlags = { "Hindered", "Exhausted", "Slowed", "Stunned", "IsSlowed" }

function M.new(D)
	local LocalPlayer, hub, toggles = D.LocalPlayer, D.hub, D.toggles
	local F = {}

	-- survivor loop (proto 100561)
	local function survivorLoop()
		while true do
			local toggle = toggles.SurvivorNoSlowdown
			if not toggle then
				return
			end
			if not toggle.Value then
				return
			end
			local character = LocalPlayer.Character
			local humanoid
			if character then
				humanoid = character:FindFirstChild("Humanoid")
			end
			if character and humanoid then
				if not character:GetAttribute("Chained") then
					if not character:GetAttribute("ChainReeling") then
						local locked = false
						if hub._isSpeedLocked then
							locked = hub._isSpeedLocked()
						end
						if not locked then
							for _, name in ipairs(M.ClearedFlags) do
								character:SetAttribute(name, false)
							end
							character:SetAttribute("SpeedPenalty", 0)
							if not hub.FakeKnockEnabled then
								if humanoid.WalkSpeed < M.MinWalkSpeed then
									humanoid.WalkSpeed = M.MinWalkSpeed
								end
							end
							local multiplier = character:GetAttribute("SpeedMultiplier")
							if multiplier then
								if multiplier < 1 then
									character:SetAttribute("SpeedMultiplier", 1)
								end
							end
						end
					end
				end
			end
			task.wait(M.Interval)
		end
	end

	-- one killer pass (proto 102894)
	local function killerPass()
		local character = LocalPlayer.Character
		if character then
			local humanoid = character:FindFirstChild("Humanoid")
			if humanoid then
				if humanoid.WalkSpeed < M.MinWalkSpeed then
					humanoid.WalkSpeed = M.MinWalkSpeed
				end
			end
		end
	end

	-- killer loop (proto 100362)
	local function killerLoop()
		while true do
			local toggle = toggles.KillerNoSlowdown
			if not toggle then
				return
			end
			if not toggle.Value then
				return
			end
			pcall(killerPass)
			task.wait(M.Interval)
		end
	end

	-- toggle callbacks (protos 489 and 349)
	function F.setSurvivorEnabled(value)
		hub.SurvivorNoSlowdownEnabled = value
		if value then
			task.spawn(survivorLoop)
		end
		D.library:Notify(value and "no slowdown: enabled" or "no slowdown: disabled", M.NotifySeconds)
	end

	function F.setKillerEnabled(value)
		hub.KillerNoSlowdownEnabled = value
		if value then
			task.spawn(killerLoop)
		end
		D.library:Notify(value and "no slowdown: enabled" or "no slowdown: disabled", M.NotifySeconds)
	end

	return F
end

return M

end

Modules.NoPalletStun = function()
-- No Pallet Stun
--   toggle NoPalletStun "No Pallet Stun", default off, tooltip: no more pallet stuns   (no Premium flag)
--
-- Rebuilt from lifted protos 355 (toggle), 235 (one-time setup), 101869 (remote lookup) and 105298 (loop).
-- While the toggle is on, every 0.5 s: if your Humanoid's WalkSpeed is exactly 0 (the stun freeze), fire the game's
-- ReplicatedStorage.Remotes.Pallet.Jason.Stunover RemoteEvent with no arguments.
--
-- D: LocalPlayer, library (:Notify), hub (shared table: NoPalletStunEnabled / NoPalletStunSetup flags).
-- Other globals used: game, task.

local M = {}

M.Defaults = { NoPalletStun = false }
M.Tooltip = "no more pallet stuns"
M.Interval = 0.5
M.NotifySeconds = 2

function M.new(D)
	local LocalPlayer, library, hub = D.LocalPlayer, D.library, D.hub
	local F = {}

	-- loop (proto 105298); runs for the rest of the session, only acts while the flag is on
	local function stunLoop(remote)
		while true do
			if hub.NoPalletStunEnabled then
				if LocalPlayer.Character then
					local humanoid = LocalPlayer.Character:FindFirstChild("Humanoid")
					if humanoid then
						if humanoid.WalkSpeed == 0 then
							remote:FireServer()
						end
					end
				end
			end
			task.wait(M.Interval)
		end
	end

	-- remote lookup (proto 101869)
	local function locate()
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		-- "RemoteEvents" is tried first; only the case where it is missing was seen in the trace
		local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents") or ReplicatedStorage:FindFirstChild("Remotes")
		local pallet = remotes and remotes:FindFirstChild("Pallet")
		local jason = pallet and pallet:FindFirstChild("Jason")
		local stunover = jason and jason:FindFirstChild("Stunover")
		local stunAbility = jason and jason:FindFirstChild("StunAbility")
		if stunover then
			if stunover:IsA("RemoteEvent") then
				-- only "no StunAbility remote" was seen; with one present the original takes an unrecorded branch (assumed: do nothing)
				if not stunAbility then
					task.spawn(stunLoop, stunover)
				end
			end
		end
	end

	-- one-time setup (proto 235)
	local function setup()
		if hub.NoPalletStunSetup then
			return
		end
		hub.NoPalletStunSetup = true
		task.spawn(locate)
	end

	-- toggle callback (proto 355)
	function F.setEnabled(value)
		hub.NoPalletStunEnabled = value
		if value then
			setup()
		end
		library:Notify(value and "no pallet stun: enabled" or "no pallet stun: disabled", M.NotifySeconds)
	end

	return F
end

return M

end

Modules.AntiBlind = function()
-- Anti Blind
--   toggle AntiBlind "Anti Blind", default off, tooltip: reduce flashlight blindness effects on your screen.   (no Premium flag)
--
-- Rebuilt from lifted protos 356 (toggle), 195 (setter), 193 (cleanup), 194 (suppress one instance),
-- 103743 (scan a root), 105309 / 106195 (DescendantAdded handler), 107394 (property-changed guard).
--
-- While on, it scans LocalPlayer and workspace (and every descendant added later) and switches off the flashlight-blind visuals:
--   GuiObject named "Blind"                         -> Visible = false, BackgroundTransparency = 1
--   GuiObject named "Overlay" next to a "Flash"     -> Visible = false       (its parent has a child named "Flash")
--   PostEffect named "FlashBlindColor"/"FlashBlindBlur" -> Enabled = false
-- The original values are remembered and a property-changed guard keeps the new value in place; turning it off (or unloading) restores everything.
--
-- D: LocalPlayer, library (:Notify, :OnUnload), hub (shared table: AntiBlindEnabled flag; hub.SetAntiBlind is set to F.setAntiBlind).
-- Other globals used: workspace, task.

local M = {}

M.Defaults = { AntiBlind = false }
M.Tooltip = "reduce flashlight blindness effects on your screen."
M.NotifySeconds = 2

function M.new(D)
	local LocalPlayer, library, hub = D.LocalPlayer, D.library, D.hub
	local F = {}
	local rootConnections = {} -- DescendantAdded connections
	local saved = {} -- [instance] = { Values = { prop = original }, Connections = { ... } }

	-- proto 193
	function F.cleanup()
		hub.AntiBlindEnabled = false
		for _, connection in ipairs(rootConnections) do
			connection:Disconnect()
		end
		table.clear(rootConnections)
		for instance, record in pairs(saved) do
			for _, connection in ipairs(record.Connections) do
				connection:Disconnect()
			end
			if instance.Parent then
				for property, value in pairs(record.Values) do
					instance[property] = value
				end
			end
		end
		table.clear(saved)
	end

	-- proto 194
	local function suppress(instance)
		if not hub.AntiBlindEnabled then
			return
		end
		if saved[instance] then
			return
		end
		local properties
		if instance:IsA("GuiObject") and instance.Name == "Blind" then
			properties = {}
			properties.Visible = false
			properties.BackgroundTransparency = 1
		elseif instance:IsA("GuiObject") and instance.Name == "Overlay" and instance.Parent and instance.Parent:FindFirstChild("Flash") then
			properties = {}
			properties.Visible = false
		elseif instance.Name == "FlashBlindColor" or instance.Name == "FlashBlindBlur" then
			if instance:IsA("PostEffect") then
				properties = {}
				properties.Enabled = false
			end
		end
		if not properties then
			return
		end
		local record = { Values = {}, Connections = {} }
		saved[instance] = record
		for property, newValue in pairs(properties) do
			record.Values[property] = instance[property]
			local connections = record.Connections
			local connection = instance:GetPropertyChangedSignal(property):Connect(function() -- proto 107394
				if hub.AntiBlindEnabled then
					if instance[property] ~= newValue then
						record.Values[property] = instance[property]
						instance[property] = newValue
					end
				end
			end)
			connections[#connections + 1] = connection
			instance[property] = newValue
		end
	end
	F.suppress = suppress

	-- proto 103743
	local function scan(root)
		rootConnections[#rootConnections + 1] = root.DescendantAdded:Connect(function(descendant) -- protos 105309 / 106195
			suppress(descendant)
			task.defer(function()
				if hub.AntiBlindEnabled then
					if descendant.Parent then
						suppress(descendant)
					end
				end
			end)
		end)
		for _, descendant in ipairs(root:GetDescendants()) do
			suppress(descendant)
		end
	end

	-- proto 195 (hub.SetAntiBlind)
	function F.setAntiBlind(value)
		F.cleanup()
		hub.AntiBlindEnabled = value
		if value then
			scan(LocalPlayer)
			scan(workspace)
		end
	end

	-- proto 356 (toggle callback)
	function F.setEnabled(value)
		hub.SetAntiBlind(value)
		library:Notify(value and "anti blind: enabled" or "anti blind: disabled", M.NotifySeconds)
	end

	hub.SetAntiBlind = F.setAntiBlind
	hub.AntiBlindEnabled = false
	library:OnUnload(F.cleanup)

	return F
end

return M

end

Modules.AntiChase = function()
-- AntiChase (reconstruction): mutes chase / suspense / threat music, leaves every other sound alone
--   Anti-Chase (toggle, default off, tooltip "mute chase and suspense music while keeping other sounds.")
--
-- Plain Luau rewritten from the lifted guest protos of the Anti-Chase group (459-463, 106769, 104449; flag "AntiChase").
--
-- What it does:
--   * When switched on, everything under workspace, SoundService and the LocalPlayer is scanned once and watched for new descendants
--     (DescendantAdded), including descendants that appear later; every instance that counts as threat music is muted (Volume = 0)
--     and its original volume is remembered.
--   * While muted, if the game raises the volume again the volume is stored as the new "original" and set back to 0.
--   * New instances are checked right away and once more on the next task.defer, because the game often fills in the name / bus after parenting.
--   * Switching it off (or unloading) disconnects everything and puts every muted instance's remembered volume back (only if it still has a parent).
--
-- What counts as chase / threat music (isThreatMusic):
--   * AudioFader: its parent is named "ThreatMusic".
--   * Sound and AudioPlayer: attribute Bus == "ThreatMusic"; or a lowercase name containing "chase" or "suspense", or equal to "heartbeat";
--     or (Sound) a SoundGroup whose lowercase name is "chase".
--   * Any other class: not threat music.
--
-- D (dependencies, supplied by the host script):
--   LocalPlayer, library (:OnUnload(fn)), workspace (default the global), SoundService (default game:GetService("SoundService")),
--   defer (default task.defer), settings (optional table flag -> value, default M.Defaults)

local M = {}

M.Defaults = {
	AntiChase = false, -- toggle "Anti-Chase"
}

M.ChaseWords = { "chase", "suspense" }
M.HeartbeatName = "heartbeat"
M.ThreatBus = "ThreatMusic"
M.ThreatFolder = "ThreatMusic"

function M.new(D)
	local library = D.library
	local LocalPlayer = D.LocalPlayer
	local world = D.workspace or workspace
	local soundService = D.SoundService or game:GetService("SoundService")
	local defer = D.defer or task.defer

	local enabled = false
	local connections = {}
	local records = {}
	local F = {}

	-- predicate (proto 460) ---------------------------------------------------------------------------------------------------------------
	function F.isThreatMusic(inst)
		if inst:IsA("AudioFader") then
			local parent = inst.Parent
			if parent then
				return inst.Parent.Name == M.ThreatFolder
			end
			return parent
		end
		if not inst:IsA("Sound") then
			if not inst:IsA("AudioPlayer") then
				return false
			end
		end
		if inst:GetAttribute("Bus") == M.ThreatBus then
			return true
		end
		local name = inst.Name:lower()
		if name:find(M.ChaseWords[1], 1, true) then
			return true
		elseif name:find(M.ChaseWords[2], 1, true) then
			return true
		elseif name == M.HeartbeatName then
			return true
		end
		local isSound = inst:IsA("Sound")
		if isSound then
			if inst.SoundGroup then
				return inst.SoundGroup.Name:lower() == "chase"
			end
			return inst.SoundGroup
		end
		return isSound
	end
	local isThreatMusic = F.isThreatMusic

	-- put everything back (proto 459) -------------------------------------------------------------------------------------------------------
	function F.restore()
		enabled = false
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		table.clear(connections)
		for inst, record in pairs(records) do
			for _, connection in ipairs(record.Connections) do
				connection:Disconnect()
			end
			if inst.Parent then
				inst.Volume = record.Volume
			end
		end
		table.clear(records)
	end
	local restore = F.restore

	-- mute one instance if it is threat music (protos 461, 106769) ----------------------------------------------------------------------------
	function F.mute(inst)
		if enabled then
			if records[inst] then
				return
			end
			if isThreatMusic(inst) then
				local record = { Volume = inst.Volume, Connections = {} }
				records[inst] = record
				record.Connections[1] = inst:GetPropertyChangedSignal("Volume"):Connect(function()
					if enabled then
						if inst.Volume ~= 0 then
							record.Volume = inst.Volume
							inst.Volume = 0
						end
					end
				end)
				inst.Volume = 0
			end
		end
	end
	local mute = F.mute

	-- DescendantAdded handler (proto 462, 104449) -------------------------------------------------------------------------------------------------
	function F.onDescendantAdded(inst)
		mute(inst)
		defer(function()
			if enabled then
				if inst.Parent then
					mute(inst)
				end
			end
		end)
	end

	-- the toggle callback (proto 463) ------------------------------------------------------------------------------------------------------------
	function F.setEnabled(value)
		restore()
		enabled = value
		if value then
			for _, container in ipairs({ world, soundService, LocalPlayer }) do
				connections[#connections + 1] = container.DescendantAdded:Connect(F.onDescendantAdded)
				for _, inst in ipairs(container:GetDescendants()) do
					mute(inst)
				end
			end
		end
	end

	function F.unload()
		restore()
	end

	library:OnUnload(restore)
	return F
end

return M

end

Modules.FakeKnock = function()
-- Fake Knock
--   FakeKnock     "Fake Knock", default off, tooltip: look knocked down to bait the killer
--   FakeKnockKey  key picker "Fake Knock", default 'None', Mode 'Toggle', SyncToggleState true
--   (no Premium flag on either)
--
-- Rebuilt from lifted protos 482 (toggle callback), 106465 (enable), 101391 (cleanup), 100354 (delayed state reset),
-- 104911 (untoggle when not a survivor) and native 6042 (per-frame animation switch).
--
-- While on, the survivor plays a knocked-down (crawl) idle animation, and swaps to a crawl-walk animation whenever the
-- character is moving. Both are Action4 priority and looped. The speed lock helper from the host (hub._setSpeedLock(4))
-- is used to keep the speed from being overwritten, and the chase remote is told the player stopped running.
--
-- D: LocalPlayer, library (:Notify), toggles (UI toggle table), hub (shared table), getRole() -> string,
--    ReplicatedStorage, RunService, guard (optional wrapper around the Heartbeat callback, defaults to identity)
--    Globals used: Instance, Enum, task, pcall, ipairs

local M = {}

M.Defaults = { FakeKnock = false, FakeKnockKey = "None" }
M.Tooltip = "look knocked down to bait the killer"
M.IdleAnimationId = "rbxassetid://126526181422628"
M.WalkAnimationId = "rbxassetid://78719043959654"
M.FadeTime = 0.2
M.MoveThreshold = 0.1
M.SpeedLockLevel = 4
M.DefaultWalkSpeed = 16
M.NotifySeconds = 2

function M.new(D)
	local LocalPlayer, library, toggles, hub = D.LocalPlayer, D.library, D.toggles, D.hub
	local getRole, ReplicatedStorage, RunService = D.getRole, D.ReplicatedStorage, D.RunService
	local guard = D.guard or function(fn) return fn end
	local F = {}

	-- ReplicatedStorage.Remotes.Chase.Runevent (nil when any link is missing)
	local function runEvent()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if not remotes then
			return nil
		end
		local chase = remotes:FindFirstChild("Chase")
		if not chase then
			return nil
		end
		return chase:FindFirstChild("Runevent")
	end

	-- native 6042: runs every Heartbeat
	local function tick()
		if not hub.FakeKnockEnabled then
			return
		end
		pcall(function()
			local character = LocalPlayer.Character
			if not character then
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if not humanoid then
				return
			end
			local idle, walk = hub._fakeKnockIdleTrack, hub._fakeKnockWalkTrack
			if humanoid.MoveDirection.Magnitude > M.MoveThreshold then
				if not walk.IsPlaying then
					walk:Play(M.FadeTime)
				end
				if idle.IsPlaying then
					idle:Stop(M.FadeTime)
				end
			else
				if not idle.IsPlaying then
					idle:Play(M.FadeTime)
				end
				if walk.IsPlaying then
					walk:Stop(M.FadeTime)
				end
			end
		end)
	end

	-- proto 106465
	local function enable()
		local character = LocalPlayer.Character
		if not character then
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return
		end
		hub._fakeKnockOrigSpeed = humanoid.WalkSpeed
		local event = runEvent()
		if event then
			event:FireServer(character, false)
		end
		if hub._setSpeedLock then
			hub._setSpeedLock(M.SpeedLockLevel)
		end
		local idleAnim = Instance.new("Animation")
		idleAnim.AnimationId = M.IdleAnimationId
		hub._fakeKnockIdleTrack = animator:LoadAnimation(idleAnim)
		hub._fakeKnockIdleTrack.Priority = Enum.AnimationPriority.Action4
		hub._fakeKnockIdleTrack.Looped = true
		local walkAnim = Instance.new("Animation")
		walkAnim.AnimationId = M.WalkAnimationId
		hub._fakeKnockWalkTrack = animator:LoadAnimation(walkAnim)
		hub._fakeKnockWalkTrack.Priority = Enum.AnimationPriority.Action4
		hub._fakeKnockWalkTrack.Looped = true
		hub._fakeKnockIdleTrack:Play(M.FadeTime)
		hub._fakeKnockConn = RunService.Heartbeat:Connect(guard(tick))
	end

	-- proto 101391
	local function cleanup()
		if hub._clearSpeedLock then
			hub._clearSpeedLock()
		end
		if hub._fakeKnockIdleTrack then
			hub._fakeKnockIdleTrack:Stop(0)
			hub._fakeKnockIdleTrack = nil
		end
		if hub._fakeKnockWalkTrack then
			hub._fakeKnockWalkTrack:Stop(0)
			hub._fakeKnockWalkTrack = nil
		end
		if hub._fakeKnockConn then
			hub._fakeKnockConn:Disconnect()
			hub._fakeKnockConn = nil
		end
		local character = LocalPlayer.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				local animator = humanoid:FindFirstChildOfClass("Animator")
				if animator then
					for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
						if track.Priority == Enum.AnimationPriority.Action4 or track.Priority == Enum.AnimationPriority.Action then
							track:Stop(0)
						end
					end
				end
				humanoid.WalkSpeed = hub._fakeKnockOrigSpeed or M.DefaultWalkSpeed
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
				task.delay(0.1, function()
					if humanoid and humanoid.Parent then
						humanoid:ChangeState(Enum.HumanoidStateType.Running)
					end
				end)
				local event = runEvent()
				if event then
					event:FireServer(character, true)
				end
			end
		end
		hub._fakeKnockOrigSpeed = nil
	end

	-- proto 482: toggle callback
	function F.setEnabled(value)
		hub.FakeKnockEnabled = value
		if value then
			if getRole() ~= "Survivor" then
				library:Notify("fake knock: you must be a survivor!", M.NotifySeconds)
				task.spawn(function()
					if toggles.FakeKnock then
						toggles.FakeKnock:SetValue(false)
					end
				end)
				return
			end
			pcall(enable)
			library:Notify("fake knock: on (crawling)", M.NotifySeconds)
		else
			pcall(cleanup)
			library:Notify("fake knock: off", M.NotifySeconds)
		end
	end

	F.enable, F.cleanup, F.tick = enable, cleanup, tick
	return F
end

return M

end

Modules.AntiSlowVault = function()
-- Anti Slow Vault (survivor)
--   toggle AntiSlowVault "Anti Slow Vault", default off, tooltip: reduce slowdown while crossing windows and pallets.
--   slider VaultSpeedFactor "Vault Speed Factor", default 1, min 1, max 2.3, rounding 2, suffix x, compact
--   (no Premium flag on either)
--
-- Rebuilt from lifted protos 453-458 (restore helpers, the apply pass, toggle / slider callbacks) and native 12038 (0.1 s throttle).
-- While on and the local role is Survivor, the "vaultspeed" attribute of your character (and of your climb model found under the
-- workspace climb folders) is set to the chosen factor every 0.1 s. The original value is remembered and put back when the model
-- stops being active, on toggle off, when the character is removed and on unload - but only if nobody changed the attribute in between.
--
-- D: RunService, LocalPlayer, library (:OnUnload, :GiveSignal), getRole(), workspace (default global),
--    guard(fn) optional (the original does not wrap the Heartbeat callback)

local M = {}

M.Defaults = { AntiSlowVault = false, VaultSpeedFactor = 1 }
M.Slider = { Min = 1, Max = 2.3, Rounding = 2, Suffix = "x", Compact = true }
M.Tooltip = "reduce slowdown while crossing windows and pallets."
M.Attribute = "vaultspeed"
M.ClimbFolders = { "climb_obsessing", "climb_collisoning", "climb_collisioning", "climb_colliding" }
M.TickInterval = 0.1

function M.new(D)
	local world = D.workspace or workspace
	local LocalPlayer = D.LocalPlayer
	local state = {
		enabled = false,
		factor = M.Defaults.VaultSpeedFactor,
		connection = nil,
		accumulator = 0,
		remembered = {}, -- instance -> { Value = original attribute, Applied = what we set }
	}
	local F = { state = state }

	-- put one instance back (proto 453)
	function F.restoreOne(instance)
		local record = state.remembered[instance]
		state.remembered[instance] = nil
		if record then
			if instance.Parent then
				if instance:GetAttribute(M.Attribute) == record.Applied then
					instance:SetAttribute(M.Attribute, record.Value)
				end
			end
		end
	end

	-- put everything back (proto 454)
	function F.restoreAll()
		for instance in pairs(state.remembered) do
			F.restoreOne(instance)
		end
	end

	-- one pass (proto 455)
	function F.apply()
		local active = {}
		if state.enabled then
			if D.getRole() == "Survivor" then
				local character = LocalPlayer.Character
				if character then
					local humanoid = character:FindFirstChildOfClass("Humanoid")
					if humanoid then
						if humanoid.Health > 0 then
							active[character] = true
							for _, folderName in ipairs(M.ClimbFolders) do
								local folder = world:FindFirstChild(folderName)
								local model = folder and folder:FindFirstChild(LocalPlayer.Name)
								if model then
									if model:IsA("Model") then
										active[model] = true
									end
								end
							end
						end
					end
				end
			end
		end
		for instance in pairs(state.remembered) do
			if not active[instance] then
				F.restoreOne(instance)
			end
		end
		for instance in pairs(active) do
			local record = state.remembered[instance]
			local current = instance:GetAttribute(M.Attribute)
			if record then
				if current ~= record.Applied then
					record.Value = current
				end
			else
				record = { Value = current }
				state.remembered[instance] = record
			end
			record.Applied = state.factor
			if current ~= state.factor then
				instance:SetAttribute(M.Attribute, state.factor)
			end
		end
	end

	-- stop (proto 456), also the unload handler
	function F.stop()
		state.enabled = false
		if state.connection then
			state.connection:Disconnect()
			state.connection = nil
		end
		F.restoreAll()
	end

	-- toggle callback (proto 457)
	function F.setEnabled(value)
		F.stop()
		state.enabled = value
		if value then
			F.apply()
			state.accumulator = 0
			local function onHeartbeat(dt)
				state.accumulator = state.accumulator + dt
				if state.accumulator >= M.TickInterval then
					state.accumulator = 0
					F.apply()
				end
			end
			local callback = D.guard and D.guard(onHeartbeat) or onHeartbeat
			state.connection = D.RunService.Heartbeat:Connect(callback)
		end
	end

	-- slider callback (proto 458)
	function F.setFactor(value)
		state.factor = value
		F.apply()
	end

	D.library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.restoreAll))
	D.library:OnUnload(F.stop)
	return F
end

return M

end

Modules.AutoRun = function()
-- Auto Run
--   AutoRun "Auto Run" - default off, tooltip "pc only: sprint automatically whenever your character can run.",
--   DisabledTooltip "auto run is available on pc only." (no Premium flag)
--
-- Rebuilt from lifted protos 500 (pc check), 501 (reset), 502 (cleanup), 503 (toggle callback), 504 (platform refresh),
-- 505 / 506 / 507 (character + team watchers), 102718 / 106723 (switch the toggle back off) and natives 16333 (main step),
-- 16038 (controller check), 6344 (0.1 s Heartbeat accumulator).
--
-- How it works: the game keeps its sprint state in a client "controller" table (it has character, humanoid, isShiftHeld,
-- runevent and _syncSprint / _checkConditions / _refreshMobileButtons). The script finds that table with getgc(true), keeps it
-- while it still belongs to your character, and holds shift on it whenever you are a healthy survivor who is not aiming,
-- crouching, emoting or holding ctrl. On any reset (toggle off, respawn, team change, conditions lost) the old shift state is put back.
--
-- D: LocalPlayer, library (:Notify :OnUnload :GiveSignal .Unloaded .IsMobile), toggles (toggles.AutoRun: .Value :SetValue :SetDisabled),
--    UserInputService, RunService, getRole() -> string, guard (optional wrapper for callbacks, defaults to identity),
--    deviceFlag (optional: a truthy value makes the pc check fail, the original passes one host flag here)
--    Globals used: getgc, task, os.clock, type, pairs

local M = {}

M.Defaults = { AutoRun = false }
M.Tooltip = "pc only: sprint automatically whenever your character can run."
M.DisabledTooltip = "auto run is available on pc only."
M.ScanInterval = 0.5
M.StepInterval = 0.1
M.MinHealth = 50

function M.new(D)
	local LocalPlayer, library, toggles = D.LocalPlayer, D.library, D.toggles
	local UserInputService, RunService, getRole = D.UserInputService, D.RunService, D.getRole
	local guard = D.guard or function(fn) return fn end
	local F = {}

	local enabled = false
	local connection = nil
	local controller = nil
	local savedShift = nil
	local nextScan = 0
	local accumulated = 0

	-- proto 500
	local function isPC()
		local platform = LocalPlayer:GetAttribute("platform")
		if D.deviceFlag then
			return false
		end
		if library.IsMobile then
			return false
		end
		return platform ~= "Mobile" and platform ~= "Console" and UserInputService.KeyboardEnabled
	end

	-- native 16038: is this table the sprint controller of this character?
	local function isControllerRaw(candidate, character, humanoid)
		if type(candidate) ~= "table" then
			return false
		elseif rawget(candidate, "character") ~= character then
			return false
		elseif rawget(candidate, "humanoid") ~= humanoid then
			return false
		elseif type(candidate._syncSprint) ~= "function" then
			return false
		elseif type(candidate._checkConditions) ~= "function" then
			return false
		elseif type(candidate._refreshMobileButtons) ~= "function" then
			return false
		end
		local animationSource, motherscript = candidate.animationSource, candidate.motherscript
		local ok
		if animationSource then
			local sameParent = animationSource.Parent == character
			if sameParent then
				local isLocalScript = animationSource:IsA("LocalScript")
				ok = if isLocalScript then animationSource.Enabled ~= false else not isLocalScript
			else
				ok = sameParent
			end
		else
			ok = not animationSource
		end
		return ok and (if motherscript then motherscript == character:FindFirstChild("CheckInterractable") else not motherscript)
	end
	local isController = guard(isControllerRaw)

	-- proto 501: drop the controller and put its shift state back
	local function reset()
		local current = controller
		controller = nil
		nextScan = 0
		if current then
			if current.character.Parent then
				if current.humanoid.Parent then
					if current.isShiftHeld == true then
						current.isShiftHeld = savedShift
						current:_syncSprint()
						if current.runevent then
							current.runevent:FireServer(current.character, savedShift == true)
						end
						current:_refreshMobileButtons()
						current:_checkConditions()
					end
				end
			end
		end
	end

	-- native 16333: runs every 0.1 s while on
	local function stepRaw()
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			(not enabled or not isPC())
			or library.Unloaded
			or getRole() ~= "Survivor"
			or not character
			or not character.Parent
			or not humanoid
			or humanoid.Health <= M.MinHealth
			or character:GetAttribute("Knocked")
		then
			reset()
			return
		elseif character:GetAttribute("IsHooked") then
			reset()
			return
		elseif character:GetAttribute("IsCarried") then
			reset()
			return
		elseif character:GetAttribute("Chained") then
			reset()
			return
		elseif character:GetAttribute("ChainReeling") then
			reset()
			return
		elseif character:GetAttribute("RoundScriptsActive") == false then
			reset()
			return
		end
		if controller then
			if not isController(controller, character, humanoid) then
				reset()
				nextScan = 0
			end
		end
		local now = os.clock()
		if not controller and now >= nextScan then
			nextScan = now + M.ScanInterval
			local found
			for _, candidate in pairs((getgc(true))) do
				if isController(candidate, character, humanoid) then
					if candidate == controller then
						found = candidate
						break
					end
					found = candidate
				end
			end
			if found ~= controller then
				reset()
				controller = found
				savedShift = found and found.isShiftHeld
			end
		end
		local current = controller
		if current then
			if not current.isCtrlHeld then
				if not current.isEmoting then
					if not character:GetAttribute("Aiming") then
						if not character:GetAttribute("Crouching") then
							if current.isShiftHeld ~= true or character:GetAttribute("Sprinting") ~= true then
								current.isShiftHeld = true
								current:_syncSprint()
								if current.runevent then
									current.runevent:FireServer(character, true)
								end
								current:_refreshMobileButtons()
								current:_checkConditions()
							end
						end
					end
				end
			end
		end
	end
	local step = guard(stepRaw)

	-- native 6344: accumulate Heartbeat time, run the step every 0.1 s
	local function heartbeat(dt)
		accumulated += dt
		if accumulated >= M.StepInterval then
			accumulated = 0
			step()
		end
	end

	-- proto 502
	local function cleanup()
		enabled = false
		if connection then
			connection:Disconnect()
			connection = nil
		end
		reset()
		nextScan = 0
	end

	-- proto 503: toggle callback
	function F.setEnabled(value)
		cleanup()
		if value then
			if isPC() then
				if type(getgc) ~= "function" then
					library:Notify("Auto Run: native controller access unavailable", 3)
					task.defer(function()
						toggles.AutoRun:SetValue(false)
					end)
					return
				end
				enabled = true
				step()
				connection = RunService.Heartbeat:Connect(guard(heartbeat))
			else
				task.defer(function()
					if library.Unloaded then
						return
					end
					toggles.AutoRun:SetValue(false)
				end)
			end
		end
	end

	-- proto 504: keep the toggle in step with the platform
	local function refresh()
		local pc = isPC()
		if pc then
			toggles.AutoRun:SetDisabled(not pc)
			return
		end
		cleanup()
		if toggles.AutoRun.Value then
			toggles.AutoRun:SetValue(false)
			toggles.AutoRun:SetDisabled(not pc)
			return
		end
		toggles.AutoRun:SetDisabled(not pc)
	end

	-- setup: first refresh, platform watchers, character watchers, unload hook
	function F.connect()
		refresh()
		library:GiveSignal(LocalPlayer:GetAttributeChangedSignal("platform"):Connect(refresh))
		library:GiveSignal(UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(refresh))
		library:GiveSignal(UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(refresh))
		library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(function()
			reset()
			nextScan = 0
		end))
		library:GiveSignal(LocalPlayer.CharacterAdded:Connect(function()
			nextScan = 0
		end))
		library:GiveSignal(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
			reset()
			nextScan = 0
		end))
		library:OnUnload(cleanup)
	end

	F.reset, F.cleanup, F.refresh, F.step, F.isPC = reset, cleanup, refresh, step, isPC
	return F
end

return M

end

Modules.AutoVault = function()
-- Auto Vault
--   AutoVaultGUI "Auto Vault" - default off, tooltip "automatically vault nearby obstacles on pc.",
--   DisabledTooltip "auto vault is available on pc only." (no Premium flag)
--   (the neighbouring "Perfect Vault" checkbox, protos 449-452, is a separate feature and not part of this module)
--
-- Rebuilt from lifted protos 483 (pc check), 484 (cleanup), 485 (vault action), 486 (GUI button hook), 487 (toggle callback),
-- 488 (platform refresh), 105491 (new GUI element handler), 102940 (Visible handler), 104249 (safe Visible read),
-- 105428 (switch the toggle back off), 106133 (disconnect), 101115 / 107275 / 100390 (VirtualInputManager fallbacks),
-- 107548 / 101851 / 106456 / 100637 (remote fires).
--
-- How it works: when on, the script looks through PlayerGui for the on-screen vault / slide prompts (GuiObjects whose name or text
-- contains "vault" or "slide", or an ImageLabel named like "space"). Whenever one of them becomes visible (or is visible when found)
-- it runs the vault action: hold sprint, fire the vault remotes with the fast flag, then tap Space. The action is limited to once per 0.5 s.
--
-- D: LocalPlayer, library (:Notify :OnUnload :GiveSignal .Unloaded .IsMobile), toggles (toggles.AutoVaultGUI),
--    UserInputService, ReplicatedStorage, deviceFlag (optional, truthy means not PC),
--    state (optional, defaults to the global VDSurvivorState table that holds guiVaultConns)
--    Globals used: _G.InputHelper (optional host helper with HoldKey / ReleaseKey / PressKey), game (VirtualInputManager fallback),
--    Enum.KeyCode, task, os.clock, pcall, ipairs, table

local M = {}

M.Defaults = { AutoVaultGUI = false }
M.Tooltip = "automatically vault nearby obstacles on pc."
M.DisabledTooltip = "auto vault is available on pc only."
M.Cooldown = 0.5
M.SprintHoldTime = 0.15
M.TapTime = 0.1
M.NotifySeconds = 2

function M.new(D)
	local LocalPlayer, library, toggles = D.LocalPlayer, D.library, D.toggles
	local UserInputService, ReplicatedStorage = D.UserInputService, D.ReplicatedStorage
	local state = D.state or VDSurvivorState
	local F = {}

	local generation = 0
	local lastRun = 0

	-- proto 483
	local function isPC()
		local platform = LocalPlayer:GetAttribute("platform")
		if D.deviceFlag then
			return false
		end
		if library.IsMobile then
			return false
		end
		local keyboard = UserInputService.KeyboardEnabled
		if keyboard then
			return platform ~= "Mobile" and platform ~= "Console"
		end
		return keyboard
	end

	-- proto 484
	local function cleanup()
		generation += 1
		for _, connection in ipairs(state.guiVaultConns) do
			connection:Disconnect()
		end
		table.clear(state.guiVaultConns)
		if _G.InputHelper then
			_G.InputHelper.ReleaseKey(Enum.KeyCode.Space)
			_G.InputHelper.ReleaseKey(Enum.KeyCode.LeftShift)
		else
			pcall(function()
				local vim = game:GetService("VirtualInputManager")
				vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
				vim:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game)
			end)
		end
	end

	local function stillOn()
		return not library.Unloaded and isPC() and toggles.AutoVaultGUI.Value
	end

	-- proto 485
	local function vault()
		if library.Unloaded then
			return
		end
		if not isPC() then
			return
		end
		if not toggles.AutoVaultGUI then
			return
		end
		if not toggles.AutoVaultGUI.Value then
			return
		end
		local mine = generation
		if os.clock() - lastRun < M.Cooldown then
			return
		end
		lastRun = os.clock()
		local character = LocalPlayer.Character
		if not character then
			return
		end
		if _G.InputHelper then
			_G.InputHelper.HoldKey(Enum.KeyCode.LeftShift)
		else
			pcall(function()
				local vim = game:GetService("VirtualInputManager")
				vim:SendKeyEvent(true, Enum.KeyCode.LeftShift, false, game)
			end)
		end
		character:SetAttribute("IsSprinting", true)
		character:SetAttribute("Sprinting", true)
		task.wait(M.SprintHoldTime)
		if generation ~= mine then
			return
		end
		if library.Unloaded then
			return
		end
		if not isPC() then
			return
		end
		if not toggles.AutoVaultGUI.Value then
			return
		end
		if LocalPlayer.Character ~= character then
			return
		end
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if remotes then
			local window = remotes:FindFirstChild("Window")
			local pallet = remotes:FindFirstChild("Pallet")
			if window then
				if window:FindFirstChild("fastvault") then
					pcall(function()
						window.fastvault:FireServer(LocalPlayer)
					end)
				end
				if window:FindFirstChild("VaultAnim") then
					pcall(function()
						window.VaultAnim:FireServer("Fast", true)
					end)
				end
			end
			if pallet then
				if pallet:FindFirstChild("PalletSlideAnim") then
					pcall(function()
						pallet.PalletSlideAnim:FireServer("Fast", true)
					end)
				end
				if pallet:FindFirstChild("PalletSlideEvent") then
					pcall(function()
						pallet.PalletSlideEvent:FireServer(true)
					end)
				end
			end
		end
		if character then
			if _G.InputHelper then
				_G.InputHelper.PressKey(Enum.KeyCode.Space, M.TapTime)
			else
				pcall(function()
					local vim = game:GetService("VirtualInputManager")
					vim:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
					task.wait(M.TapTime)
					vim:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
				end)
			end
		end
	end

	-- proto 486: hook one GUI element when it looks like a vault / slide prompt
	local function hook(inst)
		if not inst then
			return
		end
		if not inst:IsA("GuiObject") then
			return
		end
		local name = inst.Name:lower()
		local text = ""
		if inst:IsA("TextLabel") or inst:IsA("TextButton") then
			text = inst.Text:lower()
		end
		local match = name:find("vault") or text:find("vault") or (inst:IsA("ImageLabel") and name:find("space"))
		if not match then
			if not (name:find("slide") or text:find("slide")) then
				return
			end
		end
		local ok = pcall(function()
			return inst.Visible
		end)
		if ok then
			local connection = inst:GetPropertyChangedSignal("Visible"):Connect(function()
				local visible = inst.Visible
				if visible then
					if toggles.AutoVaultGUI then
						if toggles.AutoVaultGUI.Value then
							vault()
						end
					end
				end
			end)
			table.insert(state.guiVaultConns, connection)
			if inst.Visible then
				vault()
			end
		end
	end

	-- proto 487: toggle callback
	function F.setEnabled(value)
		if value then
			if isPC() then
				for _, connection in ipairs(state.guiVaultConns) do
					pcall(function()
						connection:Disconnect()
					end)
				end
				state.guiVaultConns = {}
				local playerGui = LocalPlayer:WaitForChild("PlayerGui", 5)
				if playerGui then
					for _, descendant in ipairs(playerGui:GetDescendants()) do
						hook(descendant)
					end
					local connection = playerGui.DescendantAdded:Connect(function(descendant)
						if toggles.AutoVaultGUI then
							if toggles.AutoVaultGUI.Value then
								hook(descendant)
							end
						end
					end)
					table.insert(state.guiVaultConns, connection)
				end
				library:Notify("auto vault: enabled", M.NotifySeconds)
			else
				cleanup()
				task.defer(function()
					if library.Unloaded then
						return
					end
					toggles.AutoVaultGUI:SetValue(false)
				end)
			end
		else
			cleanup()
			library:Notify("auto vault: disabled", M.NotifySeconds)
		end
	end

	-- proto 488: keep the toggle in step with the platform
	local function refresh()
		local pc = isPC()
		if pc then
			toggles.AutoVaultGUI:SetDisabled(not pc)
			return
		end
		cleanup()
		if toggles.AutoVaultGUI.Value then
			toggles.AutoVaultGUI:SetValue(false)
			toggles.AutoVaultGUI:SetDisabled(not pc)
			return
		end
		toggles.AutoVaultGUI:SetDisabled(not pc)
	end

	function F.connect()
		refresh()
		library:GiveSignal(LocalPlayer:GetAttributeChangedSignal("platform"):Connect(refresh))
		library:GiveSignal(UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(refresh))
		library:GiveSignal(UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(refresh))
		library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(cleanup))
		library:OnUnload(cleanup)
	end

	F.isPC, F.cleanup, F.vault, F.hook, F.refresh = isPC, cleanup, vault, hook, refresh
	return F
end

return M

end

Modules.PerfectVault = function()
-- Perfect Vault
--   PerfectVault "Perfect Vault" (checkbox) - default off, tooltip "help perform fast vaults while crossing windows." (no Premium flag)
--
-- Rebuilt from lifted protos 449 (can-vault check), 450 (install), 451 (checkbox callback), 452 (uninstall) and natives
-- 16233 / 15284 / 11651 (the three replacement functions).
--
-- How it works: the game's SurvivorAnimationsController (Modules.Survivors) decides whether a window vault counts as a "fast vault"
-- with three methods: _isFacingStraightEnough, _validateFastVault and _onVaultAnimation. On first enable the originals are saved and
-- replaced by wrappers. Each wrapper first asks canVault(controller): when it says yes (feature on, you are a healthy grounded
-- survivor whose controller matches your character, not locked, trapped, chained or carried):
--   _isFacingStraightEnough returns (true, 0), _validateFastVault returns true, and _onVaultAnimation is called with its third argument forced to true.
-- otherwise the saved original runs untouched. Turning the checkbox off only clears the flag (the wrappers stay but defer to the originals);
-- the originals are restored on unload.
--
-- D: LocalPlayer, library (.Unloaded), getRole() -> string, controller (the required SurvivorAnimationsController table),
--    guard (optional wrapper for the replacement functions, defaults to identity)
--    Globals used: workspace, assert, type, next, pairs, ipairs

local M = {}

M.Defaults = { PerfectVault = false }
M.Tooltip = "help perform fast vaults while crossing windows."
M.MinHealth = 50
M.Patched = { "_isFacingStraightEnough", "_validateFastVault", "_onVaultAnimation" }

function M.new(D)
	local LocalPlayer, library, getRole, controller = D.LocalPlayer, D.library, D.getRole, D.controller
	local guard = D.guard or function(fn) return fn end
	local F = {}

	local enabled = false
	local originals = {}
	local replacements = {}

	-- proto 449
	local function canVault(self)
		local character = LocalPlayer.Character
		local humanoid
		if character then
			humanoid = character:FindFirstChildOfClass("Humanoid")
		else
			humanoid = character
		end
		if not enabled then
			return false
		end
		if library.Unloaded then
			return false
		end
		if getRole() ~= "Survivor" then
			return false
		end
		if character == nil then
			return false
		end
		if humanoid == nil then
			return false
		end
		if self.character ~= character then
			return false
		end
		if self.humanoid ~= humanoid then
			return false
		end
		if not character:IsDescendantOf(workspace) then
			return false
		end
		if not (humanoid.Health > M.MinHealth) then
			return false
		end
		if self:_movementLocked() then
			return false
		end
		if not self:_isGrounded() then
			return false
		end
		if character:GetAttribute("Trapped") then
			return false
		end
		if character:GetAttribute("Chained") then
			return false
		end
		if character:GetAttribute("ChainReeling") then
			return false
		end
		if character:GetAttribute("IsHooked") then
			return false
		end
		return not character:GetAttribute("IsCarried")
	end

	-- proto 450
	local function install()
		if next(replacements) ~= nil then
			return
		end
		for _, name in ipairs(M.Patched) do
			assert(type(controller[name]) == "function", "perfect vault unavailable")
		end
		for _, name in ipairs(M.Patched) do
			originals[name] = controller[name]
		end
		-- native 16233
		replacements._isFacingStraightEnough = guard(function(self, ...)
			if canVault(self) then
				return true, 0
			end
			return originals._isFacingStraightEnough(self, ...)
		end)
		-- native 15284
		replacements._validateFastVault = guard(function(self, ...)
			if canVault(self) then
				return true
			end
			return originals._validateFastVault(self, ...)
		end)
		-- native 11651
		replacements._onVaultAnimation = guard(function(self, arg2, arg3, ...)
			local forced = canVault(self) or arg3
			return originals._onVaultAnimation(self, arg2, forced, ...)
		end)
		for name, fn in pairs(replacements) do
			controller[name] = fn
		end
	end

	-- proto 451: checkbox callback
	function F.setEnabled(value)
		if value then
			install()
			enabled = value
			return
		else
			enabled = value
			return
		end
	end

	-- proto 452: unload
	function F.uninstall()
		enabled = false
		for name, fn in pairs(replacements) do
			if controller[name] == fn then
				controller[name] = originals[name]
			end
		end
	end

	F.canVault, F.install = canVault, install
	return F
end

return M

end

Modules.InfiniteLunge = function()
-- InfiniteLunge (reconstruction): the Veil killer's lunge keeps going while attack is held
--
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos of the "Infinite Lunge" feature
-- (protos 350-352, 107094; natives 14878 1292 14075 5349).
--
-- What it does: the Veil killer's attack script (a ModuleScript-like "Animations" script under the character) keeps its state in
-- tables and closures that are only reachable through the executor's debug functions. While the toggle is on (about every 0.1 s):
--   * the attack config table found with getgc gets maxHold = math.huge (the lunge is held for as long as attack is held)
--   * the "Animations" closures that look like the attack handler get their third upvalue (the hold limit, 0 < x <= 1.2) set to math.huge
--   * the attack module's recoverUnconfirmedMelee function is hooked so that, while a lunge is active, the game's unconfirmed
--     melee recovery does not cancel it (it returns early for action tokens of the running lunge)
-- Everything that was changed is remembered and put back when the toggle goes off, the character changes, the role changes,
-- the killer dies or the character is removed.
--
-- D (dependencies, supplied by the host script):
--   LocalPlayer, RunService
--   library            :Notify(text, seconds)
--   getRole()          "Survivor" / "Killer" / ...
--   options            optional; options.InfiniteLunge:SetValue(false) is used when the executor lacks a needed function
--   wrap               optional function(fn) -> fn, the host's protected call wrapper (default identity)
--   executor           optional table with getgc, islclosure, getfenv, getconnections, hookfunction and debug
--                      (default: the globals of the same names)
--
-- The premium gate (validator, HWID / key checks) is not part of this file.

local M = {}

M.Defaults = {
	Enabled = false, -- toggle "Infinite Lunge" (flag InfiniteLunge), tooltip: extend lunges while holding attack.
}

M.StepInterval = 0.1   -- Heartbeat accumulator before the apply step runs
M.ScanInterval = 2.5   -- minimum time between two getgc scans
M.MaxHoldLimit = 1.2   -- only hold limits in (0, 1.2] are replaced

function M.new(D)
	local LocalPlayer = D.LocalPlayer
	local RunService = D.RunService
	local library = D.library
	local getRole = D.getRole
	local options = D.options or {}
	local wrap = D.wrap or function(fn) return fn end
	local executor = D.executor
		or {
			getgc = getgc,
			islclosure = islclosure,
			getfenv = getfenv,
			getconnections = getconnections,
			hookfunction = hookfunction,
			debug = debug,
		}

	local F = {}

	-- state ------------------------------------------------------------------------------------------------------------------
	local enabled = false
	local heartbeatConnection = nil
	local accumulated = 0
	local lastCharacter = nil
	local nextScan = 0
	local cachedData = nil       -- the attack module's data table of the local character
	local lastToken = nil        -- actionToken of the previous lunge
	local wasLunging = false
	local hookedFunction = nil   -- recoverUnconfirmedMelee while it is hooked
	local originalFunction = nil -- what hookfunction returned for it
	local originalHolds = {}     -- [attack config table] = { Value = original maxHold }
	local patchedClosures = {}   -- [closure] = { Index = 3, Value = original upvalue }

	-- put everything back (proto 350) -------------------------------------------------------------------------------------------
	function F.reset()
		for attack, record in pairs(originalHolds) do
			if attack.maxHold == math.huge then
				attack.maxHold = record.Value
			end
		end
		for closure, record in pairs(patchedClosures) do
			if executor.debug.getupvalues(closure)[record.Index] == math.huge then
				executor.debug.setupvalue(closure, record.Index, record.Value)
			end
		end
		table.clear(originalHolds)
		table.clear(patchedClosures)
		if hookedFunction then
			executor.hookfunction(hookedFunction, originalFunction)
		end
		hookedFunction, originalFunction = nil, nil
		lastCharacter = nil
		nextScan = 0
		cachedData = nil
		lastToken = nil
		wasLunging = false
	end

	-- is the local killer inside a lunge that may be extended? (native 1292) --------------------------------------------------
	function F.isActive(data)
		local character, state = data.character, data.state
		return enabled
			and LocalPlayer.Character == character
			and getRole() == "Killer"
			and data.humanoid.Health > 0
			and state.isLunging
			and not state.isTrueStunned
			and not state.isStunned
			and not state.isVaulting
			and not state.isBreaking
			and not character:GetAttribute("IsStunned")
			and not character:GetAttribute("Immobile")
			and not character:GetAttribute("IsCarrying")
			and not character:GetAttribute("spearmode")
			and not character:GetAttribute("Disabled")
	end

	-- "Animations" closure with the shape (boolean, number, number, character, endAttack): hold limit -> huge (native 14075) -------
	function F.patchClosure(closure, character)
		local debugLib = executor.debug
		local upvalues = debugLib.getupvalues(closure)
		if #upvalues == 5 then
			if type(upvalues[1]) == "boolean" then
				if type(upvalues[2]) == "number" then
					if type(upvalues[3]) == "number" then
						if upvalues[4] == character then
							if type(upvalues[5]) == "function" then
								if debugLib.info(upvalues[5], "n") == "endAttack" then
									if upvalues[3] > 0 then
										if upvalues[3] <= M.MaxHoldLimit then
											if not patchedClosures[closure] then
												patchedClosures[closure] = { Index = 3, Value = upvalues[3] }
											end
											debugLib.setupvalue(closure, 3, math.huge)
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	local patch = wrap(F.patchClosure)

	-- the "Animations" script of the character the closure belongs to?
	local function isAnimationClosure(fn, character)
		local ok, env = pcall(executor.getfenv, fn)
		local script = ok and env.script
		return script and script.Parent == character and script.Name == "Animations"
	end

	-- one step (native 14878); force = scan now even when nothing changed -----------------------------------------------------------
	function F.apply(force)
		local debugLib = executor.debug
		local character = LocalPlayer.Character
		if character ~= lastCharacter then
			F.reset()
			lastCharacter = character
		elseif getRole() ~= "Killer" then
			F.reset()
			lastCharacter = character
		end
		if character then
			if getRole() ~= "Killer" then
				return
			end
		else
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			if humanoid.Health <= 0 then
				F.reset()
				return
			end
		else
			F.reset()
			return
		end

		local now = os.clock()
		local known = cachedData and cachedData.character == character and cachedData.humanoid == humanoid and cachedData.humanoid.Parent
		local isVeil = character:GetAttribute("Veil") == true or character:GetAttribute("MorphedKiller") == "Veil"
		local state = known and cachedData.state
		local lunging = state and state.isLunging and not character:GetAttribute("spearmode")
		local token = state and state.actionToken
		-- a new lunge started (or the token of the running one changed)
		local fresh = isVeil and lunging and (if wasLunging then token ~= lastToken else not wasLunging)
		lastToken, wasLunging = token, lunging == true
		if known then
			if not fresh then
				return
			end
		end

		-- fast path: re-patch the Animations closures that are connected to RenderStepped
		if fresh and type(executor.getconnections) == "function" then
			local ok, connections = pcall(executor.getconnections, RunService.RenderStepped)
			if ok then
				for _, connection in ipairs(connections) do
					local fn = connection.Function
					if type(fn) == "function" then
						if executor.islclosure(fn) then
							if isAnimationClosure(fn, character) then
								patch(fn, character)
							end
						end
					end
				end
				return
			end
		end

		-- slow path: scan every object once per ScanInterval
		if fresh then
		elseif force then
		elseif now < nextScan then
			return
		end
		nextScan = now + M.ScanInterval
		local foundData, recover = nil, nil
		for _, object in pairs(executor.getgc(true)) do
			if
				type(object) == "table"
				and rawget(object, "character") == character
				and type(rawget(object, "state")) == "table"
				and rawget(object, "humanoid")
			then
				local config = rawget(object, "config")
				local attack = type(config) == "table" and rawget(config, "attack")
				if type(attack) == "table" then
					if type(rawget(attack, "maxHold")) == "number" then
						if type(rawget(attack, "lungeThreshold")) == "number" then
							if not originalHolds[attack] then
								originalHolds[attack] = { Value = attack.maxHold }
							end
							attack.maxHold = math.huge
							cachedData = object
						end
					end
				end
			else
				if type(object) == "function" and executor.islclosure(object) then
					if isAnimationClosure(object, character) then
						if debugLib.info(object, "n") == "attackHandler" then
							for _, upvalue in pairs(debugLib.getupvalues(object)) do
								if
									type(upvalue) == "table"
									and rawget(upvalue, "character") == character
									and rawget(upvalue, "state")
									and rawget(upvalue, "humanoid")
								then
									foundData, cachedData = upvalue, upvalue
								end
								if type(upvalue) == "function" and debugLib.info(upvalue, "n") == "recoverUnconfirmedMelee" then
									recover = upvalue
								end
							end
						end
						patch(object, character)
					end
				end
			end
		end

		-- keep the game's unconfirmed melee recovery from cancelling a running lunge
		local recoverUpvalues = recover and debugLib.getupvalues(recover)
		if
			recover
			and foundData
			and not hookedFunction
			and recoverUpvalues[1] == character
			and recoverUpvalues[3] == foundData
			and type(recoverUpvalues[5]) == "boolean"
		then
			local original
			original = executor.hookfunction(
				recover,
				wrap(function(...)
					local upvalues = debugLib.getupvalues(originalFunction or recover)
					if F.isActive(foundData) then
						if upvalues[5] == true then
							if type(foundData.isActionToken) == "function" then
								if foundData.isActionToken(select(1, ...)) then
									return
								end
							end
						end
					end
					return original(...)
				end)
			)
			hookedFunction = recover
			originalFunction = original
		end
	end

	-- toggle (protos 351, 352) ------------------------------------------------------------------------------------------------------
	local function stop()
		enabled = false
		if heartbeatConnection then
			heartbeatConnection:Disconnect()
			heartbeatConnection = nil
		end
		F.reset()
	end
	F.stop = stop

	function F.setEnabled(value)
		stop()
		if value then
			local available = type(executor.getgc) == "function"
				and type(executor.islclosure) == "function"
				and type(executor.getfenv) == "function"
				and type(executor.debug.getupvalues) == "function"
				and type(executor.debug.setupvalue) == "function"
				and type(executor.hookfunction) == "function"
			if available then
				enabled = true
				F.apply(true)
				local step = wrap(function(deltaTime)
					accumulated = accumulated + deltaTime
					if accumulated >= M.StepInterval then
						accumulated = 0
						F.apply()
					end
				end)
				heartbeatConnection = RunService.Heartbeat:Connect(step)
			else
				library:Notify("Infinite Lunge is unavailable in this session.", 3)
				task.defer(function()
					local toggle = options.InfiniteLunge
					if toggle then
						toggle:SetValue(false)
					end
				end)
			end
		end
	end

	-- the original also resets when the character is removed and when the library unloads
	function F.onCharacterRemoving()
		F.reset()
	end
	function F.unload()
		F.setEnabled(false)
	end

	if LocalPlayer.CharacterRemoving then
		local connection = LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving)
		if library.GiveSignal then
			library:GiveSignal(connection)
		end
	end
	if library.OnUnload then
		library:OnUnload(F.unload)
	end

	return F
end

return M

end

Modules.AttackAim = function()
-- AttackAim (reconstruction): Killer "Attack Aim" (camera assist while attacking)
--   Attack Aim (+ key), FOV Radius, Smoothness, Max Distance, Only While Attacking, Stick During Attack, Movement Prediction,
--   Show FOV, Aim Part
--
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos of the Attack Aim group
-- (protos 232 (set-up), 243-255; natives 7190, 7805, 1976, 8631, 3498, 6913, 12908, 1243, 11902, 15813).
--
-- What it does:
--   * Every RenderStepped frame, while you are the killer, alive and able to attack, and you are holding attack (or one of the
--     attack / lunge animations is playing early enough), the camera is turned smoothly towards the best survivor.
--   * Survivor choice: players on a team whose name contains "survivor", with a character in the workspace, more than 50 health,
--     not dead / knocked / downed / hooked / carried, whose aim part (Head, HumanoidRootPart or "Closest" to the crosshair among
--     Head, Torso, UpperTorso, HumanoidRootPart) is within Max Distance, in front of the camera and inside the FOV radius (in pixels from
--     the screen centre), with a clear ray from your head. The nearest to the crosshair wins (ties: player order).
--   * Stick During Attack: the target chosen at the start of an attack is kept for the rest of it while it stays valid; if it becomes
--     invalid the aim stops for that attack.
--   * Movement Prediction: the aim point is led by 0.045 s of the part's measured velocity (velocity over 100 studs/s is ignored).
--   * Smoothness: the camera moves with lerp factor 1 - exp(-k * dt), k = clamp((21 - smoothness) * 1.5, 0.5, 30).
--   * The game's own attack state is read from its client combat controller table (found through the connections of
--     Remotes.Attacks.AfterAttack.OnClientEvent, or getgc as a fallback), checked at most once per second.
--
-- D (dependencies, supplied by the host script):
--   LocalPlayer, Players, ReplicatedStorage, RunService, UserInputService
--   library            :GiveSignal(connection) :OnUnload(fn)   and the field Unloaded
--   getRole()          "Survivor" / "Killer" / ...
--   host               table with optional `_LungeHoldAnimIDs` and `_KnownAttackAnimIDs` (sets of animation id strings)
--   isExcluded(player) host predicate: true for players that must never be targeted (default: none)
--   hasDrawing         whether the FOV circle can be drawn (default: the global Drawing exists)
--   keybinds           optional module with isDown(name) (default: require(ReplicatedStorage.Modules.Survivors.KeybindsConfig))
--   executor           optional table overriding getconnections, getupvalues, debug and getgc (default: the globals)
--   settings           optional table flag -> value for the controls (defaults: M.Defaults)
--
-- The premium gate (validator, HWID / key checks) is not part of this file.

local M = {}

-- feature settings (flags and defaults of the original controls) -----------------------------------------------------------
M.Defaults = {
	KillerAttackAim = false,            -- toggle "Attack Aim", tooltip: help track survivors while attacking.
	KillerAttackAimKey = "None",        -- key picker, Mode "Toggle", SyncToggleState
	KillerAttackAimFOV = 180,           -- slider "FOV Radius", 25..180 px, rounding 0
	KillerAttackAimSmoothness = 6,      -- slider "Smoothness", 1..20, rounding 1
	KillerAttackAimDistance = 30,       -- slider "Max Distance", 5..60 studs, rounding 0
	KillerAttackAimOnlyAttack = true,   -- toggle "Only While Attacking", tooltip: assist only while holding attack or during the attack animation.
	KillerAttackAimStick = true,        -- toggle "Stick During Attack", tooltip: keep the same target during an attack.
	KillerAttackAimPrediction = true,   -- toggle "Movement Prediction", tooltip: help follow moving survivors.
	KillerAttackAimShowFOV = false,     -- toggle "Show FOV", draws the FOV circle
	KillerAttackAimPart = "HumanoidRootPart", -- dropdown "Aim Part": "Head", "HumanoidRootPart", "Closest"
}

M.AimParts = { "Head", "HumanoidRootPart", "Closest" }
M.ClosestParts = { "Head", "Torso", "UpperTorso", "HumanoidRootPart" }
M.AttackAnimations = { "attack", "attackfr", "lungehold", "frenzylungehold" }
M.MinHealth = 50          -- survivors at or below this health are ignored
M.ScanInterval = 1        -- minimum time between two searches for the combat controller
M.AttackWindow = 0.35     -- an attack animation counts only during its first 0.35 s
M.LeadTime = 0.045        -- seconds of velocity prediction
M.MaxTrackedSpeed = 100
M.VelocityWindow = 0.2
M.VelocityStep = 1 / 60

function M.new(D)
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local ReplicatedStorage = D.ReplicatedStorage
	local RunService = D.RunService
	local UserInputService = D.UserInputService
	local library = D.library
	local getRole = D.getRole
	local host = D.host or {}
	local isExcluded = D.isExcluded or function() return false end
	local hasDrawing = D.hasDrawing
	if hasDrawing == nil then
		hasDrawing = Drawing ~= nil
	end
	local S = D.settings or {}
	local function setting(flag)
		local value = S[flag]
		if value == nil then
			value = M.Defaults[flag]
		end
		return value
	end
	local function exec(name)
		local override = D.executor and D.executor[name]
		if override ~= nil then
			return override
		end
		if name == "getconnections" then
			return getconnections
		elseif name == "getupvalues" then
			return getupvalues
		elseif name == "debug" then
			return debug
		elseif name == "getgc" then
			return getgc
		end
	end

	-- state (the "cells" of the original) ------------------------------------------------------------------------------------
	local enabled = false
	local onlyAttack = setting("KillerAttackAimOnlyAttack")
	local stick = setting("KillerAttackAimStick")
	local prediction = setting("KillerAttackAimPrediction")
	local showFov = setting("KillerAttackAimShowFOV")
	local fovRadius = setting("KillerAttackAimFOV")
	local smoothness = setting("KillerAttackAimSmoothness")
	local maxDistance = setting("KillerAttackAimDistance")
	local aimPart = setting("KillerAttackAimPart")
	local connection, fovCircle
	local lastCharacter, controller, nextScan, scannedGc = nil, nil, 0, false
	local stickyTarget, stickLost, wasAttacking = nil, false, false
	local partCache = setmetatable({}, { __mode = "k" })
	local velocities = setmetatable({}, { __mode = "k" })
	local candidates = {}
	local rayFilter = {}
	local keybinds = D.keybinds or require(ReplicatedStorage.Modules.Survivors:WaitForChild("KeybindsConfig"))
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.IgnoreWater = true
	local F = {}

	-- clear the tracking state (native 7190) -------------------------------------------------------------------------------------
	function F.reset(full)
		stickyTarget, wasAttacking, stickLost = nil, false, false
		if full then
			lastCharacter, controller, nextScan, scannedGc = nil, nil, 0, false
			table.clear(partCache)
		end
		table.clear(velocities)
		if fovCircle then
			fovCircle.Visible = false
		end
	end
	local reset = F.reset

	-- stop following the camera (native 7805) --------------------------------------------------------------------------------------
	function F.disable()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		reset()
	end
	local disable = F.disable

	-- cached FindFirstChild (native 3498) ---------------------------------------------------------------------------------------------
	local function cachedChild(parent, cache, name)
		local child = cache[name]
		if child then
			if child.Parent ~= parent then
				local fresh = parent:FindFirstChild(name)
				cache[name] = fresh
				child = fresh
			end
		else
			local fresh = parent:FindFirstChild(name)
			cache[name] = fresh
			child = fresh
		end
		return child
	end

	-- the part to aim at (native 6913) -------------------------------------------------------------------------------------------------
	local function pickPart(character, cache, camera, center)
		if aimPart ~= "Closest" then
			local part = cachedChild(character, cache, aimPart) or cachedChild(character, cache, "HumanoidRootPart")
			return part
		end
		local bestDistance, bestPart = 1 / 0, nil
		for _, name in ipairs(M.ClosestParts) do
			local part = cachedChild(character, cache, name)
			if part then
				if part:IsA("BasePart") then
					local screen, onScreen = camera:WorldToViewportPoint(part.Position)
					local dx, dy = screen.X - center.X, screen.Y - center.Y
					local d2 = dx * dx + dy * dy
					if onScreen then
						if screen.Z > 0 then
							if d2 < bestDistance then
								bestDistance, bestPart = d2, part
							end
						end
					end
				end
			end
		end
		return bestPart, bestDistance
	end

	-- one player as a target candidate, or nil (native 12908) -----------------------------------------------------------------------------
	local function candidate(player, root, camera, center)
		local character, team = player ~= LocalPlayer and player.Character, player.Team
		if character then
			if team then
				if team.Name:lower():find("survivor", 1, true) then
					if isExcluded(player) then
						return nil
					else
						if not character:IsDescendantOf(workspace) then
							return nil
						end
					end
				else
					return nil
				end
			else
				return nil
			end
		else
			return nil
		end
		local record = partCache[character]
		if not record then
			record = {}
			partCache[character] = record
		end
		local humanoid = record.Humanoid
		if if humanoid then humanoid.Parent ~= character else not humanoid then
			humanoid = character:FindFirstChildOfClass("Humanoid")
			record.Humanoid = humanoid
		end
		if humanoid then
			if humanoid.Health <= M.MinHealth then
				return nil
			elseif player:GetAttribute("IsDead") then
				return nil
			elseif character:GetAttribute("RoundScriptsActive") == false then
				return nil
			elseif character:GetAttribute("Knocked") then
				return nil
			elseif character:GetAttribute("IsKnocked") then
				return nil
			elseif character:GetAttribute("Downed") then
				return nil
			elseif character:GetAttribute("IsHooked") then
				return nil
			elseif character:GetAttribute("IsCarried") then
				return nil
			end
		else
			return nil
		end
		local part, d2 = pickPart(character, record, camera, center)
		if part then
			if not part:IsA("BasePart") then
				return nil
			end
		else
			return nil
		end
		local position = part.Position
		local offset = position - root.Position
		if offset:Dot(offset) > maxDistance * maxDistance then
			return nil
		end
		if d2 then
		else
			local screen, onScreen = camera:WorldToViewportPoint(position)
			if onScreen then
				if screen.Z <= 0 then
					return nil
				end
			else
				return nil
			end
			local dx, dy = screen.X - center.X, screen.Y - center.Y
			d2 = dx * dx + dy * dy
		end
		if d2 > fovRadius * fovRadius then
			return nil
		end
		record.Player = player
		record.Character = character
		record.Part = part
		record.Distance = d2
		return record
	end

	-- clear line from the killer's head to the candidate's part (native 1243) ------------------------------------------------------------------
	local function lineClear(target, character, origin)
		rayFilter[1], rayFilter[2] = character, target.Character
		rayParams.FilterDescendantsInstances = rayFilter
		local hit = workspace:Raycast(origin, target.Part.Position - origin, rayParams)
		return not hit
	end

	local function closer(a, b)
		return a.Distance < b.Distance or a.Distance == b.Distance and a.Order < b.Order
	end

	-- the game's client combat controller (native 1976) ----------------------------------------------------------------------------------------------
	function F.getController(character, now)
		if controller then
			if controller.character == character then
				if controller.humanoid.Parent == character then
					return controller
				end
			end
		end
		controller = nil
		if now < nextScan then
			return nil
		end
		nextScan = now + M.ScanInterval
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local function check(candidateTable)
			if type(candidateTable) == "table" then
				if rawget(candidateTable, "character") == character then
					if rawget(candidateTable, "player") == LocalPlayer then
						if type(rawget(candidateTable, "state")) == "table" then
							if type(rawget(candidateTable, "animations")) == "table" then
								if type(rawget(candidateTable, "config")) == "table" then
									if type(candidateTable.config.attack) == "table" then
										if candidateTable.humanoid == humanoid then
											controller = candidateTable
											return true
										end
									end
								end
							end
						end
					end
				end
			end
			return false
		end
		local getconnections_ = exec("getconnections")
		local getupvalues_ = exec("getupvalues")
		if getupvalues_ == nil then
			local debug_ = exec("debug")
			getupvalues_ = debug_ and debug_.getupvalues
		end
		local usable = type(getconnections_) == "function" and type(getupvalues_) == "function"
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local attacks = remotes and remotes:FindFirstChild("Attacks")
		local afterAttack = attacks and attacks:FindFirstChild("AfterAttack")
		if afterAttack and usable then
			local ok, connections = pcall(getconnections_, afterAttack.OnClientEvent)
			if ok then
				for _, entry in ipairs(connections) do
					local fn = entry.Function
					if type(fn) == "function" then
						local ok2, upvalues = pcall(getupvalues_, fn)
						if ok2 then
							for _, upvalue in pairs(upvalues) do
								if check(upvalue) then
									return controller
								end
							end
						end
					end
				end
			end
		end
		if (if usable then not usable else not scannedGc) and type(exec("getgc")) == "function" then
			scannedGc = true
			for _, object in pairs(exec("getgc")(true)) do
				if check(object) then
					return controller
				end
			end
		end
	end

	-- whether an attack is in progress (native 8631) -----------------------------------------------------------------------------------------------------
	function F.isAttacking(combat, humanoid)
		if combat then
			if combat.state.holdingAttack then
				return true
			end
			for _, name in ipairs(M.AttackAnimations) do
				local track = combat.animations[name]
				if track then
					if track.IsPlaying then
						if name:find("hold", 1, true) then
							return true
						elseif track.TimePosition / math.max(track.Speed, 0.01) <= M.AttackWindow then
							return true
						end
					end
				end
			end
		else
			local animator = humanoid:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					local id = track.Animation and tostring(track.Animation.AnimationId):match("%d+")
					if id then
						if track.IsPlaying then
							if host._LungeHoldAnimIDs and host._LungeHoldAnimIDs[id] then
								return true
							elseif host._KnownAttackAnimIDs then
								if host._KnownAttackAnimIDs[id] then
									if track.TimePosition / math.max(track.Speed, 0.01) <= M.AttackWindow then
										return true
									end
								end
							end
						end
					end
				end
			end
		end
		return false
	end

	-- every frame (native 15813) -----------------------------------------------------------------------------------------------------------------------------
	function F.step(dt)
		if enabled then
			if library.Unloaded then
				disable()
				return
			end
		else
			disable()
			return
		end
		local camera, character = workspace.CurrentCamera, LocalPlayer.Character
		local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
		if character ~= lastCharacter then
			reset(true)
			lastCharacter = character
		end
		if
			(if camera then not root else not camera)
			or not humanoid
			or humanoid.Health <= 0
			or getRole() ~= "Killer"
			or camera.CameraType == Enum.CameraType.Scriptable
			or UserInputService:GetFocusedTextBox()
			or character:GetAttribute("IsStunned")
			or character:GetAttribute("IsCarrying")
		then
			reset()
			return
		elseif character:GetAttribute("Immobile") then
			reset()
			return
		end
		local combat = F.getController(character, os.clock())
		if combat then
			if combat.state.isStunned or combat.state.isTrueStunned or combat.state.isVaulting then
				reset()
				return
			elseif combat.state.isBreaking then
				reset()
				return
			end
		end
		local center = camera.ViewportSize * 0.5
		if showFov then
			if hasDrawing then
				if not fovCircle then
					fovCircle = Drawing.new("Circle")
					fovCircle.Thickness = 1
					fovCircle.NumSides = 64
					fovCircle.Filled, fovCircle.Transparency, fovCircle.Color = false, 1, Color3.new(1, 1, 1)
				end
				fovCircle.Position, fovCircle.Radius, fovCircle.Visible = center, fovRadius, true
			elseif fovCircle then
				fovCircle.Visible = false
			end
		elseif fovCircle then
			fovCircle.Visible = false
		end
		local holding = keybinds.isDown("basicattack") or combat and combat.state.holdingAttack == true
		local attacking = holding or stick and F.isAttacking(combat, humanoid)
		if not attacking then
			stickyTarget, stickLost = nil, false
		end
		if onlyAttack then
			if not attacking then
				wasAttacking = false
				return
			end
		end
		if attacking then
			if not wasAttacking then
				stickyTarget, stickLost = nil, false
			end
		end
		wasAttacking = attacking
		local chosen = nil
		local head = (character:FindFirstChild("Head") or root).Position
		if attacking then
			if stick then
				if stickyTarget then
					local kept = nil
					if stickyTarget.Player.Character == stickyTarget.Character then
						kept = candidate(stickyTarget.Player, root, camera, center)
						kept = kept and (if lineClear(kept, character, head) then kept else nil)
					else
						kept = chosen
					end
					if not kept then
						stickyTarget, stickLost = nil, true
					end
					chosen = kept
				end
			end
		end
		if chosen then
		else
			if stickLost then
			else
				table.clear(candidates)
				for index, player in ipairs(Players:GetPlayers()) do
					local entry = candidate(player, root, camera, center)
					if entry then
						entry.Order = index
						candidates[#candidates + 1] = entry
					end
				end
				table.sort(candidates, closer)
				local best = chosen
				for _, entry in ipairs(candidates) do
					if lineClear(entry, character, head) then
						best = entry
						break
					end
				end
				table.clear(candidates)
				chosen = best
			end
		end
		if not chosen then
			return
		end
		if attacking then
			if stick then
				stickyTarget = stickyTarget or chosen
			end
		end
		local part = chosen.Part
		local position, now, record = part.Position, os.clock(), velocities[part]
		if not record then
			record = { Position = position, Time = now }
			velocities[part] = record
		end
		local elapsed = now - record.Time
		if elapsed >= M.VelocityStep then
			local velocity = (position - record.Position) / elapsed
			record.Velocity = elapsed <= M.VelocityWindow and velocity.Magnitude <= M.MaxTrackedSpeed and velocity or Vector3.new(0.0, 0.0, 0.0)
			record.Position = position
			record.Time = now
		end
		local aimPoint = if prediction then if record.Velocity then position + record.Velocity * M.LeadTime else position else position
		if (aimPoint - camera.CFrame.Position).Magnitude <= 0.001 then
			return
		end
		local rate = math.clamp((21 - smoothness) * 1.5, 0.5, 30)
		camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, aimPoint), 1 - math.exp(-rate * math.max(dt, 0)))
	end

	-- setters used by the controls (protos 244-252) -----------------------------------------------------------------------------------------------------------
	function F.setEnabled(value)
		enabled = value
		disable()
		if value then
			connection = RunService.RenderStepped:Connect(F.step)
		end
	end

	function F.setFOV(value)
		fovRadius = value
	end

	function F.setSmoothness(value)
		smoothness = value
	end

	function F.setDistance(value)
		maxDistance = value
	end

	function F.setOnlyAttack(value)
		onlyAttack = value
		reset()
	end

	function F.setStick(value)
		stick = value
		reset()
	end

	function F.setPrediction(value)
		prediction = value
		table.clear(velocities)
	end

	function F.setShowFOV(value)
		showFov = value
		if fovCircle then
			if value then
				return
			else
				fovCircle.Visible = false
			end
		end
	end

	function F.setAimPart(value)
		aimPart = value
		stickyTarget = nil
	end

	function F.onCharacterRemoving()
		reset(true)
	end

	function F.onTeamChanged()
		reset(true)
	end

	function F.unload()
		enabled = false
		disable()
		reset(true)
		if fovCircle then
			fovCircle:Remove()
			fovCircle = nil
		end
	end

	library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving))
	library:GiveSignal(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(F.onTeamChanged))
	library:OnUnload(F.unload)
	return F
end

return M

end

Modules.MarkAim = function()
-- MarkAim (reconstruction): Hidden killer "mark lunge aiming" (Mark Silent Aim, Auto Skill, snapline)
--
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos of the Hidden mark feature
-- (protos 313-331, 101009, 103338, 105742; natives 6372 and 13657).
--
-- What it does:
--   * Mark Silent Aim: the Hidden killer's mark dash module (ReplicatedStorage.Modules.Killers.HiddenMarkDash) has its `new`
--     function wrapped. While the toggle (or Auto Skill) is on, the dash direction given to `new` is replaced by the direction
--     to the survivor closest to the camera's flat look direction (inside the FOV cone, within Max Distance, with a clear path),
--     keeping the original length (at least 1).
--   * Auto Skill: about every 0.1 s, when a target exists and the dash path is clear, the character's `playM2Animation`
--     function (found with getgc under the character's Powers script) is called, then a 1.5 s cooldown applies.
--   * Snapline: a Drawing line from the bottom centre of the screen to the selected target, a small ring on it, and a fill that
--     shows only when the target is inside the mark range.
--
-- D (dependencies, supplied by the host script):
--   LocalPlayer, Players, ReplicatedStorage, RunService, UserInputService
--   library            :Notify(text, seconds) :GiveSignal(connection) :OnUnload(fn)   and the field Unloaded
--   options            options.HiddenMarkAutoSkill:SetValue(false) is used when Auto Skill has to switch itself off
--   getRole()          "Survivor" / "Killer" / ...
--   host               optional table; host._DetectKillerType(character) -> "Hidden" / ... is used as a fallback detector
--   wrap               optional function(fn) -> fn, the host's protected call wrapper (default identity)
--   drawing            optional Drawing library (default: the global Drawing)
--   executor           optional table with getgc, islclosure, getupvalues and debug (default: the globals of the same names)
--   settings           optional table flag -> value for the controls (defaults: M.Defaults)
--
-- The premium gate (validator, HWID / key checks) is not part of this file.

local M = {}

-- feature settings (flags and defaults of the original controls) -----------------------------------------------------------
M.Defaults = {
	HiddenMarkSilentAim = false,        -- toggle "Mark Silent Aim", tooltip: steer the mark lunge at a survivor near your crosshair.
	HiddenMarkSilentAimKey = "None",    -- key picker, Mode "Toggle", SyncToggleState
	HiddenMarkAutoSkill = false,        -- toggle "Auto Skill", tooltip: automatically use mark when a survivor is in range and the dash path is clear.
	HiddenMarkSnapline = true,          -- toggle "Snapline", tooltip: show the selected target line and ring; fill only when within mark range.
	HiddenMarkLineColor = Color3 and Color3.new(0.5411764979362488, 0.16862745583057404, 0.886274516582489) or nil, -- "snapline line color"
	HiddenMarkFillColor = Color3 and Color3.new(0.5411764979362488, 0.16862745583057404, 0.886274516582489) or nil, -- "snapline fill color"
	HiddenMarkOutlineColor = Color3 and Color3.new(1, 1, 1) or nil,                                                 -- "snapline outline color"
	HiddenMarkFOV = 180,                -- slider "FOV", 1..180 deg, rounding 0, tooltip: adjust the mark targeting area.
	HiddenMarkDistance = 41,            -- slider "Max Distance", 5..41 studs, rounding 0, tooltip: set the maximum mark targeting distance.
}

M.MinDistance = 5
M.MaxDistance = 41
M.MaxLeadTime = 0.4      -- seconds of velocity prediction at the longest range
M.MinOffset = 0.5        -- targets closer than this (flat) are ignored, predicted offsets shorter than this are not used
M.StepInterval = 0.1     -- Heartbeat accumulator before an Auto Skill step runs
M.Cooldown = 1.5         -- seconds after an Auto Skill use
M.SearchInterval = 1     -- minimum time between two getgc searches for playM2Animation

function M.new(D)
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local ReplicatedStorage = D.ReplicatedStorage
	local RunService = D.RunService
	local UserInputService = D.UserInputService
	local library = D.library
	local options = D.options or {}
	local getRole = D.getRole
	local host = D.host or {}
	local wrap = D.wrap or function(fn) return fn end
	local executor = D.executor
		or {
			getgc = getgc,
			islclosure = islclosure,
			getupvalues = getupvalues,
			debug = debug,
		}
	local Drawing = D.drawing or Drawing
	local S = D.settings or {} -- optional saved values of the controls (flag -> value)
	local function setting(flag)
		local value = S[flag]
		if value == nil then
			value = M.Defaults[flag]
		end
		return value
	end

	local F = {}

	-- state ------------------------------------------------------------------------------------------------------------------
	local silentAimEnabled = false
	local autoSkillEnabled = false
	local snaplineEnabled = setting("HiddenMarkSnapline")
	local fov = setting("HiddenMarkFOV")
	local maxDistance = setting("HiddenMarkDistance")
	local lineColor = setting("HiddenMarkLineColor")
	local fillColor = setting("HiddenMarkFillColor")
	local outlineColor = setting("HiddenMarkOutlineColor")

	local dashModule = nil       -- require(HiddenMarkDash)
	local originalNew = nil      -- dashModule.new before it was wrapped
	local wrapper = nil          -- our replacement for dashModule.new

	local autoSkillConnection = nil
	local accumulated = 0
	local busy = false
	local cooldownUntil = 0
	local cachedPlayFunction = nil
	local cachedCharacter = nil
	local nextSearch = 0

	local renderConnection = nil
	local line, fill, outline = nil, nil, nil

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true
	rayParams.IgnoreWater = true

	-- is the character a Hidden killer (proto 313) ---------------------------------------------------------------------------
	function F.isHidden(character)
		if getRole() == "Killer" and character ~= nil then
			if character:GetAttribute("MorphedKiller") == "Hidden" then
				return true
			end
			local detect = host._DetectKillerType
			if detect then
				return detect(character) == "Hidden"
			end
			return detect
		end
		return false
	end

	-- target selection (proto 314) ---------------------------------------------------------------------------------------
	-- returns direction (unit, flat), aim point, the target's root part and whether the target is inside the mark range.
	-- ignoreRange = true skips the distance limits and the path checks (used by the snapline).
	function F.findTarget(character, ignoreRange)
		local root = character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		if not root then return nil end
		if not camera then return nil end

		rayParams.CollisionGroup = root.CollisionGroup
		local look = camera.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude < 0.001 then return nil end
		local cameraDirection = flatLook.Unit

		local bestDirection, bestPoint, bestRoot, bestInRange = nil, nil, nil, nil
		local bestAngle = nil

		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and player.Team and player.Team.Name == "Survivors" then
				local targetCharacter = player.Character
				if targetCharacter then
					local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
					local humanoid = targetCharacter:FindFirstChildOfClass("Humanoid")
					if targetRoot and humanoid and humanoid.Health > 0
						and targetCharacter:GetAttribute("Knocked") ~= true
						and not targetCharacter:GetAttribute("IsCarried")
						and not targetCharacter:GetAttribute("IsHooked") then

						local offset = targetRoot.Position - root.Position
						local flat = Vector3.new(offset.X, 0, offset.Z)
						local distance = flat.Magnitude

						if distance > M.MinOffset and (ignoreRange or distance <= maxDistance) then
							local angle = math.deg(math.acos(math.clamp(cameraDirection:Dot(flat.Unit), -1, 1)))

							-- lead the target: up to 0.4 s of its flat velocity, growing with distance
							local lead = M.MaxLeadTime * (1 - math.sqrt(1 - math.min(distance / M.MaxDistance, 1)))
							local velocity = targetRoot.AssemblyLinearVelocity
							local predicted = flat + Vector3.new(velocity.X, 0, velocity.Z) * lead
							if not (predicted.Magnitude < M.MinOffset) then
								flat = predicted
							end

							local inRange = distance <= maxDistance
								and distance <= M.MaxDistance
								and flat.Magnitude <= M.MaxDistance
								and flat.Magnitude <= maxDistance

							if (ignoreRange or inRange) and angle <= fov * 0.5 and (bestAngle == nil or angle < bestAngle) then
								local exclude = { character, targetCharacter }
								if workspace.CurrentCamera then
									exclude[#exclude + 1] = workspace.CurrentCamera
								end
								rayParams.FilterDescendantsInstances = exclude

								local clear = ignoreRange
									or (not workspace:Raycast(root.Position, offset, rayParams)
										and not workspace:Shapecast(root, flat, rayParams))
								if clear then
									bestDirection = flat.Unit
									bestPoint = root.Position + flat
									bestAngle = angle
									bestRoot, bestInRange = targetRoot, inRange
								end
							end
						end
					end
				end
			end
		end

		return bestDirection, bestPoint, bestRoot, bestInRange
	end

	-- the dash hook (protos 315, 316, 103338, 105742) -----------------------------------------------------------------------
	local function makeWrapper()
		return function(self, direction, ...)
			if not silentAimEnabled and not autoSkillEnabled then
				return originalNew(self, direction, ...)
			end
			if not library.Unloaded
				and LocalPlayer.Character == self
				and typeof(direction) == "Vector3"
				and F.isHidden(self) then
				local target = F.findTarget(self)
				if target then
					direction = target * math.max(direction.Magnitude, 1)
				end
			end
			return originalNew(self, direction, ...)
		end
	end

	-- hooks HiddenMarkDash.new; true when the hook is in place
	function F.ensureHook()
		if wrapper and dashModule and dashModule.new == wrapper then
			return true
		end
		local modules = ReplicatedStorage:FindFirstChild("Modules")
		local killers = modules and modules:FindFirstChild("Killers")
		local dash = killers and killers:FindFirstChild("HiddenMarkDash")
		local ok, loaded = pcall(function()
			if dash then
				return require(dash)
			end
			return dash
		end)
		if not ok then return false end
		if type(loaded) ~= "table" then return false end
		if type(loaded.new) ~= "function" then return false end
		dashModule = loaded
		originalNew = loaded.new
		wrapper = makeWrapper()
		loaded.new = wrapper
		return true
	end

	function F.restoreHook()
		if dashModule and wrapper then
			if dashModule.new == wrapper then
				dashModule.new = originalNew
			end
		end
		dashModule, wrapper, originalNew = nil, nil, nil
	end

	-- finding the character's playM2Animation function (proto 319) -----------------------------------------------------------
	function F.findPlayFunction(character)
		if cachedCharacter == character then
			if cachedPlayFunction then
				return cachedPlayFunction
			end
		end
		if os.clock() < nextSearch then
			return nil
		end
		nextSearch = os.clock() + M.SearchInterval
		cachedPlayFunction = nil
		cachedCharacter = nil

		local powers = character:FindFirstChild("Powers")
		if not powers then return nil end
		local getUpvalues = executor.getupvalues
		if not getUpvalues then
			if executor.debug then
				getUpvalues = executor.debug.getupvalues
			end
		end
		if not getUpvalues then return nil end

		local ok, list = pcall(executor.getgc)
		if not ok then return nil end
		for _, fn in ipairs(list) do
			if type(fn) == "function"
				and executor.islclosure(fn)
				and executor.debug.info(fn, "s") == powers:GetFullName()
				and executor.debug.info(fn, "n") == "playM2Animation" then
				local gotUpvalues, upvalues = pcall(getUpvalues, fn)
				if gotUpvalues then
					for _, value in pairs(upvalues) do
						if value == character then
							cachedPlayFunction = fn
							cachedCharacter = character
							return fn
						end
					end
				end
			end
		end
		return nil
	end

	-- Auto Skill (native 6372, protos 320, 321) --------------------------------------------------------------------------------
	function F.autoSkillStep(deltaTime)
		accumulated = accumulated + deltaTime
		if accumulated < M.StepInterval then return end
		accumulated = 0
		if busy then return end
		if library.Unloaded then return end
		if os.clock() < cooldownUntil then return end

		local character = LocalPlayer.Character
		if not F.isHidden(character) then return end
		if not character:IsDescendantOf(workspace) then return end
		if not workspace:FindFirstChild("Map") then return end
		if character:GetAttribute("RoundScriptsActive") == false then return end
		if LocalPlayer:GetAttribute("IsDead") then return end
		if UserInputService:GetFocusedTextBox() then return end

		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not humanoid then return end
		if humanoid.Health <= 0 then return end
		if not root then return end
		if root.Anchored then return end
		if character:GetAttribute("IsStunned") then return end
		if character:GetAttribute("IsCarrying") then return end
		if character:GetAttribute("Immobile") then return end
		if root:FindFirstChild("HiddenMarkVelocity") then return end

		local interactable = character:FindFirstChild("CheckInterractable")
		if interactable and interactable:GetAttribute("action") then return end

		if not F.findTarget(character) then return end
		local play = F.findPlayFunction(character)
		if not play then return end

		busy = true
		cooldownUntil = os.clock() + M.Cooldown
		task.spawn(function()
			local ok, err = true, nil
			if autoSkillEnabled then
				if not library.Unloaded then
					if LocalPlayer.Character == character then
						if F.isHidden(character) then
							if F.findTarget(character) then
								ok, err = pcall(play)
							end
						end
					end
				end
			end
			busy = false
			if not ok then
				if not library.Unloaded then
					library:Notify("hidden auto skill stopped: " .. tostring(err), 4)
					if options.HiddenMarkAutoSkill then
						options.HiddenMarkAutoSkill:SetValue(false)
					end
				end
			end
		end)
	end

	function F.stopAutoSkill()
		if autoSkillConnection then
			autoSkillConnection:Disconnect()
		end
		autoSkillConnection = nil
		cachedPlayFunction = nil
		cachedCharacter = nil
		nextSearch = 0
		accumulated = 0
	end

	function F.startAutoSkill()
		F.stopAutoSkill()
		if autoSkillEnabled then
			autoSkillConnection = RunService.Heartbeat:Connect(wrap(F.autoSkillStep))
		end
	end

	-- snapline (protos 317, 318, native 13657) -------------------------------------------------------------------------------
	function F.clearVisuals()
		if renderConnection then
			renderConnection:Disconnect()
			renderConnection = nil
		end
		if line then
			line:Remove()
			line = nil
		end
		if fill then
			fill:Remove()
			fill = nil
		end
		if outline then
			outline:Remove()
			outline = nil
		end
	end

	function F.renderStep()
		line.Visible, fill.Visible, outline.Visible = false, false, false
		local character, camera = LocalPlayer.Character, workspace.CurrentCamera
		if library.Unloaded then return end
		if not character then return end
		if not camera then return end
		if not F.isHidden(character) then return end

		local direction, point, targetRoot, inRange = F.findTarget(character, true)
		if not direction then return end

		local screen, onScreen = camera:WorldToViewportPoint(targetRoot.Position)
		if not onScreen then return end
		if screen.Z <= 0 then return end

		local position = Vector2.new(screen.X, screen.Y)
		line.From, line.To = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y), position
		fill.Position, outline.Position = position, position
		line.Visible, fill.Visible, outline.Visible = true, inRange, true
	end

	function F.refreshVisuals()
		F.clearVisuals()
		if not snaplineEnabled then return end
		if type(Drawing) ~= "table" then return end
		if type(Drawing.new) ~= "function" then return end

		line = Drawing.new("Line")
		line.Color = lineColor
		line.Thickness = 1.5
		line.Transparency = 0.7
		line.Visible = false

		fill = Drawing.new("Circle")
		fill.Color = fillColor
		fill.Thickness = 0
		fill.Filled = true
		fill.Radius = 5
		fill.Visible = false

		outline = Drawing.new("Circle")
		outline.Color = outlineColor
		outline.Thickness = 1.5
		outline.Filled = false
		outline.Radius = 7
		outline.Visible = false

		renderConnection = RunService.RenderStepped:Connect(wrap(F.renderStep))
	end

	-- setters (the callbacks of the controls) -------------------------------------------------------------------------------------
	function F.setEnabled(value)           -- toggle "Mark Silent Aim" (proto 322)
		silentAimEnabled = value
		F.refreshVisuals()
		if value then
			if not F.ensureHook() then
				library:Notify("mark silent aim is unavailable in this session.", 3)
			end
		elseif autoSkillEnabled then
			if not F.ensureHook() then
				library:Notify("mark silent aim is unavailable in this session.", 3)
			end
		else
			F.restoreHook()
		end
	end

	function F.setAutoSkill(value)         -- toggle "Auto Skill" (proto 323)
		autoSkillEnabled = value
		if value then
			local available = type(executor.getgc) == "function"
				and type(executor.islclosure) == "function"
				and type(executor.debug.info) == "function"
				and type(executor.getupvalues or executor.debug.getupvalues) == "function"
				and F.ensureHook()
			if not available then
				library:Notify("hidden auto skill: native controller unavailable.", 4)
				task.defer(function()
					if library.Unloaded then return end
					options.HiddenMarkAutoSkill:SetValue(false)
				end)
				return
			end
		else
			if not silentAimEnabled then
				F.restoreHook()
			end
		end
		F.startAutoSkill()
	end

	function F.setSnapline(value)          -- toggle "Snapline" (proto 324)
		snaplineEnabled = value
		F.refreshVisuals()
	end

	function F.setLineColor(color)         -- proto 325
		lineColor = color
		if line then line.Color = color end
	end

	function F.setFillColor(color)         -- proto 326
		fillColor = color
		if fill then fill.Color = color end
	end

	function F.setOutlineColor(color)      -- proto 327
		outlineColor = color
		if outline then outline.Color = color end
	end

	function F.setFOV(value)               -- slider "FOV" (proto 328)
		fov = value
	end

	function F.setDistance(value)          -- slider "Max Distance" (proto 329)
		maxDistance = math.clamp(value, M.MinDistance, M.MaxDistance)
	end

	function F.onCharacterRemoving()       -- proto 330
		cachedPlayFunction = nil
		cachedCharacter = nil
		nextSearch = 0.0
	end

	function F.unload()                    -- proto 331
		silentAimEnabled = false
		autoSkillEnabled = false
		F.stopAutoSkill()
		F.clearVisuals()
		F.restoreHook()
	end

	-- start-up: draw the snapline, watch character removal, clean up on unload
	F.refreshVisuals()
	library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving))
	library:OnUnload(F.unload)

	return F
end

return M

end

Modules.ChainAim = function()
-- ChainAim (reconstruction): Butcher killer "chain aiming and target indicators"
--   Auto Chain, Chain Silent Aim (+ key), FOV, Draw FOV, Snapline (+3 colours), Chained Indicator (+ colour),
--   Target Priority, Max Distance
--
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos of the Butcher chain feature
-- (protos 287-312, 101209, 101777; natives 13201, 4540, 15339, 6734, 5973, 15024, 4962, 2127).
--
-- What it does:
--   * Chain Silent Aim: the Butcher's `Visuals.predictThrow` (ReplicatedStorage.Modules.Killers.Butcher.Visuals) is wrapped and the
--     game's `__namecall` is hooked. While the toggle (or an Auto Chain throw) is active, the throw direction becomes the direction
--     to the best survivor: intercept maths with the survivor's measured velocity and the chain speed, a camera FOV cone, a distance
--     limit, "Nearest" or "Farthest" priority and (when required) a clear line. The character's root is turned to the direction for
--     a short moment (0.35 s) so the server sees the same aim, and the "windup" and throw `FireServer` calls are patched to match.
--   * Auto Chain: every 0.05 s, when a valid target exists and the chain is ready (no stun, carry, latch, busy flag, cooldown, open
--     menu or focused text box), the character's own `throwChain` function (found with getgc under its `Animations` script) is called.
--   * Snapline: a Drawing line from the bottom centre of the screen to the selected target, a ring on it, and a fill that only
--     shows while the target is inside the chain range.  Draw FOV: a circle for the aim cone.
--   * Chained Indicator: a spinning icon (ScreenGui "SixSenseChainedOverlay") above survivors whose character has the attribute
--     `Chained` or `ChainReeling` set.
--
-- D (dependencies, supplied by the host script):
--   LocalPlayer, Players, ReplicatedStorage, RunService, UserInputService
--   library            :Notify(text, seconds) :GiveSignal(connection) :OnUnload(fn)   and the fields Unloaded / Toggled
--   toggles            Toggles table of the UI (toggles.ButcherChainSilentAim:SetValue(false) / toggles.ButcherAutoChain:SetValue(false)
--                      are used when chain aim cannot be hooked)
--   controls           Options table of the UI (controls.ButcherChainFOV:SetVisible(bool) follows the Chain Silent Aim toggle)
--   getRole()          "Survivor" / "Killer" / ...
--   getScreenBox(character) -> position (Vector2, top left), size (Vector2), onScreen (boolean)   (the host's ESP box helper,
--                      used only to place the Chained Indicator icons)
--   wrap               optional function(fn) -> fn, the host's protected call wrapper (default identity)
--   drawing            optional Drawing library (default: the global Drawing)
--   executor           optional table overriding getgc, getfenv, debug, hookmetamethod, getnamecallmethod, setnamecallmethod,
--                      newcclosure, getrawmetatable (default: the globals of the same names)
--   settings           optional table flag -> value for the controls (defaults: M.Defaults)
--
-- The premium gate (validator, HWID / key checks) is not part of this file.

local M = {}

-- feature settings (flags and defaults of the original controls) -----------------------------------------------------------
M.Defaults = {
	ButcherAutoChain = false,            -- toggle "Auto Chain", tooltip: throw a chain at a visible survivor in range when the ability is ready.
	ButcherChainSilentAim = false,       -- toggle "Chain Silent Aim", tooltip: help aim chain throws at your selected survivor.
	ButcherChainKey = "None",            -- key picker, Mode "Toggle", SyncToggleState
	ButcherChainFOV = 180,               -- slider "FOV", 1..180 deg, rounding 0, tooltip: adjust the chain targeting area. (visible only while Chain Silent Aim is on)
	ButcherChainDrawFOV = false,         -- toggle "Draw FOV", tooltip: show the chain targeting area around the crosshair.
	ButcherChainSnapline = false,        -- toggle "Snapline", tooltip: highlight your selected chain target.
	ButcherChainLineColor = Color3 and Color3.new(0.5411764979362488, 0.16862745583057404, 0.886274516582489) or nil, -- "snapline line color"
	ButcherChainFillColor = Color3 and Color3.new(0.5411764979362488, 0.16862745583057404, 0.886274516582489) or nil, -- "snapline fill color"
	ButcherChainOutlineColor = Color3 and Color3.new(1, 1, 1) or nil,                                                 -- "snapline outline color"
	ButcherChainedIndicator = false,     -- toggle "Chained Indicator", tooltip: show an icon above survivors caught by a chain.
	ButcherChainedIndicatorColor = Color3 and Color3.new(0.5411764979362488, 0.16862745583057404, 0.886274516582489) or nil, -- "chained indicator color"
	ButcherChainTargetPriority = "Nearest", -- dropdown "Target Priority", values "Nearest" / "Farthest"
	ButcherChainMaxDistance = nil,       -- slider "Max Distance", 1..MAX_RANGE studs, rounding 0, default MAX_RANGE of ChainProjectile
}

M.StepInterval = 0.05    -- Heartbeat accumulator before a step runs
M.ThrowCooldown = 0.75   -- minimum time between two Auto Chain throws
M.ScanInterval = 1       -- minimum time between two getgc searches for `throwChain`
M.AimHold = 0.35         -- seconds the character root is kept turned to the aim direction
M.TargetMemory = 0.15    -- seconds a selected target stays valid for the snapline
M.VelocityWindow = 0.25  -- measured velocity older than this is ignored
M.IconImage = "rbxassetid://97544096941083"

local ICON_RAISE = 26
local ICON_SIZE = 20

function M.new(D)
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local ReplicatedStorage = D.ReplicatedStorage
	local RunService = D.RunService
	local UserInputService = D.UserInputService
	local library = D.library
	local toggles = D.toggles or {}
	local controls = D.controls or {}
	local getRole = D.getRole
	local getScreenBox = D.getScreenBox
	local wrap = D.wrap or function(fn) return fn end
	local Drawing = D.drawing or Drawing
	local S = D.settings or {}
	local function setting(flag)
		local value = S[flag]
		if value == nil then
			value = M.Defaults[flag]
		end
		return value
	end
	local function exec(name)
		local override = D.executor and D.executor[name]
		if override ~= nil then
			return override
		end
		if name == "getgc" then
			return getgc
		elseif name == "getfenv" then
			return getfenv
		elseif name == "debug" then
			return debug
		elseif name == "hookmetamethod" then
			return hookmetamethod
		elseif name == "getnamecallmethod" then
			return getnamecallmethod
		elseif name == "setnamecallmethod" then
			return setnamecallmethod
		elseif name == "newcclosure" then
			return newcclosure
		elseif name == "getrawmetatable" then
			return getrawmetatable
		end
	end

	-- state (the "cells" of the original) ------------------------------------------------------------------------------------
	local silentAim = setting("ButcherChainSilentAim") or false
	local autoChain = setting("ButcherAutoChain") or false
	local fov = setting("ButcherChainFOV")
	local drawFov = setting("ButcherChainDrawFOV") or false
	local snapline = setting("ButcherChainSnapline") or false
	local lineColor = setting("ButcherChainLineColor")
	local fillColor = setting("ButcherChainFillColor")
	local outlineColor = setting("ButcherChainOutlineColor")
	local indicator = setting("ButcherChainedIndicator") or false
	local indicatorColor = setting("ButcherChainedIndicatorColor")
	local priority = setting("ButcherChainTargetPriority")

	local ChainProjectile0 = require(ReplicatedStorage.Modules.Killers.Butcher:WaitForChild("ChainProjectile"))
	local MAX_RANGE = ChainProjectile0.MAX_RANGE
	local maxDistance = setting("ButcherChainMaxDistance")
	if maxDistance == nil then
		maxDistance = MAX_RANGE
	end

	local hooksInstalled = false
	local Visuals, Projectile, Wrap, ChainThrow, originalPredict, predictWrapper, originalNamecall, namecallHook
	local velocities = setmetatable({}, { __mode = "k" })
	local throwContext = setmetatable({}, { __mode = "k" })
	local heartbeatConnection, pending, latestTarget, thrower
	local generation = 0
	local busy = false
	local lastThrow = -math.huge
	local nextScan = 0
	local unloaded = false
	local stepAccumulator = 0
	local lockConnection, lockHumanoid, lockOriginalAutoRotate, lockCharacter, lockDirection, lockExpiry
	local renderConnection, fovCircle, snapLine, snapFill, snapOutline, overlayGui
	local icons = {}
	local F = {}

	-- the killer character, when the local player is the Butcher (proto 287) --------------------------------------------------
	function F.getButcher()
		local character = LocalPlayer.Character
		local humanoid
		if character then
			humanoid = character:FindFirstChildOfClass("Humanoid")
		else
			humanoid = character
		end
		if library.Unloaded then
			return
		end
		if getRole() ~= "Killer" then
			return
		end
		if character and character:IsDescendantOf(workspace) then
			if humanoid then
				if not (humanoid.Health <= 0) then
					if character:GetAttribute("Butcher") ~= true then
						if character:GetAttribute("MorphedKiller") ~= "Butcher" then
							return
						end
					end
					return character
				end
				return
			end
			return
		end
		return
	end
	local getButcher = F.getButcher

	-- give the character its automatic rotation back (proto 288) --------------------------------------------------------------
	function F.restoreRotation()
		if lockConnection then
			lockConnection:Disconnect()
			lockConnection = nil
		end
		if lockHumanoid then
			if lockHumanoid.Parent then
				if lockHumanoid.AutoRotate ~= false then
					lockHumanoid = nil
					lockCharacter = nil
					lockDirection = nil
					return
				end
				lockHumanoid.AutoRotate = lockOriginalAutoRotate
			end
		end
		lockHumanoid = nil
		lockCharacter = nil
		lockDirection = nil
	end
	local restoreRotation = F.restoreRotation

	-- measured velocity of every other player's root (native 4540) -------------------------------------------------------------
	function F.trackVelocities()
		local active = silentAim or autoChain
		if active and not getButcher() or not active then
			table.clear(velocities)
			return
		end
		local now = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and player ~= LocalPlayer then
				local entry = velocities[root]
				if entry then
					local dt = now - entry.Time
					if dt >= 0.04 then
						local velocity = (root.Position - entry.Position) / dt
						entry.Velocity = dt <= M.VelocityWindow and velocity.Magnitude <= 120 and velocity or Vector3.new(0.0, 0.0, 0.0)
						entry.Position = root.Position
						entry.Time = now
					end
				else
					velocities[root] = { Position = root.Position, Time = now, Velocity = Vector3.new(0.0, 0.0, 0.0) }
				end
			end
		end
	end

	-- smallest positive time at which a projectile of the given speed meets a moving target (native 15339) -----------------------
	function F.interceptTime(offset, velocity, speed)
		local a, b, c = velocity:Dot(velocity) - speed * speed, 2 * offset:Dot(velocity), offset:Dot(offset)
		if c <= 1.0E-6 then
			return
		end
		if math.abs(a) < 1.0E-6 then
			if math.abs(b) > 1.0E-6 then
				local t = -c / b
				if t > 0 then
					return t
				end
			end
			return
		end
		local discriminant = b * b - 4 * a * c
		if discriminant < 0 then
			return
		end
		local root = math.sqrt(discriminant)
		local t1, t2 = (-b - root) / (2 * a), (-b + root) / (2 * a)
		local best = t1 > 0 and t1 or 1 / 0
		best = if t2 > 0 then if t2 < best then t2 else best else best
		if best < 1 / 0 then
			return best
		end
	end

	-- pick the target and the throw direction (native 6734) --------------------------------------------------------------------
	-- returns direction, targetModel, aimPoint, distance   (nothing at all when there is no camera or origin)
	function F.findTarget(character, ignoreRange, checkLine)
		local camera, origin = workspace.CurrentCamera, Projectile.throwOrigin(character)
		if camera then
			if not origin then
				return
			end
		else
			return
		end
		local targets = Projectile.gatherTargets(character)
		local params
		if checkLine then
			params = Wrap.makeParams({ character })
			local filter = { character }
			for _, target in ipairs(targets) do
				filter[#filter + 1] = target
			end
			params.FilterDescendantsInstances = filter
		end
		local bestDistance, bestDirection, bestAngle, bestTarget, bestPoint
		for _, target in ipairs(targets) do
			local root = target:FindFirstChild("HumanoidRootPart")
			if root then
				if Projectile.canLatch(target) then
					local offset, velocity, entry = root.Position - origin, Vector3.new(0.0, 0.0, 0.0), velocities[root]
					velocity = if entry then if os.clock() - entry.Time <= M.VelocityWindow then entry.Velocity else velocity else velocity
					local t = F.interceptTime(offset, velocity, Projectile.SPEED)
					local aim = t and offset + velocity * t or ignoreRange and offset
					local aimLength = aim and aim.Magnitude
					if aimLength then
						if aimLength > 0.001 then
							local direction, toRoot = aim / aimLength, root.Position - camera.CFrame.Position
							local rootDistance = toRoot.Magnitude
							local cosine = rootDistance > 0.001 and camera.CFrame.LookVector:Dot(toRoot / rootDistance) or 1
							local angle = math.deg(math.acos(math.clamp(cosine, -1, 1)))
							local inside = angle <= fov
							local better
							if inside then
								local first = if bestDistance then priority == "Farthest" and offset.Magnitude > bestDistance else not bestDistance
								better = first or priority ~= "Farthest" and offset.Magnitude < bestDistance
							else
								better = inside
							end
							local visible = nil
							if better then
								local blocked = not checkLine
								if checkLine then
									local first = Wrap.castSkippingInvisible(origin, offset, 0, params)
									visible = if first then not first else not Wrap.castSkippingInvisible(origin, aim, 0, params)
								else
									visible = blocked
								end
							else
								visible = better
							end
							if visible then
								local distance, point = offset.Magnitude, origin + aim
								bestDistance, bestDirection, bestAngle, bestTarget, bestPoint = distance, direction, angle, target, point
							end
						end
					end
				end
			end
		end
		if bestDirection then
			if not ignoreRange then
				local limit = math.min(maxDistance, Projectile.MAX_RANGE)
				if (bestPoint - origin).Magnitude > limit then
					return
				elseif bestDistance > limit then
					return
				end
			end
		end
		return bestDirection, bestTarget, bestPoint, bestDistance
	end

	-- whether an Auto Chain throw is allowed right now (proto 292) ------------------------------------------------------------
	function F.canThrow(character)
		if character == nil then
			return false
		end
		if not autoChain then
			return false
		end
		if character ~= getButcher() then
			return false
		end
		if library.Toggled then
			return false
		end
		if game:GetService("GuiService").MenuIsOpen then
			return false
		end
		if UserInputService:GetFocusedTextBox() then
			return false
		end
		if character:GetAttribute("ChainLatched") then
			return false
		end
		if character:GetAttribute("ChainInUse") then
			return false
		end
		if character:GetAttribute("ChainBusy") then
			return false
		end
		if character:GetAttribute("PlacingTrap") then
			return false
		end
		if character:GetAttribute("IsCarrying") then
			return false
		end
		if character:GetAttribute("IsStunned") then
			return false
		end
		if character:GetAttribute("Immobile") then
			return false
		end
		local cooldown = character:GetAttribute("ChainMove1CD")
		if not cooldown then
			cooldown = 0
		end
		return cooldown <= 0
	end

	-- the character's own `throwChain` function (proto 293) ------------------------------------------------------------------
	function F.findThrow(character)
		local script = character:FindFirstChild("Animations")
		if script then
			local getgc, getfenv_, debug_ = exec("getgc"), exec("getfenv"), exec("debug")
			if type(getgc) ~= "function" then
				return
			end
			if type(getfenv_) ~= "function" then
				return
			end
			if type(debug_.info) ~= "function" then
				return
			end
			for _, candidate in ipairs(getgc()) do
				if type(candidate) == "function" then
					local ok, fenv = pcall(getfenv_, candidate)
					if ok then
						if fenv.script ~= script then
							continue
						end
						local ok2, name = pcall(debug_.info, candidate, "n")
						if ok2 then
							if name ~= "throwChain" then
								continue
							end
							return { Character = character, Script = script, Throw = candidate }
						end
					end
				end
			end
		end
		return
	end

	-- turn the character towards the aim direction for a moment (native 13201) --------------------------------------------------
	function F.aimCharacter(character, direction)
		if getButcher() ~= character then
			return false
		end
		if Projectile.aimAllowed(character, direction) then
			return true
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
			if character:GetAttribute("IsStunned") then
				return false
			elseif character:GetAttribute("Immobile") then
				return false
			elseif character:GetAttribute("IsCarrying") then
				return false
			elseif character:GetAttribute("ChainLatched") then
				return false
			elseif character:GetAttribute("ChainInUse") then
				return false
			else
				local cooldown = character:GetAttribute("ChainMove1CD")
				if cooldown then
					if cooldown > 0 then
						return false
					end
				end
			end
		else
			return false
		end
		local flat = Vector3.new(direction.X, 0, direction.Z)
		if flat.Magnitude <= 0.001 then
			return false
		end
		if lockCharacter ~= character then
			restoreRotation()
		end
		if not lockConnection then
			lockHumanoid = character:FindFirstChildOfClass("Humanoid")
			lockOriginalAutoRotate = lockHumanoid.AutoRotate
			lockHumanoid.AutoRotate = false
			lockCharacter = character
			lockConnection = RunService.PreSimulation:Connect(wrap(function()
				if getButcher() ~= lockCharacter then
					restoreRotation()
					return
				elseif os.clock() >= lockExpiry then
					restoreRotation()
					return
				elseif not silentAim then
					if not autoChain then
						restoreRotation()
						return
					end
				end
				local lockedRoot = lockCharacter:FindFirstChild("HumanoidRootPart")
				if lockedRoot then
					lockedRoot.CFrame = CFrame.lookAt(lockedRoot.Position, lockedRoot.Position + lockDirection)
				end
			end))
		end
		lockDirection, lockExpiry = flat, os.clock() + M.AimHold
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
		return Projectile.aimAllowed(character, direction), true
	end

	-- hooks (proto 289) ----------------------------------------------------------------------------------------------------
	local function makePredictWrapper()
		return function(argument, ...)
			local direction, character
			local context = throwContext[coroutine.running()]
			if silentAim or context then
				character = getButcher()
				if context then
					if autoChain then
						if context.Generation ~= generation then
							return nil
						elseif character ~= context.Character then
							return nil
						elseif not F.canThrow(character) then
							return nil
						end
					else
						return nil
					end
				end
				if character then
					local ok, result = pcall(F.findTarget, character, false, context ~= nil)
					direction = if ok then result else direction
					if direction then
						local allowed, hold = F.aimCharacter(character, direction)
						if allowed then
							if hold then
								RunService.Heartbeat:Wait()
								RunService.Heartbeat:Wait()
								if getButcher() ~= character then
									return nil
								elseif silentAim or context then
									if context then
										if autoChain then
											if context.Generation ~= generation then
												return nil
											elseif not F.canThrow(character) then
												return nil
											end
										else
											return nil
										end
									end
								else
									return nil
								end
								local again = F.findTarget(character, false, context ~= nil)
								direction = if again then if F.aimCharacter(character, again) then again else nil else nil
							end
						else
							direction = nil
						end
					end
				end
				if context then
					if not direction then
						return nil
					end
				end
			end
			local results = table.pack(originalPredict(direction or argument, ...))
			pending = nil
			if direction then
				if results[1] ~= nil then
					pending = { Character = character, Request = results[1], Original = argument, Direction = direction, At = os.clock() }
				end
			end
			return table.unpack(results, 1, results.n)
		end
	end

	local function makeNamecallHook()
		local getnamecallmethod_, setnamecallmethod_ = exec("getnamecallmethod"), exec("setnamecallmethod")
		return function(self, ...)
			local method = getnamecallmethod_()
			if self == ChainThrow then
				if method == "FireServer" then
					local first, second = ...
					local windup = first == "windup" and (silentAim or autoChain)
					if windup then
						local character = getButcher()
						if character then
							local direction = F.findTarget(character, false, throwContext[coroutine.running()] ~= nil)
							if direction then
								F.aimCharacter(character, direction)
							end
						end
					end
					if throwContext[coroutine.running()] then
						if typeof(first) == "Vector3" then
							if second == nil then
								setnamecallmethod_(method)
								return nil
							end
						end
					end
					local record = pending
					if record then
						if second == record.Request then
							if typeof(first) == "Vector3" then
								if first == record.Original then
									if getButcher() == record.Character then
										if os.clock() - record.At <= 0.5 then
											pending = nil
											if not F.aimCharacter(record.Character, record.Direction) then
												setnamecallmethod_(method)
												return nil
											end
											local packed = table.pack(...)
											packed[1] = record.Direction
											setnamecallmethod_(method)
											return originalNamecall(self, table.unpack(packed, 1, packed.n))
										end
									end
								end
							end
						end
					end
				end
			end
			setnamecallmethod_(method)
			return originalNamecall(self, ...)
		end
	end

	function F.installHooks()
		if hooksInstalled then
			return true
		end
		if type(exec("hookmetamethod")) ~= "function" then
			return false
		end
		if type(exec("getnamecallmethod")) ~= "function" then
			return false
		end
		if type(exec("setnamecallmethod")) ~= "function" then
			return false
		end
		if type(exec("newcclosure")) ~= "function" then
			return false
		end
		local butcherModules = ReplicatedStorage.Modules.Killers:FindFirstChild("Butcher")
		local butcherRemotes = ReplicatedStorage.Remotes.Killers:FindFirstChild("Butcher")
		if butcherModules then
			if butcherRemotes then
				local visuals = require(butcherModules:WaitForChild("Visuals"))
				local projectile = require(butcherModules:WaitForChild("ChainProjectile"))
				local chainWrap = require(butcherModules:WaitForChild("ChainWrap"))
				Visuals = visuals
				Projectile = projectile
				Wrap = chainWrap
				ChainThrow = butcherRemotes:WaitForChild("ChainThrow")
				local original = Visuals.predictThrow
				originalPredict = original
				predictWrapper = wrap(makePredictWrapper())
				namecallHook = exec("newcclosure")(wrap(makeNamecallHook()))
				originalNamecall = exec("hookmetamethod")(game, "__namecall", namecallHook)
				Visuals.predictThrow = predictWrapper
				hooksInstalled = true
				return true
			else
				return false
			end
		else
			return false
		end
	end

	function F.restoreHooks()
		if Visuals then
			if predictWrapper then
				if Visuals.predictThrow == predictWrapper then
					Visuals.predictThrow = originalPredict
				end
			end
		end
		if namecallHook then
			if type(exec("getrawmetatable")) == "function" then
				local ok, current = pcall(function()
					return exec("getrawmetatable")(game).__namecall
				end)
				if ok then
					if current == namecallHook then
						exec("hookmetamethod")(game, "__namecall", originalNamecall)
					end
				end
			end
		end
	end

	-- visuals ----------------------------------------------------------------------------------------------------------------
	function F.hideVisuals()
		if fovCircle then
			fovCircle.Visible = false
		end
		if snapLine then
			snapLine.Visible = false
		end
		if snapFill then
			snapFill.Visible = false
		end
		if snapOutline then
			snapOutline.Visible = false
		end
		for _, icon in pairs(icons) do
			icon.Visible = false
		end
	end
	local hideVisuals = F.hideVisuals

	function F.clearVisuals()
		if renderConnection then
			renderConnection:Disconnect()
			renderConnection = nil
		end
		if fovCircle then
			fovCircle:Remove()
			fovCircle = nil
		end
		if snapLine then
			snapLine:Remove()
			snapLine = nil
		end
		if snapFill then
			snapFill:Remove()
			snapFill = nil
		end
		if snapOutline then
			snapOutline:Remove()
			snapOutline = nil
		end
		if overlayGui then
			overlayGui:Destroy()
			overlayGui = nil
		end
		table.clear(icons)
	end

	-- icons above chained survivors (proto 294) -------------------------------------------------------------------------------
	function F.updateIndicators()
		if not indicator then
			return
		end
		local seen = {}
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local humanoid
			if character then
				humanoid = character:FindFirstChildOfClass("Humanoid")
			end
			local chained = false
			if player ~= LocalPlayer then
				if character and character:IsDescendantOf(workspace) then
					if humanoid and humanoid.Health > 0 then
						chained = character:GetAttribute("Chained") == true or character:GetAttribute("ChainReeling") == true
					end
				end
			end
			if chained then
				local position, size, onScreen = getScreenBox(character)
				if onScreen then
					seen[player] = true
					local icon = icons[player]
					if not icon then
						if not overlayGui then
							overlayGui = Instance.new("ScreenGui")
							overlayGui.Name = "SixSenseChainedOverlay"
							overlayGui.ResetOnSpawn = false
							overlayGui.IgnoreGuiInset = true
							overlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
							overlayGui.DisplayOrder = 999998
							overlayGui.Parent = game:GetService("CoreGui")
						end
						icon = Instance.new("ImageLabel")
						icon.Name = "ChainedIcon_" .. player.Name
						icon.Image = M.IconImage
						icon.Size = UDim2.new(0, ICON_SIZE, 0, ICON_SIZE)
						icon.AnchorPoint = Vector2.new(0.5, 0.5)
						icon.BackgroundTransparency = 1
						icon.ZIndex = 10000
						icon.Parent = overlayGui
						icons[player] = icon
					end
					icon.ImageColor3 = indicatorColor
					icon.Position = UDim2.fromOffset(position.X + size.X * 0.5, position.Y - ICON_RAISE)
					icon.Rotation = os.clock() * 400 % 360
					icon.Visible = true
				end
			end
		end
		for player, icon in pairs(icons) do
			if not seen[player] then
				icon:Destroy()
				icons[player] = nil
			end
		end
	end

	-- every frame: FOV circle, snapline, icons (native 2127) -------------------------------------------------------------------
	function F.renderStep()
		hideVisuals()
		local camera, character = workspace.CurrentCamera, getButcher()
		if character then
			if camera then
				if library.Toggled then
					return
				end
			else
				return
			end
		else
			return
		end
		F.updateIndicators()
		local center = camera.ViewportSize * 0.5
		if drawFov then
			if fovCircle then
				local focal = camera.ViewportSize.Y * 0.5 / math.tan(math.rad(camera.FieldOfView * 0.5))
				fovCircle.Position = center
				fovCircle.Radius = math.min(focal * math.tan(math.rad(math.min(fov, 89.9))), camera.ViewportSize.Magnitude)
				fovCircle.Visible = true
			end
		end
		local target = latestTarget
		if snapline then
			if snapLine then
				if target then
					if target.Character ~= character then
						return
					elseif os.clock() - target.Time > M.TargetMemory then
						return
					end
				else
					return
				end
			else
				return
			end
		else
			return
		end
		local model = target.Target
		local root, origin = model and model:FindFirstChild("HumanoidRootPart"), Projectile.throwOrigin(character)
		if root then
			if origin then
				if not Projectile.canLatch(model) then
					latestTarget = nil
					return
				end
			else
				latestTarget = nil
				return
			end
		else
			latestTarget = nil
			return
		end
		local toPoint, toRoot, limit = target.Point - origin, root.Position - origin, math.min(maxDistance, Projectile.MAX_RANGE)
		local inRange = toPoint.Magnitude <= limit and toRoot.Magnitude <= limit and toPoint.Magnitude > 0.001
		local fromCamera = root.Position - camera.CFrame.Position
		local angle = fromCamera.Magnitude > 0.001 and math.deg(math.acos(math.clamp(camera.CFrame.LookVector:Dot(fromCamera.Unit), -1, 1))) or 0
		if angle > fov then
			latestTarget = nil
			return
		end
		local screenPoint, onScreen = camera:WorldToViewportPoint(root.Position)
		if onScreen then
			local point2 = Vector2.new(screenPoint.X, screenPoint.Y)
			snapLine.From, snapLine.To = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y), point2
			snapFill.Position, snapOutline.Position = point2, point2
			snapLine.Visible, snapFill.Visible, snapOutline.Visible = true, inRange, true
		end
	end

	function F.refreshVisuals()
		F.clearVisuals()
		if not drawFov then
			if not snapline then
				if not indicator then
					return
				end
			end
		end
		if type(Drawing) ~= "table" then
			return
		end
		if type(Drawing.new) ~= "function" then
			return
		end
		if drawFov then
			fovCircle = Drawing.new("Circle")
			fovCircle.Thickness = 1
			fovCircle.NumSides = 64
			fovCircle.Filled = false
			fovCircle.Color = Color3.new(1, 1, 1)
			fovCircle.Transparency = 1
			fovCircle.Visible = false
		end
		if snapline then
			snapLine = Drawing.new("Line")
			snapLine.Thickness = 1.5
			snapLine.Transparency = 0.7
			snapLine.Color = lineColor
			snapLine.Visible = false
			snapFill = Drawing.new("Circle")
			snapFill.Color = fillColor
			snapFill.Thickness = 0
			snapFill.Filled = true
			snapFill.Radius = 5
			snapFill.Visible = false
			snapOutline = Drawing.new("Circle")
			snapOutline.Color = outlineColor
			snapOutline.Thickness = 1.5
			snapOutline.Filled = false
			snapOutline.Radius = 7
			snapOutline.Visible = false
		end
		renderConnection = RunService.RenderStepped:Connect(wrap(F.renderStep))
	end

	-- heartbeat step: target cache + Auto Chain (native 4962) ----------------------------------------------------------------------
	local function step(dt)
		stepAccumulator += dt
		if stepAccumulator < M.StepInterval then
			return
		end
		stepAccumulator = 0
		F.trackVelocities()
		local character = getButcher()
		if not character then
			restoreRotation()
			if thrower then
				generation += 1
			end
			pending, latestTarget, thrower = nil, nil, nil
			table.clear(velocities)
			hideVisuals()
			return
		end
		if library.Toggled then
			latestTarget = nil
			return
		end
		local _, target, point = F.findTarget(character, true, false)
		latestTarget = target and { Character = character, Target = target, Point = point, Time = os.clock() } or nil
		if autoChain then
			if F.findTarget(character, false, true) then
				if F.canThrow(character) then
					if busy then
						return
					elseif os.clock() - lastThrow < M.ThrowCooldown then
						return
					end
				else
					return
				end
			else
				return
			end
		else
			return
		end
		if (if thrower then thrower.Character ~= character else not thrower) or thrower.Script.Parent ~= character then
			if os.clock() < nextScan then
				return
			end
			nextScan = os.clock() + M.ScanInterval
			thrower = F.findThrow(character)
		end
		if not thrower then
			return
		end
		local current, throwGeneration = thrower, generation
		busy, lastThrow = true, os.clock()
		task.spawn(wrap(function()
			local thread = coroutine.running()
			throwContext[thread] = { Character = character, Generation = throwGeneration }
			local ok, err = pcall(function()
				if throwGeneration == generation then
					if F.canThrow(character) then
						if current.Script.Parent == character then
							current.Throw()
						end
					end
				end
			end)
			throwContext[thread] = nil
			busy = false
			if not ok then
				warn("[Auto Chain] " .. tostring(err))
			end
			if unloaded then
				F.restoreHooks()
			end
		end))
	end

	-- (re)start or stop the heartbeat step according to the toggles (proto 296) ------------------------------------------------------
	function F.refresh()
		if heartbeatConnection then
			heartbeatConnection:Disconnect()
			heartbeatConnection = nil
		end
		latestTarget = nil
		table.clear(velocities)
		hideVisuals()
		if not silentAim then
			if not autoChain then
				if not snapline then
					return
				end
			end
		end
		local ok, installed = pcall(F.installHooks)
		if ok then
			if installed then
				stepAccumulator = 0
				heartbeatConnection = RunService.Heartbeat:Connect(wrap(step))
				return
			end
		end
		silentAim = false
		autoChain = false
		library:Notify("chain aim is unavailable in this session.", 3)
		task.defer(function()
			if library.Unloaded then
				return
			end
			toggles.ButcherChainSilentAim:SetValue(false)
			if toggles.ButcherAutoChain then
				toggles.ButcherAutoChain:SetValue(false)
			end
		end)
	end

	-- switch everything off (proto 297) ---------------------------------------------------------------------------------------------
	function F.disable()
		silentAim = false
		autoChain = false
		drawFov = false
		snapline = false
		generation += 1
		restoreRotation()
		if heartbeatConnection then
			heartbeatConnection:Disconnect()
			heartbeatConnection = nil
			thrower = nil
			latestTarget = nil
			table.clear(velocities)
			F.clearVisuals()
			return
		else
			thrower = nil
			latestTarget = nil
			table.clear(velocities)
			F.clearVisuals()
			return
		end
	end

	-- setters used by the controls (protos 298-309) ------------------------------------------------------------------------------------
	function F.setAutoChain(value)
		autoChain = value
		generation += 1
		F.refresh()
	end

	function F.setSilentAim(value)
		silentAim = value
		local fovControl = controls.ButcherChainFOV
		if fovControl then
			controls.ButcherChainFOV:SetVisible(value)
			F.refresh()
			return
		else
			F.refresh()
			return
		end
	end

	function F.setFOV(value)
		fov = value
		latestTarget = nil
		hideVisuals()
	end

	function F.setDrawFOV(value)
		drawFov = value
		F.refreshVisuals()
	end

	function F.setSnapline(value)
		snapline = value
		F.refreshVisuals()
		F.refresh()
	end

	function F.setLineColor(value)
		lineColor = value
		if snapLine then
			snapLine.Color = value
		end
	end

	function F.setFillColor(value)
		fillColor = value
		if snapFill then
			snapFill.Color = value
		end
	end

	function F.setOutlineColor(value)
		outlineColor = value
		if snapOutline then
			snapOutline.Color = value
		end
	end

	function F.setIndicator(value)
		indicator = value
		F.refreshVisuals()
	end

	function F.setIndicatorColor(value)
		indicatorColor = value
		for _, icon in pairs(icons) do
			icon.ImageColor3 = value
		end
	end

	function F.setPriority(value)
		if value ~= "Nearest" then
			if value ~= "Farthest" then
				return
			end
		end
		priority = value
		latestTarget = nil
		hideVisuals()
	end

	function F.setMaxDistance(value)
		maxDistance = math.clamp(value, 1, MAX_RANGE)
		latestTarget = nil
		hideVisuals()
	end

	-- the local character is being removed (proto 310) ------------------------------------------------------------------------------------
	function F.onCharacterRemoving()
		restoreRotation()
		pending = nil
		latestTarget = nil
		thrower = nil
		generation += 1
		table.clear(velocities)
		hideVisuals()
	end

	-- the script is being unloaded (proto 312) ----------------------------------------------------------------------------------------------
	function F.unload()
		unloaded = true
		F.disable()
		pending = nil
		if busy then
			return
		end
		F.restoreHooks()
	end

	F.refreshVisuals()
	library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving))
	library:OnUnload(F.unload)
	return F
end

return M

end

Modules.AutoCrouchAbysswalker = function()
-- Auto Crouch Abysswalker (rebuilt from SixSense v13)
--   proto 225 (control + wiring), 492 (toggle callback), 491 (stop), 493 (character removing), 494 (unload), 490 (slash registrar),
--   102960 (track stopped), 105635 (turn the toggle off); natives 7376 (main tick), 6645 (slash finder), 8046 (context),
--   15409 (is this the game's survivor controller), 476 (controller lookup through the mobile crouch button), 11659 (stand back up)
--
-- One control: "Auto Crouch Abysswalker" (toggle, flag AutoCrouchDodge, default off),
--   tooltip "automatically crouch against nearby abysswalker slashes."
--
-- What it does:
--   * hooks the AnimationPlayed signal of every killer's Animator (refreshed every 0.05 s) and also looks at the tracks already playing
--     on killers within 25 studs of you. It only cares about animation id 100014992013740 (the slash).
--   * while such a slash track is playing and you are a healthy, grounded survivor that is not busy, it crouches you through the
--     game's own survivor controller (the object with _setCrouching), drops sprint for the duration and tells the server (Runevent).
--   * the moment the slash track stops (or no slash is around any more) it stands you back up and gives the sprint back.
--   * it never fights you: if you hold the crouch key yourself, are already crouching, or hold ctrl in the controller, it does nothing.
--
-- It needs executor functions: getgc (preferred) or getconnections + debug.getupvalues. Without them the toggle turns itself off with
-- "Auto Crouch Abysswalker is unavailable in this session."
--
-- Unconfirmed (nothing in a real game was run):
--   * the original health limit is "Health <= 50", or "<= 59" when a host flag it passes in is set; i could not find out what the flag
--     is. D.raisedHealthLimit (default false) is that flag.
--   * the capture only ever ran the paths above, so a path that never ran while capturing (a different slash animation, a second
--     killer type) is not in here.
--
-- D (dependencies):
--   Players, LocalPlayer, RunService, UserInputService, ReplicatedStorage
--   library      table with .Unloaded and .Toggled (the menu is open)
--   getRole()    "Survivor" / "Killer" / ...
--   isKiller(plr)
--   keybinds     (optional) KeybindsConfig module with isDown("crouch"); found in ReplicatedStorage when absent
--   notify(text, seconds), setToggle(flag, bool)   (optional)
--   raisedHealthLimit (optional boolean), GuiService (optional)
--
-- F.setEnabled(bool), F.characterRemoving(), F.unload()

local M = {}

M.Control = {
	Flag = "AutoCrouchDodge",
	Text = "Auto Crouch Abysswalker",
	Default = false,
	Tooltip = "automatically crouch against nearby abysswalker slashes.",
}
M.SlashAnimationId = "100014992013740"
M.ScanRange = 25 -- studs, killers closer than this have their playing tracks looked at
M.FinderInterval = 0.05 -- seconds between refreshes of the killer hooks
M.ControllerRescan = 0.5 -- seconds between searches for the game's controller
M.HealthLimit, M.RaisedHealthLimit = 50, 59
M.BlockingAttributes = { "Knocked", "IsKnocked", "IsHooked", "IsCarried", "Rooted", "Trapped", "Chained", "ChainReeling" }
M.UnavailableText = "Auto Crouch Abysswalker is unavailable in this session."

function M.new(D)
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local RunService = D.RunService
	local library = D.library or {}
	local F = {}

	local enabled = false
	local heartbeat -- connection of the per-frame tick
	local animatorConnections = {} -- Animator -> AnimationPlayed connection
	local tracked = {} -- killer character -> { Track, Applied, Stopped }
	local cachedController, nextControllerScan = nil, 0
	local nextFinderScan = 0
	local appliedController, savedShift = nil, nil
	local tick -- forward declaration

	local function notify(text, seconds)
		if D.notify then D.notify(text, seconds) end
	end

	local function keybindsModule()
		if D.keybinds then return D.keybinds end
		local ok, module = pcall(function()
			local modules = D.ReplicatedStorage:FindFirstChild("Modules")
			local survivors = modules and modules:FindFirstChild("Survivors")
			local config = survivors and survivors:FindFirstChild("KeybindsConfig")
			return config and require(config)
		end)
		if ok and module then
			D.keybinds = module
			return module
		end
		return nil
	end

	local function crouchHeldByPlayer()
		local keybinds = keybindsModule()
		if keybinds and type(keybinds.isDown) == "function" then
			local ok, down = pcall(keybinds.isDown, "crouch")
			return ok and down == true
		end
		return false
	end

	-- native 8046: character, root, humanoid when crouching is allowed right now
	local function context()
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if library.Unloaded or library.Toggled then return nil end
		if D.UserInputService:GetFocusedTextBox() then return nil end
		local guiService = D.GuiService or game:GetService("GuiService")
		if guiService.MenuIsOpen then return nil end
		if D.getRole() ~= "Survivor" then return nil end
		if not root or not humanoid then return nil end
		if humanoid.Health <= (D.raisedHealthLimit and M.RaisedHealthLimit or M.HealthLimit) then return nil end
		for _, name in ipairs(M.BlockingAttributes) do
			if character:GetAttribute(name) then return nil end
		end
		return character, root, humanoid
	end

	-- native 15409: is `candidate` the game's survivor controller for this character?
	local function isController(candidate, character, humanoid)
		if type(candidate) ~= "table" then return false end
		if rawget(candidate, "character") ~= character then return false end
		if rawget(candidate, "humanoid") ~= humanoid then return false end
		if type(candidate._setCrouching) ~= "function" or type(candidate._checkConditions) ~= "function"
			or type(candidate._getActiveAction) ~= "function" or type(candidate._isGrounded) ~= "function"
			or type(candidate._syncSprint) ~= "function" then
			return false
		end
		local source, mother = candidate.animationSource, candidate.motherscript
		local sourceOk
		if not source then
			sourceOk = true
		elseif not source.Parent then
			sourceOk = false
		elseif source:IsA("ModuleScript") then
			sourceOk = true
		elseif source.Parent == character then
			sourceOk = (not source:IsA("LocalScript")) or source.Enabled ~= false
		else
			sourceOk = false
		end
		if not sourceOk then return false end
		if mother then
			return mother == character:FindFirstChild("CheckInterractable")
		end
		return true
	end

	-- native 476: look through the click handlers of the mobile crouch button for the controller
	local function controllerFromMobileButton(character, humanoid)
		if type(getconnections) ~= "function" then return nil end
		if not (debug and type(debug.getupvalues) == "function") then return nil end
		local gui = LocalPlayer:FindFirstChild("PlayerGui")
		local mobile = gui and gui:FindFirstChild("Survivor-mob")
		local controls = mobile and mobile:FindFirstChild("Controls")
		local button = controls and controls:FindFirstChild("crouch")
		if not button then return nil end
		local ok, connections = pcall(getconnections, button.MouseButton1Click)
		if not ok then return nil end
		for _, connection in ipairs(connections) do
			local handler = connection.Function
			if type(handler) == "function" then
				local okUp, upvalues = pcall(debug.getupvalues, handler)
				if okUp then
					for _, value in pairs(upvalues) do
						if isController(value, character, humanoid) then return value end
					end
				end
			end
		end
		return nil
	end

	-- native 11659: stand back up and give the sprint back
	local function reset()
		local controller, shiftWasHeld = appliedController, savedShift
		appliedController, savedShift = nil, nil
		if not controller then return end
		if controller.character ~= LocalPlayer.Character then return end
		if not controller.character.Parent or not controller.humanoid.Parent then return end
		if crouchHeldByPlayer() then return end
		if controller.isCtrlHeld then controller:_setCrouching(false) end
		if shiftWasHeld and not controller.isShiftHeld and not controller.isKnocked and controller.humanoid.Health > 50 then
			controller.isShiftHeld = true
			controller:_syncSprint()
			if controller.runevent then controller.runevent:FireServer(controller.character, true) end
		end
		controller.resumeSprintAfterCrouch = false
		controller:_checkConditions()
	end

	-- proto 490: remember a playing slash of a killer within 25 studs
	local function register(killerCharacter, track)
		local character, root = context()
		if not killerCharacter or not character then return end
		local killerRoot = killerCharacter:FindFirstChild("HumanoidRootPart")
		local killerHumanoid = killerCharacter:FindFirstChildOfClass("Humanoid")
		if not killerRoot or not killerHumanoid or killerHumanoid.Health <= 0 then return end
		if not track.Animation then return end
		local id = tostring(track.Animation.AnimationId):match("%d+")
		if not track.IsPlaying or id ~= M.SlashAnimationId then return end
		if (killerRoot.Position - root.Position).Magnitude > M.ScanRange then return end
		local existing = tracked[killerCharacter]
		if existing then
			if existing.Track.IsPlaying then return end
			existing.Stopped:Disconnect()
		end
		local record = { Track = track, Applied = false }
		tracked[killerCharacter] = record
		-- proto 102960: the record goes away when its track stops
		record.Stopped = track.Stopped:Connect(function()
			if tracked[killerCharacter] == record then tracked[killerCharacter] = nil end
			record.Stopped:Disconnect()
		end)
	end

	-- native 6645: keep killer hooks fresh and return the slash record to act on
	local function findSlash(myRoot, now)
		if now >= nextFinderScan then
			nextFinderScan = now + M.FinderInterval
			for animator, connection in pairs(animatorConnections) do
				if not animator:IsDescendantOf(workspace) then
					connection:Disconnect()
					animatorConnections[animator] = nil
				end
			end
			for killerCharacter, record in pairs(tracked) do
				if not killerCharacter.Parent or not record.Track.IsPlaying then
					record.Stopped:Disconnect()
					tracked[killerCharacter] = nil
				end
			end
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= LocalPlayer and D.isKiller(player) then
					local killerCharacter = player.Character
					local killerRoot = killerCharacter and killerCharacter:FindFirstChild("HumanoidRootPart")
					local humanoid = killerCharacter and killerCharacter:FindFirstChildOfClass("Humanoid")
					local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
					if animator then
						if not animatorConnections[animator] then
							animatorConnections[animator] = animator.AnimationPlayed:Connect(function(track)
								local ok, err = pcall(function()
									if enabled and D.isKiller(player) then
										register(killerCharacter, track)
										tick()
									end
								end)
								if not ok then warn("[AutoCrouchAbysswalker] " .. tostring(err)) end
							end)
						end
						if killerRoot and humanoid.Health > 0 and (killerRoot.Position - myRoot.Position).Magnitude <= M.ScanRange then
							for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
								register(killerCharacter, track)
							end
						end
					end
				end
			end
		end
		local lastApplied
		for killerCharacter, record in pairs(tracked) do
			if killerCharacter.Parent and record.Track.IsPlaying then
				if not record.Applied then return record end
				lastApplied = record
			else
				record.Stopped:Disconnect()
				tracked[killerCharacter] = nil
			end
		end
		return lastApplied
	end

	-- native 7376: the per-frame tick
	function tick()
		local character, root, humanoid = context()
		if not character then
			reset()
			return
		end
		if appliedController and appliedController.character ~= character then reset() end
		local now = os.clock()
		local record = findSlash(root, now)
		if not record then
			reset()
			return
		end
		if cachedController and not isController(cachedController, character, humanoid) then
			reset()
			cachedController, nextControllerScan = nil, 0
		end
		if not cachedController and now >= nextControllerScan then
			nextControllerScan = now + M.ControllerRescan
			cachedController = controllerFromMobileButton(character, humanoid)
			if not cachedController and type(getgc) == "function" then
				for _, object in ipairs(getgc(true)) do
					local ok, found = pcall(isController, object, character, humanoid)
					if ok and found then
						cachedController = object
						break
					end
				end
			end
		end
		local controller = cachedController
		if not controller then return end
		if controller.isKnocked then
			reset()
			return
		elseif controller:_getActiveAction() then
			reset()
			return
		elseif not controller:_isGrounded() then
			reset()
			return
		end
		if appliedController then return end
		if record.Applied then return end
		if controller.isCtrlHeld then
			return
		elseif character:GetAttribute("Crouching") then
			return
		elseif crouchHeldByPlayer() then
			return
		end
		appliedController, savedShift = controller, controller.isShiftHeld == true
		if savedShift then
			controller.isShiftHeld = false
			controller:_syncSprint()
			if controller.runevent then controller.runevent:FireServer(character, false) end
		end
		record.Applied = true
		controller:_setCrouching(true)
		controller:_checkConditions()
	end

	-- proto 491
	local function stop()
		if heartbeat then
			heartbeat:Disconnect()
			heartbeat = nil
		end
		for _, connection in pairs(animatorConnections) do connection:Disconnect() end
		table.clear(animatorConnections)
		reset()
		cachedController, nextControllerScan, nextFinderScan = nil, 0, 0
		for _, record in pairs(tracked) do record.Stopped:Disconnect() end
		table.clear(tracked)
	end

	-- proto 492
	function F.setEnabled(value)
		stop()
		enabled = value and true or false
		if D.settings then D.settings.AutoCrouchDodgeEnabled = enabled end
		if not enabled then return end
		local hasGc = type(getgc) == "function"
		local hasConnections = type(getconnections) == "function" and debug and type(debug.getupvalues) == "function"
		if hasGc or hasConnections then
			heartbeat = RunService.Heartbeat:Connect(function()
				local ok, err = pcall(tick)
				if not ok then warn("[AutoCrouchAbysswalker] " .. tostring(err)) end
			end)
			return
		end
		notify(M.UnavailableText, 3)
		task.defer(function()
			enabled = false
			if D.settings then D.settings.AutoCrouchDodgeEnabled = false end
			if D.setToggle then D.setToggle(M.Control.Flag, false) end
		end)
	end

	-- proto 493: my character is going away
	function F.characterRemoving()
		reset()
		cachedController, nextControllerScan, nextFinderScan = nil, 0, 0
		for _, record in pairs(tracked) do record.Stopped:Disconnect() end
		table.clear(tracked)
	end

	-- proto 494
	function F.unload()
		enabled = false
		if D.settings then D.settings.AutoCrouchDodgeEnabled = false end
		stop()
	end

	F._tick = tick
	F._isCrouching = function() return appliedController ~= nil end
	return F
end

-- standalone use:
--   local Crouch = loadstring(readfile("AutoCrouchAbysswalker.luau"))()
--   local tools = Crouch.start({ enabled = true })
--   tools.stop()
-- options: enabled, library, notify, onDisabled(flag), raisedHealthLimit
function M.start(options)
	options = options or {}
	local Players = game:GetService("Players")
	local localPlayer = Players.LocalPlayer
	local library = options.library or {}
	local function teamIsKiller(player)
		local team = player.Team
		return team ~= nil and string.find(string.lower(team.Name), "killer", 1, true) ~= nil
	end
	local D = {
		Players = Players,
		LocalPlayer = localPlayer,
		RunService = game:GetService("RunService"),
		UserInputService = game:GetService("UserInputService"),
		ReplicatedStorage = game:GetService("ReplicatedStorage"),
		library = library,
		getRole = function()
			local team = localPlayer.Team
			if team and string.lower(team.Name) == "survivors" then return "Survivor" end
			return teamIsKiller(localPlayer) and "Killer" or "Spectator"
		end,
		isKiller = teamIsKiller,
		raisedHealthLimit = options.raisedHealthLimit,
		notify = options.notify or function(text) warn("[AutoCrouchAbysswalker] " .. tostring(text)) end,
		setToggle = function(flag) if options.onDisabled then options.onDisabled(flag) end end,
	}
	local tools = M.new(D)
	local removing = localPlayer.CharacterRemoving:Connect(tools.characterRemoving)
	function tools.stop()
		removing:Disconnect()
		tools.unload()
	end
	tools.setEnabled(options.enabled ~= false)
	return tools
end

return M

end

Modules.RiotShieldSuite = function()
-- RiotShieldSuite.luau  (rebuilt from SixSense v13, one file)
-- Auto Trigger, Trigger Distance, Visible Check and Auto Aim Rush for the Riot Shield.
-- The validator / premium gate was not touched.
--
-- Standalone use:
--   local Shield = loadstring(readfile("RiotShieldSuite.luau"))()
--   local tools = Shield.start({ autoTrigger = true, aimRush = true, visibleCheck = true, triggerDistance = 50 })
--   tools.setTriggerDistance(70); tools.setAimRush(false); tools.stop()
-- Inside a loader: Shield.new(D) with D from your own service table (see M.new below).

-- Riot Shield tools (rebuilt from SixSense v13)
--   proto 528 (enable / Heartbeat), 523 (obstacle filters), 524 (nearest killer), 525 / 526 (rush steering start / stop),
--   527 (reset), 529-533 (control callbacks); natives 2082 (main tick), 2325 (controller finder), 8974 (ready check),
--   368 (clear-path check), 8207 (rush steering step), 8985 (0.03 s throttle)
--
-- Four controls, all in the original's "Riot Shield" card (description: "rush trigger, aim and collision safety"):
--   Auto Trigger       (flag AutoRiotShield)          start the shield rush for you when a killer passes the checks
--   Trigger Distance   (flag AutoRiotShieldDistance)  5-100 studs, default 50
--   Visible Check      (flag RiotShieldVisibleCheck)  default on: only trigger on a clear, level, roughly-faced target
--   Auto Aim Rush      (flag RiotShieldAutoAim)       steer manual or automatic rushes toward the nearest killer,
--                                                     around obstacles when a clear turn exists
--
-- How it works (as read from the original; the game's own RiotShieldClient was used to check the details):
--   * every 0.03 s one tick runs while Auto Trigger or Auto Aim Rush is on.
--   * Auto Aim Rush: while you are a survivor with a "Riot Shield", your root has the game's "RushVelocity" and no
--     steering is running, steering starts toward the nearest alive killer (tag "Killer"). Every render step it
--     takes the flat direction to that killer, checks that a box-shaped path of about speed*0.25+3 studs is free of
--     walls and drops (trying 15..90 degrees left/right if not), then overwrites the horizontal-direction upvalue of
--     the game's own "Rush" render function (found through getgc + upvalues) and calls Humanoid:Move with it.
--   * Auto Trigger: if you are ready (survivor, alive, shield held, health at least half, not busy / carried /
--     hooked / vaulting etc.), the nearest valid killer within Trigger Distance is chosen. With Visible Check on, the
--     killer must be within 4 studs vertically, roughly in front of you (or Auto Aim Rush is on) and the path to them
--     must be clear. Then a fake "item" key press is passed to the game's own input handler (found via getgc) and, if
--     the shield starts aiming, steering follows. After a trigger there is a 1.5 s cooldown.
--   * if the game's controller cannot be found or the call errors, the toggle turns itself off with a notice.
--
-- Needs executor functions: getgc, islclosure, debug.info, getupvalues (or debug.getupvalues), setupvalue (or
-- debug.setupvalue). Without them the toggles turn off with "riot shield: native controller access unavailable."
--
-- Not confirmed in a real game. Differences / guesses:
--   * the two overlap / ray parameter objects were created outside the part I could read; they are rebuilt here with
--     FilterType Exclude, RespectCanCollide on, and the same filter list and collision group as the original sets.
--   * the render priority for the steering step is Enum.RenderPriority.Character (the game's "Rush" step is +1).
--
-- M.new(D) -> F
--   D.Players, D.LocalPlayer, D.RunService, D.ReplicatedStorage, D.UserInputService, D.CollectionService
--   D.library (optional: .Unloaded), D.notify(text, seconds) (optional), D.setToggle(flag, bool) (optional)
-- F.setAutoTrigger(bool), F.setAimRush(bool), F.setVisibleCheck(bool), F.setTriggerDistance(number), F.unload()

local M = {}

M.TickInterval = 0.03
M.Cooldown = 1.5
M.DefaultTriggerDistance = 50
M.DefaultVisibleCheck = true
M.SteerName = "SixSenseRiotShieldSafety"
M.BlockedCharacterAttributes = { "Trapped", "IsCarried", "IsHooked", "Chained", "Knocked", "IsStunned" }
M.BlockedInteractAttributes = { "isVaulting", "isSliding", "isDroppingPallet", "isRepairing", "isHealing", "isUnhooking" }

function M.new(D)
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local RunService = D.RunService
	local ReplicatedStorage = D.ReplicatedStorage
	local UserInputService = D.UserInputService
	local CollectionService = D.CollectionService
	local library = D.library or {}

	local F = {}
	local autoTrigger, aimRush = false, false
	local visibleCheck = M.DefaultVisibleCheck
	local triggerDistance = M.DefaultTriggerDistance
	local heartbeat -- connection
	local tickAccumulator = 0
	local nextTrigger = 0 -- os.clock() before which no new trigger starts
	local steer = nil -- { Character, Root, Target, Seen, ScanAt, Render, DirectionKey }
	local steerStarted = 0

	-- controller cache (native 2325)
	local cachedCharacter, controller, nextScan, clientScript, keybinds = nil, nil, 0, nil, nil

	-- obstacle filters (proto 523)
	local boxSize, lastRoot = nil, nil
	local overlapParams = OverlapParams.new()
	local rayParams = RaycastParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.RespectCanCollide = true
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true
	rayParams.IgnoreWater = true

	local function notify(text, seconds)
		if D.notify then D.notify(text, seconds) end
	end

	local function setToggle(flag, value)
		if D.setToggle then D.setToggle(flag, value) end
	end

	local function getUpvalues()
		return getupvalues or (debug and debug.getupvalues)
	end

	local function setUpvalue()
		return setupvalue or (debug and debug.setupvalue)
	end

	local function hasExecutorSupport()
		return type(getgc) == "function" and type(islclosure) == "function" and type(debug) == "table"
			and type(debug.info) == "function" and type(getUpvalues()) == "function" and type(setUpvalue()) == "function"
	end

	-- proto 523
	local function refreshFilters(character, root)
		local filter = {}
		if workspace.CurrentCamera then filter[#filter + 1] = workspace.CurrentCamera end
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character and player.Character ~= character then filter[#filter + 1] = player.Character end
		end
		overlapParams.FilterDescendantsInstances = filter
		rayParams.FilterDescendantsInstances = filter
		overlapParams.CollisionGroup = root.CollisionGroup
		rayParams.CollisionGroup = root.CollisionGroup
		if lastRoot ~= root then
			lastRoot = root
			boxSize = Vector3.new(math.max(root.Size.X + 1, 3.2), 3.8, math.max(root.Size.Z + 1, 3.2))
		end
	end

	-- native 368: is a path of `distance` studs in the flat direction `direction` (default: where root looks) free?
	local function clearPath(_, root, distance, direction)
		local look = direction or root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then return false end
		flat = flat.Unit
		local origin = root.Position + Vector3.new(0, 0.1, 0)
		local offset = flat * distance
		boxSize = boxSize or Vector3.new(3.2, 3.8, 3.2)
		if #workspace:GetPartBoundsInBox(CFrame.new(origin + offset), boxSize, overlapParams) > 0 then return false end
		if workspace:Blockcast(CFrame.new(origin), boxSize, offset, rayParams) then return false end
		for step = 0, distance, 2 do
			local hit = workspace:Raycast(root.Position + flat * step + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), rayParams)
			if not hit or hit.Normal.Y < 0.65 then return false end
		end
		local landing = workspace:Raycast(root.Position + offset + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), rayParams)
		return landing ~= nil and landing.Normal.Y >= 0.65
	end

	-- proto 524: character of the nearest alive killer to `root`
	local function nearestKiller(root)
		local best, bestDistance = nil, math.huge
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player ~= LocalPlayer and player.Character
			local killerRoot = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if killerRoot and humanoid and humanoid.Health > 0 and CollectionService:HasTag(character, "Killer") then
				local distance = (killerRoot.Position - root.Position).Magnitude
				if distance < bestDistance then best, bestDistance = character, distance end
			end
		end
		return best
	end

	-- native 8974: returns character, root when a rush could be started right now
	local function readyCharacter()
		local character, team = LocalPlayer.Character, LocalPlayer.Team
		if library.Unloaded or not character or not character:IsDescendantOf(workspace) or not team then return nil end
		if string.lower(team.Name) ~= "survivors" or not workspace:FindFirstChild("Map") then return nil end
		if LocalPlayer:GetAttribute("IsDead") or character:GetAttribute("RoundScriptsActive") == false
			or not CollectionService:HasTag(character, "PlayingRound") then
			return nil
		end
		local shield = character:FindFirstChild("Riot Shield")
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not shield or not (shield:IsA("Model") or shield:IsA("Tool")) or not root or not humanoid or humanoid.Health <= 0 then return nil end
		if humanoid.Health < humanoid.MaxHealth * 0.5 or root.Anchored then return nil end
		if CollectionService:HasTag(character, "Silenced") or CollectionService:HasTag(root, "doing action") then return nil end
		if character:GetAttribute("ItemStowed") or (character:GetAttribute("ActionState") or "") ~= "" or character:GetAttribute("Aiming") then return nil end
		if root:FindFirstChild("RushVelocity") then return nil end
		for _, name in ipairs(M.BlockedCharacterAttributes) do
			if character:GetAttribute(name) then return nil end
		end
		local interact = character:FindFirstChild("CheckInterractable")
		if interact then
			for _, name in ipairs(M.BlockedInteractAttributes) do
				if interact:GetAttribute(name) then return nil end
			end
		end
		if UserInputService:GetFocusedTextBox() then return nil end
		return character, root
	end

	-- native 2325: find the game's 2-parameter input handler inside RiotShieldClient (through getgc + upvalues)
	local function controllerReady(character)
		if cachedCharacter == character and controller then return true end
		if os.clock() < nextScan then return false end
		nextScan, controller, cachedCharacter = os.clock() + 1, nil, nil
		local modules = ReplicatedStorage:FindFirstChild("Modules")
		local items = modules and modules:FindFirstChild("Items")
		local riot = items and items:FindFirstChild("RiotShield")
		clientScript = riot and riot:FindFirstChild("RiotShieldClient")
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local remoteItems = remotes and remotes:FindFirstChild("Items")
		local shieldRemotes = remoteItems and remoteItems:FindFirstChild("Riot Shield")
		local rush = shieldRemotes and shieldRemotes:FindFirstChild("Rush")
		local shield = character:FindFirstChild("Riot Shield")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not (clientScript and rush and shield and root) then return false end
		local upvalues = getUpvalues()
		local source = clientScript:GetFullName()
		local okGc, objects = pcall(getgc)
		if not okGc then return false end
		local anchor
		for _, object in ipairs(objects) do
			if type(object) == "function" and islclosure(object) and debug.info(object, "s") == source then
				local ok, values = pcall(upvalues, object)
				if ok then
					local hasCharacter, hasShield, hasRush = false, false, false
					for _, value in pairs(values) do
						if value == character then hasCharacter = true
						elseif value == shield then hasShield = true
						elseif value == rush then hasRush = true end
					end
					if hasCharacter and hasShield and hasRush then anchor = object end
				end
			end
		end
		if anchor then
			for _, object in ipairs(objects) do
				if type(object) == "function" and islclosure(object) and debug.info(object, "s") == source
					and select(1, debug.info(object, "a")) == 2 then
					local ok, values = pcall(upvalues, object)
					if ok then
						for _, value in pairs(values) do
							if value == anchor then controller = object break end
						end
					end
					if controller then break end
				end
			end
		end
		local survivors = modules and modules:FindFirstChild("Survivors")
		local keybindModule = survivors and survivors:FindFirstChild("KeybindsConfig")
		if keybindModule then
			local ok, loaded = pcall(require, keybindModule)
			if ok then keybinds = loaded end
		end
		if controller and keybinds then
			cachedCharacter = character
			return true
		end
		return false
	end

	local function stopSteer()
		pcall(function() RunService:UnbindFromRenderStep(M.SteerName) end)
		steer = nil
	end

	-- native 8207: one steering step while a rush is running
	local function steerStep(dt)
		local state = steer
		if not state then return end
		if library.Unloaded or LocalPlayer.Character ~= state.Character or not state.Root.Parent then
			stopSteer()
			return
		end
		local rushVelocity = state.Root:FindFirstChild("RushVelocity")
		if rushVelocity then state.Seen = true end
		if state.Seen and not rushVelocity then
			stopSteer()
			return
		end
		if not state.Seen and os.clock() - steerStarted > 1.5 then
			stopSteer()
			return
		end
		if aimRush and not state.Target then state.Target = nearestKiller(state.Root) end
		local targetRoot = aimRush and state.Target and state.Target:FindFirstChild("HumanoidRootPart")
		local targetHumanoid = aimRush and state.Target and state.Target:FindFirstChildOfClass("Humanoid")
		if aimRush and ((targetRoot and not targetHumanoid) or (not targetRoot) or targetHumanoid.Health <= 0) then
			state.Target = nearestKiller(state.Root)
			targetRoot = state.Target and state.Target:FindFirstChild("HumanoidRootPart")
		end
		local toward = targetRoot and (targetRoot.Position - state.Root.Position) or state.Root.CFrame.LookVector
		local flat = Vector3.new(toward.X, 0, toward.Z)
		if flat.Magnitude < 0.1 then return end
		local direction = flat.Unit
		local distance = math.max(6, state.Root.AssemblyLinearVelocity.Magnitude * (math.min(dt, 0.2) + 0.25) + 3)
		refreshFilters(state.Character, state.Root)
		if not clearPath(state.Character, state.Root, distance, direction) then
			local bestDot, bestDirection = -math.huge, nil
			for angle = 15, 90, 15 do
				for sign = -1, 1, 2 do
					local candidate = CFrame.Angles(0, math.rad(angle * sign), 0):VectorToWorldSpace(direction)
					if clearPath(state.Character, state.Root, distance, candidate) then
						local dot = candidate:Dot(direction)
						if dot > bestDot then bestDot, bestDirection = dot, candidate end
					end
				end
				if bestDirection then break end
			end
			if not bestDirection then return end
			direction = bestDirection
		end
		if rushVelocity and aimRush and targetRoot then
			if not state.Render and os.clock() >= (state.ScanAt or 0) then
				state.ScanAt = os.clock() + 0.2
				do
					local upvalues = getUpvalues()
					local source = clientScript and clientScript:GetFullName()
					for _, object in ipairs(getgc()) do
						if type(object) == "function" and islclosure(object) and debug.info(object, "s") == source then
							local ok, values = pcall(upvalues, object)
							if ok then
								local hasRoot, hasRush, directionKey = false, false, nil
								for key, value in pairs(values) do
									if value == state.Root then hasRoot = true
									elseif value == rushVelocity then hasRush = true
									elseif typeof(value) == "Vector3" and math.abs(value.Y) < 0.01 and math.abs(value.Magnitude - 1) < 0.01 then
										directionKey = key
									end
								end
								if hasRoot and hasRush and directionKey then
									state.Render, state.DirectionKey = object, directionKey
									break
								end
							end
						end
					end
				end
			end
			if not state.Render then return end
			local ok = pcall(setUpvalue(), state.Render, state.DirectionKey, direction)
			if not ok then
				stopSteer()
				return
			end
			local humanoid = state.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then humanoid:Move(direction, false) end
		end
	end

	-- proto 526
	local function startSteer(character, root, target)
		steer = { Character = character, Root = root, Target = target, Seen = false, ScanAt = 0 }
		steerStarted = os.clock()
		RunService:BindToRenderStep(M.SteerName, Enum.RenderPriority.Character.Value, steerStep)
	end

	-- the fake "item" key press passed to the game's input handler
	local function fakeItemInput()
		local raw = keybinds and keybinds.getRaw and keybinds.getRaw("item")
		if raw == "MouseButton1" or raw == "MouseButton2" or raw == "MouseButton3" then
			return { UserInputType = Enum.UserInputType[raw], KeyCode = Enum.KeyCode.Unknown }
		end
		local ok, keyCode = pcall(function() return Enum.KeyCode[raw] end)
		if ok and keyCode then return { UserInputType = Enum.UserInputType.Keyboard, KeyCode = keyCode } end
		return nil
	end

	-- native 2082: the main tick
	local function tick()
		if library.Unloaded then return end
		local character, team = LocalPlayer.Character, LocalPlayer.Team
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if aimRush and not steer and root and character:FindFirstChild("Riot Shield") and team and team.Name == "Survivors"
			and root:FindFirstChild("RushVelocity") and controllerReady(character) then
			startSteer(character, root, nearestKiller(root))
		end
		if not autoTrigger or steer or os.clock() < nextTrigger then return end
		local ownCharacter, ownRoot = readyCharacter()
		if not ownCharacter then return end
		refreshFilters(ownCharacter, ownRoot)
		local best, bestCharacter, bestRoot = triggerDistance, nil, nil
		for _, player in ipairs(Players:GetPlayers()) do
			local killer = player ~= LocalPlayer and player.Character
			local killerRoot = killer and killer:FindFirstChild("HumanoidRootPart")
			local humanoid = killer and killer:FindFirstChildOfClass("Humanoid")
			if killerRoot and humanoid and humanoid.Health > 0 and CollectionService:HasTag(killer, "Killer")
				and not killer:GetAttribute("IsStunned") then
				local offset = killerRoot.Position - ownRoot.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local look = ownRoot.CFrame.LookVector
				local facing = flat.Magnitude > 0.1 and look:Dot(flat.Unit) >= 0.9 and math.abs(look.X * flat.Z - look.Z * flat.X) <= 2.25
				local candidate = offset.Magnitude <= best
				if candidate then
					if visibleCheck then
						candidate = math.abs(offset.Y) <= 4 and flat.Magnitude > 0.1 and (aimRush or facing)
					end
				end
				if candidate then
					if visibleCheck then
						local range = math.min(54, math.max(12, offset.Magnitude + 6))
						if clearPath(ownCharacter, ownRoot, range, aimRush and flat.Unit or nil) then
							best, bestCharacter, bestRoot = offset.Magnitude, killer, killerRoot
						end
					else
						best, bestCharacter, bestRoot = offset.Magnitude, killer, killerRoot
					end
				end
			end
		end
		if not bestCharacter or not controllerReady(ownCharacter) then return end
		local input = fakeItemInput()
		if not input then return end
		nextTrigger = os.clock() + M.Cooldown
		local before = ownRoot.CFrame
		local facingCFrame = CFrame.lookAt(ownRoot.Position, Vector3.new(bestRoot.Position.X, ownRoot.Position.Y, bestRoot.Position.Z))
		if aimRush then ownRoot.CFrame = facingCFrame end
		local ok, err = pcall(controller, input, false)
		if ok then
			if ownCharacter:GetAttribute("Aiming") then
				startSteer(ownCharacter, ownRoot, bestCharacter)
			elseif ownRoot.CFrame == facingCFrame then
				ownRoot.CFrame = before
			end
		else
			if ownRoot.CFrame == facingCFrame then ownRoot.CFrame = before end
			notify("auto riot shield stopped: " .. tostring(err), 4)
			autoTrigger = false
			setToggle("AutoRiotShield", false)
		end
	end

	local function reset() -- proto 527
		stopSteer()
		cachedCharacter, controller, nextScan, lastRoot = nil, nil, 0, nil
		nextTrigger = 0
	end

	-- proto 528: connect or disconnect the Heartbeat loop depending on which features are on
	local function refresh()
		if heartbeat then heartbeat:Disconnect() heartbeat = nil end
		if not autoTrigger and not aimRush then
			reset()
			return
		end
		if not hasExecutorSupport() then
			notify("riot shield: native controller access unavailable.", 4)
			task.defer(function()
				if library.Unloaded then return end
				autoTrigger, aimRush = false, false
				setToggle("AutoRiotShield", false)
				setToggle("RiotShieldAutoAim", false)
			end)
			return
		end
		tickAccumulator = 0
		heartbeat = RunService.Heartbeat:Connect(function(dt)
			tickAccumulator += dt
			if tickAccumulator >= M.TickInterval then
				tickAccumulator = 0
				local ok, err = pcall(tick)
				if not ok then warn("[RiotShield] " .. tostring(err)) end
			end
		end)
	end

	function F.setAutoTrigger(value)
		autoTrigger = value and true or false
		refresh()
	end

	function F.setAimRush(value)
		aimRush = value and true or false
		if not aimRush and steer then stopSteer() end
		refresh()
	end

	function F.setVisibleCheck(value) visibleCheck = value and true or false end

	function F.setTriggerDistance(value)
		if type(value) == "number" then triggerDistance = value end
	end

	function F.unload()
		autoTrigger, aimRush = false, false
		if heartbeat then heartbeat:Disconnect() heartbeat = nil end
		reset()
	end

	F._tick, F._steerStep = tick, steerStep
	F._isSteering = function() return steer ~= nil end
	return F
end


function M.start(options)
	options = options or {}
	local Players = game:GetService("Players")
	local D = {
		Players = Players,
		LocalPlayer = Players.LocalPlayer,
		RunService = game:GetService("RunService"),
		ReplicatedStorage = game:GetService("ReplicatedStorage"),
		UserInputService = game:GetService("UserInputService"),
		CollectionService = game:GetService("CollectionService"),
		library = options.library or {},
		notify = options.notify or function(text) warn("[RiotShield] " .. tostring(text)) end,
	}
	local tools
	D.setToggle = function(flag)
		if options.onDisabled then options.onDisabled(flag) end
	end
	tools = M.new(D)
	tools.setVisibleCheck(options.visibleCheck ~= false)
	tools.setTriggerDistance(options.triggerDistance or M.DefaultTriggerDistance)
	tools.setAimRush(options.aimRush == true)
	tools.setAutoTrigger(options.autoTrigger == true)
	function tools.stop() tools.unload() end
	return tools
end

return M

end

Modules.Traps = function()
-- Auto Disarm Trap + Bypass Trap (butcher traps)
--
-- Controls (data only, no Premium flag on any of them):
--   AutoDisarmTrap          toggle   "Auto Disarm Trap"  default off
--                           tooltip: automatically disarm nearby butcher traps and highlight the active target.
--   AutoDisarmTrapColor     color    "disarm target color"  default Color3(0.5961, 0.9020, 0.6824)
--   BypassTrap              toggle   "Bypass Trap"  default off
--                           tooltip: automatically help you escape butcher traps. / choose whether to stay still or move while escaping.
--   BypassTrapMovementMode  dropdown "Movement Mode"  values Lock / Unlock, default Unlock, hidden until Bypass Trap is on
--                           tooltip: lock keeps native trap movement restrictions. / unlock releases local body movement while escape runs.
--
-- Rebuilt from lifted protos 508-522 and natives 4410, 8071, 10577, 3196, 14251.
--
-- D: LocalPlayer, library (:Notify, .Unloaded), toggles / options (the UI objects: toggles.AutoDisarmTrap:SetValue(false),
--    options.BypassTrapMovementMode:SetVisible(bool)), hub (shared table, BypassTrapEnabled flag),
--    ReplicatedStorage, RunService, CollectionService, guard (optional wrapper for the Heartbeat callback, default identity).
-- Other globals used: workspace, Instance, Enum, Color3, Vector2, os, task.

local M = {}

M.Defaults = {
	AutoDisarmTrap = false,
	AutoDisarmTrapColor = { 0.5960784554481506, 0.9019607901573181, 0.6823529601097107 },
	BypassTrap = false,
	BypassTrapMovementMode = "Unlock",
}
M.TrapRange = 6 -- studs, hitbox (or PrimaryPart) distance
M.DisarmDuration = 5 -- seconds
M.FreeDuration = 20 -- seconds (bypass)
M.TrapCooldown = 8 -- seconds before the same trap can be targeted again
M.HealthDropCancel = 10 -- cancel a disarm if health drops by this much
M.ConfirmTimeout = 2 -- seconds waiting for the server after "commit"
M.TickInterval = 0.1
M.CharacterBlockedAttributes = { "Knocked", "IsHooked", "IsCarried", "IsStunned", "Immobile" }
M.ActionBlockedAttributes = { "isVaulting", "isSliding", "isDroppingPallet", "isRepairing", "isHealing", "isUnhooking", "isExiting" }
M.ProgressFrom = { -0.8069999814033508, 0 }
M.ProgressTo = { -0.10400000214576721, 0 }

function M.new(D)
	local LocalPlayer, library, toggles, options, hub = D.LocalPlayer, D.library, D.toggles, D.options, D.hub
	local ReplicatedStorage, RunService, CollectionService = D.ReplicatedStorage, D.RunService, D.CollectionService
	local guard = D.guard or function(fn) return fn end
	local F = {}

	-- state ------------------------------------------------------------------------------------------------------------
	local autoDisarmOn, bypassOn = false, false
	local movementMode = M.Defaults.BypassTrapMovementMode
	local fillColor = Color3.new(table.unpack(M.Defaults.AutoDisarmTrapColor))
	local highlight -- target highlight instance
	local progressClone, progressSource, progressGradient, progressLabel
	local action -- active disarm / free action
	local bypassState -- saved Rooted / AutoRotate while bypass movement runs
	local lastFreeChar
	local disarmRemote, freeRemote, sightModule
	local heartbeatConn, preSimConn
	local tickAccumulator = 0
	local trapCooldowns = setmetatable({}, { __mode = "k" })
	local connections = {}
	local progressFrom = Vector2.new(table.unpack(M.ProgressFrom))
	local progressTo = Vector2.new(table.unpack(M.ProgressTo))

	-- player context (native 4410) ---------------------------------------------------------------------------------------
	local function getContext()
		local character, team = LocalPlayer.Character, LocalPlayer.Team
		if library.Unloaded then
			return nil
		elseif character then
			if team then
				if team.Name ~= "Survivors" then
					return nil
				else
					if character:IsDescendantOf(workspace) then
						if workspace:FindFirstChild("Map") then
							if LocalPlayer:GetAttribute("IsDead") then
								return nil
							elseif character:GetAttribute("RoundScriptsActive") == false then
								return nil
							elseif not CollectionService:HasTag(character, "PlayingRound") then
								return nil
							end
						else
							return nil
						end
					else
						return nil
					end
				end
			else
				return nil
			end
		else
			return nil
		end
		local root, humanoid = character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
		if root then
			if humanoid then
				if humanoid.Health <= 0 then
					return nil
				end
			else
				return nil
			end
		else
			return nil
		end
		for _, name in ipairs(M.CharacterBlockedAttributes) do
			if character:GetAttribute(name) then
				return nil
			end
		end
		return character, root, humanoid
	end

	-- progress bar clone (protos 508, native 8071) ---------------------------------------------------------------------------
	local function destroyProgressUi() -- 508
		if progressClone then
			progressClone:Destroy()
		end
		progressClone, progressSource, progressGradient, progressLabel = nil, nil, nil, nil
	end

	local function updateProgress(act, now) -- native 8071
		if not progressClone or not progressClone.Parent or not progressSource or not progressSource.Parent then
			destroyProgressUi()
			local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
			local promptGui = playerGui and playerGui:FindFirstChild("ProgressPromptGui")
			local frame = promptGui and promptGui:FindFirstChild("Frame")
			local fullbar = frame and frame:FindFirstChild("fullbar")
			if fullbar then
				if not fullbar:FindFirstChildOfClass("UIGradient") then
					return
				end
			else
				return
			end
			local clone = frame:Clone()
			clone.Name = "SixSenseAutoDisarmProgress"
			clone.Visible = false
			for _, descendant in ipairs(clone:GetDescendants()) do
				if descendant:IsA("LuaSourceContainer") then
					descendant:Destroy()
				elseif descendant:IsA("ImageLabel") then
					descendant.ImageTransparency = descendant:GetAttribute("BaseTransparency") or 0
				end
			end
			local smoothed = clone:FindFirstChild("smoothedbar")
			if smoothed then
				smoothed:Destroy()
			end
			local bar = clone:FindFirstChild("fullbar")
			bar.Visible = true
			progressGradient = bar:FindFirstChildOfClass("UIGradient")
			progressLabel = clone:FindFirstChild("TextLabel")
			local help = clone:FindFirstChild("Help")
			if help then
				help.Visible = false
			end
			progressClone, progressSource = clone, frame
			clone.Parent = promptGui
		end
		local fraction = math.clamp((now - act.Start) / act.Duration, 0, 1)
		progressGradient.Offset = progressFrom:Lerp(progressTo, fraction)
		if progressLabel then
			progressLabel.Text, progressLabel.TextTransparency = "AUTO DISARM", 0
		end
		progressClone.Visible = not progressSource.Visible
	end

	-- target highlight (protos 509, 510, 517) ------------------------------------------------------------------------------
	local function destroyHighlight() -- 509
		if highlight then
			highlight:Destroy()
			highlight = nil
		end
		destroyProgressUi()
	end

	local function createHighlight(trap) -- 510
		destroyHighlight()
		local h = Instance.new("Highlight")
		h.Name = "SixSenseAutoDisarmTarget"
		h.Adornee = trap
		h.FillColor = fillColor
		h.OutlineColor = fillColor
		h.FillTransparency = 0.65
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = trap
		highlight = h
	end

	function F.setColor(color) -- 517
		if type(color) == "table" then
			color = Color3.new(color[1] or 0, color[2] or 0, color[3] or 0)
		end
		fillColor = color
		if highlight then
			highlight.FillColor = color
			highlight.OutlineColor = color
		end
	end

	-- cancel / release (protos 511, 512) ---------------------------------------------------------------------------------
	local function releaseBypass() -- 511: give back Rooted / AutoRotate once the trap is gone
		local state = bypassState
		bypassState = nil
		if state then
			if state.Character.Parent then
				if state.Character:GetAttribute("Trapped") then
					if state.Character:GetAttribute("Rooted") == false then
						state.Character:SetAttribute("Rooted", state.Before)
					end
					if state.Humanoid.Parent then
						if state.Humanoid.AutoRotate == true then
							state.Humanoid.AutoRotate = state.AutoRotate
						end
					end
				end
			end
		end
	end

	local function cancelAction() -- 512
		local current = action
		action = nil
		destroyHighlight()
		if current then
			if current.Committed then
				return
			else
				current.Remote:FireServer("cancel")
			end
		end
	end

	-- can this trap be disarmed from here (proto 513) --------------------------------------------------------------------
	local function canDisarm(character, root, trap)
		if trap.Parent then
			if trap:GetAttribute("Armed") then
				if trap:GetAttribute("Triggered") then
					return false
				else
					local part = trap:FindFirstChild("hitbox") or trap.PrimaryPart
					if part then
						if part:IsA("BasePart") then
							local near = (root.Position - part.Position).Magnitude <= M.TrapRange
							if near then
								return sightModule.CanReach(character, trap)
							else
								return near
							end
						else
							return false
						end
					else
						return part
					end
				end
			else
				return false
			end
		else
			return false
		end
	end
	F.canDisarm = canDisarm

	-- bypass movement (native 10577), runs every PreSimulation ----------------------------------------------------------------
	local function bypassMovement()
		local character, root, humanoid = getContext()
		if not bypassOn or movementMode ~= "Unlock" or not character or not character:GetAttribute("Trapped") then
			releaseBypass()
			return
		elseif root.Anchored then
			releaseBypass()
			return
		elseif character:GetAttribute("Chained") then
			releaseBypass()
			return
		elseif character:GetAttribute("ChainReeling") then
			releaseBypass()
			return
		elseif character:GetAttribute("MovementLocked") then
			releaseBypass()
			return
		elseif character:GetAttribute("IsBeingHealed") then
			releaseBypass()
			return
		end
		if bypassState then
			if bypassState.Character ~= character then
				releaseBypass()
			end
		end
		bypassState = bypassState
			or { Character = character, Humanoid = humanoid, Before = character:GetAttribute("Rooted"), AutoRotate = humanoid.AutoRotate }
		if character:GetAttribute("Rooted") then
			bypassState.Before = true
			character:SetAttribute("Rooted", false)
		end
		if not humanoid.AutoRotate then
			bypassState.AutoRotate = false
			humanoid.AutoRotate = true
		end
	end

	-- main tick (native 3196), every 0.1 s ------------------------------------------------------------------------------------
	local function mainTick()
		local character, root, humanoid = getContext()
		local now = os.clock()
		if not character then
			cancelAction()
			releaseBypass()
			return
		end
		local trapped = character:GetAttribute("Trapped") == true
		if not trapped then
			lastFreeChar = nil
		end
		local current = action
		if current then
			if current.Character ~= character then
				cancelAction()
				return
			end
			if current.Kind == "disarm" then
				if current.Trap.Parent then
					if current.Trap:GetAttribute("Armed") == false then
						destroyHighlight()
						action = nil
						return
					end
				else
					destroyHighlight()
					action = nil
					return
				end
				if not autoDisarmOn or trapped then
					cancelAction()
					return
				elseif canDisarm(character, root, current.Trap) then
					if current.Health - humanoid.Health >= M.HealthDropCancel then
						cancelAction()
						return
					end
				else
					cancelAction()
					return
				end
				current.Health = humanoid.Health
			elseif bypassOn then
				if not trapped then
					cancelAction()
					return
				end
			else
				cancelAction()
				return
			end
			updateProgress(current, now)
			local committed = current.Committed
			if not committed and now - current.Start >= current.Duration then
				current.Committed = true
				current.CommitAt = now
				updateProgress(current, now)
				current.Remote:FireServer("commit")
			elseif current.Committed then
				if now - current.CommitAt >= M.ConfirmTimeout then
					action = nil
					destroyHighlight()
					library:Notify(
						current.Kind == "disarm" and "trap disarm not confirmed by server." or "trap release not confirmed by server.",
						4
					)
				end
			end
			return
		end
		if bypassOn then
			if trapped then
				if root.Anchored then
					return
				elseif character:GetAttribute("Chained") then
					return
				end
				if lastFreeChar == character then
					return
				end
				lastFreeChar = character
				action = { Kind = "free", Character = character, Remote = freeRemote, Start = now, Duration = M.FreeDuration }
				updateProgress(action, now)
				freeRemote:FireServer("begin")
				return
			end
		end
		if not autoDisarmOn or trapped or character:GetAttribute("Rooted") then
			return
		elseif root.Anchored then
			return
		elseif CollectionService:HasTag(root, "doing action") then
			return
		else
			local state = character:GetAttribute("ActionState")
			if state then
				if state ~= "" then
					return
				end
			end
		end
		local interact = character:FindFirstChild("CheckInterractable")
		if interact then
			for _, name in ipairs(M.ActionBlockedAttributes) do
				if interact:GetAttribute(name) then
					return
				end
			end
		end
		local bestDistance, bestTrap = M.TrapRange, nil
		for _, trap in ipairs(CollectionService:GetTagged("BearTrap")) do
			if now >= (trapCooldowns[trap] or 0) then
				if canDisarm(character, root, trap) then
					local part = trap:FindFirstChild("hitbox") or trap.PrimaryPart
					local distance = (root.Position - part.Position).Magnitude
					if distance <= bestDistance then
						bestDistance, bestTrap = distance, trap
					end
				end
			end
		end
		if bestTrap then
			trapCooldowns[bestTrap] = now + M.TrapCooldown
			action = {
				Kind = "disarm",
				Character = character,
				Trap = bestTrap,
				Remote = disarmRemote,
				Start = now,
				Duration = M.DisarmDuration,
				Health = humanoid.Health,
			}
			createHighlight(bestTrap)
			updateProgress(action, now)
			disarmRemote:FireServer("begin", bestTrap)
		end
	end

	-- connection manager (protos 514, 515) --------------------------------------------------------------------------------
	local function teardown() -- 514
		if heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
		if preSimConn then
			preSimConn:Disconnect()
			preSimConn = nil
		end
		cancelAction()
		releaseBypass()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	local function setup() -- 515
		teardown()
		lastFreeChar = nil
		if not autoDisarmOn then
			if not bypassOn then
				return
			end
		end
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local killers = remotes and remotes:FindFirstChild("Killers")
		local butcher = killers and killers:FindFirstChild("Butcher")
		disarmRemote = butcher and butcher:FindFirstChild("DisarmTrap")
		freeRemote = butcher and butcher:FindFirstChild("FreeTrap")
		local modules = ReplicatedStorage:FindFirstChild("Modules")
		local moduleKillers = modules and modules:FindFirstChild("Killers")
		local moduleButcher = moduleKillers and moduleKillers:FindFirstChild("Butcher")
		local sight = moduleButcher and moduleButcher:FindFirstChild("TrapDisarmSight")
		local ok, result = pcall(function()
			if sight then
				return require(sight)
			end
		end)
		if ok then
			sightModule = result
		else
			sightModule = false
		end
		if not disarmRemote or not freeRemote or not sightModule or type(sightModule.CanReach) ~= "function" then
			library:Notify("butcher trap controls unavailable in this session.", 4)
			task.defer(function() -- 106901
				if library.Unloaded then
					return
				end
				toggles.AutoDisarmTrap:SetValue(false)
				toggles.BypassTrap:SetValue(false)
			end)
			return
		end
		connections[#connections + 1] = disarmRemote.OnClientEvent:Connect(function(status) -- 103722
			if status == "rejected" then
				if action then
					if action.Kind == "disarm" then
						cancelAction()
					end
				end
			end
		end)
		local mechanics = remotes and remotes:FindFirstChild("Mechanics")
		local cancelRemote = mechanics and mechanics:FindFirstChild("cancelaction")
		if cancelRemote then
			connections[#connections + 1] = cancelRemote.OnClientEvent:Connect(function() -- 104309
				cancelAction()
				lastFreeChar = LocalPlayer.Character
			end)
		end
		if bypassOn then
			bypassMovement()
			preSimConn = RunService.PreSimulation:Connect(bypassMovement)
		end
		tickAccumulator = 0
		heartbeatConn = RunService.Heartbeat:Connect(guard(function(dt) -- native 14251
			tickAccumulator += dt
			if tickAccumulator >= M.TickInterval then
				tickAccumulator = 0
				mainTick()
			end
		end))
	end

	-- toggle callbacks (protos 516-519) -------------------------------------------------------------------------------------
	function F.setAutoDisarm(value) -- 516
		autoDisarmOn = value
		if bypassOn then
			if heartbeatConn then
				if value then
					return
				else
					if action then
						if action.Kind == "disarm" then
							cancelAction()
						end
					end
					return
				end
			else
				setup()
				return
			end
		else
			setup()
			return
		end
	end

	function F.setBypass(value) -- 518
		bypassOn = value
		hub.BypassTrapEnabled = value
		if options.BypassTrapMovementMode then
			options.BypassTrapMovementMode:SetVisible(value)
			setup()
			return
		else
			setup()
			return
		end
	end

	function F.setMovementMode(mode) -- 519
		if mode ~= "Lock" then
			if mode ~= "Unlock" then
				return
			else
				movementMode = mode
				bypassMovement()
				return
			end
		else
			movementMode = mode
			bypassMovement()
			return
		end
	end

	-- wiring (end of the feature block) ------------------------------------------------------------------------------------
	library:GiveSignal(LocalPlayer.CharacterRemoving:Connect(function() -- 520
		cancelAction()
		releaseBypass()
		lastFreeChar = nil
	end))
	library:GiveSignal(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function() -- 521
		cancelAction()
		releaseBypass()
	end))
	library:OnUnload(function() -- 522
		autoDisarmOn, bypassOn = false, false
		hub.BypassTrapEnabled = false
		teardown()
	end)

	return F
end

return M

end

Modules.ThrowSilentAim = function()
-- ThrowSilentAim (reconstruction): "The Cure" killer, silent aim for flask throws
--
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos of the "Throw Silent Aim" feature
-- (card "The Cure", protos 233, 274-277, 285-286, natives 4754 10303 3558 16327 3680 3988 2761 12259 1549 10760 13434).
--
-- What it does: while the local player is the Cure killer, the survivor closest to the crosshair (inside the FOV and range, in
-- line of sight of a flask arc) is picked about 20 times a second. When the game asks for a flask trajectory preview or fires the
-- ThrowFlask remote, the throw direction is replaced with the solved arc that hits that survivor (with an optional lead based on
-- the survivor's measured velocity and the flask's travel time). A snapline, dot and ring show the selected survivor.
--
-- D (dependencies, supplied by the host script):
--   LocalPlayer, Players, ReplicatedStorage, RunService, UserInputService
--   library            .Unloaded, :Notify(text, seconds), optional :GiveSignal(conn), :OnUnload(fn)
--   getRole()          "Survivor" / "Killer" / ...
--   isKiller(plr)      true for players that play a killer (those are never targeted)
--   drawing            optional Drawing library table (default: the global Drawing); nil = no snapline / dot / ring
--   executor           optional table with hookmetamethod, getrawmetatable, newcclosure, getnamecallmethod, setnamecallmethod
--                      (default: the globals of the same names)
--
-- The premium gate (validator, HWID / key checks) is not part of this file.

local M = {}

-- settings (the UI controls of the original are not rebuilt; these are their defaults and ranges) ---------------------------
M.Defaults = {
	Enabled = false,        -- toggle "Throw Silent Aim" (flag CureThrowAim, keybind flag CureThrowAimKey, mode Toggle)
	FOV = 180,              -- slider 1..180 deg   (CureThrowAimFOV)
	MaxDistance = 60,       -- slider 5..100 studs (CureThrowAimDistance)
	Prediction = true,      -- toggle "Movement Prediction" (CureThrowAimPrediction)
	Snapline = true,        -- toggle (CureThrowSnapline)
	LineColor = nil,        -- purple (0.541, 0.169, 0.886) (CureThrowSnaplineLineColor)
	FillColor = nil,        -- purple (CureThrowSnaplineFillColor)
	OutlineColor = nil,     -- white (CureThrowSnaplineOutlineColor)
}
if Color3 then
	M.Defaults.LineColor = Color3.new(0.5411764979362488, 0.16862745583057404, 0.886274516582489)
	M.Defaults.FillColor = Color3.new(0.5411764979362488, 0.16862745583057404, 0.886274516582489)
	M.Defaults.OutlineColor = Color3.new(1, 1, 1)
end

M.StepInterval = 0.05      -- the target is refreshed every 0.05 s (Heartbeat accumulator)
M.RecordTimeout = 0.5      -- a recorded preview direction is only reused for a throw within this many seconds
M.VelocityWindow = 0.2     -- a measured velocity older than this is ignored; samples further apart are dropped as well
M.MaxSpeed = 100           -- measured speeds above this (teleports) count as standing still
M.MinHealth = 50           -- survivors at or below this health are not targeted

function M.new(D, settings)
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local ReplicatedStorage = D.ReplicatedStorage
	local RunService = D.RunService
	local UserInputService = D.UserInputService
	local library = D.library
	local getRole = D.getRole
	local isKiller = D.isKiller
	local drawing = D.drawing
	if drawing == nil then
		drawing = Drawing
	end
	local executor = D.executor
		or {
			hookmetamethod = hookmetamethod,
			getrawmetatable = getrawmetatable,
			newcclosure = newcclosure,
			getnamecallmethod = getnamecallmethod,
			setnamecallmethod = setnamecallmethod,
		}
	local function exec(name)
		return executor[name]
	end

	local defaults = M.Defaults
	settings = settings or {}
	local function setting(key)
		local value = settings[key]
		if value == nil then
			value = defaults[key]
		end
		return value
	end

	local F = {}

	-- state ------------------------------------------------------------------------------------------------------------------
	local enabled = false -- only F.setEnabled turns the aim on
	local fov = setting("FOV")
	local maxDistance = setting("MaxDistance")
	local prediction = setting("Prediction")
	local showSnapline = setting("Snapline")
	local lineColor = setting("LineColor")
	local fillColor = setting("FillColor")
	local outlineColor = setting("OutlineColor")

	local trajectory = nil     -- require(ReplicatedStorage.Modules.Killers.Cure.FlaskTrajectory)
	local visuals = nil        -- require(...Cure.Visuals), its .predict is wrapped while the hook is installed
	local throwRemote = nil    -- ReplicatedStorage.Remotes.Killers.Cure.ThrowFlask
	local originalPredict = nil
	local predictWrapper = nil
	local hookClosure = nil
	local originalNamecall = nil
	local record = nil         -- last aimed preview: { Id, Origin, Direction, Stamp, Character, Time }
	local velocities = setmetatable({}, { __mode = "k" }) -- [HumanoidRootPart] = { Position, Time, Velocity }
	local displayTarget = nil  -- survivor root closest to the crosshair (only used for the on-screen indicator)
	local aimTarget = nil      -- survivor root that the throw is aimed at
	local heartbeatConnection = nil
	local renderConnection = nil
	local line, dot, ring = nil, nil, nil

	-- flask arc solver (native 4754) -----------------------------------------------------------------------------------------
	-- Returns the throw direction (before the trajectory module adds its UpBias) that lands the flask on a target moving with
	-- targetVelocity, or nil when out of reach / blocked. ignoreA / ignoreB are filtered from the collision casts.
	function F.solve(origin, targetPosition, targetVelocity, ignoreA, ignoreB)
		local speed = trajectory.ThrowSpeed
		local gravity = -trajectory.Gravity.Y
		local bias = trajectory.UpBias
		if speed <= 0 then
			return nil
		elseif gravity <= 0 then
			return nil
		elseif math.abs(bias) >= 1 then
			return nil
		end
		local timeStep = trajectory.TimeStep
		local aimPoint = targetPosition
		local direction = nil
		for iteration = 1, 4 do
			local delta = aimPoint - origin
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local distance = flat.Magnitude
			if distance <= 0.01 then
				return nil
			end
			local speedSquared = speed * speed
			local discriminant = speedSquared * speedSquared - gravity * (gravity * distance * distance + 2 * delta.Y * speedSquared)
			if discriminant < 0 then
				return nil
			end
			-- low arc: tan(launch angle)
			local tangent = (speedSquared - math.sqrt(discriminant)) / (gravity * distance)
			local cosine = 1 / math.sqrt(1 + tangent * tangent)
			local launch = flat.Unit * cosine + Vector3.new(0, tangent * cosine, 0)
			-- compensate the module's UpBias
			direction = (launch * (bias * launch.Y + math.sqrt(1 - bias * bias + bias * bias * launch.Y * launch.Y)) - Vector3.new(0, bias, 0)).Unit
			local flightTime = distance / (speed * cosine)
			if flightTime > trajectory.Steps * timeStep then
				return nil
			end
			-- walk the arc to measure its length, the travel time is that length / TravelSpeed
			local velocity = (direction + Vector3.new(0, bias, 0)).Unit * speed
			local steps = math.ceil(flightTime / timeStep)
			local previous = origin
			local length = 0
			for k = 1, steps do
				local t = math.min(k * timeStep, flightTime)
				local point = origin + velocity * t + trajectory.Gravity * (0.5 * t * t)
				length = length + (point - previous).Magnitude
				previous = point
			end
			local travelTime = length / trajectory.TravelSpeed
			if iteration < 4 then
				aimPoint = targetPosition + targetVelocity * travelTime
			end
		end
		-- final collision check along the arc to the (led) aim point
		local delta = aimPoint - origin
		local velocity = (direction + Vector3.new(0, bias, 0)).Unit * speed
		local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local flightTime = Vector3.new(delta.X, 0, delta.Z).Magnitude / horizontalSpeed
		local steps = math.ceil(flightTime / timeStep)
		local previous = origin
		for k = 1, steps do
			local t = math.min(k * timeStep, flightTime)
			local point = origin + velocity * t + trajectory.Gravity * (0.5 * t * t)
			if trajectory.cast(workspace, previous, point - previous, { ignoreA, ignoreB }) then
				return nil
			end
			previous = point
		end
		return direction
	end

	-- is the local player the Cure killer, and may it throw? (native 3680) -----------------------------------------------------
	function F.getCharacter()
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not enabled then
			return nil
		elseif library.Unloaded then
			return nil
		elseif getRole() ~= "Killer" then
			return nil
		elseif not character then
			return nil
		elseif not humanoid then
			return nil
		elseif humanoid.Health <= 0 then
			return nil
		elseif not (character:GetAttribute("Cure") or character:GetAttribute("MorphedKiller") == "Cure") then
			return nil
		elseif character:GetAttribute("IsStunned") then
			return nil
		elseif character:GetAttribute("IsCarrying") then
			return nil
		end
		return character
	end

	-- measures every other player's root velocity (native 10303) ---------------------------------------------------------------
	function F.sampleVelocities()
		if not F.getCharacter() then
			table.clear(velocities)
			record = nil
			return
		end
		local now = os.clock()
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if player ~= LocalPlayer and root then
				local entry = velocities[root]
				if not entry then
					entry = {}
					velocities[root] = entry
				end
				local elapsed = entry.Time and now - entry.Time
				local velocity = elapsed and elapsed > 0 and elapsed <= M.VelocityWindow and entry.Position and (root.Position - entry.Position) / elapsed
					or Vector3.new(0, 0, 0)
				entry.Velocity = velocity.Magnitude <= M.MaxSpeed and velocity or Vector3.new(0, 0, 0)
				entry.Position = root.Position
				entry.Time = now
			end
		end
	end

	-- target finder (native 2761) -----------------------------------------------------------------------------------------------
	-- forDisplay = true: returns (nil, root) with the survivor root closest to the crosshair, no FOV / range / arc requirements.
	-- otherwise:         returns (direction, root) for the best survivor that is inside the FOV and range and reachable by an arc.
	function F.findTarget(origin, forDisplay)
		local character = F.getCharacter()
		local camera = workspace.CurrentCamera
		if not character or not camera then
			return nil
		end
		if UserInputService:GetFocusedTextBox() then
			return nil
		end
		local now = os.clock()
		local bestAngle = math.huge
		local bestRoot, bestDirection = nil, nil
		for _, player in ipairs(Players:GetPlayers()) do
			local targetCharacter = player.Character
			local team = player.Team
			local humanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
			local root = targetCharacter and targetCharacter:FindFirstChild("HumanoidRootPart")
			if
				player ~= LocalPlayer
				and team
				and string.find(string.lower(team.Name), "survivor", 1, true)
				and not isKiller(player)
				and targetCharacter:IsDescendantOf(workspace)
				and humanoid
				and humanoid.Health > M.MinHealth
				and root
				and not player:GetAttribute("IsDead")
				and targetCharacter:GetAttribute("RoundScriptsActive") ~= false
				and not targetCharacter:GetAttribute("IsHooked")
				and not targetCharacter:GetAttribute("IsCarried")
				and not targetCharacter:GetAttribute("Knocked")
				and not targetCharacter:GetAttribute("Downed")
			then
				local offset = root.Position - origin
				local distance = offset.Magnitude
				local angle = distance > 0 and math.deg(math.acos(math.clamp(camera.CFrame.LookVector:Dot(offset / distance), -1, 1))) or 0
				if forDisplay then
					if angle < bestAngle then
						bestAngle, bestRoot = angle, root
					end
				elseif angle <= fov and angle < bestAngle and distance <= maxDistance then
					local sample = velocities[root]
					local velocity = prediction and sample and now - sample.Time <= M.VelocityWindow and sample.Velocity or Vector3.new(0, 0, 0)
					local direction = F.solve(origin, root.Position, velocity, character, targetCharacter)
					if direction then
						bestAngle, bestRoot, bestDirection = angle, root, direction
					end
				end
			end
		end
		return bestDirection, bestRoot
	end

	-- one refresh of the indicator target and the aim target (native 16327) ----------------------------------------------------
	function F.step()
		F.sampleVelocities()
		local camera = workspace.CurrentCamera
		if F.getCharacter() and camera then
			local _, display = F.findTarget(camera.CFrame.Position, true)
			local _, aim = F.findTarget(camera.CFrame.Position)
			displayTarget, aimTarget = display, aim
		else
			displayTarget, aimTarget = nil, nil
			F.hideVisuals()
		end
	end

	-- drawing ---------------------------------------------------------------------------------------------------------------------
	function F.hideVisuals() -- native 3988
		if line then
			line.Visible, dot.Visible, ring.Visible = false, false, false
		end
	end

	function F.renderStep() -- native 12259, every frame
		local camera = workspace.CurrentCamera
		if not enabled or not F.getCharacter() or not camera or not displayTarget or not displayTarget.Parent then
			F.hideVisuals()
			return
		end
		local point, onScreen = camera:WorldToViewportPoint(displayTarget.Position)
		if not onScreen then
			F.hideVisuals()
			return
		end
		local screen = Vector2.new(point.X, point.Y)
		line.From, line.To = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y), screen
		line.Visible = showSnapline
		dot.Position, ring.Position = screen, screen
		dot.Visible, ring.Visible = aimTarget == displayTarget, true
	end

	function F.startVisuals() -- proto 275
		if not drawing then
			return
		end
		line = drawing.new("Line")
		line.Color = lineColor
		line.Thickness = 1.5
		line.Transparency = 0.7
		line.Visible = false
		dot = drawing.new("Circle")
		dot.Color = fillColor
		dot.Thickness = 0
		dot.Filled = true
		dot.Radius = 5
		dot.Visible = false
		ring = drawing.new("Circle")
		ring.Color = outlineColor
		ring.Thickness = 1.5
		ring.Filled = false
		ring.Radius = 7
		ring.Visible = false
		renderConnection = RunService.RenderStepped:Connect(F.renderStep)
	end

	function F.stopVisuals() -- proto 274
		if renderConnection then
			renderConnection:Disconnect()
			renderConnection = nil
		end
		for _, object in ipairs({ line, dot, ring }) do
			object:Remove()
		end
		line, dot, ring = nil, nil, nil
		displayTarget, aimTarget = nil, nil
	end

	-- hook (proto 276, natives 1549 / 10760 / 3558) -------------------------------------------------------------------------------
	-- returns true when installed, false when the Cure modules do not exist, errors when something is missing
	function F.installHook()
		local modules = ReplicatedStorage.Modules
		local cure = modules.Killers:FindFirstChild("Cure")
		if not cure then
			return false
		end
		trajectory = require(cure:WaitForChild("FlaskTrajectory"))
		visuals = require(cure:WaitForChild("Visuals"))
		throwRemote = ReplicatedStorage.Remotes.Killers.Cure:WaitForChild("ThrowFlask")

		-- the throw preview: replace the direction the game passes with the solved one and remember it for the real throw
		originalPredict = visuals.predict
		local original = originalPredict
		predictWrapper = function(id, origin, direction, p4, stamp, ...)
			local solved = typeof(origin) == "Vector3" and (F.findTarget(origin))
			if solved then
				record = { Id = id, Origin = origin, Direction = solved, Stamp = stamp, Character = LocalPlayer.Character, Time = os.clock() }
				direction = solved
			else
				record = nil
			end
			return original(id, origin, direction, p4, stamp, ...)
		end
		visuals.predict = predictWrapper

		-- the real throw: ThrowFlask:FireServer(direction, origin, id, stamp, ...)
		local remote = throwRemote
		local getnamecallmethod = exec("getnamecallmethod")
		local setnamecallmethod = exec("setnamecallmethod")
		local hookmetamethod = exec("hookmetamethod")
		hookClosure = exec("newcclosure")(function(self, ...)
			local method = getnamecallmethod()
			if self ~= remote then
				return originalNamecall(self, ...)
			elseif method ~= "FireServer" then
				return originalNamecall(self, ...)
			end
			if not F.getCharacter() then
				setnamecallmethod(method)
				return originalNamecall(self, ...)
			end
			local args = table.pack(...)
			if typeof(args[1]) == "Vector3" then
				if typeof(args[2]) == "Vector3" then
					local recorded = record
					record = nil
					local direction = recorded
							and recorded.Character == LocalPlayer.Character
							and recorded.Id == args[3]
							and recorded.Stamp == args[4]
							and recorded.Origin == args[2]
							and os.clock() - recorded.Time < M.RecordTimeout
							and recorded.Direction
						or F.findTarget(args[2])
					if direction then
						args[1] = direction
					end
				end
			end
			setnamecallmethod(method)
			return originalNamecall(self, table.unpack(args, 1, args.n))
		end)
		originalNamecall = hookmetamethod(game, "__namecall", hookClosure)
		return true
	end

	function F.uninstallHook() -- native 3558
		record = nil
		if visuals then
			if visuals.predict == predictWrapper then
				visuals.predict = originalPredict
			end
		end
		if hookClosure then
			local getrawmetatable = exec("getrawmetatable")
			if type(getrawmetatable) == "function" then
				if getrawmetatable(game).__namecall == hookClosure then
					exec("hookmetamethod")(game, "__namecall", originalNamecall)
				end
			end
		end
		visuals, trajectory, throwRemote, predictWrapper, hookClosure = nil, nil, nil, nil, nil
	end

	-- toggle (proto 277) ----------------------------------------------------------------------------------------------------------
	function F.setEnabled(value)
		enabled = false
		if heartbeatConnection then
			heartbeatConnection:Disconnect()
			heartbeatConnection = nil
		end
		F.stopVisuals()
		F.uninstallHook()
		table.clear(velocities)
		if value then
			local ok, result = pcall(F.installHook)
			if ok and result then
				enabled = true
				F.step()
				F.startVisuals()
				local accumulated = 0
				heartbeatConnection = RunService.Heartbeat:Connect(function(deltaTime)
					accumulated = accumulated + deltaTime
					if accumulated >= M.StepInterval then
						accumulated = 0
						F.step()
					end
				end)
				return
			end
			F.uninstallHook()
			library:Notify("cure throw aim is unavailable: " .. tostring(result), 3)
		end
	end

	-- setting callbacks (protos 278-284) --------------------------------------------------------------------------------------------
	function F.setFov(value) fov = value end
	function F.setMaxDistance(value) maxDistance = value end
	function F.setPrediction(value) prediction = value end
	function F.setSnapline(value)
		showSnapline = value
		if line and not value then
			line.Visible = false
		end
	end
	function F.setLineColor(color)
		lineColor = color
		if line then
			line.Color = color
		end
	end
	function F.setFillColor(color)
		fillColor = color
		if dot then
			dot.Color = color
		end
	end
	function F.setOutlineColor(color)
		outlineColor = color
		if ring then
			ring.Color = color
		end
	end

	-- state accessors, used by tests and by hosts that want to read the current target ----------------------------------------------
	function F.getTargets() return displayTarget, aimTarget end
	function F.getRecord() return record end

	-- character removal (proto 285) and unload (proto 286) -----------------------------------------------------------------------------
	function F.onCharacterRemoving()
		record = nil
		displayTarget, aimTarget = nil, nil
		table.clear(velocities)
		F.hideVisuals()
	end

	function F.unload()
		F.setEnabled(false)
	end

	if LocalPlayer.CharacterRemoving then
		local connection = LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving)
		if library.GiveSignal then
			library:GiveSignal(connection)
		end
	end
	if library.OnUnload then
		library:OnUnload(F.unload)
	end

	return F
end

return M

end

Modules.TwistOfFate = function()
-- TwistOfFate (reconstruction): survivor gun silent aim + shoot everywhere ("ToF_*" settings)
--
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos of the Twist of Fate feature
-- (setup proto 360, helpers 615-620, 623, 627-634, hook native 13941). Settings live on the shared settings table
-- (_G.GameFeatureState in the original); this module reads and writes the same ToF_* keys.
--
-- What it does: while a survivor holds the "Twist of Fate" item, the best target (killer / survivor / zombie, by priority and
-- distance, inside the FOV) is recorded every frame; when the game fires the item's remote, the shot direction is rewritten to point at
-- that target (with an optional ping based lead). "Shoot everywhere" clears the states that stop the item from firing.
--
-- D (dependencies, supplied by the host script):
--   settings           shared settings table (defaults in M.Defaults, apply with M.applyDefaults)
--   LocalPlayer, Players, ReplicatedStorage, RunService, CollectionService (optional, defaults to game:GetService)
--   getRole()          "Survivor" / "Killer" / "Spectator"
--   isKiller(plr)      true when plr plays a killer
--   library            .Unloaded, :Notify(text, seconds)
--   options            table of UI controls by flag; options.AutoParry:SetValue(false) is used when the aim is switched on
--   installHook(kind)  the shared __namecall hook installer (Veil file: F.installSilentAimHook), called with "tof"
--   wrap               optional function(fn) -> fn (the host's protected call wrapper; default identity)
--   workspace-like globals used: workspace, game, Vector3, CFrame, RaycastParams, Instance (none), os.clock, task.delay, typeof
--
-- Visuals (FOV circle, snap line, bullet tracers, hit sound) are not part of this file yet.
--
-- The premium gate (validator, HWID / key checks) is not part of this file.

local M = {}

M.Defaults = {
	ToF_ShootEverywhere = false,
	ToF_SilentAim = false,
	ToF_Target = { Killer = true },
	ToF_Priority = nil, -- "Killer" / "Survivor" / "Zombie" (nil = nearest overall)
	ToF_AimPart = "HumanoidRootPart",
	ToF_FOV = 180,
	ToF_LeadPredict = false,
	ToF_MaxDistance = 1000,
	ToF_HookInstalled = false,
	-- visual / feedback settings (the drawing code that uses them is not in this file yet)
	ToF_HitSound = false,
	ToF_HitSoundId = "rbxassetid://80461265049096",
	ToF_HitSoundVolume = 5,
	ToF_HitSoundIds = { skeet = "rbxassetid://80461265049096", bell = "rbxassetid://139452805868562" },
	ToF_ShowFOV = false,
	ToF_SnapLine = false,
	ToF_BulletTracer = true,
	ToF_TracerColor = Color3 and Color3.new(1, 0.196, 0.196) or nil, -- bright red (Color3 only exists inside Roblox)
	ToF_TracerEffect = "Classic",
	ToF_TargetIndicator = true,
	ToF_ZombieTargetCache = {},
	ToF_ZombieCacheTime = 0,
	ToF_ZOMBIE_CACHE_INTERVAL = 2,
	_cachedBestPlayer = nil,
	_cachedBestPos = nil,
	_cachedOrigin = nil,
	_tofJustFired = false,
}

M.RecordTimeout = 0.25 -- seconds a recorded target stays valid for a shot
M.ShootEverywhereStates = { "isVaulting", "isSliding", "isDroppingPallet", "isRepairing", "isHealing", "isUnhooking", "isExiting" }
M.BlockingAttributes = { "Knocked", "Downed", "IsDowned", "Hooked", "IsHooked", "Carried", "IsCarried", "BeingCarried" }

function M.applyDefaults(S)
	for key, value in pairs(M.Defaults) do
		if type(value) == "table" then
			local copy = {}
			for k, v in pairs(value) do
				copy[k] = v
			end
			S[key] = copy
		else
			S[key] = value
		end
	end
end

function M.new(D)
	local S = D.settings
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local ReplicatedStorage = D.ReplicatedStorage
	local RunService = D.RunService
	local library = D.library
	local getRole = D.getRole
	local isKiller = D.isKiller
	local options = D.options or {}
	local wrap = D.wrap or function(fn) return fn end
	local collection = D.CollectionService or game:GetService("CollectionService")

	local F = {}

	local fireRemote = nil -- cached Remotes.Items["Twist of Fate"].Fire
	local record = nil -- the recorded best target (see renderStep)
	local velocities = {} -- per part: { position, time, velocity }
	local filter = {}
	local rayParams = D.rayParams or RaycastParams.new()
	local camera = nil
	local lastAimPosition = nil -- the position the visuals follow (set by renderStep)

	-- the remote the item fires (host function getTofRemote) ---------------------------------------------------------------
	function F.getFireRemote()
		if fireRemote and fireRemote.Parent then
			return fireRemote
		end
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		if not remotes then
			return nil
		end
		local items = remotes:FindFirstChild("Items")
		if not items then
			return nil
		end
		local item = items:FindFirstChild("Twist of Fate")
		if not item then
			return nil
		end
		local fire = item:FindFirstChild("Fire")
		if fire then
			fireRemote = fire
		end
		return fireRemote
	end

	-- the item the character is holding
	function F.getEquippedItem(character)
		local item = character and character:FindFirstChild("Twist of Fate")
		return item and (item:IsA("Model") or item:IsA("Tool")) and item.Parent == character and item or nil
	end

	-- target filters ---------------------------------------------------------------------------------------------------------
	-- does the ToF_Target table allow this player's side (killer / survivor)?
	function F.isAllowedSide(player)
		local targets = S.ToF_Target
		if type(targets) ~= "table" then
			return true
		end
		local killer = isKiller(player)
		if targets.Killer and killer then
			return true
		end
		if targets.Survivor and not killer then
			return true
		end
		return false
	end

	function F.isValidPlayer(player)
		if not player or player == LocalPlayer then
			return false
		end
		local character = player.Character
		if not character then
			return false
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return false
		end
		if not character:FindFirstChild(S.ToF_AimPart) and not character:FindFirstChild("HumanoidRootPart") then
			return false
		end
		for _, name in ipairs(M.BlockingAttributes) do
			if character:GetAttribute(name) then
				return false
			end
		end
		if humanoid.Health <= 5 then
			return false
		end
		return true
	end

	function F.isValidZombie(model)
		if not model or not model.Parent then
			return false
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return false
		end
		local root = model:FindFirstChild("HumanoidRootPart")
		if not root then
			return false
		end
		if root.Anchored then
			return false
		end
		if root.AssemblyLinearVelocity.Magnitude < 0.5 and humanoid.MoveDirection.Magnitude < 0.1 then
			if humanoid.WalkSpeed <= 0 then
				return false
			end
			local ragdoll = model:FindFirstChild("RagdollTrigger")
			if ragdoll and ragdoll:IsA("BoolValue") and ragdoll.Value == true then
				return false
			end
		end
		return true
	end

	-- positions ---------------------------------------------------------------------------------------------------------------
	-- position of the aim part (or the root part) of a character / model
	function F.aimPosition(model)
		if not model then
			return nil
		end
		local part = model:FindFirstChild(S.ToF_AimPart)
		if part then
			return part.Position
		end
		part = model:FindFirstChild("HumanoidRootPart")
		if part then
			return part.Position
		end
		return nil
	end

	-- is the position within ToF_FOV degrees of the camera's look direction?
	function F.insideFov(position)
		local cframe = workspace.CurrentCamera.CFrame
		local delta = position - cframe.Position
		if delta.Magnitude <= 0.001 then
			return true
		end
		local angle = math.deg(math.acos(math.clamp(delta.Unit:Dot(cframe.LookVector), -1, 1)))
		return angle <= S.ToF_FOV
	end

	-- velocity of a part, from its position over time (zero when the sample is stale or implausibly fast)
	function F.partVelocity(part)
		local now = os.clock()
		local entry = velocities[part]
		if entry then
			local elapsed = now - entry.time
			if elapsed >= 0.04 then
				local velocity = (part.Position - entry.position) / elapsed
				entry.position = part.Position
				entry.time = now
				if elapsed > 0.25 then
					velocity = Vector3.new(0, 0, 0)
				elseif velocity.Magnitude > 120 then
					velocity = Vector3.new(0, 0, 0)
				end
				entry.velocity = velocity
			end
			return entry.velocity or Vector3.new(0, 0, 0)
		end
		velocities[part] = { position = part.Position, time = now }
		return Vector3.new(0, 0, 0)
	end

	-- where to aim at a player: the aim part, plus a ping based lead when ToF_LeadPredict is on
	function F.leadPosition(player)
		local character = player.Character
		if not character then
			return nil
		end
		local part = character:FindFirstChild(S.ToF_AimPart)
		if not part then
			part = character:FindFirstChild("HumanoidRootPart")
			if not part then
				return nil
			end
		end
		local position = part.Position
		if not S.ToF_LeadPredict then
			return position
		end
		local velocity = F.partVelocity(part)
		local ok, ping = pcall(function()
			return game.Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		local seconds = 0
		if ok and type(ping) == "number" and ping == ping and ping > 0 then
			seconds = math.min(ping * 0.0005, 0.15)
		end
		local lead = velocity * seconds
		if lead.Magnitude > 4 then
			lead = lead.Unit * 4
		end
		return position + lead
	end

	-- where a shot leaves the character: a short block cast from the chest towards the gun
	function F.muzzleOrigin(character)
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return nil
		end
		local from = root.Position + Vector3.new(0, 1.373, 0)
		local to = (root.CFrame * CFrame.new(0.7, 1.373, -2.5)).Position
		local delta = to - from
		if delta.Magnitude <= 0 then
			return to
		end
		filter[1] = character
		rayParams.FilterDescendantsInstances = filter
		local hit = workspace:Blockcast(CFrame.new(from, to), Vector3.new(0.5, 0.5, 0.5), delta, rayParams)
		return hit and hit.Position - delta.Unit * 0.5 or to
	end

	-- zombie cache -----------------------------------------------------------------------------------------------------------
	function F.refreshZombieCache()
		local now = tick()
		if now - S.ToF_ZombieCacheTime < S.ToF_ZOMBIE_CACHE_INTERVAL then
			return
		end
		S.ToF_ZombieCacheTime = now
		local cache = {}
		S.ToF_ZombieTargetCache = cache
		local characters = {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				characters[player.Character] = true
			end
		end
		local function consider(model)
			if characters[model] or Players:GetPlayerFromCharacter(model) then
				return
			end
			local part = model:FindFirstChild("Torso") or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
			if not part then
				return
			end
			local humanoid = model:FindFirstChild("Humanoid")
			if humanoid and humanoid.Health > 0 then
				table.insert(cache, model)
			end
		end
		local map = workspace:FindFirstChild("Map")
		if map then
			for _, area in ipairs(map:GetChildren()) do
				if tonumber(area.Name) then
					for _, child in ipairs(area:GetChildren()) do
						if child:IsA("Model") then
							consider(child)
						end
					end
				end
			end
		end
		for _, child in ipairs(workspace:GetChildren()) do
			if child:IsA("Model") and not characters[child] and not Players:GetPlayerFromCharacter(child) then
				local name = string.lower(child.Name)
				local npc = string.match(name, "^scp%d+$") ~= nil or string.find(name, "zombie") ~= nil or string.find(name, "corpse") ~= nil
				local humanoid = child:FindFirstChild("Humanoid")
				if npc and humanoid and humanoid.Health > 0 then
					table.insert(cache, child)
				end
			end
		end
	end

	-- target selection --------------------------------------------------------------------------------------------------------
	-- returns the best target (a Player, or a zombie model) and the position to aim at
	function F.selectTarget()
		local cameraPosition = workspace.CurrentCamera.CFrame.Position
		local best = { Killer = nil, Survivor = nil, Zombie = nil }
		local bestDistance = { Killer = math.huge, Survivor = math.huge, Zombie = math.huge }
		local function offer(kind, entity, position, distance)
			if distance > (S.ToF_MaxDistance or 1000) then
				return
			end
			if distance < bestDistance[kind] then
				bestDistance[kind] = distance
				best[kind] = { ent = entity, pos = position }
			end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			if F.isValidPlayer(player) and F.isAllowedSide(player) then
				local position = F.leadPosition(player)
				if position and F.insideFov(position) then
					local kind = isKiller(player) and "Killer" or "Survivor"
					offer(kind, player, position, (position - cameraPosition).Magnitude)
				end
			end
		end
		if type(S.ToF_Target) == "table" and S.ToF_Target.Zombie then
			F.refreshZombieCache()
			for _, model in ipairs(S.ToF_ZombieTargetCache) do
				if model and model.Parent and F.isValidZombie(model) then
					local position = F.aimPosition(model)
					if position and F.insideFov(position) then
						offer("Zombie", model, position, (position - cameraPosition).Magnitude)
					end
				end
			end
		end
		local priority = S.ToF_Priority
		if priority and best[priority] then
			return best[priority].ent, best[priority].pos
		end
		local nearest, entity, position = math.huge, nil, nil
		for kind, found in pairs(best) do
			if found and bestDistance[kind] < nearest then
				nearest, entity, position = bestDistance[kind], found.ent, found.pos
			end
		end
		return entity, position
	end

	-- the recorded target ------------------------------------------------------------------------------------------------------
	function F.getRecord()
		return record
	end

	function F.clearRecord()
		record = nil
		S._cachedBestPlayer = nil
		S._cachedBestPos = nil
		S._cachedOrigin = nil
	end

	-- one frame: records the best target while the item is held (called every RenderStepped)
	function F.renderStep()
		camera = workspace.CurrentCamera
		local character = LocalPlayer.Character
		local item = F.getEquippedItem(character)
		local aimPosition
		if (S.ToF_SilentAim or S.ToF_ShootEverywhere) and getRole() == "Survivor" then
			if item then
				local target, position = F.selectTarget()
				local targetModel = target and (target:IsA("Player") and target.Character or target)
				local part = targetModel and (targetModel:FindFirstChild(S.ToF_AimPart) or targetModel:FindFirstChild("HumanoidRootPart"))
				local origin = part and position and F.muzzleOrigin(character) or nil
				if part and origin then
					if position then
						record = record or {}
						record.Character, record.Item, record.Target, record.Part = character, item, targetModel, part
						record.Player = target:IsA("Player") and target or nil
						record.Origin, record.Lead, record.Time = origin, position - part.Position, os.clock()
						S._cachedBestPlayer = target
						S._cachedBestPos = position
						S._cachedOrigin = origin
					else
						F.clearRecord()
					end
				else
					F.clearRecord()
				end
				aimPosition = position
			else
				F.clearRecord()
			end
		else
			F.clearRecord()
		end
		if S._tofJustFired then
			S._tofJustFired = false
		end
		lastAimPosition = aimPosition
	end

	-- the shot redirect (host function tofRedirect) -------------------------------------------------------------------------
	-- args is the packed argument list of the item's Fire call: { item, direction, ..., n = count }; returns args
	function F.redirect(args)
		local rec = record
		if library.Unloaded then
			return args
		elseif S.ToF_SilentAim then
			if rec then
				if os.clock() - rec.Time > M.RecordTimeout then
					return args
				end
			else
				return args
			end
		else
			return args
		end
		local character = LocalPlayer.Character
		if character ~= rec.Character then
			return args
		elseif getRole() ~= "Survivor" then
			return args
		end
		if not character:IsDescendantOf(workspace) then
			return args
		end
		if F.getEquippedItem(character) ~= rec.Item then
			return args
		elseif typeof(args[1]) ~= "Instance" then
			return args
		elseif not (args[1] == rec.Item or args[1]:IsDescendantOf(rec.Item)) then
			return args
		end
		if args.n < 2 then
			return args
		elseif typeof(args[2]) ~= "Vector3" then
			return args
		end
		local target = rec.Target
		if not target or not target:IsDescendantOf(workspace) then
			return args
		end
		if not rec.Part.Parent or not rec.Part:IsDescendantOf(target) then
			return args
		end
		if rec.Player then
			if rec.Player.Character ~= target then
				return args
			elseif not F.isValidPlayer(rec.Player) or not F.isAllowedSide(rec.Player) then
				return args
			end
		end
		if not rec.Player and not F.isValidZombie(target) then
			return args
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return args
		end
		local origin = F.muzzleOrigin(character)
		if not origin then
			return args
		end
		local delta = rec.Part.Position + rec.Lead - origin
		local distance = delta.Magnitude
		if distance ~= distance or distance <= 0.001 or distance >= math.huge then
			return args
		end
		args[2] = delta / distance
		S._tofJustFired = true
		return args
	end

	-- shoot everywhere: clears everything that blocks the item from firing, every heartbeat ----------------------------------
	function F.shootEverywhereStep()
		if not S.ToF_ShootEverywhere then
			return
		end
		local character = LocalPlayer.Character
		if not character then
			return
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		pcall(function()
			if character:GetAttribute("IsCarried") then
				character:SetAttribute("IsCarried", false)
			end
			if character:GetAttribute("IsHooked") then
				character:SetAttribute("IsHooked", false)
			end
		end)
		if root then
			pcall(function()
				if collection:HasTag(root, "doing action") then
					collection:RemoveTag(root, "doing action")
				end
			end)
		end
		local interactable = character:FindFirstChild("CheckInterractable")
		if interactable then
			for _, name in ipairs(M.ShootEverywhereStates) do
				pcall(function()
					if interactable:GetAttribute(name) then
						interactable:SetAttribute(name, false)
					end
				end)
			end
		end
		pcall(function()
			if collection:HasTag(character, "Silenced") then
				collection:RemoveTag(character, "Silenced")
			end
		end)
		if humanoid then
			pcall(function()
				if humanoid.PlatformStand then
					humanoid.PlatformStand = false
				end
				if humanoid.Sit then
					humanoid.Sit = false
				end
			end)
			pcall(function()
				if humanoid.Health < humanoid.MaxHealth then
					humanoid.Health = humanoid.MaxHealth
				end
			end)
		end
	end

	-- toggles / callbacks ---------------------------------------------------------------------------------------------------
	local callbacks = {}
	F.callbacks = callbacks

	function callbacks.shootEverywhere(state)
		S.ToF_ShootEverywhere = state
		if state then
			if S._shootEverywhereConn then
				S._shootEverywhereConn:Disconnect()
			end
			S._shootEverywhereConn = RunService.Heartbeat:Connect(wrap(F.shootEverywhereStep))
			library:Notify("shoot everywhere: enabled", 2)
		else
			if S._shootEverywhereConn then
				S._shootEverywhereConn:Disconnect()
				S._shootEverywhereConn = nil
			end
			library:Notify("shoot everywhere: disabled", 2)
		end
	end

	function callbacks.silentAim(state)
		S.ToF_SilentAim = state
		if not state then
			F.stopVisuals()
			library:Notify("silent aim: disabled", 2)
			return
		end
		if S.AutoParryEnabled then
			S.AutoParryEnabled = false
			if options.AutoParry then
				options.AutoParry:SetValue(false)
			end
			library:Notify("auto parry: disabled", 2)
		end
		if getRole() ~= "Survivor" then
			library:Notify("silent aim: waiting for survivor role...", 3)
		end
		if not D.installHook("tof") then
			S.ToF_SilentAim = false
			task.delay(2, function()
				if F.getFireRemote() then
					library:Notify("silent aim: remote found! try enabling again.", 3)
				end
			end)
			return
		end
		F.startVisuals()
		library:Notify("silent aim: enabled", 2)
	end

	function callbacks.target(value)
		local set = {}
		if type(value) ~= "table" then
			if type(value) == "string" and value ~= "" then
				set[value] = true
			end
		else
			for key, flag in pairs(value) do
				if type(key) == "string" and flag then
					set[key] = true
				elseif type(key) == "number" and type(flag) == "string" then
					set[flag] = true
				end
			end
		end
		S.ToF_Target = set
	end

	function callbacks.priority(value)
		S.ToF_Priority = (type(value) == "string" and value ~= "") and value or nil
	end

	function callbacks.aimPart(value) S.ToF_AimPart = value end
	function callbacks.fov(value) S.ToF_FOV = value end
	function callbacks.lead(value) S.ToF_LeadPredict = value end

	-- custom visuals (FOV / snapline / tracer / hit sound) — not in the recovered capture; local Drawing layer
	local DrawingLib = D.drawing or (type(Drawing) == "table" and Drawing or nil)
	local fovCircle, snapLine, snapDot
	local activeTracers = {}

	local function worldToScreen(worldPos)
		local cam = workspace.CurrentCamera
		if not cam then return nil, false end
		local v, onScreen = cam:WorldToViewportPoint(worldPos)
		return Vector2.new(v.X, v.Y), onScreen and v.Z > 0
	end

	local function ensureDrawings()
		if not DrawingLib or type(DrawingLib.new) ~= "function" then return false end
		if not fovCircle then
			fovCircle = DrawingLib.new("Circle")
			fovCircle.Thickness = 1
			fovCircle.NumSides = 64
			fovCircle.Filled = false
			fovCircle.Transparency = 1
			fovCircle.Color = Color3.new(1, 1, 1)
			fovCircle.Visible = false
		end
		if not snapLine then
			snapLine = DrawingLib.new("Line")
			snapLine.Thickness = 1
			snapLine.Transparency = 1
			snapLine.Color = Color3.new(1, 0.2, 0.2)
			snapLine.Visible = false
		end
		if not snapDot then
			snapDot = DrawingLib.new("Circle")
			snapDot.Thickness = 1
			snapDot.NumSides = 16
			snapDot.Filled = true
			snapDot.Radius = 4
			snapDot.Transparency = 1
			snapDot.Color = Color3.new(1, 0.2, 0.2)
			snapDot.Visible = false
		end
		return true
	end

	local function destroyDrawings()
		if fovCircle then pcall(function() fovCircle:Remove() end) fovCircle = nil end
		if snapLine then pcall(function() snapLine:Remove() end) snapLine = nil end
		if snapDot then pcall(function() snapDot:Remove() end) snapDot = nil end
		for _, t in ipairs(activeTracers) do
			if t.line then pcall(function() t.line:Remove() end) end
		end
		table.clear(activeTracers)
	end

	local function fovRadiusPx()
		-- map degrees (1-180) to a screen-radius approximation from viewport centre
		local cam = workspace.CurrentCamera
		if not cam then return 120 end
		local deg = tonumber(S.ToF_FOV) or 180
		local half = cam.ViewportSize.Y * 0.5
		-- 180 deg -> full half-height*1.2, smaller FOV tighter circle
		return math.clamp(half * (deg / 90), 20, half * 1.4)
	end

	local function getFovColor()
		local opt = options.ToF_FOVColor
		if opt and opt.Value then return opt.Value end
		return Color3.new(1, 1, 1)
	end

	local function getTracerColor()
		local opt = options.ToF_TracerColor
		if opt and opt.Value then return opt.Value end
		return S.ToF_TracerColor or Color3.new(1, 0.196, 0.196)
	end

	function F.playHitSound()
		if not S.ToF_HitSound then return end
		local ids = S.ToF_HitSoundIds or {}
		local key = S.ToF_HitSoundSelect or "skeet"
		local id = ids[key] or S.ToF_HitSoundId or "rbxassetid://80461265049096"
		pcall(function()
			local parent = game:GetService("SoundService")
			local sound = Instance.new("Sound")
			sound.Name = "SixSenseToFHit"
			sound.SoundId = tostring(id)
			sound.Volume = math.clamp(tonumber(S.ToF_HitSoundVolume) or 1, 0, 10)
			sound.PlayOnRemove = false
			sound.Parent = parent
			sound.Ended:Once(function()
				pcall(function() sound:Destroy() end)
			end)
			sound:Play()
			task.delay(3, function()
				pcall(function()
					if sound.Parent then sound:Destroy() end
				end)
			end)
		end)
	end

	function F.spawnTracer(fromPos, toPos)
		if not S.ToF_BulletTracer then return end
		if not DrawingLib or type(DrawingLib.new) ~= "function" then return end
		local a, onA = worldToScreen(fromPos)
		local b, onB = worldToScreen(toPos)
		if not a or not b then return end
		local line = DrawingLib.new("Line")
		line.Thickness = 1.5
		line.Transparency = 1
		line.Color = getTracerColor()
		line.From = a
		line.To = b
		line.Visible = true
		local entry = { line = line, born = os.clock(), life = 0.35 }
		activeTracers[#activeTracers + 1] = entry
	end

	local function updateVisuals()
		if not ensureDrawings() then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local center = cam.ViewportSize * 0.5

		-- FOV circle
		if S.ToF_ShowFOV and S.ToF_SilentAim then
			fovCircle.Position = center
			fovCircle.Radius = fovRadiusPx()
			fovCircle.Color = getFovColor()
			fovCircle.Visible = true
		else
			fovCircle.Visible = false
		end

		-- snapline to last aim position / record
		local aimWorld = lastAimPosition
		if not aimWorld and record and record.Part and record.Part.Parent then
			aimWorld = record.Part.Position + (record.Lead or Vector3.new())
		end
		if S.ToF_SnapLine and S.ToF_SilentAim and aimWorld then
			local screen, onScreen = worldToScreen(aimWorld)
			if screen and onScreen then
				snapLine.From = Vector2.new(center.X, cam.ViewportSize.Y)
				snapLine.To = screen
				snapLine.Color = getTracerColor()
				snapLine.Visible = true
				snapDot.Position = screen
				snapDot.Color = getTracerColor()
				snapDot.Visible = true
			else
				snapLine.Visible = false
				snapDot.Visible = false
			end
		else
			snapLine.Visible = false
			snapDot.Visible = false
		end

		-- fade tracers
		local now = os.clock()
		local i = 1
		while i <= #activeTracers do
			local t = activeTracers[i]
			local age = now - t.born
			if age >= t.life then
				pcall(function() t.line:Remove() end)
				table.remove(activeTracers, i)
			else
				t.line.Transparency = 1 - (age / t.life)
				-- refresh endpoints if possible is skipped; static flash
				i += 1
			end
		end
	end

	-- wrap redirect to fire hit sound + tracer on successful rewrite
	local baseRedirect = F.redirect
	function F.redirect(args)
		local before = args and args[2]
		local out = baseRedirect(args)
		if S._tofJustFired then
			F.playHitSound()
			local rec = record
			if rec and rec.Origin and rec.Part then
				F.spawnTracer(rec.Origin, rec.Part.Position + (rec.Lead or Vector3.new()))
			end
		end
		return out
	end

	function callbacks.showFov(value)
		S.ToF_ShowFOV = value == true
	end
	function callbacks.snapLine(value)
		S.ToF_SnapLine = value == true
	end
	function callbacks.hitSound(value)
		S.ToF_HitSound = value == true
	end
	function callbacks.hitSoundSelect(value)
		if type(value) == "table" then value = value[1] end
		S.ToF_HitSoundSelect = tostring(value or "skeet")
	end
	function callbacks.bulletTracer(value)
		S.ToF_BulletTracer = value == true
	end
	function callbacks.tracerEffect(value)
		if type(value) == "table" then value = value[1] end
		S.ToF_TracerEffect = tostring(value or "Classic")
	end

	-- the render connection (visual start / stop) ----------------------------------------------------------------------------
	function F.startVisuals()
		if S.ToF_VisualConn then
			return
		end
		S.ToF_VisualConn = RunService.RenderStepped:Connect(wrap(function()
			F.renderStep()
			updateVisuals()
		end))
	end

	function F.stopVisuals()
		if S.ToF_VisualConn then
			S.ToF_VisualConn:Disconnect()
			S.ToF_VisualConn = nil
		end
		F.clearRecord()
		S._tofJustFired = false
		if fovCircle then fovCircle.Visible = false end
		if snapLine then snapLine.Visible = false end
		if snapDot then snapDot.Visible = false end
		for _, t in ipairs(activeTracers) do
			if t.line then pcall(function() t.line:Remove() end) end
		end
		table.clear(activeTracers)
	end

	function F.unload()
		F.stopVisuals()
		destroyDrawings()
		S.ToF_SilentAim = false
		S.ToF_ShootEverywhere = false
		if S.ToF_RealBulletConn then
			S.ToF_RealBulletConn:Disconnect()
			S.ToF_RealBulletConn = nil
		end
		if S._shootEverywhereConn then
			S._shootEverywhereConn:Disconnect()
			S._shootEverywhereConn = nil
		end
	end

	return F
end

return M

end

Modules.VeilSilentAim = function()
-- VeilSilentAim (reconstruction)
--
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos of the
-- "Spear Silent Aim" feature (Violence District, playing Veil). Shared state lives on the settings table
-- (_G.GameFeatureState in the original); this module reads and writes the same keys.
--
-- D (dependencies, supplied by the host script):
--   settings           shared settings table (defaults in M.Defaults, apply with M.applyDefaults)
--   LocalPlayer        local player
--   Players            Players service
--   ReplicatedStorage  ReplicatedStorage
--   getRole()          returns "Survivor" / "Killer" / "Spectator"
--   isKiller(plr)      true when plr is on the killer side
--   gameState          optional table with .PlayerStatuses[player] -> "Dead" / "Knocked" / "Hooked" / "Carried" ...
--   library            table with .Unloaded, :Notify(text, seconds), :OnUnload(fn)
--   options            optional table of the UI controls by flag name (Options.SpearFOV, ...)
--   getTofRemote()     optional, host-provided: returns the Trial-of-Fire remote while the item is equipped (shared hook)
--   tofRedirect(args)  optional, host-provided: rewrites the packed arguments of a Trial-of-Fire shot in place
--   executor           optional table overriding hookmetamethod / getnamecallmethod / setnamecallmethod / newcclosure /
--                      Drawing (defaults to the globals of the same names)
--
-- The premium gate (validator, HWID / key checks) is not part of this file. The two controls that carry
-- `` are data only here; the host decides whether they are unlocked.

local M = {}

M.Defaults = {
	SpearAimbotEnabled = false,
	SpearFOV = 180,
	SpearShowFOV = false,
	SpearTargetPriority = "Nearest",
	SpearGravity = 49.05,
	SpearSpeed = 180,
	SpearSmartPrediction = false,
	SpearAimHead = false,
	SpearSnaplineEnabled = true,
	SpearThruWallEnabled = false,
	_lastSpearSpeed = 180,
	_lastSpearGravityHalf = 49.05,
	_cachedSpearTarget = nil,
	_cachedSpearAimDir = nil,
	_cachedSpearRemote = nil,
	Veil_HookInstalled = false,
	_spearCacheFrame = 0,
	_spearCalibrationInstalled = false,
	_gfc_lastSpear = 0,
}

M.TargetPriorities = { "Nearest", "Farthest", "Lowest HP", "Highest HP" }

M.ActiveColor = { 0.5411764979362488, 0.16862745583057404, 0.886274516582489 } -- snapline / dot default (purple)

-- the controls of the Veil card, as data (building them is the host UI library's job)
M.Controls = {
	{
		Flag = "SpearAimbotToggle", Kind = "Toggle", Text = "Spear Silent Aim", Default = false,
		Tooltip = "aim spear throws at survivors while playing veil.", Callback = "toggle",
	},
	{
		Flag = "SpearAimbotKey", Kind = "KeyPicker", Parent = "SpearAimbotToggle", Default = "None",
		Text = "Veil Silent Aim", Mode = "Toggle", SyncToggleState = true,
	},
	{
		Flag = "SpearShowFOV", Kind = "Toggle", Text = "Show FOV Circle", Default = false,
		Callback = "showFov", Tooltip = "draw the spear aim FOV circle on screen.",
	},
	{
		Flag = "SpearFOV", Kind = "Slider", Text = "FOV", Default = 180, Min = 1, Max = 180, Rounding = 0,
		Suffix = " deg", Compact = true, Callback = "fov",
		Tooltip = "adjust how widely spear aim searches for targets around you.",
	},
	{
		Flag = "SpearPredictionPreset", Kind = "Dropdown", Text = "Preset", Values = { "Smart Prediction", "Custom" },
		Default = "Custom", Callback = "preset",
		Tooltip = "choose automatic aiming adjustments or customize them yourself.",
	},
	{
		Flag = "SpearAimPart", Kind = "Dropdown", Values = { "Body", "Head" }, Default = "Body", Compact = true,
		Callback = "aimPart", Tooltip = "pick where the spear lands",
	},
	{
		Flag = "SpearTargetPriority", Kind = "Dropdown", Text = "Target Priority", Default = "Nearest",
		Values = M.TargetPriorities, Callback = "priority", Tooltip = "choose how spear targets are prioritized.",
	},
	{
		Flag = "SpearSpeed", Kind = "Slider", Text = "Spear Speed", Default = 180, Min = 1, Max = 500, Rounding = 1,
		Suffix = "", Compact = true, Callback = "speed",
		Tooltip = "adjust spear aim for faster or slower moving targets.",
	},
	{
		Flag = "SpearGravity", Kind = "Slider", Text = "Spear Gravity", Default = 49.05, Min = 0, Max = 500, Rounding = 2,
		Suffix = "", Compact = true, Callback = "gravity",
		Tooltip = "adjust the spear aim height for your preferred accuracy.",
	},
	{
		Flag = "SpearThruWall", Kind = "Toggle", Text = "Through the Veil", Default = false, Callback = "thruWall",
		Tooltip = "allow targeting behind obstacles; spears may still be blocked.",
	},
	{
		Flag = "SpearSnapline", Kind = "Toggle", Default = true, Callback = "snapline",
		Tooltip = "show a line and ring on the selected spear target.",
	},
	{ Flag = "SpearSnaplineLineColor", Kind = "ColorPicker", Parent = "SpearSnapline", Title = "snapline line color", Default = M.ActiveColor, Callback = "lineColor" },
	{ Flag = "SpearSnaplineFillColor", Kind = "ColorPicker", Parent = "SpearSnapline", Title = "snapline fill color", Default = M.ActiveColor, Callback = "fillColor" },
	{ Flag = "SpearSnaplineOutlineColor", Kind = "ColorPicker", Parent = "SpearSnapline", Title = "snapline outline color", Default = { 1, 1, 1 }, Callback = "outlineColor" },
}

function M.applyDefaults(S)
	for key, value in pairs(M.Defaults) do
		if value ~= nil then
			S[key] = value
		end
	end
	return S
end

-- ============================================================================================
-- the feature
-- ============================================================================================

M.Installers = {}

function M.new(D)
	local S = D.settings
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local library = D.library or D.lifecycle
	local executor = D.executor or {}

	local F = {}

	-- per-feature state that is not on the settings table
	local charge = nil -- { Character, Sequence, StartedAt } of the spear charge in progress
	local velocityCache = setmetatable({}, { __mode = "k" }) -- hrp -> { Position, At, Velocity }
	local spearRemoteCache = nil -- remote seen by the namecall hook
	local tofRemoteCache = nil
	local oldNamecall = nil
	local namecallHandler = nil
	local characterRemoving = nil

	local function executorFunction(name)
		if executor[name] ~= nil then
			return executor[name]
		end
		return getfenv and getfenv()[name] or _G[name]
	end

	-- --------------------------------------------------------------------------------------
	-- can the local player throw a spear right now
	-- --------------------------------------------------------------------------------------
	function F.canUseVeilSpear()
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local unloaded = library.Unloaded
		local allowed
		if unloaded then
			allowed = not unloaded
		else
			allowed = D.getRole() == "Killer"
		end
		return allowed
			and character ~= nil
			and character:IsDescendantOf(workspace)
			and humanoid ~= nil
			and humanoid.Health > 0
			and (character:GetAttribute("Veil") == true or character:GetAttribute("MorphedKiller") == "Veil")
	end

	-- --------------------------------------------------------------------------------------
	-- target selection helpers
	-- --------------------------------------------------------------------------------------
	local DisablingAttributes = {
		"Knocked", "Downed", "IsDowned", "Hooked", "IsHooked", "Carried", "IsCarried", "BeingCarried",
	}

	-- survivors that are up and can be hit
	function F.isValidSpearTarget(player)
		if not player then
			return false
		end
		if player == LocalPlayer then
			return false
		end
		if D.isKiller(player) then
			return false
		end
		local character = player.Character
		if not character then
			return false
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return false
		end
		if humanoid.Health <= 0 then
			return false
		end
		for _, attribute in ipairs(DisablingAttributes) do
			if character:GetAttribute(attribute) then
				return false
			end
		end
		if humanoid.Health <= 5 then
			return false
		end
		local state = D.gameState
		local status = state and state.PlayerStatuses and state.PlayerStatuses[player]
		if status == "Dead" or status == "Knocked" or status == "Hooked" or status == "Carried" then
			return false
		end
		return true
	end

	-- inside the configured cone around the camera look direction
	function F.insideSpearFov(position)
		local camera = workspace.CurrentCamera
		if not camera then
			return false
		end
		local offset = position - camera.CFrame.Position
		if offset.Magnitude <= 1.0e-6 then
			return true
		end
		local cosine = camera.CFrame.LookVector:Dot(offset.Unit)
		local angle = math.deg(math.acos(math.clamp(cosine, -1, 1)))
		return angle <= (S.SpearFOV or 180)
	end

	-- horizontal velocity of a root part, sampled from its movement between calls
	function F.estimateVelocity(root)
		local now, position, record = os.clock(), root.Position, velocityCache[root]
		if record then
			local dt = now - record.At
			if dt >= 0.004166666666666667 then -- 1/240 s
				local delta = position - record.Position
				record.Position = position
				record.At = now
				if dt > 0.25 then
					record.Velocity = Vector3.new(0, 0, 0)
					return Vector3.new(0, 0, 0)
				elseif delta.Magnitude > math.max(6, 80 * dt) then
					record.Velocity = Vector3.new(0, 0, 0)
					return Vector3.new(0, 0, 0)
				end
				record.Velocity = Vector3.new(delta.X / dt, 0, delta.Z / dt)
				if record.Velocity.Magnitude > 80 then
					record.Velocity = Vector3.new(0, 0, 0)
				end
			end
			return record.Velocity
		end
		local reported = root.AssemblyLinearVelocity
		local flat = Vector3.new(reported.X, 0, reported.Z)
		local velocity
		if flat.Magnitude <= 80 then
			velocity = flat
		else
			velocity = Vector3.new(0, 0, 0)
		end
		velocityCache[root] = { Position = position, At = now, Velocity = velocity }
		return velocity
	end

	-- --------------------------------------------------------------------------------------
	-- ballistic solver
	--
	-- the spear leaves `origin` at `speed` along the returned direction, falls with 1/2 g = halfG and
	-- lives S._spearMaxLife seconds; its flight time t satisfies |d + v t + (0, h t^2, 0)| = speed t + spawnOffset
	-- (d = target - origin, v = target velocity, h = halfG). squared that is a quartic in t. the smallest root
	-- inside (0, maxLife] is found by bracketing between the stationary points of the quartic and bisecting.
	-- returns (unit direction, t) or nil when unreachable.
	-- --------------------------------------------------------------------------------------
	function F.solveSpear(origin, target, speed, halfG, spawnOffset, targetVelocity)
		if speed then
			if speed <= 0 then
				return nil
			elseif speed >= math.huge then
				return nil
			end
		else
			return nil
		end
		local d = target - origin
		local v = targetVelocity or Vector3.new(0, 0, 0)
		local maxLife = S._spearMaxLife or 4
		local h = math.max(0, halfG)
		local c4 = h * h
		local c3 = 2 * v.Y * h
		local c2 = v:Dot(v) + 2 * d.Y * h - speed * speed
		local c1 = 2 * d:Dot(v) - 2 * speed * spawnOffset
		local c0 = d:Dot(d) - spawnOffset * spawnOffset
		if c0 <= 0 then
			return nil
		elseif maxLife <= 0 then
			return nil
		end

		local function quartic(t)
			return (((c4 * t + c3) * t + c2) * t + c1) * t + c0
		end
		local function derivative(t)
			return ((4 * c4 * t + 3 * c3) * t + 2 * c2) * t + c1
		end

		-- first root of the quartic in [lo, hi] (the quartic is positive before the first crossing)
		local function firstRoot(lo, hi)
			if quartic(hi) > 0 then
				return nil
			end
			for _ = 1, 36 do
				local mid = (lo + hi) * 0.5
				if quartic(mid) > 0 then
					lo = mid
				else
					hi = mid
				end
			end
			local t = (lo + hi) * 0.5
			return (d + v * t + Vector3.new(0, h * t * t, 0)).Unit, t
		end

		-- inflection points (roots of the second derivative) split [0, maxLife] into monotone-derivative pieces
		local first, second
		if c4 > 0 then
			local discriminant = 36 * c3 * c3 - 96 * c4 * c2
			if discriminant > 0 then
				local root = math.sqrt(discriminant)
				local low, high = (-6 * c3 - root) / (24 * c4), (-6 * c3 + root) / (24 * c4)
				if low > 0 then
					if low < maxLife then
						first = low
					else
						first = maxLife
					end
				else
					first = maxLife
				end
				if high > 0 then
					if high < maxLife then
						if first == maxLife then
							first, second = high, maxLife
						else
							second = high
						end
					else
						second = maxLife
					end
				else
					second = maxLife
				end
			else
				first, second = maxLife, maxLife
			end
		else
			if c3 ~= 0 then
				local point = -c2 / (3 * c3)
				if point > 0 then
					if point < maxLife then
						first = point
					else
						first = maxLife
					end
				else
					first = maxLife
				end
			else
				first = maxLife
			end
			second = maxLife
		end

		local bounds = { first, second, maxLife }
		local previous, searchFrom = 0, 0
		for i = 1, 3 do
			local limit = bounds[i]
			if limit > previous then
				local atPrevious = derivative(previous)
				if atPrevious * derivative(limit) < 0 then
					-- the derivative changes sign inside (previous, limit]: bisect for the extremum
					local lo, hi = previous, limit
					for _ = 1, 36 do
						local mid = (lo + hi) * 0.5
						if derivative(mid) * atPrevious > 0 then
							lo = mid
						else
							hi = mid
						end
					end
					local extremum = (lo + hi) * 0.5
					local direction, t = firstRoot(searchFrom, extremum)
					if direction then
						return direction, t
					end
					searchFrom = extremum
				end
				previous = limit
			end
		end
		return firstRoot(searchFrom, maxLife)
	end

	-- --------------------------------------------------------------------------------------
	-- charge speed
	--
	-- with no argument: the speed the spear would have if thrown now (smart prediction).
	-- with a packet ({ Sequence, ReleasedAt, ... }): the speed of that release, or nil when it does not match
	-- the charge we saw start
	-- --------------------------------------------------------------------------------------
	function F.spearChargeSpeed(packet)
		local speed = S._spearNativeSpeed or 180
		if not packet then
			if charge then
				if charge.Character == LocalPlayer.Character then
					local held = (workspace:GetServerTimeNow() - charge.StartedAt) * speed
					local minimum = speed * (S._spearMinimumCharge or 0.3)
					return math.clamp(held, minimum, speed)
				end
			end
			return speed
		end
		if charge then
			if charge.Character ~= LocalPlayer.Character then
				return nil
			elseif packet.Sequence ~= charge.Sequence then
				return nil
			elseif type(packet.ReleasedAt) ~= "number" then
				return nil
			end
		else
			return nil
		end
		local held = packet.ReleasedAt - charge.StartedAt
		if held ~= held then
			return nil
		elseif held < 0 then
			return nil
		elseif held > 30 then
			return nil
		end
		return math.clamp(held * speed, 1, speed)
	end

	-- --------------------------------------------------------------------------------------
	-- aim computation (fills the cache the hook and the snapline read)
	-- --------------------------------------------------------------------------------------
	local function clearAim()
		S._cachedSpearTarget = nil
		S._cachedSpearAimDir = nil
	end

	local function clearTarget()
		S._cachedSpearTarget = nil
		S._cachedSpearAimDir = nil
		S._cachedSpearAimPos = nil
		S._cachedSpearLaunchPos = nil
	end

	local function priorityKey(priority, health, distance)
		if priority == "Lowest HP" then
			return health
		elseif priority == "Highest HP" then
			return -health
		elseif priority == "Farthest" then
			return -distance
		end
		return distance
	end

	function F.computeSpearAim(originOverride, speedOverride)
		S._cachedSpearAimDir = nil
		S._cachedSpearAimPos = nil
		S._cachedSpearLaunchPos = nil
		S._cachedSpearTarget = nil
		S._cachedSpearLeadInfo = nil
		S._spearVisualTarget = nil

		local enabled = S.SpearAimbotEnabled
		if enabled then
			if not S.CanUseVeilSpear() then
				clearAim()
				return
			end
		else
			clearAim()
			return
		end
		if D.getRole() ~= "Killer" then
			clearAim()
			return
		end
		local localRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if not localRoot then
			clearAim()
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end

		local origin = originOverride or camera.CFrame.Position
		local speed = speedOverride
		if not speed then
			if S.SpearSmartPrediction then
				speed = F.spearChargeSpeed() or (S._spearNativeSpeed or 180)
			else
				speed = S._spearNativeSpeed or 180
			end
		end
		local halfG = S._lastSpearGravityHalf or 49.05
		local spawnOffset = S._spearSpawnOffset or 3
		local priority = S.SpearTargetPriority or "Nearest"
		local players = Players:GetPlayers()

		-- `nearest` is the best candidate before reachability / wall checks (it only drives the snapline);
		-- `best` is the best one the spear can actually reach
		local nearestKey, nearestDistance, nearest = math.huge, math.huge, nil
		local bestKey, bestDistance, best, bestDir, bestTime, bestVelocity = math.huge, math.huge, nil, nil, nil, nil

		for _, player in ipairs(players) do
			if F.isValidSpearTarget(player) then
				local root = player.Character:FindFirstChild("HumanoidRootPart")
				if root then
					local head = S.SpearAimHead and player.Character:FindFirstChild("Head")
					local aimPoint
					if S.SpearAimHead then
						aimPoint = head and head.Position or root.Position + Vector3.new(0, 1.5, 0)
					else
						aimPoint = root.Position - Vector3.new(0, 0.5, 0)
					end
					if F.insideSpearFov(aimPoint) then
						local distance = (root.Position - localRoot.Position).Magnitude
						local health = player.Character:FindFirstChildOfClass("Humanoid").Health
						local key = priorityKey(priority, health, distance)
						if key < nearestKey then
							nearestKey, nearestDistance, nearest = key, distance, player
						elseif key == nearestKey then
							if distance < nearestDistance then
								nearestKey, nearestDistance, nearest = key, distance, player
							end
						end

						local velocity
						if S.SpearSmartPrediction then
							velocity = F.estimateVelocity(root)
						else
							velocity = Vector3.new(0, 0, 0)
						end
						local direction, flightTime = F.solveSpear(origin, aimPoint, speed, halfG, spawnOffset, velocity)
						local reachable = direction ~= nil
						if reachable then
							if not S.SpearThruWallEnabled then
								local params = RaycastParams.new()
								params.FilterType = Enum.RaycastFilterType.Exclude
								params.FilterDescendantsInstances = { LocalPlayer.Character, player.Character }
								if workspace:Raycast(localRoot.Position, root.Position - localRoot.Position, params) then
									reachable = false
								end
							end
						end
						if reachable then
							local currentHealth = player.Character:FindFirstChildOfClass("Humanoid").Health
							local candidateKey = priorityKey(priority, currentHealth, distance)
							local better = false
							if candidateKey < bestKey then
								better = true
							elseif candidateKey == bestKey then
								if distance < bestDistance then
									better = true
								elseif distance == bestDistance then
									if best then
										better = player.UserId < best.UserId
									else
										better = true
									end
								end
							end
							if better then
								bestKey, bestDistance, best = candidateKey, distance, player
								bestDir, bestTime, bestVelocity = direction, flightTime, velocity
							end
						end
					end
				end
			end
		end

		S._spearVisualTarget = best or nearest
		if not (best and best.Character) then
			clearTarget()
			return
		end
		local targetRoot = best.Character:FindFirstChild("HumanoidRootPart")
		local targetHumanoid = best.Character:FindFirstChildOfClass("Humanoid")
		if not targetRoot then
			clearTarget()
			return
		end
		S._cachedSpearTarget = best

		local launch = originOverride or camera.CFrame.Position + camera.CFrame.LookVector * (S._spearSpawnOffset or 3)
		local aimPoint
		if S.SpearAimHead then
			local head = best.Character:FindFirstChild("Head")
			aimPoint = head and head.Position or targetRoot.Position + Vector3.new(0, 1.5, 0)
		else
			aimPoint = targetRoot.Position - Vector3.new(0, 0.5, 0)
		end
		local leadSpeed, leadGravity
		if S.SpearSmartPrediction then
			leadGravity = S._lastSpearGravityHalf or 49.05
			leadSpeed = speed
		else
			leadSpeed, leadGravity = S.SpearSpeed, S.SpearGravity
		end

		if S.SpearSmartPrediction then
			S._cachedSpearAimDir = bestDir
			S._cachedSpearAimPos = aimPoint + bestVelocity * bestTime
			S._cachedSpearLaunchPos = origin + bestDir * spawnOffset
			S._cachedSpearLeadInfo = {
				speed = leadSpeed,
				halfG = leadGravity,
				targetVel = bestVelocity.Magnitude,
				t = bestTime,
				reachable = true,
				dist = (aimPoint - origin).Magnitude,
			}
			return
		end

		-- custom preset: lead the target with its current horizontal velocity and iterate the drop
		local velocity = Vector3.new(0, 0, 0)
		if targetRoot.AssemblyLinearVelocity.Magnitude > 1 then
			local reported = targetRoot.AssemblyLinearVelocity
			velocity = Vector3.new(reported.X, 0, reported.Z)
		else
			if targetHumanoid then
				if targetHumanoid.MoveDirection.Magnitude > 0.1 then
					local walkSpeed = targetHumanoid.WalkSpeed or 16
					velocity = targetHumanoid.MoveDirection.Unit * walkSpeed
				end
			end
		end
		local point = aimPoint
		local flight, horizontal, cosElevation = 0, 0, 1
		for _ = 1, 6 do
			local fromCamera = point - camera.CFrame.Position
			if not originOverride then
				if fromCamera.Magnitude > 0.001 then
					launch = camera.CFrame.Position + fromCamera.Unit * (S._spearSpawnOffset or 3)
				end
			end
			local toPoint = point - launch
			local flat = Vector3.new(toPoint.X, 0, toPoint.Z).Magnitude
			local total = toPoint.Magnitude
			local cosine
			if total > 0.001 then
				cosine = flat / total
			else
				cosine = 1
			end
			if cosine < 0.2 then
				cosine = 0.2
			end
			local effectiveSpeed = leadSpeed * cosine
			local t = flat / math.max(1, effectiveSpeed)
			local led = aimPoint + velocity * t
			local drop = leadGravity * t * t
			point, flight, horizontal, cosElevation = led + Vector3.new(0, drop, 0), t, flat, cosine
		end
		S._cachedSpearAimDir = (point - launch).Unit
		S._cachedSpearAimPos = aimPoint + velocity * flight
		S._cachedSpearLaunchPos = launch
		S._cachedSpearLeadInfo = {
			speed = leadSpeed,
			halfG = leadGravity,
			targetVel = velocity.Magnitude,
			t = flight,
			dist = horizontal,
			cosElev = cosElevation,
		}
	end

	-- every second call recomputes the aim (called from the heartbeat dispatcher)
	function F.updateSpearAimCache()
		S._spearCacheFrame = (S._spearCacheFrame or 0) + 1
		if S._spearCacheFrame < 2 then
			return
		end
		S._spearCacheFrame = 0
		F.computeSpearAim()
	end

	-- the spear part of the heartbeat dispatcher: every 0.05 s run the cache update under a protected call
	function F.safeRun(fn, name)
		if type(fn) == "function" then
			local ok = pcall(fn)
			if not ok then
				if library then
					if library.Notify then
						library:Notify(name .. " err", 3)
					end
				end
			end
		end
	end

	function F.heartbeat()
		local now = tick()
		if now - S._gfc_lastSpear >= 0.05 then
			S._gfc_lastSpear = now
			F.safeRun(S.UpdateSpearAimCacheFn, "UpdateSpearAimCache")
		end
	end

	-- --------------------------------------------------------------------------------------
	-- game constants and remotes
	-- --------------------------------------------------------------------------------------
	local function path(root, ...)
		local node = root
		for _, name in ipairs({ ... }) do
			if not node then
				return node
			end
			node = node:FindFirstChild(name)
		end
		return node
	end

	function F.getSpearRemote()
		local cached = S._cachedSpearRemote
		if cached and cached.Parent then
			return cached
		end
		local remote = path(D.ReplicatedStorage, "Remotes", "Killers", "Veil", "Spearthrow")
		if remote and remote:IsA("RemoteEvent") then
			S._cachedSpearRemote = remote
			return remote
		end
		S._cachedSpearRemote = nil
		return nil
	end

	-- reads the game's own spear constants and follows launch events to learn the real speed (once).
	-- every step is optional: a missing module or remote only skips that step
	function F.calibrate()
		if S._spearCalibrationInstalled then
			return
		end
		local RS = D.ReplicatedStorage
		local modules = RS:FindFirstChild("Modules")

		local spearMath = path(modules, "Killers", "Veil", "SpearMath")
		if spearMath then
			local ok, data = pcall(require, spearMath)
			if ok and type(data) == "table" then
				S._lastSpearSpeed = data.Speed
				S._spearNativeSpeed = data.Speed
				S._spearMinimumCharge = data.MinimumChargeTime
				S._lastSpearGravityHalf = -data.Gravity.Y * 0.5
				S._spearSpawnOffset = data.SpawnOffset
				S._spearMaxLife = data.MaxLife
			end
		end

		if modules then
			local visuals = path(modules, "World", "ProjectileVisualsClient")
			if visuals then
				local ok, data = pcall(require, visuals)
				if ok and type(data) == "table" then
					S._spearViewDelay = data.viewDelay
				end
			end
		end

		local state = path(RS, "Remotes", "Killers", "Veil", "SpearState")
		if state and state:IsA("RemoteEvent") then
			S._spearCalibrationInstalled = true
			state.OnClientEvent:Connect(function(kind, data)
				if kind == "launch" then
					if type(data) == "table" and data.Source == LocalPlayer.Character then
						local speed = tonumber(data.Speed)
						if speed and speed > 0 and speed < math.huge then
							S._lastSpearSpeed = speed
						end
					end
				end
			end)
		end
	end

	-- remembers the start of a charge (from the SpearState remote we send ourselves)
	function F.observeSpearCharge(kind, sequence, startedAt)
		if kind == "charge" then
			if type(sequence) == "number" and type(startedAt) == "number" and startedAt == startedAt then
				if math.abs(startedAt - workspace:GetServerTimeNow()) < 2 then
					charge = { Character = LocalPlayer.Character, Sequence = sequence, StartedAt = startedAt }
				end
			end
		elseif kind == "cancel" then
			if charge and charge.Sequence == sequence then
				charge = nil
			end
		end
	end

	-- --------------------------------------------------------------------------------------
	-- shot interception
	-- --------------------------------------------------------------------------------------
	-- returns (origin, direction, kind) for the three argument shapes the remote has been seen with
	function F.parseShotArgs(args)
		local first = args[1]
		if type(first) == "table" then
			if typeof(first.Origin) == "Vector3" and typeof(first.Direction) == "Vector3" then
				return first.Origin, first.Direction, "packet"
			end
		else
			if typeof(first) == "Vector3" then
				if typeof(args[2]) == "Vector3" then
					return first, args[2], "pair"
				end
			end
			if typeof(first) == "Vector3" then
				if math.abs(first.Magnitude - 1) < 0.001 then
					return nil, first, "direction"
				end
			end
		end
		return nil
	end

	-- rewrites the arguments of a spear throw so it flies along the computed direction
	function F.redirectSpearShot(args)
		local origin, _, kind = F.parseShotArgs(args)
		if not kind then
			return args
		end
		if not S.SpearAimbotEnabled then
			return args
		end
		if not S.CanUseVeilSpear() then
			return args
		end
		local speed
		if S.SpearSmartPrediction then
			if kind == "packet" then
				speed = F.spearChargeSpeed(args[1])
			else
				speed = F.spearChargeSpeed(nil)
			end
			if not speed then
				S._cachedSpearTarget = nil
				S._cachedSpearAimDir = nil
				return args
			end
		end
		S.ComputeSpearAimNow(origin, speed)
		local direction = S._cachedSpearAimDir
		if not direction then
			return args
		end
		if kind == "packet" then
			local packet = table.clone(args[1])
			packet.Direction = direction
			if S._spearViewDelay then
				local ok, delay = pcall(S._spearViewDelay, packet.Origin, direction)
				if ok then
					packet.ViewDelay = delay
				end
			end
			if typeof(packet.Velocity) == "Vector3" then
				packet.Velocity = direction * packet.Velocity.Magnitude
			end
			args[1] = packet
		elseif kind == "pair" then
			args[2] = direction
		else
			args[1] = direction
		end
		return args
	end

	-- --------------------------------------------------------------------------------------
	-- the __namecall hook
	-- --------------------------------------------------------------------------------------
	local function makeNamecallHandler(spearState, spearRemoteCell)
		local getnamecallmethod = executorFunction("getnamecallmethod")
		local setnamecallmethod = executorFunction("setnamecallmethod")
		local function refreshTofRemote()
			if tofRemoteCache then
				if not tofRemoteCache.Parent then
					tofRemoteCache = D.getTofRemote()
				end
			else
				tofRemoteCache = D.getTofRemote()
			end
		end
		return function(self, ...)
			local method = getnamecallmethod()
			if method == "FireServer" then
				if self == spearState then
					if S.ObserveSpearCharge then
						if not library.Unloaded then
							pcall(S.ObserveSpearCharge, ...)
							setnamecallmethod(method)
							return oldNamecall(self, ...)
						end
					end
				end
			end
			if method == "FireServer" then
				if D.getTofRemote then
					refreshTofRemote()
					if tofRemoteCache then
						if self == tofRemoteCache then
							S._tofRecentFire = tick()
						end
					end
					if tofRemoteCache then
						if self == tofRemoteCache then
							local packed = table.pack(...)
							if D.tofRedirect then
								if pcall(D.tofRedirect, packed) then
									-- keep the rewritten arguments
								else
									packed = table.pack(...)
								end
							end
							setnamecallmethod(method)
							return oldNamecall(self, unpack(packed, 1, packed.n))
						end
					end
				end
				if spearRemoteCell.value then
					if not spearRemoteCell.value.Parent then
						spearRemoteCell.value = S.GetSpearRemote()
					end
				else
					spearRemoteCell.value = S.GetSpearRemote()
				end
				if not library.Unloaded then
					if spearRemoteCell.value then
						if self == spearRemoteCell.value then
							if S.SpearAimbotEnabled then
								local original = table.pack(...)
								local rewritten = table.clone(original)
								if S.RedirectSpearShot then
									local ok, err = pcall(S.RedirectSpearShot, rewritten)
									if not ok then
										warn("[Veil aim] " .. tostring(err))
										rewritten = original
									end
								end
								setnamecallmethod(method)
								return oldNamecall(self, unpack(rewritten, 1, rewritten.n))
							end
						end
					end
				end
			end
			setnamecallmethod(method)
			return oldNamecall(self, ...)
		end
	end

	-- installs the hook once; `kind` is "veil" (spear) or "tof" (shared with the Trial-of-Fire silent aim)
	function F.installSilentAimHook(kind)
		if S.ToF_HookInstalled then
			return true
		end
		local tofRemote = nil
		if D.getTofRemote then
			tofRemote = D.getTofRemote()
		end
		tofRemoteCache = tofRemote -- the handler's cache starts out with whatever the item lookup returned now
		if kind == "tof" then
			if not tofRemote then
				library:Notify("silent aim: equip item first!", 4)
				return false
			end
		end
		local hookmetamethod = executorFunction("hookmetamethod")
		local getnamecallmethod = executorFunction("getnamecallmethod")
		if typeof(hookmetamethod) == "function" then
			if typeof(getnamecallmethod) == "function" then
				local spearRemoteCell = { value = S.GetSpearRemote() }
				local spearState = path(D.ReplicatedStorage, "Remotes", "Killers", "Veil", "SpearState")
				local newcclosure = executorFunction("newcclosure")
				namecallHandler = newcclosure(makeNamecallHandler(spearState, spearRemoteCell))
				oldNamecall = hookmetamethod(game, "__namecall", namecallHandler)
				S.ToF_HookInstalled = true
				S.Veil_HookInstalled = true
				return true
			end
		end
		library:Notify("silent aim: failed, dont use trash executor", 4)
		return false
	end

	-- --------------------------------------------------------------------------------------
	-- UI callbacks (what the controls in M.Controls call)
	-- --------------------------------------------------------------------------------------
	local options = D.options or {}
	F.callbacks = {}

	-- waits (up to 5 s) for the hook installer to be published, then installs the hook
	local function prepareHook()
		local waited = 0
		while not S.InstallSilentAimHook and waited < 5 do
			task.wait(0.5)
			waited += 0.5
		end
		if not S.InstallSilentAimHook then
			library:Notify("Veil Silent Aim is unavailable in this session.", 3)
			return
		end
		if S.InstallSilentAimHook("veil") then
			library:Notify("Veil Silent Aim enabled.", 2)
		else
			library:Notify("Veil Silent Aim is getting ready.", 3)
		end
	end
	F.prepareHook = prepareHook

	function F.callbacks.toggle(value)
		S.SpearAimbotEnabled = value
		if options.SpearFOV then
			pcall(function() options.SpearFOV:SetVisible(value) end)
		end
		if options.SpearShowFOV then
			pcall(function() options.SpearShowFOV:SetVisible(value) end)
		end
		if value then
			if not S._veilSnapLine and not S._veilFovCircle then
				pcall(F.createSnapline)
			end
			task.spawn(prepareHook)
		else
			if S._veilFovCircle then S._veilFovCircle.Visible = false end
			library:Notify("veil silent aim: disabled", 2)
		end
	end

	function F.callbacks.showFov(value)
		S.SpearShowFOV = value == true
		if S.SpearShowFOV and not S._veilFovCircle then
			pcall(F.createSnapline)
		end
	end

	function F.callbacks.fov(value)
		S.SpearFOV = value
	end

	function F.callbacks.preset(value)
		S.SpearSmartPrediction = value == "Smart Prediction"
		local custom = not S.SpearSmartPrediction
		if options.SpearGravity then
			options.SpearGravity:SetVisible(custom)
		end
		if options.SpearSpeed then
			options.SpearSpeed:SetVisible(custom)
		end
	end

	function F.callbacks.aimPart(value)
		if value ~= nil then
			if value ~= "" then
				S.SpearAimHead = value == "Head"
				library:Notify("aim: " .. tostring(value):lower(), 2)
			end
		end
	end

	function F.callbacks.priority(value)
		if value == "Nearest" or value == "Farthest" or value == "Lowest HP" or value == "Highest HP" then
			S.SpearTargetPriority = value
			S.ComputeSpearAimNow()
		end
	end

	function F.callbacks.gravity(value)
		S.SpearGravity = value
	end

	function F.callbacks.speed(value)
		S.SpearSpeed = value
	end

	function F.callbacks.thruWall(value)
		S.SpearThruWallEnabled = value
		if value then
			library:Notify("through the veil: on", 2)
		else
			library:Notify("through the veil: off", 2)
		end
	end

	function F.callbacks.snapline(value)
		S.SpearSnaplineEnabled = value
		if not value then
			if S._veilSnapLine then
				S._veilSnapLine.Visible = false
			end
		end
	end

	function F.callbacks.lineColor(value)
		if S._veilSnapLine then
			S._veilSnapLine.Color = value
		end
	end

	function F.callbacks.fillColor(value)
		if S._veilTargetDot then
			S._veilTargetDot.Color = value
		end
	end

	function F.callbacks.outlineColor(value)
		if S._veilTargetOutline then
			S._veilTargetOutline.Color = value
		end
	end

	-- --------------------------------------------------------------------------------------
	-- snapline: a line from the bottom of the screen to the selected target, a dot and an outline ring
	-- --------------------------------------------------------------------------------------
	function F.createSnapline()
		local Drawing = executorFunction("Drawing") or Drawing
		if type(Drawing) ~= "table" or type(Drawing.new) ~= "function" then return end
		local color = Color3.new(M.ActiveColor[1], M.ActiveColor[2], M.ActiveColor[3])
		local line = Drawing.new("Line")
		line.Color = color
		line.Thickness = 1.5
		line.Transparency = 0.3
		line.Visible = false
		S._veilSnapLine = line
		local dot = Drawing.new("Circle")
		dot.Color = color
		dot.Thickness = 0
		dot.Filled = true
		dot.Radius = 5
		dot.Transparency = 0
		dot.Visible = false
		S._veilTargetDot = dot
		local outline = Drawing.new("Circle")
		outline.Color = Color3.new(1, 1, 1)
		outline.Thickness = 1.5
		outline.Filled = false
		outline.Radius = 7
		outline.Transparency = 0
		outline.Visible = false
		S._veilTargetOutline = outline
		local fov = Drawing.new("Circle")
		fov.Color = Color3.new(1, 1, 1)
		fov.Thickness = 1.5
		fov.Filled = false
		fov.NumSides = 64
		fov.Transparency = 0
		fov.Visible = false
		S._veilFovCircle = fov
	end

	function F.updateSnapline()
		local line, dot, outline = S._veilSnapLine, S._veilTargetDot, S._veilTargetOutline
		local fovCircle = S._veilFovCircle
		local camera = workspace.CurrentCamera
		if fovCircle and camera then
			if S.SpearShowFOV and S.SpearAimbotEnabled then
				local center = Vector2.new(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
				local deg = math.clamp(tonumber(S.SpearFOV) or 180, 1, 180)
				local halfRad = math.rad(math.min(deg, 179) * 0.5)
				local focal = (camera.ViewportSize.Y * 0.5) / math.tan(math.rad(camera.FieldOfView * 0.5))
				local radius = math.clamp(focal * math.tan(halfRad), 12, camera.ViewportSize.Magnitude)
				fovCircle.Position = center
				fovCircle.Radius = radius
				fovCircle.Transparency = 0
				fovCircle.Visible = true
			else
				fovCircle.Visible = false
			end
		end
		if not line then
			return
		end
		local target = S._cachedSpearTarget or S._spearVisualTarget
		if S.SpearAimbotEnabled then
			if S.CanUseVeilSpear() then
				if target then
					local character = target.Character
					if character then
						local root = character:FindFirstChild("HumanoidRootPart")
						if root and camera then
							local screen, onScreen = camera:WorldToViewportPoint(root.Position)
							if onScreen then
								local point = Vector2.new(screen.X, screen.Y)
								if S.SpearSnaplineEnabled then
									line.From = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y)
									line.To = point
									line.Visible = true
								else
									line.Visible = false
								end
								dot.Position = point
								dot.Visible = S._cachedSpearTarget == target and S._cachedSpearAimDir ~= nil
								outline.Position = point
								outline.Visible = true
								return
							end
						end
					end
				end
			end
		end
		line.Visible = false
		dot.Visible = false
		outline.Visible = false
	end

	-- one call per rendered frame: the snapline, then the parry radius warning if the parry feature is loaded
	function F.renderStep()
		pcall(F.updateSnapline)
		if S._UpdateLungeIndicator then
			pcall(S._UpdateLungeIndicator)
		end
	end

	function F.destroySnapline()
		for _, key in ipairs({ "_veilSnapLine", "_veilTargetDot", "_veilTargetOutline", "_veilFovCircle" }) do
			local drawing = S[key]
			if drawing then
				pcall(function()
					drawing:Remove()
				end)
				S[key] = nil
			end
		end
	end

	-- --------------------------------------------------------------------------------------
	-- character lifecycle
	-- --------------------------------------------------------------------------------------
	-- the local character is going away: the charge and the velocity samples belong to it
	function F.onCharacterRemoving()
		charge = nil
		table.clear(velocityCache)
	end

	function F.connect()
		characterRemoving = LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving)
		if library.OnUnload then
			library:OnUnload(F.unload)
		end
	end

	function F.unload()
		charge = nil
		table.clear(velocityCache)
		if characterRemoving then
			characterRemoving:Disconnect()
		end
	end

	-- publishes the entry points other parts of the script look up on the settings table
	function F.publish()
		S.GetSpearRemote = F.getSpearRemote
		S.ObserveSpearCharge = F.observeSpearCharge
		S.ComputeSpearAimNow = F.computeSpearAim
		S.RedirectSpearShot = F.redirectSpearShot
		S.UpdateSpearAimCacheFn = F.updateSpearAimCache
		S.CanUseVeilSpear = F.canUseVeilSpear
		S.InstallSilentAimHook = F.installSilentAimHook
		return F
	end

	for _, install in ipairs(M.Installers) do
		install(F, D)
	end
	return F
end

return M

end

Modules.AutoDodge = function()
-- AutoDodgeVeilSpear (reconstruction)
--
-- Watches Veil spears thrown at the local survivor, predicts where each one will pass and moves the character out of the
-- way. Plain Luau rewritten from the recovered readable natives and the lifted guest protos 495-499 (+102160) of the
-- "Auto Dodge Veil Spear" feature.
--
-- Three modes (the "Dodge Mode" dropdown):
--   Legit          steers the character's own movement input sideways (hooks the game's controls) and adds a small
--                  sprint boost while dodging
--   Blatant        short CFrame teleports out of the spear's path
--   Super Blatant  a bounded teleport burst, then a safe walk back to where it started
--
-- D (dependencies, supplied by the host script):
--   settings          shared settings table; .AutoDodgeVeilSpearMode is the dropdown control (:SetVisible)
--   library           .Unloaded, .Toggled, :Notify(text, seconds)
--   options           table of UI controls by flag; options.AutoDodgeVeilSpear:SetValue(false), options.AutoRun.Value
--   LocalPlayer, ReplicatedStorage, RunService, UserInputService
--   getRole()         "Survivor" / "Killer" / "Spectator"
--   host              optional table with the host's own movement helpers:
--                       host._isSpeedLocked()          true while the game locks sprint speed
--                       host.SetSpearDodgeEasy360(on)  tells the host a dodge is in progress
--
-- Globals used like the original: workspace, Instance (none), Vector3, CFrame, Enum, RaycastParams, os.clock, typeof,
-- getgc (optional executor function, used to find the game's sprint controller), game.

local M = {}

M.Interval = 1 / 30 -- seconds between planner runs (0.0333...)
M.Horizon = 0.65 -- how far ahead (seconds) a spear's path is considered
M.StopMemory = 6 -- seconds a stopped spear id is remembered
M.MaxTracked = 8 -- spears tracked at once
M.BurstStep = 0.06 -- seconds between the return-walk steps of a Super Blatant burst
M.BurstMaxSteps = 8
M.BurstReturnWindow = 1.5 -- seconds a burst may take to walk back
M.BurstEndAfter = 0.48 -- the walk back starts at the latest this long after the burst
M.BurstCooldown = 0.2 -- seconds between two teleports
M.MaxReturnDistance = 14 -- studs from the burst origin before the walk back is abandoned
M.ControllerScanInterval = 0.5 -- seconds between searches for the game's sprint controller
M.SpeedCap = 18 -- studs/second: the sprint boost never pushes past this
M.DefaultSprintMultiplier = 1.04
M.DefaultMode = "Legit"
M.Modes = { "Legit", "Blatant", "Super Blatant" }
M.SuperBlatantDistances = { 5, 6, 7 }
M.BlatantDistances = { 3, 4.5, 6 }

M.BodyParts = {
	"Head", "Torso", "UpperTorso", "LowerTorso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}
-- character attributes that stop the dodge from acting
M.BlockingAttributes = {
	"Knocked", "IsKnocked", "IsHooked", "IsCarried", "BeingCarried", "Rooted", "Trapped", "Chained", "ChainReeling",
	"IsStunned", "Immobile", "Crouching", "MovementLocked",
}

-- the controls of the Auto Dodge Veil Spear card, as data
M.Controls = {
	{
		Flag = "AutoDodgeVeilSpear", Kind = "Toggle", Text = "Auto Dodge Veil Spear", Default = false,
		Tooltip = "automatically help dodge incoming veil spears.", Callback = "toggle",
	},
	{
		Flag = "AutoDodgeVeilSpearMode", Kind = "Dropdown", Parent = "AutoDodgeVeilSpear", Text = "Dodge Mode", Default = "Legit",
		Values = { "Legit", "Blatant", "Super Blatant" }, VisibleWhen = "AutoDodgeVeilSpear",
		Tooltip = "choose how aggressively to dodge.", Callback = "mode",
	},
	{
		Flag = "AutoDodgeVeilSprintMultiplier", Kind = "Slider", Parent = "AutoDodgeVeilSpear", SettingsMenu = { Width = 240 },
		Text = "Sprint Multiplier", Default = 1.04, Min = 1, Max = 1.06, Rounding = 2, Compact = true,
		Tooltip = "adjust extra sprint speed during legit dodge.", Callback = "sprintMultiplier",
	},
}

function M.new(D)
	local S = D.settings
	local library = D.library
	local options = D.options or {}
	local LocalPlayer = D.LocalPlayer
	local ReplicatedStorage = D.ReplicatedStorage
	local RunService = D.RunService
	local UserInputService = D.UserInputService
	local getRole = D.getRole
	local host = D.host or {}

	local F = { callbacks = {} }

	-- state ----------------------------------------------------------------------------------------------------------------
	local enabled = false
	local mode = D.mode or M.DefaultMode
	local multiplier = D.sprintMultiplier or M.DefaultSprintMultiplier
	local remoteConn, heartbeatConn, preSimConn = nil, nil, nil
	local controls = nil -- the game's controls object whose move functions are hooked
	local originalMove, hookedMove = nil, nil -- controls.moveFunction before / after hooking
	local effectiveGet, rawGet, hookedGet = nil, nil, nil -- controls.GetMoveVector: value seen, raw own value, our hook
	local spearMath, spearWorld = nil, nil
	local keybinds = nil -- the game's keybinds module (for the sprint key)
	local packets = {} -- [spear id] = launch packet
	local stopped = {} -- [spear id] = time until which late events for it are ignored
	local dodged = {} -- [spear id] = true once a teleport was used for it
	local lastDirection = nil -- direction of the last sidestep (keeps the dodge from flipping sides)
	local nextUpdate = 0
	local lastMove, moveRelative = Vector3.new(0, 0, 0), false -- the player's own move input as the game last set it
	local overridden = false -- true while the character is being moved by us
	local burst = nil -- the running Super Blatant burst
	local burstCooldownUntil = 0
	-- sprint boost
	local controller = nil -- the game's sprint controller object
	local sprintForced = false -- true when we turned sprint on ourselves
	local baseSpeed, modifiedSpeed = nil, nil
	local nextControllerScan = 0
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true
	rayParams.IgnoreWater = false
	F.packets, F.stopped, F.dodged = packets, stopped, dodged

	function F.getState()
		return {
			enabled = enabled, mode = mode, multiplier = multiplier, remoteConn = remoteConn, heartbeatConn = heartbeatConn,
			preSimConn = preSimConn, controls = controls, originalMove = originalMove, hookedMove = hookedMove,
			effectiveGet = effectiveGet, rawGet = rawGet, hookedGet = hookedGet, math = spearMath, world = spearWorld,
			keybinds = keybinds, lastDirection = lastDirection, nextUpdate = nextUpdate, lastMove = lastMove,
			moveRelative = moveRelative, overridden = overridden, burst = burst, burstCooldownUntil = burstCooldownUntil,
			controller = controller, sprintForced = sprintForced, baseSpeed = baseSpeed, modifiedSpeed = modifiedSpeed,
			nextControllerScan = nextControllerScan,
		}
	end

	-- small math helpers ----------------------------------------------------------------------------------------------------
	-- distance covered in `seconds` at `speed`: a short ease-in, then constant speed
	local function travelDistance(speed, seconds)
		return speed * (seconds < 0.18 and seconds * seconds / 0.36 or seconds - 0.09)
	end

	-- unit vectors along the camera's right / forward axes on the ground plane
	local function cameraAxes()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local right = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
		if right.Magnitude < 0.001 then
			return
		end
		right = right.Unit
		return right, Vector3.new(0.0, 1.0, 0.0):Cross(right)
	end

	local function isCameraRelative()
		local active = controls and (controls.GetActiveController and controls:GetActiveController() or controls.activeController)
		return (if active then not active.IsMoveVectorCameraRelative else not active) or active:IsMoveVectorCameraRelative()
	end

	-- the movement the player is asking for, in world space (what the game's GetMoveVector would return)
	local function currentMoveVector()
		if effectiveGet then
			if not controls then
				return lastMove
			end
		else
			return lastMove
		end
		local move = effectiveGet(controls)
		if isCameraRelative() then
			local right, forward = cameraAxes()
			if not right then
				return (Vector3.new(0.0, 0.0, 0.0))
			end
			move = right * move.X - forward * move.Z
		end
		move = Vector3.new(move.X, 0, move.Z)
		return move.Magnitude > 1 and move.Unit or move
	end

	-- sprint boost ----------------------------------------------------------------------------------------------------------
	-- the object is the game's sprint controller when it belongs to this character
	local function isSprintController(candidate, character, humanoid)
		local valid = type(candidate) == "table"
			and rawget(candidate, "character") == character
			and rawget(candidate, "humanoid") == humanoid
			and type(candidate._syncSprint) == "function"
			and type(candidate._checkConditions) == "function"
			and type(candidate.runSpeed) == "number"
			and type(candidate._getActiveAction) == "function"
			and type(candidate._isGrounded) == "function"
		local result
		if valid then
			local source = candidate.animationSource
			local none = not source
			if source then
				local parent = candidate.animationSource.Parent
				if parent then
					local isScript = candidate.animationSource:IsA("LocalScript")
					result = if isScript then candidate.animationSource.Enabled ~= false else not isScript
				else
					result = parent
				end
			else
				result = none
			end
		else
			result = valid
		end
		return result
	end

	-- puts the sprint controller back the way the game had it
	function F.restoreSprint()
		local current = controller
		if current then
			local changed = false
			if modifiedSpeed then
				if current.runSpeed == modifiedSpeed then
					current.runSpeed = baseSpeed
					changed = true
				end
			end
			local sprintKeyDown = keybinds and keybinds.isDown("sprint") or options.AutoRun and options.AutoRun.Value == true
			if sprintForced then
				if current.character == LocalPlayer.Character then
					if current.character.Parent then
						if current.humanoid.Parent then
							if current.isShiftHeld == true then
								if not sprintKeyDown then
									current.isShiftHeld = false
									current:_syncSprint()
									if current.runevent then
										current.runevent:FireServer(current.character, false)
									end
									changed = true
								end
							end
						end
					end
				end
			end
			if changed then
				if current.character.Parent then
					if current.humanoid.Parent then
						if current._refreshMobileButtons then
							current:_refreshMobileButtons()
						end
						current:_checkConditions()
					end
				end
			end
		end
		controller, sprintForced, baseSpeed, modifiedSpeed = nil, false, nil, nil
		if current then
			nextControllerScan = 0
		end
	end

	-- keeps sprint on (with a small speed boost) while the dodge is running
	function F.sprintBoost(character, humanoid)
		if humanoid.Health <= 50 then
			F.restoreSprint()
			return
		elseif character:GetAttribute("Aiming") then
			F.restoreSprint()
			return
		elseif character:GetAttribute("MovementLocked") then
			F.restoreSprint()
			return
		elseif host._isSpeedLocked then
			if host._isSpeedLocked() then
				F.restoreSprint()
				return
			end
		end
		if controller then
			if not isSprintController(controller, character, humanoid) then
				F.restoreSprint()
				nextControllerScan = 0
			end
		end
		if if controller then not controller else os.clock() >= nextControllerScan then
			nextControllerScan = os.clock() + M.ControllerScanInterval
			if type(getgc) == "function" then
				for _, candidate in pairs(getgc(true)) do
					if isSprintController(candidate, character, humanoid) then
						controller = candidate
						break
					end
				end
			end
		end
		local current = controller
		if not current or current.isCtrlHeld or current.isEmoting or current.isSlowedFromFall then
			F.restoreSprint()
			return
		elseif current:_getActiveAction() then
			F.restoreSprint()
			return
		elseif not current:_isGrounded() then
			F.restoreSprint()
			return
		end
		local changed = false
		if not current.isShiftHeld then
			current.isShiftHeld = true
			sprintForced = true
			current:_syncSprint()
			if current.runevent then
				current.runevent:FireServer(character, true)
			end
			changed = true
		end
		if modifiedSpeed then
			if current.runSpeed ~= modifiedSpeed then
				baseSpeed, modifiedSpeed = nil, nil
			end
		end
		local boost = character:GetAttribute("speedboost") or 1
		local base = baseSpeed or current.runSpeed
		local target = if type(boost) == "number" and boost == boost and boost >= 1
			then if base > 0 then if base * boost < M.SpeedCap then math.min(base * multiplier, M.SpeedCap / boost) else base else base
			else base
		if target ~= current.runSpeed then
			baseSpeed, modifiedSpeed = base, target
			current.runSpeed = target
			changed = true
		end
		if changed then
			if current._refreshMobileButtons then
				current:_refreshMobileButtons()
			end
			current:_checkConditions()
		end
	end

	-- state / reset ---------------------------------------------------------------------------------------------------------
	-- ends the current dodge: gives the move input back to the player and puts sprint back
	function F.reset()
		lastDirection = nil
		F.restoreSprint()
		if host.SetSpearDodgeEasy360 then
			host.SetSpearDodgeEasy360(false)
		end
		if overridden then
			if originalMove then
				if LocalPlayer.Character then
					originalMove(LocalPlayer, lastMove, moveRelative)
				end
			end
		end
		overridden = false
	end

	-- (character, root, humanoid) when the local survivor is in a state where dodging makes sense
	function F.getCharacter()
		local character = LocalPlayer.Character
		local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
		if enabled then
			if library.Unloaded then
				return
			elseif library.Toggled then
				return
			elseif getRole() ~= "Survivor" then
				return
			elseif UserInputService:GetFocusedTextBox() then
				return
			elseif game:GetService("GuiService").MenuIsOpen then
				return
			elseif root then
				if humanoid then
					if humanoid.Health <= 0 then
						return
					elseif root.Anchored then
						return
					elseif humanoid.Sit then
						return
					elseif humanoid.PlatformStand then
						return
					elseif humanoid.FloorMaterial == Enum.Material.Air then
						return
					elseif humanoid.WalkSpeed <= 0 then
						return
					end
				else
					return
				end
			else
				return
			end
		else
			return
		end
		for _, attribute in ipairs(M.BlockingAttributes) do
			if character:GetAttribute(attribute) then
				return
			end
		end
		local interact = character:FindFirstChild("CheckInterractable")
		if interact then
			if interact:GetAttribute("action") then
				return
			elseif interact:GetAttribute("isVaulting") then
				return
			end
		end
		return character, root, humanoid
	end

	-- spear tracking --------------------------------------------------------------------------------------------------------
	-- forgets expired spears and returns, for every live one, the path it will take over the next Horizon seconds
	function F.buildThreats(now)
		local threats = {}
		for id, until_ in pairs(stopped) do
			if now >= until_ then
				stopped[id] = nil
			end
		end
		for id, packet in pairs(packets) do
			local elapsed = math.max(0, now - packet.LaunchTime)
			local expired = elapsed >= spearMath.MaxLife
			if not expired then
				expired = not packet.Source:IsDescendantOf(workspace)
			end
			if expired then
				packets[id] = nil
				dodged[id] = nil
			else
				local points = {}
				local velocity = packet.Direction * packet.Speed
				local time, position = elapsed, spearMath.position(packet.Origin, velocity, elapsed)
				while true do
					local limit = math.min(elapsed + M.Horizon, spearMath.MaxLife)
					if not (time < limit) then
						break
					end
					local nextTime = math.min(time + M.Interval, elapsed + M.Horizon, spearMath.MaxLife)
					local nextPosition, piercing = spearMath.position(packet.Origin, velocity, nextTime), packet.Piercing
					local hit = (if piercing then not piercing else spearWorld.cast(position, nextPosition, packet.Source)) or nil
					nextPosition = if hit then hit.Position else nextPosition
					points[#points + 1] = { From = position, To = nextPosition, Time = nextTime - elapsed }
					if hit then
						break
					end
					time, position = nextTime, nextPosition
				end
				threats[#threats + 1] = { Packet = packet, Points = points }
			end
		end
		return threats
	end

	-- fraction (0..1) along from -> to where the segment first enters the part's box (grown a little), or nil
	local function segmentBox(from, to, part, offset)
		local frame = part.CFrame + offset
		local localFrom, localDelta, half =
			frame:PointToObjectSpace(from), frame:VectorToObjectSpace(to - from), part.Size * 0.5 + Vector3.new(0.8, 0.25, 0.8)
		local entry, exit = 0, 1
		for _, axis in ipairs({ "X", "Y", "Z" }) do
			local s, d, h = localFrom[axis], localDelta[axis], half[axis]
			if math.abs(d) < 1.0e-8 then
				if math.abs(s) > h then
					return
				end
			else
				local t1, t2 = (-h - s) / d, (h - s) / d
				if t1 > t2 then
					t1, t2 = t2, t1
				end
				entry, exit = math.max(entry, t1), math.min(exit, t2)
				if entry > exit then
					return
				end
			end
		end
		return entry
	end

	-- the first spear that would hit the character if it moves with `move` (plus a fixed `shift`), and when
	function F.findThreat(threats, parts, move, time, shift)
		local bestTime, bestPacket = 1 / 0, nil
		for _, threat in ipairs(threats) do
			for _, point in ipairs(threat.Points) do
				local endOffset = (shift or Vector3.new(0.0, 0.0, 0.0)) + move * travelDistance(time, point.Time)
				local earlier = math.max(0, point.Time - M.Interval)
				local startOffset = (shift or Vector3.new(0.0, 0.0, 0.0)) + move * travelDistance(time, earlier)
				for _, part in ipairs(parts) do
					if segmentBox(point.From - startOffset, point.To - endOffset, part, (Vector3.new(0.0, 0.0, 0.0))) then
						if point.Time < bestTime then
							bestTime, bestPacket = point.Time, threat.Packet
						end
						break
					else
						local along = point.To - point.From
						if along.Magnitude > 0.001 then
							local tail = along.Unit * math.max(0, spearMath.Length or 0)
							if segmentBox(point.From - tail - startOffset, point.To - endOffset, part, (Vector3.new(0.0, 0.0, 0.0))) then
								if point.Time < bestTime then
									bestTime, bestPacket = point.Time, threat.Packet
								end
								break
							end
						end
					end
				end
				if bestPacket == threat.Packet then
					break
				end
			end
		end
		return bestPacket, bestTime
	end

	-- true when the character can step `distance` studs along `direction` (nothing in the way, solid ground all along)
	function F.isPathSafe(character, root, humanoid, direction, distance)
		rayParams.FilterDescendantsInstances = { character }
		local step, size = direction * distance, Vector3.new(math.max(2, root.Size.X), 3.5, math.max(1.5, root.Size.Z))
		if step.Magnitude > 0.01 then
			if workspace:Blockcast(root.CFrame, size, step, rayParams) then
				return false
			end
		end
		local drop = humanoid.HipHeight + root.Size.Y * 0.5 + 3
		for _, fraction in ipairs({ 0.33, 0.66, 1 }) do
			local origin = root.Position + step * fraction + Vector3.new(0, 0.5, 0)
			local ground = workspace:Raycast(origin, Vector3.new(0, -drop, 0), rayParams)
			if ground then
				if ground.Normal.Y < 0.6 then
					return false
				elseif ground.Material == Enum.Material.Water then
					return false
				end
			else
				return false
			end
		end
		return true
	end

	-- Super Blatant: walk back to the burst origin (reason is "wait", "correction", "timeout", "inactive", "off", ...)
	function F.returnToOrigin(reason)
		local record = burst
		burst = nil
		if not record then
			return false
		end
		local character = LocalPlayer.Character
		if character ~= record.Character then
			return false
		end
		local root, humanoid = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
		if root ~= record.Root then
			return false
		elseif root.Parent then
			if humanoid then
				if humanoid.Health <= 0 then
					return false
				elseif root.Anchored then
					return false
				elseif character:GetAttribute("IsCarried") then
					return false
				elseif character:GetAttribute("IsHooked") then
					return false
				elseif character:GetAttribute("Immobile") then
					return false
				end
			else
				return false
			end
		else
			return false
		end
		local back = record.Origin.Position - root.Position
		if back.Magnitude > M.MaxReturnDistance then
			library:Notify("super blatant return cancelled: character moved outside the burst area.", 4)
			return false
		end
		local parts = {}
		for _, name in ipairs(M.BodyParts) do
			local part = character:FindFirstChild(name)
			if part then
				if part:IsA("BasePart") then
					parts[#parts + 1] = part
				end
			end
		end
		local threats = F.buildThreats(workspace:GetServerTimeNow())
		if
			F.findThreat(threats, parts, Vector3.new(0.0, 0.0, 0.0), 0, back)
			or not F.isPathSafe(character, root, humanoid, back.Magnitude > 0.01 and back.Unit or Vector3.new(0.0, 0.0, 0.0), back.Magnitude)
		then
			if reason ~= "wait" then
				library:Notify("super blatant return cancelled: original position or return path is unsafe.", 4)
			end
			if reason == "wait" then
				burst = record
			end
			return false
		end
		root.CFrame = record.Origin
		return true
	end

	-- Super Blatant: keeps walking back toward the origin in small steps while spears are still near
	-- returns true while a burst is running (the planner then does nothing else)
	function F.continueBurst(character, root, humanoid, now, threats, parts)
		local record = burst
		if not record then
			return false
		end
		if record.Character ~= character then
			burst = nil
			return false
		elseif record.Root ~= root then
			burst = nil
			return false
		end
		if (root.Position - record.Origin.Position).Magnitude > M.MaxReturnDistance then
			F.returnToOrigin("correction")
			return true
		end
		if now >= record.EndAt or record.Sent >= M.BurstMaxSteps or #threats == 0 then
			if not F.returnToOrigin("wait") then
				if now >= record.ReturnUntil then
					F.returnToOrigin("timeout")
				end
			end
			return true
		end
		if now < record.NextAt then
			return true
		end
		local toTarget = record.Target.Position - root.Position
		local threatened = F.findThreat(threats, parts, Vector3.new(0.0, 0.0, 0.0), 0, toTarget)
		if
			if threatened
				then not threatened
				else F.isPathSafe(character, root, humanoid, toTarget.Magnitude > 0.01 and toTarget.Unit or Vector3.new(0.0, 0.0, 0.0), toTarget.Magnitude)
		then
			root.CFrame = record.Target
			record.Sent, record.NextAt = record.Sent + 1, now + M.BurstStep
		else
			record.EndAt = now
			if not F.returnToOrigin("wait") then
				if now >= record.ReturnUntil then
					F.returnToOrigin("timeout")
				end
			end
		end
		return true
	end

	-- the planner: runs about 30 times a second while a spear is in the air ----------------------------------------------
	function F.update()
		local character, root, humanoid = F.getCharacter()
		if not character then
			F.reset()
			if burst then
				F.returnToOrigin("inactive")
			end
			return
		end
		local now = workspace:GetServerTimeNow()
		if now < nextUpdate then
			return
		end
		nextUpdate = now + M.Interval
		local threats, parts = F.buildThreats(now), {}
		for _, name in ipairs(M.BodyParts) do
			local part = character:FindFirstChild(name)
			if part then
				if part:IsA("BasePart") then
					parts[#parts + 1] = part
				end
			end
		end
		if burst then
			if F.continueBurst(character, root, humanoid, now, threats, parts) then
				return
			end
		end
		if #threats == 0 then
			F.reset()
			return
		end
		local move
		if mode == "Legit" then
			move = (currentMoveVector())
		else
			move = lastMove
			move = if moveRelative
				then if workspace.CurrentCamera then workspace.CurrentCamera.CFrame:VectorToWorldSpace(move) else move
				else move
			move = Vector3.new(move.X, 0, move.Z)
			move = if move.Magnitude > 1 then move.Unit else move
		end
		local packet, hitTime = F.findThreat(threats, parts, move, humanoid.WalkSpeed)
		if not packet then
			F.reset()
			return
		end
		local flat = Vector3.new(packet.Direction.X, 0, packet.Direction.Z)
		if flat.Magnitude < 0.01 then
			F.reset()
			return
		end
		-- sideways axis of the spear, and which side to prefer (the side the character is already leaning to)
		local side, imminent, preferred = Vector3.new(-flat.Z, 0, flat.X).Unit, hitTime <= 0.3, nil
		if imminent then
			local flown = math.max(0, now - packet.LaunchTime)
			local spearAt, characterAt =
				spearMath.position(packet.Origin, packet.Direction * packet.Speed, flown + hitTime),
				root.Position + move * travelDistance(humanoid.WalkSpeed, hitTime)
			flown = (characterAt - spearAt):Dot(side)
			if math.abs(flown) > 0.1 then
				preferred = flown > 0 and side or -side
			else
				characterAt = lastDirection or move
				preferred = characterAt:Dot(side) < 0 and -side or side
			end
		end
		local candidates = {
			side, -side, (side + flat.Unit * 0.5).Unit, (-side + flat.Unit * 0.5).Unit, (side - flat.Unit * 0.5).Unit,
			(-side - flat.Unit * 0.5).Unit,
		}
		if mode == "Super Blatant" then
			F.reset()
			if now < burstCooldownUntil then
				return
			elseif dodged[packet.Id] then
				return
			end
			local bestScore, bestFrame
			for _, distance in ipairs(M.SuperBlatantDistances) do
				for _, direction in ipairs(candidates) do
					local offset = direction * distance
					if F.findThreat(threats, parts, Vector3.new(0.0, 0.0, 0.0), 0, offset) then
					else
						if F.isPathSafe(character, root, humanoid, direction, distance) then
							local score = (preferred and direction:Dot(preferred) * 2 or 0) + direction:Dot(move) * 0.1 - distance * 0.05
							if bestScore then
								if score > bestScore then
									bestScore, bestFrame = score, root.CFrame + offset
								end
							else
								bestScore, bestFrame = score, root.CFrame + offset
							end
						end
					end
				end
			end
			if bestFrame then
				burst = {
					Character = character,
					Root = root,
					Origin = root.CFrame,
					Target = bestFrame,
					Sent = 1,
					NextAt = now + M.BurstStep,
					EndAt = now + M.BurstEndAfter,
					ReturnUntil = now + M.BurstReturnWindow,
				}
				dodged[packet.Id], burstCooldownUntil = true, now + M.BurstCooldown
				root.CFrame = bestFrame
			end
			return
		end
		if mode == "Blatant" then
			F.reset()
			if now < burstCooldownUntil then
				return
			elseif dodged[packet.Id] then
				return
			end
			local bestScore, bestOffset
			for _, distance in ipairs(M.BlatantDistances) do
				for _, direction in ipairs(candidates) do
					local offset = direction * distance
					if F.findThreat(threats, parts, Vector3.new(0.0, 0.0, 0.0), 0, offset) then
					else
						if F.isPathSafe(character, root, humanoid, direction, distance) then
							local score = direction:Dot(move) - distance * 0.05 + (preferred and direction:Dot(preferred) * 2 or 0)
							if bestScore then
								if score > bestScore then
									bestScore, bestOffset = score, offset
								end
							else
								bestScore, bestOffset = score, offset
							end
						end
					end
				end
			end
			if bestOffset then
				root.CFrame = root.CFrame + bestOffset
				dodged[packet.Id], burstCooldownUntil = true, now + M.BurstCooldown
			end
			return
		end
		-- Legit: pick the sidestep that gets the character out of the way soonest, preferring small changes
		local bestScore, bestDirection
		for _, direction in ipairs(candidates) do
			local hitPacket, hitAt = F.findThreat(threats, parts, direction, humanoid.WalkSpeed)
			local distance = math.max(1, travelDistance(humanoid.WalkSpeed, math.min(hitTime + 0.12, M.Horizon)))
			if F.isPathSafe(character, root, humanoid, direction, distance) then
				local score = (hitPacket and math.min(hitAt, M.Horizon) or M.Horizon + 1)
					+ direction:Dot(move) * 0.1
					+ (lastDirection and direction:Dot(lastDirection) * 0.2 or 0)
					+ (preferred and direction:Dot(preferred) * 0.3 or 0)
				if bestScore then
					if score > bestScore then
						bestScore, bestDirection = score, direction
					end
				else
					bestScore, bestDirection = score, direction
				end
			end
		end
		if bestDirection then
			lastDirection = bestDirection
			F.sprintBoost(character, humanoid)
			if host.SetSpearDodgeEasy360 then
				host.SetSpearDodgeEasy360(true)
			end
		else
			F.reset()
		end
	end

	-- remote / frame callbacks ----------------------------------------------------------------------------------------------
	-- SpearState.OnClientEvent(kind, data): "launch" adds a spear, "stop" removes it
	function F.onSpearEvent(kind, data)
		if enabled then
			if type(data) ~= "table" then
				return
			elseif data.Id == nil then
				return
			end
		else
			return
		end
		local now = workspace:GetServerTimeNow()
		if kind == "stop" then
			packets[data.Id], stopped[data.Id], dodged[data.Id] = nil, now + M.StopMemory, nil
			nextUpdate = 0
			return
		end
		if kind ~= "launch" then
			return
		elseif stopped[data.Id] then
			return
		elseif spearMath.vector(data.Origin) then
			if spearMath.vector(data.Direction) then
				if spearMath.finite(data.Speed) then
					if data.Speed <= 0 then
						return
					elseif spearMath.finite(data.LaunchTime) then
						if math.abs(data.Direction.Magnitude - 1) > 0.01 then
							return
						elseif data.LaunchTime > now + 0.25 then
							return
						elseif now - data.LaunchTime >= spearMath.MaxLife then
							return
						elseif typeof(data.Source) ~= "Instance" then
							return
						elseif data.Source:IsA("Model") then
							if data.Source == LocalPlayer.Character then
								return
							else
								if not data.Source:IsDescendantOf(workspace) then
									return
								end
							end
						else
							return
						end
					else
						return
					end
				else
					return
				end
			else
				return
			end
		else
			return
		end
		local count, oldestTime, oldestId = 0, 1 / 0, nil
		for id, packet in pairs(packets) do
			count += 1
			if packet.LaunchTime < oldestTime then
				oldestTime, oldestId = packet.LaunchTime, id
			end
		end
		if not packets[data.Id] then
			if count >= M.MaxTracked then
				packets[oldestId] = nil
				dodged[oldestId] = nil
			end
		end
		packets[data.Id] = table.clone(data)
		nextUpdate = 0
		local ok, err = pcall(F.update)
		if not ok then
			F.stop()
			if options.AutoDodgeVeilSpear then
				options.AutoDodgeVeilSpear:SetValue(false)
			end
			library:Notify("auto dodge stopped: " .. tostring(err), 4)
		end
	end

	-- Heartbeat: stops everything when the game replaced our hooks (or the library unloaded), otherwise runs the planner
	function F.heartbeat()
		if library.Unloaded then
			F.stop()
			return
		elseif controls.moveFunction ~= hookedMove then
			F.stop()
			return
		elseif controls.GetMoveVector ~= hookedGet then
			F.stop()
			return
		end
		local ok, err = pcall(F.update)
		if not ok then
			F.stop()
			if options.AutoDodgeVeilSpear then
				options.AutoDodgeVeilSpear:SetValue(false)
			end
			library:Notify("auto dodge stopped: " .. tostring(err), 4)
		end
	end

	-- PreSimulation: keeps pushing the dodge direction into the humanoid while a Legit dodge is running
	function F.preSimulation()
		if enabled then
			if mode == "Legit" then
				if lastDirection then
					local character, root, humanoid = F.getCharacter()
					if humanoid then
						overridden = true
						humanoid:Move(lastDirection, false)
					else
						F.reset()
					end
				end
			end
		end
	end

	-- stop / unload ---------------------------------------------------------------------------------------------------------
	-- turns the feature off and puts everything back
	function F.stop()
		enabled = false
		if burst then
			F.returnToOrigin("off")
		end
		F.reset()
		if controls then
			if controls.moveFunction == hookedMove then
				controls.moveFunction = originalMove
			end
		end
		if controls then
			if controls.GetMoveVector == hookedGet then
				controls.GetMoveVector = rawGet
			end
		end
		if remoteConn then
			remoteConn:Disconnect()
			remoteConn = nil
		end
		if heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
		if preSimConn then
			preSimConn:Disconnect()
			preSimConn = nil
		end
		controls, originalMove, hookedMove, effectiveGet, rawGet, hookedGet = nil, nil, nil, nil, nil, nil
		table.clear(packets)
		table.clear(stopped)
		table.clear(dodged)
		nextUpdate = 0
		burstCooldownUntil = 0
		lastMove = Vector3.new(0, 0, 0)
		moveRelative = false
		nextControllerScan = 0
	end

	-- loads the game's controls and spear modules (PlayerModule:GetControls(), Veil.SpearMath, Veil.SpearWorld) + the remote
	local function loadContracts()
		local playerModule = LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule")
		local veil = ReplicatedStorage.Modules.Killers.Veil
		return require(playerModule):GetControls(),
			require(veil.SpearMath),
			require(veil.SpearWorld),
			ReplicatedStorage.Remotes.Killers.Veil.SpearState
	end

	function F.callbacks.toggle(state)
		F.stop()
		local modeControl = S.AutoDodgeVeilSpearMode
		if modeControl then
			modeControl:SetVisible(state)
		end
		if not state then
			return
		end
		local ok, gameControls, gameMath, gameWorld, spearState = pcall(loadContracts)
		if ok then
			if type(gameControls) == "table" then
				if not table.isfrozen(gameControls) then
					if type(gameControls.moveFunction) == "function" then
						if type(gameControls.GetMoveVector) == "function" then
							if type(gameMath) == "table" then
								if type(gameMath.position) == "function" then
									if type(gameMath.vector) == "function" then
										if type(gameMath.finite) == "function" then
											if gameMath.finite(gameMath.MaxLife) then
												if gameMath.MaxLife > 0 then
													if gameMath.MaxLife <= 10 then
														if type(gameWorld) == "table" then
															if type(gameWorld.cast) == "function" then
																if spearState then
																	if spearState:IsA("RemoteEvent") then
																		F.install(gameControls, gameMath, gameWorld, spearState)
																		return
																	end
																end
															end
														end
													end
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
		-- the game's modules are missing or look different: nothing is hooked (this branch never ran in the traced original)
	end

	-- hooks the controls and starts listening
	function F.install(gameControls, gameMath, gameWorld, spearState)
		controls = gameControls
		originalMove = gameControls.moveFunction
		spearMath = gameMath
		spearWorld = gameWorld
		enabled = true
		if not keybinds then
			local loaded, config = pcall(require, ReplicatedStorage.Modules.Survivors.KeybindsConfig)
			if loaded then
				if type(config) == "table" then
					if type(config.isDown) == "function" then
						keybinds = config
					end
				end
			end
		end
		effectiveGet = gameControls.GetMoveVector
		rawGet = rawget(gameControls, "GetMoveVector")
		local passMove, passGet = originalMove, effectiveGet

		-- replacement for controls.moveFunction (called as moveFunction(player, moveVector, cameraRelative)):
		-- remembers the player's own input and, during a Legit dodge, substitutes the dodge direction
		hookedMove = function(player, moveVector, relative)
			if player ~= LocalPlayer then
				return passMove(player, moveVector, relative)
			end
			lastMove, moveRelative = moveVector, relative
			if enabled then
				if mode == "Legit" then
					if lastDirection then
						if F.getCharacter() then
							overridden = true
							local direction = lastDirection
							return passMove(player, direction, false)
						end
					end
				end
			end
			overridden = false
			return passMove(player, moveVector, relative)
		end

		-- replacement for controls:GetMoveVector(): during a Legit dodge it reports the dodge direction
		hookedGet = function(self, ...)
			if self ~= gameControls then
				return passGet(self, ...)
			elseif enabled then
				if mode ~= "Legit" then
					return passGet(self, ...)
				elseif lastDirection then
					if not F.getCharacter() then
						return passGet(self, ...)
					end
				else
					return passGet(self, ...)
				end
			else
				return passGet(self, ...)
			end
			if isCameraRelative() then
				local right, forward = cameraAxes()
				if right then
					local x, z = lastDirection:Dot(right), -lastDirection:Dot(forward)
					return Vector3.new(x, 0, z)
				end
				return passGet(self, ...)
			end
			local direction = lastDirection
			return direction
		end

		gameControls.GetMoveVector = hookedGet
		gameControls.moveFunction = hookedMove
		remoteConn = spearState.OnClientEvent:Connect(F.onSpearEvent)
		preSimConn = RunService.PreSimulation:Connect(F.preSimulation)
		heartbeatConn = RunService.Heartbeat:Connect(F.heartbeat)
	end

	-- mode dropdown
	function F.callbacks.mode(value)
		F.reset()
		if burst then
			F.returnToOrigin("mode change")
		end
		mode = value
		nextUpdate = 0
		if enabled then
			if value == "Blatant" then
				library:Notify("blatant dodge uses short teleports; server corrections and hits are still possible.", 4)
			end
			if enabled then
				if value == "Super Blatant" then
					library:Notify("super blatant: bounded teleport burst, safe return only; server correction and hits remain possible.", 5)
				end
			end
		end
	end

	-- sprint multiplier slider
	function F.callbacks.sprintMultiplier(value)
		F.restoreSprint()
		multiplier = value
	end

	-- LocalPlayer.CharacterRemoving
	function F.onCharacterRemoving()
		burst = nil
		F.reset()
		table.clear(packets)
		table.clear(stopped)
		table.clear(dodged)
		nextUpdate = 0
		burstCooldownUntil = 0
	end

	F.unload = F.stop

	return F
end

return M

end

Modules.SpearTracer = function()
-- VeilSpearTracer (reconstruction)
--
-- A fading trail behind thrown Veil spears. Plain Luau rewritten from the recovered readable natives and the
-- lifted guest protos 343-347 (+ 104675 / 103484 for the workspace ChildAdded hook).
--
-- D (dependencies, supplied by the host script):
--   settings      shared settings table. Reads .TracerWidth, and .VeilSpearTracerEffect (the dropdown control) for :SetVisible
--   library       table with .StyleTracerBeam(beam, effect, color) (and .TracerEffects, the dropdown values); D.styler overrides it
--   RunService    RunService
--   wrap          optional function(fn) -> fn, the host's protected-call wrapper for the render step (default: identity)
--   effect        optional starting effect name (default "Classic")
--   color         optional starting Color3 (default M.Defaults.Color)
--
-- Globals used like the original: workspace, Instance, Vector3, CFrame, Enum, NumberSequence, ColorSequence, os.clock, task.defer.

local M = {}

M.Defaults = {
	TracerWidth = 0.35,
	Color = Color3 and Color3.new(0.6666666865348816, 0.3921568691730499, 1.0) or nil,
	Effect = "Classic",
}

M.MaxTracks = 16 -- spears tracked at once
M.MaxSegments = 128 -- beam segments kept per spear
M.SampleInterval = 1 / 30 -- seconds between trail samples
M.SampleDistance = 0.5 -- studs a spear must move before a new segment is added
M.FadeStart = 1 -- seconds after landing before the trail starts to fade
M.FadeEnd = 3 -- seconds after landing when the trail is removed
M.BindName = "SixSense.VeilSpearTracer"

-- the controls of the Spear Tracer row, as data
M.Controls = {
	{
		Flag = "VeilSpearTracer", Kind = "Toggle", Text = "Spear Tracer", Default = false,
		Tooltip = "show a fading trail behind thrown spears.", Callback = "toggle",
	},
	{ Flag = "VeilSpearTracerColor", Kind = "ColorPicker", Parent = "VeilSpearTracer", Title = "Spear tracer", Callback = "color" },
	{
		Flag = "VeilSpearTracerEffect", Kind = "Dropdown", Text = "Tracer Effect", Default = "Classic", Searchable = true,
		ValuesFrom = "TracerEffects", Tooltip = "choose how the spear trail looks.", Callback = "effect",
	},
}

function M.new(D)
	local S = D.settings
	local library = D.styler or D.library -- has .StyleTracerBeam(beam, effect, color)
	local RunService = D.RunService
	local wrap = D.wrap or function(fn) return fn end

	local F = { callbacks = {} }

	-- state (the original keeps these in upvalue cells)
	local enabled = false
	local folder = nil
	local childAdded = nil
	local renderBound = false
	local tracks = {} -- [model] = track
	local list = {} -- tracks, oldest first
	local effect = D.effect or M.Defaults.Effect
	local color = D.color or M.Defaults.Color
	F.tracks, F.list = tracks, list

	function F.getState()
		return { enabled = enabled, folder = folder, childAdded = childAdded, renderBound = renderBound, effect = effect, color = color }
	end

	-- width of one trail segment
	function F.beamWidth()
		return effect == "Classic" and 0.12 or S.TracerWidth * 0.6
	end

	-- apply the current look to a beam
	function F.styleBeam(beam)
		if effect == "Classic" then
			beam.Texture = ""
			beam.Brightness = 1
			beam.LightEmission = 1
			beam.Color = ColorSequence.new(color)
		else
			library.StyleTracerBeam(beam, effect, color)
		end
	end

	function F.makeAttachment(track, position)
		local attachment = Instance.new("Attachment")
		attachment.Position = position
		attachment.Parent = track.Anchor
		return attachment
	end

	-- adds one beam from the track's tail to a new attachment at `position`
	function F.addSegment(track, position)
		local attachment = F.makeAttachment(track, position)
		local beam = Instance.new("Beam")
		beam.Name = "VeilSpearPath"
		beam.Attachment0 = track.Tail
		beam.Attachment1 = attachment
		beam.FaceCamera = true
		F.styleBeam(beam)
		beam.Width0, beam.Width1 = F.beamWidth(), F.beamWidth()
		beam.Transparency = NumberSequence.new(0)
		beam.Parent = track.Anchor
		track.Segments[#track.Segments + 1] = beam
		track.Tail = attachment
		if #track.Segments > M.MaxSegments then
			local oldest = table.remove(track.Segments, 1)
			oldest.Attachment0:Destroy()
			oldest:Destroy()
		end
	end

	function F.removeTrack(track)
		tracks[track.Model] = nil
		local index = table.find(list, track)
		if index then
			table.remove(list, index)
		end
		track.Anchor:Destroy()
	end

	-- starts tracking `model` when it is a Veil spear in flight
	function F.attach(model)
		if not enabled then
			return
		end
		if tracks[model] then
			return
		end
		if not model:IsA("Model") then
			return
		end
		if model:GetAttribute("VeilSpearId") == nil then
			return
		end
		if model:GetAttribute("VeilSpearPhase") ~= "flight" then
			return
		end
		if not model:IsDescendantOf(workspace) then
			return
		end
		if #list >= M.MaxTracks then
			F.removeTrack(list[1])
		end
		local anchor = Instance.new("Part")
		anchor.Name = "VeilSpearTracer"
		anchor.Size = Vector3.new(0.10000000149011612, 0.10000000149011612, 0.10000000149011612)
		anchor.CFrame = CFrame.new()
		anchor.Anchored = true
		anchor.Transparency = 1
		anchor.CanCollide = false
		anchor.CanTouch = false
		anchor.CanQuery = false
		anchor.Parent = folder
		local position = model:GetPivot().Position
		local track = {
			Model = model,
			Anchor = anchor,
			Segments = {},
			FixedPosition = position,
			SampleAt = os.clock(),
		}
		track.Tail = F.makeAttachment(track, position)
		F.addSegment(track, position)
		tracks[model] = track
		list[#list + 1] = track
	end

	-- one trail sample while the spear flies; `landed` skips sampling
	function F.sample(track, now, landed)
		local position = track.Model:GetPivot().Position
		track.Tail.Position = position
		if not landed then
			if now - track.SampleAt >= M.SampleInterval then
				if (position - track.FixedPosition).Magnitude >= M.SampleDistance then
					track.FixedPosition = position
					track.SampleAt = now
					F.addSegment(track, position)
				end
			end
		end
	end

	-- per frame: sample flying spears, fade and remove landed ones
	function F.renderStep()
		local now = os.clock()
		for index = #list, 1, -1 do
			local track = list[index]
			if track.FinishedAt then
				local elapsed = now - track.FinishedAt
				if elapsed >= M.FadeEnd then
					F.removeTrack(track)
				elseif elapsed > M.FadeStart then
					local x = (elapsed - M.FadeStart) / 2
					local fade = x * x * (3 - 2 * x)
					local transparency = NumberSequence.new(fade)
					for _, beam in ipairs(track.Segments) do
						beam.Transparency = transparency
						beam.Width0, beam.Width1 = F.beamWidth() * (1 - fade), F.beamWidth() * (1 - fade)
					end
				end
			else
				local alive = track.Model:IsDescendantOf(workspace)
				local landed
				if alive then
					landed = track.Model:GetAttribute("VeilSpearPhase") ~= "flight"
				else
					landed = not alive
				end
				if alive then
					F.sample(track, now, landed)
				end
				if landed then
					track.FinishedAt = now
				end
			end
		end
	end

	-- turns the tracer off and removes everything it created
	function F.stop()
		enabled = false
		if childAdded then
			childAdded:Disconnect()
			childAdded = nil
		end
		if renderBound then
			RunService:UnbindFromRenderStep(M.BindName)
			renderBound = false
		end
		table.clear(tracks)
		table.clear(list)
		if folder then
			folder:Destroy()
			folder = nil
		end
	end

	-- workspace.ChildAdded handler: attach once the child has settled (the original defers one step)
	local function onChildAdded(child)
		task.defer(function()
			if enabled and child.Parent then
				F.attach(child)
			end
		end)
	end

	function F.start()
		enabled = true
		folder = Instance.new("Folder")
		folder.Name = "SixSenseVeilSpearTracers"
		folder.Parent = workspace
		childAdded = workspace.ChildAdded:Connect(onChildAdded)
		for _, child in ipairs(workspace:GetChildren()) do
			F.attach(child)
		end
		RunService:BindToRenderStep(M.BindName, Enum.RenderPriority.Last.Value + 2, wrap(F.renderStep))
		renderBound = true
	end

	-- control callbacks ---------------------------------------------------------------------------------------
	function F.callbacks.toggle(state)
		F.stop()
		local control = S.VeilSpearTracerEffect
		if control then
			control:SetVisible(state)
		end
		if state then
			F.start()
		end
	end

	function F.callbacks.color(value)
		color = value
		for _, track in ipairs(list) do
			for _, beam in ipairs(track.Segments) do
				F.styleBeam(beam)
			end
		end
	end

	function F.callbacks.effect(value)
		effect = value
		for _, track in ipairs(list) do
			for _, beam in ipairs(track.Segments) do
				F.styleBeam(beam)
				local w0 = F.beamWidth()
				local w1 = F.beamWidth()
				beam.Width0 = w0
				beam.Width1 = w1
			end
		end
	end

	-- the host calls this from its unload handler
	F.unload = F.stop

	return F
end

return M

end

Modules.SpearWarning = function()
-- VeilSpearWarning (reconstruction)
--
-- Previews thrown (and held) Veil spears for a survivor and warns when one threatens the local character.
-- Plain Luau rewritten from the recovered readable natives and the lifted guest protos 386-396 (+103447, 104469,
-- 107788) of the "Veil Spear Warning" feature.
--
-- D (dependencies, supplied by the host script):
--   settings      shared settings table; .VeilSpearWarningEffect is the dropdown control (:SetVisible)
--   library       table with .Unloaded, :Notify(text, seconds), .Scheme.{MainColor, FontColor, Font}
--   styler        optional table with .StyleTracerBeam(beam, effect, color) (default: library)
--   options       table of UI controls by flag; options.VeilSpearWarning:SetValue(false) is called when the game's modules are missing
--   LocalPlayer, Players, ReplicatedStorage, RunService
--   getRole()     "Survivor" / "Killer" / "Spectator"
--   isKiller(plr) true when plr plays a killer (used to pick which players are scanned for a held spear)
--   wrap          optional function(fn) -> fn, the host's protected-call wrapper for the preview step (default: identity)
--   releaseColor  optional Color3. The original's remote handler reads an undefined global `RELEASE_COLOR` for the
--                 icon/stroke colour on launch (so it is nil there); leave unset to reproduce that exactly
--
-- Globals used like the original: workspace, Instance, Vector3, CFrame, UDim, UDim2, Enum, NumberSequence, ColorSequence,
-- Color3, os.clock, task.delay, typeof, warn.

local M = {}

M.MaxTracks = 8 -- warnings kept at once
M.ScanInterval = 0.1 -- held-spear scan / path refresh interval (seconds)
M.PathStep = 1 / 30 -- time step of the path preview
M.FadeDelay = 3 -- seconds a finished warning stays fully visible
M.FadeTime = 1 -- seconds it then takes to fade
M.StopMemory = 6 -- seconds a stopped spear id is remembered (ignores late launch events)
M.FoldName = "SixSenseVeilSpearWarnings"
M.PreviewFolderName = "SixSenseVeilWarningPreview"
M.PreviewSeconds = 3

M.BodyParts = {
	"Head", "Torso", "UpperTorso", "LowerTorso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}
-- animations that show a spear charge in progress: these ids count as a full charge ("fast"),
-- these as a charge that has been held for the animation's TimePosition ("timed")
M.FastChargeAnimations = { ["79809716042968"] = true, ["122765810542358"] = true }
M.TimedChargeAnimations = { ["77303734522729"] = true }

M.Defaults = {
	UISize = 100,
	TextureWidth = 0.25,
	Effect = "Classic",
}

-- the controls of the Veil Spear Warning card, as data
M.Controls = {
	{
		Flag = "VeilSpearWarning", Kind = "Toggle", Text = "Veil Spear Warning", Default = false,
		Tooltip = "preview veil spear paths and warn when they threaten you.", Callback = "toggle",
	},
	{ Flag = "VeilSpearWarningColor", Kind = "ColorPicker", Parent = "VeilSpearWarning", Title = "trajectory color", Default = "white", Callback = "color" },
	{ Flag = "VeilSpearWarningOnHitColor", Kind = "ColorPicker", Parent = "VeilSpearWarning", Title = "on-hit warning color", Default = "red", Callback = "hitColor" },
	{ Flag = "VeilSpearWarningOnAirColor", Kind = "ColorPicker", Parent = "VeilSpearWarning", Title = "on-air warning color", Default = "orange", Callback = "airColor" },
	{
		Flag = "VeilSpearWarningUISize", Kind = "Slider", Text = "UI Size", Default = 100, Min = 50, Max = 200, Rounding = 0,
		Suffix = "%", Compact = true, Tooltip = "adjust the warning badge and text size.", Callback = "uiSize",
	},
	{ Kind = "Button", Text = "Test Size", Tooltip = "show the warning marker at the current size for three seconds.", Callback = "testSize" },
	{
		Flag = "VeilSpearWarningTextureWidth", Kind = "Slider", Text = "Effect Width", Default = 0.25, Min = 0.05, Max = 0.6,
		Rounding = 2, Compact = true, Tooltip = "adjust the warning trail thickness.", Callback = "width",
	},
	{
		Flag = "VeilSpearWarningEffect", Kind = "Dropdown", Text = "Trajectory Effect", Default = "Classic", Searchable = true,
		ValuesFrom = "TracerEffects", Tooltip = "choose the warning trail appearance.", Callback = "effect",
	},
}

-- default colours (white path, red when it threatens you, orange once released)
function M.defaultColors()
	return {
		normal = Color3.new(1.0, 1.0, 1.0),
		hit = Color3.new(1.0, 0.2549019753932953, 0.29411765933036804),
		air = Color3.new(1.0, 0.7215686440467834, 0.20000000298023224),
	}
end

function M.new(D)
	local S = D.settings
	local library = D.library
	local styler = D.styler or D.library -- has :StyleTracerBeam(beam, effect, color)
	local options = D.options or {}
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local ReplicatedStorage = D.ReplicatedStorage
	local RunService = D.RunService
	local getRole = D.getRole
	local isKiller = D.isKiller
	local wrap = D.wrap or function(fn) return fn end

	local F = { callbacks = {} }

	-- state (the original keeps these in upvalue cells and shared tables)
	local colors = D.colors or M.defaultColors()
	local normalColor, hitColor, airColor = colors.normal, colors.hit, colors.air
	local effect = D.effect or M.Defaults.Effect
	local textureWidth = D.textureWidth or M.Defaults.TextureWidth
	local scale = (D.uiSize or M.Defaults.UISize) / 100
	local enabled = false
	local folder = nil
	local remoteConn, heartbeatConn, renderConn = nil, nil, nil
	local mathModule, worldModule = nil, nil
	local tracks = {} -- [spear id] = warning
	local stopped = {} -- [spear id] = time until which late events for it are ignored
	local held = {} -- [character] = warning for a spear that is still in hand
	local released = {} -- [character] = { SawReleased }
	local nextScan = 0
	local preview = { track = nil, token = 0, folder = nil, conn = nil }
	F.tracks, F.stopped, F.held, F.released, F.preview = tracks, stopped, held, released, preview

	function F.getState()
		return {
			enabled = enabled, folder = folder, remoteConn = remoteConn, heartbeatConn = heartbeatConn, renderConn = renderConn,
			math = mathModule, world = worldModule, effect = effect, textureWidth = textureWidth, scale = scale,
			normalColor = normalColor, hitColor = hitColor, airColor = airColor, nextScan = nextScan,
		}
	end

	-- small helpers ------------------------------------------------------------------------------------------------
	local function scaled(value)
		return math.floor(value * scale + 0.5)
	end

	local function classic()
		return effect == "Classic" or effect == "none (solid)"
	end

	function F.makePart(name, size, transparency)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Transparency = transparency
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow, part.Material, part.Color = false, Enum.Material.Neon, normalColor
		return part
	end

	-- styles a beam (or the curve) with `color` (default: the trajectory colour)
	function F.styleBeam(beam, color)
		color = color or normalColor
		if classic() then
			beam.Texture = ""
			beam.Brightness = 1
			beam.LightEmission = 1
			beam.Color = ColorSequence.new(color)
		else
			styler.StyleTracerBeam(beam, effect, color)
			beam.TextureLength = 3
			beam.TextureSpeed = 3
			beam.Brightness = 1.5
		end
		local width = classic() and 0.065 or textureWidth
		beam.Width0 = width
		beam.Width1 = width
	end

	-- the attachment at position `index` of a warning's path (created on first use)
	function F.ensureNode(track, index, position)
		local node = track.Nodes[index]
		if not node then
			node = Instance.new("Attachment")
			node.Parent = track.Anchor
			node.Position = position
			track.Nodes[index] = node
		end
		track.Goals[index] = position
		if not track.Initialized then
			node.Position = position
		end
	end

	-- one path segment between two points
	function F.drawSegment(track, index, from, to)
		F.ensureNode(track, index, from)
		F.ensureNode(track, index + 1, to)
		local beam = track.Beams[index]
		if not beam then
			beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = track.Nodes[index], track.Nodes[index + 1]
			beam.FaceCamera = true
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.Segments = 1
			beam.Transparency, beam.Parent = NumberSequence.new(0.1), track.Anchor
			track.Beams[index] = beam
		end
		local color = track.Threat and hitColor or normalColor
		if beam:GetAttribute("WarningEffect") ~= effect or track.LastColor ~= color then
			F.styleBeam(beam, color)
			beam:SetAttribute("WarningEffect", effect)
		end
		beam.Enabled = true
	end

	-- sizes the badge and labels of a warning to the UI size setting
	function F.resize(track)
		track.Gui.Size = UDim2.fromOffset(scaled(84), scaled(72))
		track.Badge.Size = UDim2.fromOffset(scaled(46), scaled(46))
		track.Badge.Position = UDim2.fromOffset(scaled(19), scaled(3))
		track.Stroke.Thickness = 1.2 * scale
		track.Icon.Size = UDim2.fromOffset(scaled(46), scaled(22))
		track.Icon.Position = UDim2.fromOffset(0, scaled(1))
		track.Icon.TextSize = scaled(19)
		track.Label.Size = UDim2.fromOffset(scaled(46), scaled(22))
		track.Label.Position = UDim2.fromOffset(0, scaled(22))
		track.Label.TextSize = scaled(9)
		track.Flags.Size = UDim2.fromOffset(scaled(84), scaled(22))
		track.Flags.Position = UDim2.fromOffset(0, scaled(49))
		track.Flags.TextSize = scaled(9)
	end

	-- builds the parts and the badge of a new warning for `packet`
	function F.createTrack(packet, parent)
		local anchor = F.makePart("VeilWarningPath", Vector3.new(0.05, 0.05, 0.05), 1)
		anchor.CFrame, anchor.Parent = CFrame.new(), parent or folder
		local marker = F.makePart("PredictedImpact", Vector3.new(0.1, 0.1, 0.1), 1)
		marker.Parent = anchor
		local gui = Instance.new("BillboardGui")
		gui.Name, gui.Size, gui.StudsOffsetWorldSpace = "ImpactLabel", UDim2.fromOffset(84, 72), Vector3.new(0, 0.4, 0)
		gui.AlwaysOnTop = true
		gui.Adornee = marker
		gui.Parent = marker
		local badge = Instance.new("Frame")
		badge.Name, badge.Size, badge.Position = "WarningBadge", UDim2.fromOffset(46, 46), UDim2.fromOffset(19, 3)
		badge.BackgroundColor3 = library.Scheme.MainColor
		badge.BackgroundTransparency = 0.12
		badge.BorderSizePixel = 0
		badge.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = badge
		local stroke = Instance.new("UIStroke")
		stroke.Color = normalColor
		stroke.Thickness = 1.2
		stroke.Parent = badge
		local icon = Instance.new("TextLabel")
		icon.Name, icon.Text, icon.Size, icon.Position = "WarningIcon", "!", UDim2.fromOffset(46, 22), UDim2.fromOffset(0, 1)
		icon.BackgroundTransparency, icon.TextColor3, icon.TextSize, icon.FontFace = 1, normalColor, 19, library.Scheme.Font
		icon.Parent = badge
		local label = Instance.new("TextLabel")
		label.Name, label.Size, label.Position = "Phase", UDim2.fromOffset(46, 22), UDim2.fromOffset(0, 22)
		label.BackgroundTransparency = 1
		label.TextSize = 9
		label.TextColor3, label.FontFace = library.Scheme.FontColor, library.Scheme.Font
		label.Parent = badge
		local flags = Instance.new("TextLabel")
		flags.Name, flags.Size, flags.Position = "Flags", UDim2.fromOffset(84, 22), UDim2.fromOffset(0, 49)
		flags.BackgroundTransparency, flags.TextSize, flags.FontFace = 1, 9, library.Scheme.Font
		flags.TextColor3 = normalColor
		flags.TextStrokeTransparency = 0.4
		flags.Parent = gui
		local curveStart, curveEnd = Instance.new("Attachment"), Instance.new("Attachment")
		curveStart.Parent = anchor
		curveEnd.Parent = anchor
		local curve = Instance.new("Beam")
		curve.Name = "TrajectoryTexture"
		curve.Attachment0 = curveStart
		curve.Attachment1 = curveEnd
		curve.FaceCamera = true
		curve.Segments = 64
		curve.LightInfluence = 0
		curve.Enabled = false
		curve.Parent = anchor
		local track = {
			Anchor = anchor, Marker = marker, Gui = gui, Label = label, Badge = badge, Stroke = stroke, Icon = icon, Flags = flags,
			Beams = {}, Nodes = {}, Goals = {}, Packet = packet, NextUpdate = 0, Used = 0,
			Curve = curve, CurveStart = curveStart, CurveEnd = curveEnd,
		}
		F.resize(track)
		return track
	end

	function F.removeById(id)
		local track = tracks[id]
		if track then
			track.Anchor:Destroy()
			tracks[id] = nil
		end
	end

	-- drops every warning (and the stop memory)
	function F.clearAll()
		for id in pairs(tracks) do
			F.removeById(id)
		end
		for character, track in pairs(held) do
			track.Anchor:Destroy()
			held[character] = nil
		end
		table.clear(released)
		nextScan = 0
		table.clear(stopped)
	end

	-- fraction (0..1) along start -> finish where the segment first enters the part's box, or nil
	function F.segmentBox(start, finish, part)
		local localStart = part.CFrame:PointToObjectSpace(start)
		local localDelta = part.CFrame:VectorToObjectSpace(finish - start)
		local half = part.Size * 0.5
		local entry, exit = 0, 1
		for _, axis in ipairs({ "X", "Y", "Z" }) do
			local s, d, h = localStart[axis], localDelta[axis], half[axis]
			if math.abs(d) < 1.0e-8 then
				if s < -h then
					return nil
				elseif s > h then
					return nil
				end
			else
				local t1, t2 = (-h - s) / d, (h - s) / d
				if t1 > t2 then
					t1, t2 = t2, t1
				end
				entry, exit = math.max(entry, t1), math.min(exit, t2)
				if entry > exit then
					return nil
				end
			end
		end
		return entry
	end

	-- re-evaluates a warning's predicted path against the local character
	function F.evaluate(track, now)
		local packet = track.Packet
		local velocity = packet.Direction * packet.Speed
		local lastPoint = mathModule.position(packet.Origin, velocity, 0)
		local contact = track.ElapsedContact
		local character = LocalPlayer.Character
		local parts = {}
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and not character:GetAttribute("Knocked") and not character:GetAttribute("IsHooked") then
			for _, name in ipairs(M.BodyParts) do
				local part = character:FindFirstChild(name)
				if part then
					if part:IsA("BasePart") then
						parts[#parts + 1] = part
					end
				end
			end
		end
		local launchOffset = track.Held and 0 or math.max(0, now - packet.LaunchTime)
		local time, firstHit = 0, nil
		local threat, threatPoint, threatBody = false, nil, nil
		local used = 0
		while true do
			local keepGoing
			if contact then
				keepGoing = not contact
			else
				keepGoing = time < mathModule.MaxLife
			end
			if not keepGoing then
				break
			end
			local nextTime = math.min(time + M.PathStep, mathModule.MaxLife)
			local nextPoint = mathModule.position(packet.Origin, velocity, nextTime)
			local piercing = packet.Piercing
			local mayCast
			if piercing then
				mayCast = not firstHit
			else
				mayCast = not piercing
			end
			local hit = mayCast and worldModule.cast(lastPoint, nextPoint, packet.Source) or nil
			if hit then
				firstHit = firstHit or hit
			end
			if piercing then
				hit = nil
			end
			local segmentEnd = hit and hit.Position or nextPoint
			if not threat then
				if nextTime >= launchOffset then
					local segmentStart = time < launchOffset and mathModule.position(packet.Origin, velocity, launchOffset) or lastPoint
					local bestFraction, bestPart
					for _, part in ipairs(parts) do
						local fraction = F.segmentBox(segmentStart, segmentEnd, part)
						if fraction then
							if bestFraction then
								if fraction < bestFraction then
									bestFraction, bestPart = fraction, part
								end
							else
								bestFraction, bestPart = fraction, part
							end
						end
					end
					if bestFraction then
						threat, threatPoint, threatBody = true, segmentStart:Lerp(segmentEnd, bestFraction), bestPart
					end
				end
			end
			used += 1
			F.drawSegment(track, used, lastPoint, segmentEnd)
			if hit then
				contact = { Hit = hit, Time = time + (nextTime - time) * hit.Fraction }
				break
			end
			time, lastPoint = nextTime, nextPoint
		end
		for index = used + 1, #track.Beams, 1 do
			track.Beams[index].Enabled = false
		end
		track.Used = used
		track.Threat = threat
		track.ThreatBody = threatBody
		track.ThreatLocalPosition = threatBody and threatBody.CFrame:PointToObjectSpace(threatPoint) or nil
		local flightTime = contact and contact.Time or mathModule.MaxLife
		local origin, goal = packet.Origin, track.Goals[used + 1]
		track.Control0 = origin + velocity * (flightTime / 3)
		track.Control1 = goal - mathModule.velocity(velocity, flightTime) * (flightTime / 3)
		track.Marker.Color = normalColor
		local markerGoal = threatPoint or contact and contact.Hit.Position or firstHit and firstHit.Position
		if markerGoal then
			track.MarkerGoal, track.Marker.Transparency, track.Gui.Enabled = markerGoal, 1, true
		else
			track.MarkerGoal = track.Held and packet.Origin
				or mathModule.position(packet.Origin, velocity, math.min(launchOffset, mathModule.MaxLife))
			track.Marker.Transparency, track.Gui.Enabled = 1, true
		end
	end

	-- per frame look of one warning: smoothing, colours, text. `fade` is 0 (visible) .. 1 (gone)
	function F.updateVisuals(track, dt, fade)
		local blend = 1 - math.exp(-28 * math.min(dt, 0.1))
		for index = 1, track.Used + 1, 1 do
			local node, goal = track.Nodes[index], track.Goals[index]
			if node then
				if goal then
					node.Position = (node.Position - goal).Magnitude > 40 and goal or node.Position:Lerp(goal, blend)
				end
			end
		end
		if track.Threat and track.ThreatBody and track.ThreatBody.Parent and track.ThreatLocalPosition then
			track.Marker.CFrame = CFrame.new(track.ThreatBody.CFrame:PointToWorldSpace(track.ThreatLocalPosition))
		elseif track.MarkerGoal then
			local current = track.Marker.Position
			track.Marker.CFrame =
				CFrame.new((current - track.MarkerGoal).Magnitude > 40 and track.MarkerGoal or current:Lerp(track.MarkerGoal, blend))
		end
		local textured = effect ~= "Classic" and effect ~= "none (solid)"
		if textured then
			if track.Control0 then
				if track.Control1 then
					if track.Used > 0 then
						track.DrawControl0 = track.DrawControl0 and track.DrawControl0:Lerp(track.Control0, blend) or track.Control0
						track.DrawControl1 = track.DrawControl1 and track.DrawControl1:Lerp(track.Control1, blend) or track.Control1
						local startPoint, endPoint = track.Nodes[1].Position, track.Nodes[track.Used + 1].Position
						local startTangent, endTangent = track.DrawControl0 - startPoint, endPoint - track.DrawControl1
						local function frame(position, tangent)
							local forward = tangent.Magnitude > 1.0e-5 and tangent.Unit or Vector3.new(1.0, 0.0, 0.0)
							local up = math.abs(forward:Dot(Vector3.new(0.0, 1.0, 0.0))) > 0.98 and Vector3.new(0.0, 0.0, 1.0)
								or Vector3.new(0.0, 1.0, 0.0)
							local right = forward:Cross(up).Unit
							return CFrame.fromMatrix(position, forward, right:Cross(forward), right)
						end
						track.CurveStart.CFrame, track.CurveEnd.CFrame = frame(startPoint, startTangent), frame(endPoint, endTangent)
						track.Curve.CurveSize0, track.Curve.CurveSize1 = startTangent.Magnitude, endTangent.Magnitude
					end
				end
			end
		end
		track.Curve.Enabled = textured and track.Used > 0
		for index, beam in ipairs(track.Beams) do
			if textured then
				beam.Enabled = false
			else
				beam.Enabled = index <= track.Used
			end
		end
		local base = track.Held and 0.25 or 0.1
		if track.LastFade ~= fade or track.LastHeld ~= track.Held then
			local transparency = NumberSequence.new(base + (1 - base) * fade)
			for _, beam in ipairs(track.Beams) do
				beam.Transparency = transparency
			end
			track.Curve.Transparency = transparency
			track.LastFade, track.LastHeld = fade, track.Held
		end
		local lineColor = track.Threat and hitColor or normalColor
		local threatColor = track.Threat and hitColor
		local badgeColor
		if threatColor then
			badgeColor = threatColor
		else
			local isHeld = track.Held
			badgeColor = (if isHeld then track.ReleaseObserved else not isHeld) and airColor or normalColor
		end
		track.Stroke.Color, track.Icon.TextColor3 = badgeColor, badgeColor
		if track.LastColor ~= lineColor or track.LastEffect ~= effect then
			for _, beam in ipairs(track.Beams) do
				F.styleBeam(beam, lineColor)
				beam:SetAttribute("WarningEffect", effect)
			end
			F.styleBeam(track.Curve, lineColor)
			track.LastColor, track.LastEffect = lineColor, effect
		end
		track.Stroke.Transparency, track.Icon.TextTransparency, track.Label.TextTransparency = fade, fade, fade
		track.Badge.BackgroundTransparency = 0.12 + 0.88 * fade
		track.Badge.BackgroundColor3 = library.Scheme.MainColor
		track.Label.TextColor3 = library.Scheme.FontColor
		track.Label.FontFace, track.Icon.FontFace = library.Scheme.Font, library.Scheme.Font
		track.Flags.FontFace, track.Flags.TextColor3, track.Flags.TextTransparency = library.Scheme.Font, badgeColor, fade
		if track.Held and not track.ReleaseObserved then
			local seconds = track.ChargeSince
				and math.max(track.ObservedCharge or 0, workspace:GetServerTimeNow() - track.ChargeSince)
			track.Label.Text = seconds and string.format("HELD\n%.1fs", seconds) or "READY"
		elseif track.Impact then
			track.Label.Text = track.Impact.Reason == "hit" and "HIT" or "IMPACT"
		else
			track.Label.Text = track.ReleaseObserved and "RELEASED" or "IN AIR"
		end
		track.Flags.Text = (track.Threat and "ON HIT" or "")
			.. (track.Threat and track.Packet.Piercing and "\n" or "")
			.. (track.Packet.Piercing and "PASSIVE" or "")
		track.Initialized = true
	end

	-- RenderStepped: animate every warning
	function F.renderStep(dt)
		local now = workspace:GetServerTimeNow()
		for _, track in pairs(held) do
			F.updateVisuals(track, dt, 0)
		end
		for _, track in pairs(tracks) do
			local fade = track.FinishedAt and math.clamp((now - track.FinishedAt - M.FadeDelay) / M.FadeTime, 0, 1) or 0
			F.updateVisuals(track, dt, fade)
		end
	end

	-- looks for other killers holding or charging a Veil spear and shows their predicted throw
	function F.scanHeld(now)
		if now < nextScan then
			return
		end
		nextScan = now + M.ScanInterval
		local seen, count = {}, 0
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player ~= LocalPlayer and player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local head = character and character:FindFirstChild("Head")
			local equipped = character
				and (character:GetAttribute("VeilSpearEquipped") == true or character:GetAttribute("spearmode") == true)
			local charging = character and character:GetAttribute("VeilSpearCharging") == true
			local active, record = equipped or charging, character and released[character]
			if record then
				if not charging then
					record.SawReleased = true
				end
			end
			if record then
				if record.SawReleased then
					if charging then
						released[character] = nil
					end
				end
			end
			if character then
				if not active then
					released[character] = nil
				end
			end
			local look = character and character:GetAttribute("CamLook")
			if active then
				if head then
					if head:IsA("BasePart") then
						if humanoid then
							if humanoid.Health > 0 then
								if character:GetAttribute("IsStunned") then
								else
									if character:GetAttribute("Immobile") then
									else
										if isKiller(player) then
											if mathModule.vector(look) then
												if look.Magnitude > 0.001 then
													if released[character] then
													else
														if count < M.MaxTracks then
															local newCount = count + 1
															seen[character] = true
															local warning = held[character]
															if not warning then
																warning = F.createTrack({ Source = character })
																warning.Held, warning.ChargeSince = true, charging and now or nil
																held[character] = warning
															end
															if charging then
																if not warning.WasCharging then
																	warning.ChargeSince = now
																end
															end
															if not charging then
																warning.ChargeSince = nil
															end
															if warning.WasCharging then
																if not charging then
																	warning.ReleaseObserved = true
																end
															end
															if charging then
																warning.ReleaseObserved = nil
															end
															warning.WasCharging = charging
															local charge = charging and math.max(0, now - (warning.ChargeSince or now)) or 0
															local animator = humanoid:FindFirstChildOfClass("Animator")
															if charging then
																if animator then
																	for _, animationTrack in ipairs(animator:GetPlayingAnimationTracks()) do
																		local id = animationTrack.Animation
																			and animationTrack.Animation.AnimationId:match("%d+")
																		charge = if M.FastChargeAnimations[id]
																			then math.max(charge, 2)
																			else if M.TimedChargeAnimations[id]
																				then math.max(charge, animationTrack.TimePosition)
																				else charge
																	end
																end
															end
															warning.ObservedCharge = charge
															local direction = look.Unit
															local origin = head.Position + direction * mathModule.SpawnOffset
															warning.Packet = {
																Source = character,
																Origin = origin,
																CameraOrigin = head.Position,
																Direction = direction,
																Speed = mathModule.power(math.max(mathModule.MinimumChargeTime, charge)),
																LaunchTime = now,
																Piercing = character:GetAttribute("EmpoweredSpear") ~= nil,
															}
															warning.CheckedTime = nil
															warning.CheckedPosition = nil
															warning.ElapsedContact = nil
															local ok, err = pcall(F.evaluate, warning, now)
															if not ok then
																warning.Anchor:Destroy()
																held[character] = nil
																warn("held spear warning dropped: " .. tostring(err))
															end
															count = newCount
														end
													end
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
		for character, warning in pairs(held) do
			if not seen[character] then
				warning.Anchor:Destroy()
				held[character] = nil
			end
		end
		for character in pairs(released) do
			if not character:IsDescendantOf(workspace) then
				released[character] = nil
			end
		end
	end

	-- SpearState.OnClientEvent(kind, data): "launch" starts a warning, "stop" ends it
	function F.onSpearEvent(kind, data)
		if enabled then
			if type(data) ~= "table" then
				return
			elseif data.Id == nil then
				return
			end
		else
			return
		end
		local now = workspace:GetServerTimeNow()
		if kind == "stop" then
			stopped[data.Id] = now + M.StopMemory
			local warning = tracks[data.Id]
			if not warning then
				return
			end
			if (data.Impact or data.Reason == "hit") and mathModule.vector(data.Position) then
				warning.Impact = data
				warning.Threat = nil
				local bestDistance, bestIndex = 1 / 0, nil
				for index = 1, warning.Used, 1 do
					local from = warning.Goals[index]
					local delta = warning.Goals[index + 1] - from
					local distance = (
						from
						+ delta * (delta:Dot(delta) > 0 and math.clamp((data.Position - from):Dot(delta) / delta:Dot(delta), 0, 1) or 0)
						- data.Position
					).Magnitude
					if distance < bestDistance then
						bestDistance, bestIndex = distance, index
					else
					end
				end
				if bestIndex then
					warning.Used, warning.Goals[bestIndex + 1] = bestIndex, data.Position
					for index = bestIndex + 1, #warning.Beams, 1 do
						warning.Beams[index].Enabled = false
					end
				end
				warning.FinishedAt, warning.Expires = now, now + M.FadeDelay + M.FadeTime
				if warning.Used > 0 then
					local velocity, time, last, origin =
						warning.Packet.Direction * warning.Packet.Speed,
						math.max(0, (warning.Used - 1) * M.PathStep),
						warning.Goals[warning.Used],
						warning.Packet.Origin
					local ahead = mathModule.position(origin, velocity, time + M.PathStep) - last
					local fraction = ahead:Dot(ahead) > 0 and math.clamp((data.Position - last):Dot(ahead) / ahead:Dot(ahead), 0, 1) or 0
					time += M.PathStep * fraction
					warning.Control0 = origin + velocity * (time / 3)
					warning.Control1 = data.Position - mathModule.velocity(velocity, time) * (time / 3)
				end
				warning.MarkerGoal = data.Position
				warning.Marker.Transparency, warning.Gui.Enabled = 1, true
			else
				warning.FinishedAt, warning.Expires = now, now + M.FadeDelay + M.FadeTime
				warning.Gui.Enabled = false
			end
			return
		end
		if kind ~= "launch" then
			return
		elseif stopped[data.Id] then
			return
		elseif getRole() ~= "Survivor" then
			return
		elseif mathModule.vector(data.Origin) then
			if mathModule.vector(data.Direction) then
				if mathModule.finite(data.Speed) then
					if data.Speed <= 0 then
						return
					elseif mathModule.finite(data.LaunchTime) then
						if data.LaunchTime > now + 0.25 then
							return
						elseif now - data.LaunchTime >= mathModule.MaxLife then
							return
						elseif math.abs(data.Direction.Magnitude - 1) > 0.01 then
							return
						elseif typeof(data.Source) ~= "Instance" then
							return
						elseif data.Source:IsA("Model") then
							if data.Source == LocalPlayer.Character then
								return
							else
								if not data.Source:IsDescendantOf(workspace) then
									return
								end
							end
						else
							return
						end
					else
						return
					end
				else
					return
				end
			else
				return
			end
		else
			return
		end
		local warning = held[data.Source]
		local existing = tracks[data.Id]
		if warning then
			held[data.Source] = nil
			if existing then
				warning.Anchor:Destroy()
			else
				tracks[data.Id] = warning
				existing = warning
			end
		end
		local source, record = data.Source, {}
		record.SawReleased, released[source] = data.Source:GetAttribute("VeilSpearCharging") ~= true, record
		if not existing then
			local count, oldestTime, oldestId = 0, 1 / 0, nil
			for id, other in pairs(tracks) do
				count += 1
				if other.Packet.LaunchTime < oldestTime then
					oldestTime, oldestId = other.Packet.LaunchTime, id
				else
				end
			end
			if count >= M.MaxTracks then
				F.removeById(oldestId)
			end
			existing = F.createTrack(data)
			tracks[data.Id] = existing
		end
		existing.Packet = table.clone(data)
		existing.NextUpdate = 0
		existing.Held = false
		existing.ReleaseObserved = nil
		existing.Impact = nil
		existing.FinishedAt = nil
		existing.Expires = nil
		if D.releaseColor ~= nil then
			existing.Stroke.Color = D.releaseColor
			existing.Icon.TextColor3 = D.releaseColor
		end
		existing.CheckedTime = nil
		existing.CheckedPosition = nil
		existing.ElapsedContact = nil
	end

	-- Heartbeat: expire warnings, re-evaluate paths, scan for held spears
	function F.heartbeat()
		if library.Unloaded then
			F.stop()
			return
		end
		local now = workspace:GetServerTimeNow()
		for id, until_ in pairs(stopped) do
			if now >= until_ then
				stopped[id] = nil
			end
		end
		if getRole() ~= "Survivor" then
			F.clearAll()
			return
		end
		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			if humanoid.Health <= 0 then
				F.clearAll()
				return
			end
		else
			F.clearAll()
			return
		end
		F.scanHeld(now)
		for id, warning in pairs(tracks) do
			if warning.Expires then
				if now >= warning.Expires then
					F.removeById(id)
				else
					local impact = warning.Impact
					local position = impact and impact.Position
					position = if impact
						then if typeof(impact.Part) == "Instance"
							then if impact.Part:IsA("BasePart")
								then if impact.Part:IsDescendantOf(workspace)
									then if mathModule.vector(impact.LocalPosition)
										then impact.Part.CFrame:PointToWorldSpace(impact.LocalPosition)
										else position
									else position
								else position
							else position
						else position
					if warning.Impact then
						warning.MarkerGoal = position
					end
				end
			else
				local packet = warning.Packet
				local alive = packet.Source:IsDescendantOf(workspace)
				if not alive or now - packet.LaunchTime >= mathModule.MaxLife then
					warning.FinishedAt, warning.Expires = now, now + M.FadeDelay + M.FadeTime
					warning.Gui.Enabled = false
				elseif now >= warning.NextUpdate then
					warning.NextUpdate = now + M.ScanInterval
					local ok, err = pcall(F.evaluate, warning, now)
					if not ok then
						F.removeById(id)
						warn("veil spear warning dropped: " .. tostring(err))
					end
				end
			end
		end
	end

	-- turns the warning off and removes everything it created
	function F.stop()
		enabled = false
		if remoteConn then
			remoteConn:Disconnect()
			remoteConn = nil
		end
		if heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
		if renderConn then
			renderConn:Disconnect()
			renderConn = nil
		end
		F.clearAll()
		if folder then
			folder:Destroy()
			folder = nil
		end
	end

	-- loads the game's SpearMath / SpearWorld modules and checks they have what the preview needs
	local function loadContracts(veilModules)
		return pcall(function()
			return require(veilModules:FindFirstChild("SpearMath")), require(veilModules:FindFirstChild("SpearWorld"))
		end)
	end

	function F.callbacks.toggle(state)
		F.stop()
		local control = S.VeilSpearWarningEffect
		if control then
			control:SetVisible(state)
		end
		if not state then
			return
		end
		local veilModules = ReplicatedStorage.Modules.Killers:FindFirstChild("Veil")
		local veilRemotes = ReplicatedStorage.Remotes.Killers:FindFirstChild("Veil")
		local spearState = veilRemotes and veilRemotes:FindFirstChild("SpearState")
		local ok, spearMath, spearWorld = loadContracts(veilModules)
		if ok then
			if type(spearMath) == "table" then
				if type(spearWorld) == "table" then
					if type(spearMath.position) == "function" then
						if type(spearMath.velocity) == "function" then
							if type(spearMath.vector) == "function" then
								if type(spearMath.finite) == "function" then
									if spearMath.finite(spearMath.MaxLife) then
										if spearMath.MaxLife > 0 then
											if spearMath.MaxLife <= 10 then
												if type(spearWorld.cast) == "function" then
													if type(spearMath.power) == "function" then
														if spearMath.finite(spearMath.MinimumChargeTime) then
															if spearMath.finite(spearMath.SpawnOffset) then
																if spearState then
																	if spearState:IsA("RemoteEvent") or spearState:IsA("UnreliableRemoteEvent") then
																		mathModule, worldModule = spearMath, spearWorld
																		enabled = true
																		folder = Instance.new("Folder")
																		folder.Name = M.FoldName
																		folder.Parent = workspace
																		remoteConn = spearState.OnClientEvent:Connect(F.onSpearEvent)
																		heartbeatConn = RunService.Heartbeat:Connect(F.heartbeat)
																		renderConn = RunService.RenderStepped:Connect(F.renderStep)
																		return
																	end
																end
															end
														end
													end
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
		library:Notify("veil spear warning unavailable: native projectile contracts missing.", 4)
		if options.VeilSpearWarning then
			options.VeilSpearWarning:SetValue(false)
		end
	end

	-- colour callbacks
	function F.callbacks.color(value)
		normalColor = value
		for _, track in pairs(tracks) do
			track.NextUpdate = 0
		end
	end

	function F.callbacks.hitColor(value)
		hitColor = value
	end

	function F.callbacks.airColor(value)
		airColor = value
	end

	function F.callbacks.uiSize(value)
		scale = value / 100
		for _, track in pairs(held) do
			F.resize(track)
		end
		for _, track in pairs(tracks) do
			F.resize(track)
		end
		if preview.track then
			F.resize(preview.track)
		end
	end

	function F.callbacks.width(value)
		textureWidth = value
		for _, group in ipairs({ held, tracks }) do
			for _, track in pairs(group) do
				track.LastEffect = nil
			end
		end
	end

	function F.callbacks.effect(value)
		effect = value
		for _, group in ipairs({ held, tracks }) do
			for _, track in pairs(group) do
				local color = track.Threat and hitColor or normalColor
				for _, beam in ipairs(track.Beams) do
					F.styleBeam(beam, color)
					beam:SetAttribute("WarningEffect", effect)
				end
				track.LastEffect = effect
				track.LastColor = color
				F.styleBeam(track.Curve, color)
			end
		end
	end

	-- "Test Size": shows a sample warning in front of the camera for three seconds ---------------------------------
	function F.clearPreview()
		preview.token += 1
		if preview.conn then
			preview.conn:Disconnect()
			preview.conn = nil
		end
		if preview.folder then
			preview.folder:Destroy()
			preview.folder = nil
		end
		preview.track = nil
	end

	function F.callbacks.testSize()
		F.clearPreview()
		local camera = workspace.CurrentCamera
		if library.Unloaded then
			return
		end
		if not camera then
			return
		end
		local token = preview.token
		local deadline = os.clock() + M.PreviewSeconds
		preview.folder = Instance.new("Folder")
		preview.folder.Name = M.PreviewFolderName
		preview.folder.Parent = workspace
		local track = F.createTrack({}, preview.folder)
		preview.track = track
		track.Label.Text = "IN AIR"
		track.Flags.Text = "ON HIT"
		track.Stroke.Color = airColor
		track.Icon.TextColor3 = airColor
		track.Flags.TextColor3 = hitColor
		track.Badge.BackgroundColor3 = library.Scheme.MainColor
		track.Label.TextColor3 = library.Scheme.FontColor
		preview.conn = RunService.RenderStepped:Connect(wrap(function()
			if os.clock() >= deadline then
				F.clearPreview()
				return
			end
			local current = workspace.CurrentCamera
			if preview.track then
				if current then
					preview.track.Marker.CFrame = current.CFrame * CFrame.new(0, 0, -10)
				end
			end
		end))
		task.delay(M.PreviewSeconds, function()
			if preview.token == token then
				F.clearPreview()
			end
		end)
	end

	-- the host calls this from its unload handler
	F.unload = F.stop

	return F
end

return M

end

Modules.AutoSkillCheck = function()
--!nocheck
-- AutoSkillCheck: readable reconstruction of the SixSense v13 auto skillcheck feature.
-- Every function below was rebuilt from the lifted prototypes and is differential-tested
-- against the originals (see test.luau). Prototype ids are in the comments.
--
-- Everything in the feature is rebuilt here, including the watcher (native 113). `F.install()` wires the helpers
-- onto State/Helpers the way proto 40 does.

local M = {}

-- default state (proto 40). values marked (keep) are only written when unset.
M.StateDefaults = {
	skillcheckHitChance = 100,
	skillcheckRandomMin = 50,
	skillcheckHitRandomizer = false, -- keeps an existing `true`
	kingScourgeHitChance = 100,
	kingScourgeAllowed = true,
	skillcheckForceGrace = 0.25,
	skillcheckForceTick = 0.04,
	skillcheckForceSessionDuration = 3.5,
	skillcheckLegitMinPressGap = 0.08,
	kingScourceSafetyHold = 4,
	_kingScourgeSerial = 0,
	_kingScourceActive = false,
	_kingScourceExpireAt = 0,
	autoSkillcheckEnabled = false,
	autoSkillUserToggle = false,
	autoSkillcheckMode = 'Instant',
}

-- UI controls, exactly as registered in proto 225
M.Controls = {
	{ Name = 'AutoSkillcheck', Kind = 'Toggle', Default = false,
		Tooltip = 'complete generator, healing and trap skillchecks automatically.' },
	{ Name = 'AutoSkillcheckMode', Kind = 'Dropdown', Default = 'Instant', Values = { 'Instant', 'Legit' },
		Tooltip = 'choose immediate completion or timed skillchecks.' },
	{ Name = 'SkillcheckHitChance', Kind = 'Slider', Min = 0, Max = 100,
		Tooltip = 'choose how often successful skillchecks receive a perfect result.' },
	{ Name = 'AllowKingScourge', Kind = 'Dropdown', Default = 'Yes', Text = "Allow King's Scourge" },
	{ Name = 'KingScourgeHitChance', Kind = 'Slider', Min = 0, Max = 100,
		Tooltip = "set the chance of a perfect result for each king's scourge stage." },
	{ Name = 'SkillcheckHitRandomizer', Kind = 'Checkbox', Text = 'Hit Randomizer' },
	{ Name = 'SkillcheckRandomMin', Kind = 'Slider', Min = 0, Max = 100, Text = 'Randomizer Minimum',
		Tooltip = 'set the minimum chance of a perfect skillcheck.' },
}

-- deps: env (globals: game, Enum, _G, getconnections, getupvalues, debug, task, tostring), userInputService,
--       State, Helpers, controls (name -> control), checkboxes (name -> control),
--       tick, wait, typeof, root (ReplicatedStorage-like), player, heartbeat (signal),
--       onHeartbeat (function), isPlayerKiller
function M.new(D)
	local S, H = D.State, D.Helpers
	local F = {}

	-- proto 83
	function F.shortestAngleDelta(a, b)
		return (b - a + 180) % 360 - 180
	end

	-- proto 84: did the line sweep through `target` going from `from` to `to`
	function F.angleSweptThrough(from, to, target)
		local total = H.shortestAngleDelta(from, to)
		if total == 0 then
			return false
		end
		local part = H.shortestAngleDelta(from, target)
		if total > 0 then
			return part >= 0 and part <= total
		end
		return part <= 0 and part >= total
	end

	-- proto 85
	function F.skillcheckShouldPress(line, goal, previous, offset)
		local lineAngle = line % 360
		local target = (goal % 360 + offset) % 360
		if math.abs(H.shortestAngleDelta(lineAngle, target)) <= 5 then
			return true
		end
		if previous ~= nil then
			return H.angleSweptThrough(previous % 360, lineAngle, target) and true or false
		end
		return false
	end

	-- proto 82: perfect window is goal+104 .. goal+114 degrees
	function F.isLineInGoalSweetSpot(line, goal)
		local angle = line % 360
		local low = (goal % 360 + 104) % 360
		local high = (goal % 360 + 114) % 360
		if high >= low then
			return angle >= low and angle <= high
		end
		return angle >= low or angle <= high
	end

	-- proto 86
	function F.skillcheckAlwaysPerfect()
		if S.skillcheckHitChance >= 100 then
			if S.skillcheckHitRandomizer then
				return S.skillcheckRandomMin >= 100
			end
			return true
		end
		return false
	end

	-- native 39: 109 = perfect, 130 = good. isKingScourge picks the other chance slider.
	function F.skillcheckTargetOffset(isKingScourge)
		local chance = math.clamp(isKingScourge and S.kingScourgeHitChance or S.skillcheckHitChance, 0, 100)
		local effective
		if S.skillcheckHitRandomizer then
			local floor = math.min(chance, math.clamp(S.skillcheckRandomMin, 0, 100))
			effective = if floor < chance then floor + math.random() * (chance - floor) else chance
		else
			effective = chance
		end
		if effective >= 100 then
			return 109
		end
		if effective <= 0 then
			return 130
		end
		return math.random() < effective / 100 and 109 or 130
	end

	-- native 90
	function F.finishKingScourge()
		S._kingScourceActive = false
		S._kingScourceExpireAt = 0
		S._kingScourgePoint = nil
		S._kingScourgeCheck = nil
		S._kingScourgeSerial = S._kingScourgeSerial + 1
	end

	-- proto 466: drop every connection and hidden gui
	function F.teardown()
		for _, connection in pairs(S.autoSkillConns) do
			if D.typeof(connection) == 'RBXScriptConnection' then
				pcall(function() connection:Disconnect() end)
			end
		end
		S.autoSkillConns = {}
		S._skillcheckWatchers = {}
		H.finishKingScourge()
		S._legitScannerActive = false
		for gui in pairs(S._hiddenSkillGuis) do
			if gui.Parent then
				gui.Enabled = true
			end
		end
		table.clear(S._hiddenSkillGuis)
	end

	-- proto 106590 (King Scourge start)
	local function onKingScourgeStart(_, point)
		if not S.autoSkillcheckEnabled then
			return
		end
		H.finishKingScourge()
		S._kingScourgePoint = point
		S._kingScourceActive = true
		S._kingScourceExpireAt = D.tick() + (tonumber(S.kingScourceSafetyHold) or 4)
		F.rescanGuis()
	end

	-- proto 105950 (King Scourge end)
	local function onKingScourgeEnd(point)
		if S._kingScourceActive and point == S._kingScourgePoint then
			H.finishKingScourge()
		end
	end

	local function track(connection)
		table.insert(S.autoSkillConns, connection)
	end

	-- proto 105730: hook KillerPerks.kingscourge start/end remotes, then the heartbeat expiry (native 2088)
	function F.connectKingScourge()
		local remotes = D.root:FindFirstChild('Remotes')
		local perks = remotes and remotes:FindFirstChild('KillerPerks')
		local folder = perks and perks:FindFirstChild('kingscourge')
		if not folder then
			return
		end
		local startEvent = folder:FindFirstChild('KingScourgeStart')
		local endEvent = folder:FindFirstChild('KingScourgeEnd')
		if startEvent then
			track(startEvent.OnClientEvent:Connect(onKingScourgeStart))
		end
		if endEvent then
			track(endEvent.OnClientEvent:Connect(onKingScourgeEnd))
		end
	end

	-- native 2088: runs every heartbeat, extends the king scourge window while its gui is visible
	function F.heartbeat()
		if S._kingScourceActive and S._kingScourceExpireAt and S._kingScourceExpireAt > 0 then
			if D.tick() > S._kingScourceExpireAt then
				local check = S._kingScourgeCheck
				if check and check.Parent and check.Visible then
					S._kingScourceExpireAt = D.tick() + S.kingScourceSafetyHold
				else
					H.finishKingScourge()
				end
			end
		end
	end

	-- proto 469
	function F.startHeartbeat()
		pcall(F.connectKingScourge)
		track(D.heartbeat:Connect(D.onHeartbeat or F.heartbeat))
	end

	-- proto 107234: remember which generator the player is repairing
	local function onGeneratorSkillcheck(gen, point)
		if S.autoSkillcheckEnabled then
			S.CurrentRepair = { Gen = gen, Point = point }
		end
	end

	-- proto 106310 (wrapped in pcall by 465)
	function F.connectGeneratorEvent()
		local remotes = D.root:FindFirstChild('Remotes')
		local generator = remotes and remotes:FindFirstChild('Generator')
		local event = generator and generator:FindFirstChild('SkillCheckEvent')
		if event and event:IsA('RemoteEvent') then
			track(event.OnClientEvent:Connect(onGeneratorSkillcheck))
		end
	end

	-- proto 468: attach to skillcheck guis that already exist
	function F.rescanGuis()
		local gui = D.player:FindFirstChild('PlayerGui')
		if not gui then
			return
		end
		local prompt = gui:FindFirstChild('SkillCheckPromptGui')
		local prompt2 = gui:FindFirstChild('SkillCheckPromptGui-con')
		if prompt then
			S.setupSkillcheckWatcher(prompt)
		end
		if prompt2 then
			S.setupSkillcheckWatcher(prompt2)
		end
	end

	-- proto 103999
	local function onGuiAdded(child)
		if child.Name == 'SkillCheckPromptGui' or child.Name == 'SkillCheckPromptGui-con' then
			D.wait(0.1)
			S.setupSkillcheckWatcher(child)
		end
	end

	-- proto 467
	function F.startWatchers()
		pcall(F.connectGeneratorEvent) -- proto 465
		local gui = D.player:FindFirstChild('PlayerGui')
		if not gui then
			return
		end
		local prompt = gui:FindFirstChild('SkillCheckPromptGui')
		local prompt2 = gui:FindFirstChild('SkillCheckPromptGui-con')
		if prompt then
			S.setupSkillcheckWatcher(prompt)
		end
		if prompt2 then
			S.setupSkillcheckWatcher(prompt2)
		end
		track(gui.ChildAdded:Connect(onGuiAdded))
	end

	-- proto 470
	function F.start()
		F.teardown()
		F.startHeartbeat()
		F.startWatchers()
		if S.autoSkillcheckMode ~= 'Legit' then
			S.autoSkillcheckMode = 'Instant'
		end
	end

	-- proto 471: turn the feature on/off from the toggle, never while playing killer
	function F.reconcile()
		if S.autoSkillUserToggle then
			if (D.isPlayerKiller or F.isPlayerKiller)() then
				if S.autoSkillcheckEnabled then
					S.autoSkillcheckEnabled = false
					F.teardown()
				end
			elseif not S.autoSkillcheckEnabled then
				S.autoSkillcheckEnabled = true
				F.start()
			end
		elseif S.autoSkillcheckEnabled then
			S.autoSkillcheckEnabled = false
			F.teardown()
		end
	end

	-- proto 472
	function F.disable()
		S.autoSkillcheckEnabled = false
		F.teardown()
	end

	-- proto 473: grey out / hide dependent controls
	function F.syncUi()
		local on = S.autoSkillUserToggle == true
		for _, name in ipairs({ 'AutoSkillcheckMode', 'SkillcheckHitChance', 'SkillcheckRandomMin', 'AllowKingScourge', 'KingScourgeHitChance' }) do
			local control = D.controls[name]
			if control then
				control:SetDisabled(not on)
			end
		end
		local randomizer = D.checkboxes.SkillcheckHitRandomizer
		if randomizer then
			randomizer:SetDisabled(not on)
		end
		local minimum = D.controls.SkillcheckRandomMin
		if minimum then
			minimum:SetVisible(S.skillcheckHitRandomizer)
		end
		local kingChance = D.controls.KingScourgeHitChance
		if kingChance then
			kingChance:SetVisible(S.kingScourgeAllowed)
		end
	end

	-- ===== input side: proto 81, 87, 88, 104645, 105364, 103556 =====
	local env = D.env

	-- proto 81: is this player on a team whose name contains "killer"
	function F.isPlayerKiller(player)
		player = player or D.player
		if not player then
			return false
		end
		local team = player.Team
		if not team then
			return false
		end
		local name = team.Name
		if not name then
			return false
		end
		name = env.tostring(name)
		if name == '' then
			return false
		end
		return string.find(name:lower(), 'killer', 1, true) ~= nil
	end

	-- proto 103556: tap a key through VirtualInputManager
	function F.sendKey(keyCode)
		local vim = env.game:GetService('VirtualInputManager')
		vim:SendKeyEvent(true, keyCode, false, env.game)
		env.task.wait(0.01)
		vim:SendKeyEvent(false, keyCode, false, env.game)
	end

	-- proto 105364: touch devices, fire the on-screen action button's own handlers
	function F.pressTouch(downOnly)
		local playerGui = env.game:GetService('Players').LocalPlayer:FindFirstChild('PlayerGui')
		if not playerGui then
			return
		end
		local mob = playerGui:FindFirstChild('Survivor-mob')
		if not mob then
			return
		end
		local controls = mob:FindFirstChild('Controls')
		if not controls then
			return
		end
		local action = controls:FindFirstChild('action')
		if not action then
			return
		end
		if not action:IsA('TextButton') and not action:IsA('ImageButton') then
			return
		end
		local events = downOnly and { 'MouseButton1Down' } or { 'MouseButton1Down', 'MouseButton1Up', 'MouseButton1Click' }
		for _, name in ipairs(events) do
			local signal = action[name]
			if signal then
				for _, connection in pairs(env.getconnections(signal)) do
					local fn = connection.Function
					if fn then
						fn()
					end
				end
			end
		end
	end

	-- proto 88: press the skillcheck key (configured via the kb_/pad_skillcheck attributes)
	function F.pressSpaceForSkillcheck(useConfiguredKey)
		local uis = env.game:GetService('UserInputService')
		local touchOnly = uis.TouchEnabled
		if touchOnly then
			touchOnly = not uis.KeyboardEnabled
		end
		local keyCode = env.Enum.KeyCode.Space
		if useConfiguredKey then
			local isConsole = D.player:GetAttribute('platform') == 'Console'
			local name = D.player:GetAttribute(isConsole and 'pad_skillcheck' or 'kb_skillcheck')
			if not name then
				name = isConsole and 'ButtonL1' or 'Space'
			end
			keyCode = env.Enum.KeyCode[name] or keyCode
		end
		if touchOnly then
			pcall(F.pressTouch, useConfiguredKey)
			return
		end
		local helper = env._G.InputHelper
		if helper then
			helper.PressKey(keyCode, 0.01)
		else
			pcall(F.sendKey, keyCode)
		end
	end

	-- proto 104645: inspect a handler's upvalues. `target`/`event`/`number` are what we look for.
	-- returns: refsTarget, sentinel, refsEvent(and character/flag rule), refsNumber, hasFunctionUpvalue
	local SENTINEL = 428320168
	local function scanHandler(handler, key, deep, target, event, number, getupvalues)
		local ok, upvalues = pcall(getupvalues, handler)
		if not ok or type(upvalues) ~= 'table' then
			return false, SENTINEL, false, false, false
		end
		local refsTarget, refsEvent, hasCharacter, refsNumber, hasFunction = false, false, false, false, false
		for _, value in pairs(upvalues) do
			if value == target then
				refsTarget = true
			end
			if event then
				if value == event then
					refsEvent = true
				end
			end
			if value == D.player.Character then
				hasCharacter = true
			end
			if number ~= nil and type(value) == 'number' and value == number then
				refsNumber = true
			end
			if type(value) == 'function' then
				hasFunction = true
				if deep then
					local r1, _, r3 = scanHandler(value, key, false, target, event, number, getupvalues)
					if not refsTarget then
						refsTarget = r1
					end
					if not refsEvent then
						refsEvent = r3
					end
				end
			end
		end
		local third = refsEvent
		if refsEvent then
			third = deep or hasCharacter
		end
		return refsTarget, bit32.bxor(key, 440374871), third, refsNumber, hasFunction
	end

	-- proto 87: press a skillcheck by replaying the game's own InputBegan handler that owns it.
	-- obj = the skillcheck Check gui, rotation = value to set, number = optional extra tag, event = result remote
	function F.pressAlignedSkillcheck(obj, rotation, number, event)
		local getupvalues = env.getupvalues
		if not getupvalues then
			local dbg = env.debug
			getupvalues = dbg and dbg.getupvalues or dbg
		end
		if type(env.getconnections) ~= 'function' then
			return false
		end
		if type(getupvalues) ~= 'function' then
			return false
		end
		local remotes = D.root:FindFirstChild('Remotes')
		local healing = remotes and remotes:FindFirstChild('Healing')
		if not event then
			if healing then
				event = healing:FindFirstChild('SkillCheckResultEvent')
			else
				event = healing
			end
		end
		local isConsole = D.player:GetAttribute('platform') == 'Console'
		local name = D.player:GetAttribute(isConsole and 'pad_skillcheck' or 'kb_skillcheck')
		if not name then
			name = isConsole and 'ButtonL1' or 'Space'
		end
		local ok, keyCode = pcall(function()
			return env.Enum.KeyCode[name]
		end)
		if not ok or not keyCode then
			return false
		end
		local input = {}
		input.KeyCode = keyCode
		local inputType
		if isConsole then
			inputType = env.Enum.UserInputType.Gamepad1
		end
		if not inputType then
			inputType = env.Enum.UserInputType.Keyboard
		end
		input.UserInputType = inputType
		local okConnections, connections = pcall(env.getconnections, D.userInputService.InputBegan)
		if not okConnections then
			return false
		end
		for _, connection in pairs(connections) do
			local handler = connection.Function
			if connection.Enabled ~= false and type(handler) == 'function' then
				local refsTarget, _, refsEvent, refsNumber, hasFunction =
					scanHandler(handler, 62403583, number == nil, obj, event, number, getupvalues)
				local matched = false
				if refsTarget then
					if number ~= nil then
						matched = refsNumber and not hasFunction
					else
						matched = refsEvent and true or false
					end
				end
				if matched then
					obj.Rotation = rotation
					handler(input, false)
					return true
				end
			end
		end
		return false
	end

	-- proto 89: the trap skillcheck zone that is currently on screen. returns zone, isPerfectZone
	function F.getTrapSkillGoal(check)
		local perfect = check and check:FindFirstChild('TrapPerfect')
		local goal = check and check:FindFirstChild('TrapGoal')
		if perfect and perfect.Visible then
			return perfect, true
		end
		if goal and goal.Visible then
			return goal, false
		end
	end

	-- native 113 (wired in proto 40 as VDSurvivorState.setupSkillcheckWatcher).
	-- deps used: runService, library (.Unloaded), options (.BypassTrapEnabled), player, root,
	--            spamFolder (.SkillCheckSpam), spamAmount (.SpamAmount), env.tick, env.task
	function F.setupSkillcheckWatcher(gui)
		if not gui then
			return
		end
		local check = gui:FindFirstChild('Check')
		if not check then
			return
		end
		local existing = S._skillcheckWatchers[check]
		if existing then
			existing()
			return
		end
		local line = check:FindFirstChild('Line')
		local goal = check:FindFirstChild('Goal')
		if not line or not goal then
			return
		end
		local player = D.player
		local task = env.task

		-- trap skillchecks: handled on their own heartbeat for the whole life of the gui
		local trapGoal, trapGoalRotation, trapPressed, trapCharacter, trapOffset
		local trapConnection = D.runService.Heartbeat:Connect(function()
			local zone, isPerfect = H.getTrapSkillGoal(check)
			local skip = D.library.Unloaded
				or D.options.BypassTrapEnabled
				or not S.autoSkillcheckEnabled
				or not check.Parent
				or not check.Visible
				or not zone
				or not player.Character
				or player.Character:GetAttribute('Trapped') ~= true
				or player.Team and player.Team.Name ~= 'Survivors'
			if skip then
				trapGoal, trapGoalRotation, trapPressed, trapCharacter, trapOffset = nil, nil, nil, nil, nil
				return
			end
			local lineRotation = line.Rotation
			local changed = trapGoal ~= zone
			local reset
			if changed then
				reset = changed
			else
				reset = trapGoalRotation ~= zone.Rotation
			end
			local fresh
			if reset then
				fresh = reset
			else
				fresh = trapCharacter ~= player.Character
			end
			if fresh then
				trapGoalRotation = zone.Rotation
				trapGoal = zone
				trapCharacter = player.Character
				trapPressed = false
				trapOffset = isPerfect and 109 or H.skillcheckTargetOffset(false)
			end
			if trapPressed then
				return
			end
			if S.autoSkillcheckMode == 'Instant' then
				trapPressed = H.pressAlignedSkillcheck(line, zone.Rotation + trapOffset, zone.Rotation)
				if trapPressed then
					return
				end
			end
			if math.abs(lineRotation - zone.Rotation - trapOffset) > 4 then
				return
			end
			trapPressed = true
			S.pressSpaceForSkillcheck(true)
		end)
		table.insert(S.autoSkillConns, trapConnection)

		-- normal (generator / healing / king scourge) skillchecks: only connected while the gui is visible
		local connection
		local offset, lastGoalRotation, lastKing, lastSerial, pressed, previousLine
		local lastPress = 0
		local function reset()
			offset, lastGoalRotation, lastKing, lastSerial, pressed, previousLine, lastPress = nil, nil, nil, nil, false, nil, 0
		end
		local function unhide()
			if S._hiddenSkillGuis[gui] then
				S._hiddenSkillGuis[gui] = nil
				gui.Enabled = true
			end
		end
		local function refresh()
			if connection then
				connection:Disconnect()
				connection = nil
			end
			reset()
			if check.Visible then
				if not S.autoSkillcheckEnabled then
					unhide()
					return
				end
			else
				unhide()
				return
			end
			connection = D.runService.Heartbeat:Connect(function()
				local kingActive = S._kingScourceActive == true
				if H.getTrapSkillGoal(check) then
					return
				end
				if kingActive then
					if not S.kingScourgeAllowed then
						return
					end
				end
				local character = player.Character
				local interactable = character and character:FindFirstChild('CheckInterractable')
				local healing = interactable and interactable:GetAttribute('isHealing') == true
				local enabled = S.autoSkillcheckEnabled
				local stop = (if enabled then not check.Parent else not enabled)
					or not check.Visible
					or player.Team and player.Team.Name ~= 'Survivors'
				if stop then
					connection:Disconnect()
					connection = nil
					unhide()
					return
				end
				if kingActive then
					local owner = S._kingScourgeCheck
					if owner then
						if owner ~= check then
							return
						end
					end
					S._kingScourgeCheck = check
				end
				local fresh = offset == nil
				if not fresh then
					fresh = lastGoalRotation ~= goal.Rotation
				end
				fresh = fresh or lastKing ~= kingActive
				if not fresh then
					fresh = lastSerial ~= S._kingScourgeSerial
				end
				if fresh then
					offset = H.skillcheckTargetOffset(kingActive)
					lastGoalRotation, lastKing = goal.Rotation, kingActive
					lastSerial, pressed, previousLine = S._kingScourgeSerial, false, nil
				end
				if S.autoSkillcheckMode == 'Instant' and not kingActive then
					if gui.Enabled then
						if not S._hiddenSkillGuis[gui] then
							S._hiddenSkillGuis[gui] = true
							gui.Enabled = false
						end
					end
					if pressed then
						return
					end
				elseif S._hiddenSkillGuis[gui] then
					unhide()
				end
				if S.autoSkillcheckMode == 'Instant' then
					if not kingActive then
						if line.Rotation < offset then
							return
						end
						pressed = true
						local remotes = D.root:FindFirstChild('Remotes')
						local folder = remotes and remotes:FindFirstChild(healing and 'Healing' or 'Generator')
						local resultEvent = folder and folder:FindFirstChild('SkillCheckResultEvent')
						if resultEvent then
							if H.pressAlignedSkillcheck(line, goal.Rotation + offset, nil, resultEvent) then
								return
							end
						end
						goal.Rotation = line.Rotation - offset + 4
						lastGoalRotation = goal.Rotation
						S.pressSpaceForSkillcheck()
						return
					end
				end
				if pressed then
					return
				end
				local now, previous = env.tick(), previousLine
				previousLine = line.Rotation
				if not H.skillcheckShouldPress(line.Rotation, goal.Rotation, previous, offset) then
					return
				end
				if not kingActive then
					if now - lastPress < S.skillcheckLegitMinPressGap then
						return
					end
				end
				lastPress, pressed = now, true
				S.pressSpaceForSkillcheck()
				local spam = (if kingActive then not kingActive else offset == 109)
					and D.spamFolder.SkillCheckSpam
					and D.spamFolder.SkillCheckSpam.Value
				if spam then
					local amount = D.spamAmount.SpamAmount and D.spamAmount.SpamAmount.Value or 1
					task.spawn(function()
						if S._kingScourceActive then
							return
						elseif not S.autoSkillcheckEnabled then
							return
						end
						if S.CurrentRepair and S.CurrentRepair.Point and S.CurrentRepair.Gen then
							local remotes = D.root:FindFirstChild('Remotes')
							local event = remotes
								and remotes:FindFirstChild('Generator')
								and remotes.Generator:FindFirstChild('SkillCheckResultEvent')
							if event then
								for _ = 1, amount do
									if S._kingScourceActive then
										break
									elseif not S.autoSkillcheckEnabled then
										break
									end
									event:FireServer('success', 2, S.CurrentRepair.Gen, S.CurrentRepair.Point)
									task.wait(0.05)
								end
							end
						end
					end)
				end
			end)
			table.insert(S.autoSkillConns, connection)
		end
		table.insert(
			S.autoSkillConns,
			check:GetPropertyChangedSignal('Visible'):Connect(function()
				if not check.Visible then
					if S._kingScourgeCheck == check then
						H.finishKingScourge()
					end
				end
				refresh()
			end)
		)
		table.insert(
			S.autoSkillConns,
			check.Destroying:Connect(function()
				if connection then
					connection:Disconnect()
					connection = nil
				end
				S._hiddenSkillGuis[gui] = nil
				trapConnection:Disconnect()
				S._skillcheckWatchers[check] = nil
				if S._kingScourgeCheck == check then
					H.finishKingScourge()
				end
			end)
		)
		S._skillcheckWatchers[check] = refresh
		refresh()
	end

	-- wire everything the way proto 40 does
	function F.install()
		H.getTrapSkillGoal = F.getTrapSkillGoal
		H.skillcheckShouldPress = F.skillcheckShouldPress
		H.shortestAngleDelta = F.shortestAngleDelta
		H.angleSweptThrough = F.angleSweptThrough
		H.isLineInGoalSweetSpot = F.isLineInGoalSweetSpot
		H.skillcheckAlwaysPerfect = F.skillcheckAlwaysPerfect
		H.skillcheckTargetOffset = F.skillcheckTargetOffset
		H.finishKingScourge = F.finishKingScourge
		H.pressAlignedSkillcheck = F.pressAlignedSkillcheck
		H.isPlayerKiller = F.isPlayerKiller
		S.pressSpaceForSkillcheck = F.pressSpaceForSkillcheck
		S.setupSkillcheckWatcher = F.setupSkillcheckWatcher
		for key, value in pairs(M.StateDefaults) do
			if S[key] == nil then
				S[key] = value
			end
		end
		S.skillcheckHitRandomizer = S.skillcheckHitRandomizer == true
		S.autoSkillConns = S.autoSkillConns or {}
		S._skillcheckWatchers = S._skillcheckWatchers or {}
		S._hiddenSkillGuis = S._hiddenSkillGuis or {}
	end

	-- UI callbacks (474..480)
	F.callbacks = {}
	function F.callbacks.AutoSkillcheck(value) -- 474
		S.autoSkillUserToggle = value
		F.reconcile()
		F.syncUi()
	end
	function F.callbacks.AutoSkillcheckMode(value) -- 475
		S.autoSkillcheckMode = value
		if S.autoSkillcheckEnabled then
			F.start()
		end
	end
	function F.callbacks.SkillcheckHitChance(value) -- 476
		S.skillcheckHitChance = value
		local minimum = D.controls.SkillcheckRandomMin
		if minimum and value < S.skillcheckRandomMin then
			minimum:SetValue(value)
		end
		if S.autoSkillcheckEnabled then
			F.start()
		end
	end
	function F.callbacks.AllowKingScourge(value) -- 477
		S.kingScourgeAllowed = value == 'Yes'
		F.syncUi()
	end
	function F.callbacks.KingScourgeHitChance(value) -- 478
		S.kingScourgeHitChance = value
	end
	function F.callbacks.SkillcheckHitRandomizer(value) -- 479
		S.skillcheckHitRandomizer = value
		F.syncUi()
		if S.autoSkillcheckEnabled then
			F.start()
		end
	end
	function F.callbacks.SkillcheckRandomMin(value) -- 480
		S.skillcheckRandomMin = math.min(value, S.skillcheckHitChance)
		if value ~= S.skillcheckRandomMin then
			local minimum = D.controls.SkillcheckRandomMin
			if minimum then
				minimum:SetValue(S.skillcheckRandomMin)
			end
		end
	end

	return F
end

return M

end

Modules.AutoParry = function()
-- generated from the recovered parry data tables (proto 124 of the lifted guest)
local Data = {}

Data.IgnoredAnimationIds = {
	['129669521834246'] = true,
	['71001061734896'] = true,
	['84404617799721'] = true,
	['101213085150090'] = true,
	['101443662521580'] = true,
	['70400864844827'] = true,
	['87436543050891'] = true,
	['130585295123651'] = true,
	['102489115945356'] = true,
	['128241974219045'] = true,
	['88658129956295'] = true,
	['112772470739971'] = true,
	['70489912882728'] = true,
	['119596435929738'] = true,
	['84678759985652'] = true,
	['125750702'] = true,
	['180436148'] = true,
	['180436334'] = true,
	['178130996'] = true,
	['180435571'] = true,
	['180435792'] = true,
	['182393478'] = true,
	['136962284480779'] = true,
	['111354281712103'] = true,
	['132353867344883'] = true,
	['107600098059627'] = true,
	['81486769001455'] = true,
	['112166042383605'] = true,
	['79965656177566'] = true,
	['83873880822918'] = true,
	['126081405469607'] = true,
	['95866729029878'] = true,
	['126751859125353'] = true,
	['71705121963639'] = true,
	['118019257172845'] = true,
	['90019569445276'] = true,
	['134008802601598'] = true,
	['130204431712716'] = true,
	['95496519823325'] = true,
	['90081592895693'] = true,
	['94178333159202'] = true,
	['106198561585840'] = true,
	['127223165212977'] = true,
	['108779263502039'] = true,
	['78719043959654'] = true,
	['126526181422628'] = true,
	['102273972677703'] = true,
	['100367586546968'] = true,
	['135388781922226'] = true,
	['123801171615428'] = true,
	['134088840518889'] = true,
	['137370559437980'] = true,
	['92303584765773'] = true,
	['92099126728275'] = true,
	['103299939715311'] = true,
	['97791520639443'] = true,
	['110413686590821'] = true,
	['98397448432071'] = true,
	['73255252744706'] = true,
	['76822757630703'] = true,
	['131249244284700'] = true,
	['182435998'] = true,
	['182491037'] = true,
	['182491065'] = true,
	['182436842'] = true,
	['182491248'] = true,
	['182491277'] = true,
	['182491368'] = true,
	['182491423'] = true,
	['182436935'] = true,
	['129423030'] = true,
	['128777973'] = true,
	['128853357'] = true,
	['129423131'] = true,
	['129967390'] = true,
	['129967478'] = true,
	['96930867285168'] = true,
	['77483048584074'] = true,
	['110392490296814'] = true,
	['108276889954601'] = true,
	['114470049776971'] = true,
	['110466971021611'] = true,
	['102055678391920'] = true,
	['137846825408335'] = true,
	['119227871808602'] = true,
	['88848807662765'] = true,
	['109928123357793'] = true,
	['73681849513551'] = true,
	['91021650846272'] = true,
	['117070354890871'] = true,
	['136365031119137'] = true,
	['110360975271091'] = true,
	['92125118598365'] = true,
	['111229698330816'] = true,
	['135029251763856'] = true,
	['75762828906633'] = true,
	['92431623965655'] = true,
	['123809268724645'] = true,
	['135598697094633'] = true,
	['88454826739191'] = true,
	['92098503722633'] = true,
	['93136435416899'] = true,
	['84093948968516'] = true,
	['86266790353635'] = true,
	['138045669415653'] = true,
	['125224839697689'] = true,
	['99210996402874'] = true,
	['92115952589709'] = true,
	['111223305405046'] = true,
	['102746205979822'] = true,
	['75857500533792'] = true,
	['121108316060822'] = true,
	['79390410596403'] = true,
	['104192089592095'] = true,
	['81963230963908'] = true,
	['79310600168078'] = true,
	['83333467665074'] = true,
	['127417297154354'] = true,
}

Data.AbilityByAnimationId = {
	['79310600168078'] = 'Killer',
	['104540716539347'] = 'Killer',
	['82666958311998'] = 'Killer',
	['98163597193511'] = 'Hidden',
	['106871536134254'] = 'Masked',
	['109402730355822'] = 'Masked',
	['100014992013740'] = 'Abysswalker',
	['80411309607666'] = 'Abysswalker',
}

Data.KnownAttackAnimationIds = {
	['78935059863801'] = true,
	['111920872708571'] = true,
	['74968262036854'] = true,
	['132817836308238'] = true,
	['78432063483146'] = true,
	['133963973694098'] = true,
	['95934119190708'] = true,
	['139369275981139'] = true,
	['117042998468241'] = true,
	['129918027564423'] = true,
	['122812055447896'] = true,
	['105374834496520'] = true,
	['113255068724446'] = true,
	['129784271201071'] = true,
	['118907603246885'] = true,
	['110355011987939'] = true,
	['98163597193511'] = true,
	['82666958311998'] = true,
	['80411309607666'] = true,
	['106871536134254'] = true,
	['109402730355822'] = true,
	['138720291317243'] = true,
	['135002183282873'] = true,
	['121216847022485'] = true,
	['101636125032002'] = true,
	['113691709436161'] = true,
	['100014992013740'] = true,
	['108114231850675'] = true,
	['115244153053858'] = true,
	['130593238885843'] = true,
	['77081789642514'] = true,
	['81963230963908'] = true,
	['79310600168078'] = true,
	['75618342544502'] = true,
	['83333467665074'] = true,
	['127417297154354'] = true,
}

Data.LungeHoldAnimationIds = {
	['127417297154354'] = true,
	['93902163029544'] = true,
	['104540716539347'] = true,
	['125430111937587'] = true,
	['84926129581106'] = true,
	['129626174716003'] = true,
	['117042998468241'] = true,
	['129918027564423'] = true,
	['122812055447896'] = true,
	['105374834496520'] = true,
	['113255068724446'] = true,
	['129784271201071'] = true,
	['118907603246885'] = true,
	['110355011987939'] = true,
	['135002183282873'] = true,
}

Data.DelayedWindows = { ['98163597193511'] = { From = 0.9, To = 1.3 } }
Data.AttackNamePatterns = { 'basicattack', 'basic_attack', 'basic attack', 'cureattack', 'cure_attack', 'cure attack', 'flaskattack', 'flask_attack', 'flask attack', 'swing', '^attack$', '_attack$', '%-attack$', 'slash', 'chop', 'hack', 'lunge', '^lungeattack', 'lunge_attack', 'melee', 'strike' }



-- AutoParry (reconstruction, stage 1: decision pipeline)
--
-- Everything here is plain Luau rewritten from the recovered readable natives and the lifted
-- guest helpers of the parry cluster. Shared state lives on the settings table
-- (_G.GameFeatureState in the original) and helpers on _G.InputHelper.
--
-- D (dependencies, supplied by the host script):
--   settings        shared settings table (defaults in M.StateDefaults)
--   helpers         InputHelper table (CanParryInRound, IsInVaultOrPalletTransition, GetParryClient,
--                   TriggerParry, CancelAction, FireNeutralizeBody, CleanupActionState, _ApplyNativeParrySlow)
--   Players         Players service
--   LocalPlayer     local player
--   getRole()       returns "Survivor" / "Killer" / ...
--   isKiller(plr)   true when plr is on the killer side
--   lifecycle       table with .Unloaded
--   detectKillerType(char) -> string ("Butcher", "Veil", ... or "Unknown")
--   isMobile        boolean, makes the event path defer its work one step
--   lookVector(v)   (used by TriggerParry) turns a world position into the face-direction handed to the parry client

local M = {}
M.IgnoredAnimationIds = Data.IgnoredAnimationIds
M.AbilityByAnimationId = Data.AbilityByAnimationId
M.KnownAttackAnimationIds = Data.KnownAttackAnimationIds
M.LungeHoldAnimationIds = Data.LungeHoldAnimationIds
M.DelayedWindows = Data.DelayedWindows
M.AttackNamePatterns = Data.AttackNamePatterns

M.StateDefaults = {
	AutoParryEnabled = false,
	AutoParryDistance = 16,
	AutoParryMode = "Animation",
	AutoParryHoldTime = 0.12,
	_LUNGE_EXTRA_RANGE = 12,
	_cachedIsSurvivor = false,
	_cachedHasDagger = true,
	_lastEventParry = 0,
	_lastConnManage = 0,
}

-- a fresh settings table with every parry field at its starting value
function M.newState()
	local state = {}
	for key, value in pairs(M.StateDefaults) do
		state[key] = value
	end
	state._killerAnimConns = {} -- per-killer animation hooks (stage 2 fills this)
	state._killerLungeState = {} -- killer name -> last time a lunge-hold animation was seen
	state._cachedKillerData = {} -- killer name -> { char, killerType }
	state._LungeHoldAnimIDs = {}
	for id in pairs(M.LungeHoldAnimationIds) do
		state._LungeHoldAnimIDs[id] = true
	end
	-- ParryKillerAbilities stays nil until the "Parry Killer Ability" dropdown has been used
	state._wallCheckParams = RaycastParams.new()
	state._wallCheckParams.FilterType = Enum.RaycastFilterType.Exclude
	state._wallCheckParams.FilterDescendantsInstances = {}
	return state
end

-- UI definitions (data only; wiring into the library is left to the host script)
M.Controls = {
	{ Kind = "Toggle", Name = "AutoParry", Text = "Auto Parry", Tooltip = "automatically parry killer attacks when in range" },
	{ Kind = "KeyPicker", Name = "AutoParryKey", Text = "Auto Parry", Default = "None", Mode = "Toggle" },
	{ Kind = "ColorPicker", Name = "ParryRadiusFillColor" },
	{ Kind = "ColorPicker", Name = "ParryRadiusOutlineColor" },
	{ Kind = "Slider", Name = "AutoParryDistance", Text = "Parry Detection Range", Tooltip = "parry detection range", Min = 5, Max = 30, Default = 15 },
	{ Kind = "Dropdown", Name = "ParryKillerAbility", Text = "Parry Killer Ability", Tooltip = "choose abilities to parry: frenzy melee, hidden stab, chainsaw and sword slash." },
	{ Kind = "Dropdown", Name = "AutoParryMode", Tooltip = "choose whether to show the parry animation." },
	{ Kind = "Toggle", Name = "FakeHitGuard", Text = "Fake Hit Guard", Default = true, Tooltip = "ignore attacks that will miss; anticipate attackers moving into reach." },
	{ Kind = "Toggle", Name = "FaceKillerCheck", Text = "Face Killer", Default = true, Tooltip = "parry only when the killer faces you." },
	{ Kind = "ColorPicker", Name = "FaceKillerColor" },
	{ Kind = "Slider", Name = "FaceKillerSensitivity", Text = "Face Killer Sensitivity", Min = -1, Max = 1, Default = 0.5, Tooltip = "adjust how closely the killer must face you." },
	{ Kind = "Toggle", Name = "FakeParry", Text = "Fake Parry", Default = false, Tooltip = "pretend to parry on demand" },
	{ Kind = "KeyPicker", Name = "FakeParryKey", Text = "Fake Parry", Default = "None", Mode = "Toggle" },
	{ Kind = "Toggle", Name = "ParryStunIndicator", Text = "Parry Stun Indicator", Default = false, Tooltip = "shows the stun icon above a killer stunned by your parry." },
	{ Kind = "Toggle", Name = "RadiusWarning", Text = "Radius Warning", Default = false, Tooltip = "warn when nearby killer attacks threaten you." },
	{ Kind = "ColorPicker", Name = "RadiusWarningColor" },
}

-- constants of the decision pipeline
M.SwingTimeout = 0.25 -- a "swing" animation stops counting this long after it started
M.HoldDuration = 0.6 -- base length of a lunge-hold window
M.ReachBase = 6 -- body reach used by the fake-hit guard / lunge checks
M.LungeSpeed = 27 -- fallback approach speed of a lunging killer
M.FacingMaxAngle = 0.6108652381980153 -- 35 degrees, tolerance for the spin-rate check
M.FacingReach = 2 -- radius of the facing cone's widening term
M.DefaultLead = 0.15 -- initial value of the lunge lead (overwritten from ping)
M.NetHeader, M.NetMagic, M.NetStride = 11, 6, 36 -- layout of the replicated-state buffer

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

M.Installers = {} -- stage installers, each called as install(F, D) at the end of M.new

function M.new(D)
	local S = D.settings
	local helpers = D.helpers
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local F = {}

	-- ping-derived timings, refreshed every frame by `preflight`
	local timing = { netLead = 0, historyGrace = 0.05, lunge = M.DefaultLead }

	-- state shared between the stages
	local trackStates = setmetatable({}, { __mode = "k" }) -- AnimationTrack -> decision record
	local netStates = {} -- UserId -> latest replicated state of that player
	local positionHistory = {} -- my own recent positions
	local historyOwner = nil
	local velocityCache = setmetatable({}, { __mode = "k" }) -- killer root -> offset/velocity record
	F.trackStates = trackStates
	F.netStates = netStates
	F.positionHistory = positionHistory
	F.velocityCache = velocityCache
	F.timing = timing

	-- animation ids -> digits only (nil when there is nothing to normalise)
	function F.normalizeAnimationId(value)
		if value then
			return (tostring(value):match("%d+"))
		end
		return nil
	end

	-- does an animation name look like an attack?
	function F.matchesAttackName(name)
		if name and name ~= "" and name ~= "animation" then
			for _, pattern in ipairs(M.AttackNamePatterns) do
				if name:find(pattern) then
					return true
				end
			end
		end
		return false
	end

	-- remote catalog of per-killer animation entries; filled by the connection manager (stage 2)
	F.registry = { Entries = {} }
	function F.registry.EntryFor(char)
		for _, entry in pairs(S._killerAnimConns) do
			if entry.Active and entry.char == char then
				return entry
			end
		end
		return nil
	end

	-- ready check: parry client exists and is neither cooling down nor resolving
	function F.parryReady()
		local client = helpers.GetParryClient()
		return client ~= nil and client.isParryOnCooldown == false and client.isParryResolving == false
	end

	-- line of sight between me and a killer (true when nothing is in between)
	function F.hasClearLine(myRoot, killerRoot, myChar, killerChar)
		local origin = myRoot.Position
		local direction = killerRoot.Position - origin
		S._wallCheckParams.FilterDescendantsInstances = { myChar, killerChar }
		return workspace:Raycast(origin, direction, S._wallCheckParams) == nil
	end

	-- keeps ~0.4s of my own positions (one sample per 1/120s); resets when the character changes
	function F.recordPosition(char, root, now)
		if historyOwner ~= char then
			table.clear(positionHistory)
			historyOwner = char
		end
		local last = positionHistory[#positionHistory]
		if not last or now - last.T >= 1 / 120 then
			positionHistory[#positionHistory + 1] = { T = now, Pos = root.Position }
		end
		while positionHistory[1] and now - positionHistory[1].T > 0.4 do
			table.remove(positionHistory, 1)
		end
	end

	-- my own velocity from the history (zero when there is no usable sample pair)
	function F.myVelocity(now)
		local newest = positionHistory[#positionHistory]
		for i = #positionHistory - 1, 1, -1 do
			local older = positionHistory[i]
			if now - older.T >= 0.05 then
				local dt = newest.T - older.T
				if dt > 0 then
					return (newest.Pos - older.Pos) / dt
				end
				break
			end
		end
		return Vector3.new(0, 0, 0)
	end

	-- velocity of the killer root relative to me, estimated from successive offsets
	function F.relativeVelocity(killerRoot, myRoot, now)
		local offset = killerRoot.Position - myRoot.Position
		local record = velocityCache[killerRoot]
		if not record or record.MyRoot ~= myRoot or now - record.Time > 0.2 then
			record = { MyRoot = myRoot, Time = now, Offset = offset, Velocity = Vector3.new(0, 0, 0) }
			velocityCache[killerRoot] = record
			return record.Velocity
		end
		local dt = now - record.Time
		if dt >= 1 / 240 then
			record.Velocity = (offset - record.Offset) / dt
			record.Time = now
			record.Offset = offset
		end
		return record.Velocity
	end

	-- how quickly the killer is turning relative to the bearing towards me (rad/s)
	function F.turnRateRelative(killerPos, myPos, rate, killerVel, now)
		local delta = Vector3.new(myPos.X - killerPos.X, 0, myPos.Z - killerPos.Z)
		local sq = delta.X * delta.X + delta.Z * delta.Z
		if sq < 0.001 then
			return 0
		end
		local relative = F.myVelocity(now) - (killerVel or Vector3.new(0, 0, 0))
		local cross = delta.Z * relative.X - delta.X * relative.Z
		return rate - cross / sq
	end

	-- will this attack still land? (true when already inside reach or about to move into it)
	function F.fakeHitGuard(_, killerRoot, myRoot, now, distance)
		local rv = F.relativeVelocity(killerRoot, myRoot, now) -- also refreshes the velocity cache
		if distance <= M.ReachBase then
			return true
		end
		local delta = killerRoot.Position - myRoot.Position
		local speedSq = rv:Dot(rv)
		local closing = -delta:Dot(rv)
		if speedSq <= 0.001 then
			return false
		end
		if closing <= 0 then
			return false
		end
		local t = math.min(closing / speedSq, timing.lunge)
		return (delta + rv * t).Magnitude <= M.ReachBase
	end

	-- how fast (studs/s) the killer is approaching me along the ground
	function F.approachSpeed(player, killerRoot, targetPos)
		local net = netStates[player.UserId]
		local toward = Vector3.new(targetPos.X - killerRoot.Position.X, 0, targetPos.Z - killerRoot.Position.Z)
		if not net or not net.Vel or toward.Magnitude < 0.001 then
			return M.LungeSpeed
		end
		return math.max(M.LungeSpeed, net.Vel:Dot(toward.Unit))
	end

	-- where the killer is and which way it faces, using replicated state when it is fresh
	-- returns position, look, predictedLook, turnRate, velocity
	function F.killerPose(player, char, root)
		local net = netStates[player.UserId]
		if net and net.T and not net.Attached and char:GetAttribute("NetGeneration") == net.Generation then
			local age = workspace:GetServerTimeNow() - net.T
			if age >= -0.05 and age <= 0.3 then
				local a = math.max(age, 0)
				local rate = a <= math.max(net.Period * 3, 0.1) and net.Rate or 0
				local predictedYaw = net.Yaw + math.clamp(rate * math.min(a + timing.netLead, 0.15), -math.pi / 2, math.pi / 2)
				return net.Pos + net.Vel * math.min(a, 0.1),
					Vector3.new(math.sin(net.Yaw), 0, math.cos(net.Yaw)),
					Vector3.new(math.sin(predictedYaw), 0, math.cos(predictedYaw)),
					rate,
					net.Vel
			end
		end
		return root.Position, root.CFrame.LookVector, nil, nil, nil
	end

	-- is `target` inside the killer's facing cone (position -> look direction)?
	function F.insideFacingCone(killerPos, look, target)
		local toTarget = Vector3.new(target.X - killerPos.X, 0, target.Z - killerPos.Z)
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude < 0.001 then
			return false
		end
		flatLook = flatLook.Unit
		if S.FaceKillerCheck ~= false then
			local distance = toTarget.Magnitude
			if distance > M.FacingReach then
				local angle = math.acos(math.clamp(S.FaceKillerSensitivity or 0.5, -1, 1)) + math.asin(M.FacingReach / distance)
				if angle < math.pi then
					if flatLook:Dot(toTarget / distance) < math.cos(angle) then
						return false
					end
				end
			end
		end
		return true
	end

	-- facing check with a short memory: also accepts where I was a moment ago, and the predicted look
	function F.killerFacesMe(killerPos, look, predictedLook, myPos, now)
		local ok = F.insideFacingCone(killerPos, look, myPos)
		if not ok then
			for i = #positionHistory, 1, -1 do
				local sample = positionHistory[i]
				if now - sample.T > timing.historyGrace then
					break
				end
				if F.insideFacingCone(killerPos, look, sample.Pos) then
					ok = true
					break
				end
			end
			if not ok then
				return false
			end
		end
		if predictedLook then
			if not F.insideFacingCone(killerPos, predictedLook, myPos) then
				local toMe = Vector3.new(myPos.X - killerPos.X, 0, myPos.Z - killerPos.Z)
				if toMe.Magnitude > 0.001 then
					toMe = toMe.Unit
					if predictedLook:Dot(toMe) < Vector3.new(look.X, 0, look.Z).Unit:Dot(toMe) then
						return false
					end
				end
			end
		end
		return true
	end

	-- facing test used by the radius visual and the event path (killer root, my root)
	function F.isKillerFacingPlayer(killerRoot, myRoot)
		return F.insideFacingCone(killerRoot.Position, killerRoot.CFrame.LookVector, myRoot.Position)
	end

	-- may auto parry act right now? (alive survivor holding the dagger)
	function F.canParryInRound(char)
		local lp = Players.LocalPlayer
		local character, team = lp.Character, lp.Team
		if D.lifecycle.Unloaded or not character or (char and character ~= char) then
			return false
		end
		if not character:IsDescendantOf(workspace) then
			return false
		end
		if not team or team.Name:lower() ~= "survivors" then
			return false
		end
		if not workspace:FindFirstChild("Map") then
			return false
		end
		if lp:GetAttribute("IsDead") then
			return false
		end
		if character:GetAttribute("RoundScriptsActive") == false then
			return false
		end
		if not game:GetService("CollectionService"):HasTag(character, "PlayingRound") then
			return false
		end
		local dagger = character:FindFirstChild("Parrying Dagger")
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		return dagger ~= nil and (dagger:IsA("Model") or dagger:IsA("Tool")) and dagger.Parent == character and humanoid ~= nil and humanoid.Health > 0
	end

	-- fires the parry through the game's own parry client; lookPosition turns the character towards the killer
	function F.triggerParry(lookPosition)
		local character = Players.LocalPlayer.Character
		if not helpers.CanParryInRound(character) then
			return false
		end
		if character then
			if character:GetAttribute("IsHooked") or character:GetAttribute("IsCarried") or character:GetAttribute("Trapped") then
				return false
			elseif Players.LocalPlayer:GetAttribute("IsDead") then
				return false
			end
		end
		if not character then
			return false
		end
		if not character:FindFirstChild("Parrying Dagger") then
			return false
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health < humanoid.MaxHealth * 0.5 then
			return false
		end
		if game:GetService("CollectionService"):HasTag(character, "Silenced") then
			return false
		end
		if helpers.IsInVaultOrPalletTransition() then
			return false
		end
		if character then
			local interact = character:FindFirstChild("CheckInterractable")
			if interact and interact:GetAttribute("isUnhooking") then
				return false
			end
		end
		local busy = helpers.IsDoingAction()

		local function attempt()
			if not helpers.CanParryInRound(character) then
				return false
			end
			local mode = S.AutoParryMode or "Animation"
			local client = helpers.GetParryClient()
			if not client then
				return false
			end
			local okUse, usable = pcall(client.CanUse, client)
			if not okUse or not usable then
				return false
			end
			if mode == "No Animation" then
				client.isParryResolving = true
				pcall(client._refreshVisual, client)
				if not pcall(function()
					client.parryEvent:FireServer(client.character)
				end) then
					client.isParryResolving = false
					pcall(client._refreshVisual, client)
					return false
				end
				helpers._ApplyNativeParrySlow()
			else
				if typeof(lookPosition) == "Vector3" then
					rawset(client, "_faceLookDirection", D.lookVector(lookPosition))
				end
				task.spawn(client.Parry, client)
				rawset(client, "_faceLookDirection", nil)
			end
			if not client.isParryResolving then
				return false
			end
			_G.LastParryExecuted = tick()
			return true
		end

		if busy then
			pcall(helpers.CancelAction)
			local result = attempt()
			task.delay(0.12, function()
				if not helpers.CanParryInRound(character) then
					return
				end
				pcall(helpers.FireNeutralizeBody)
				pcall(helpers.CleanupActionState)
			end)
			return result
		end
		return (attempt())
	end

	-- replicated killer state arrives as a buffer; keep the newest sample per player
	-- layout: [0]=magic u8, [1]=server time f64, [9]=count u16, then `stride`-byte records
	function F.ingestNetBuffer(buf)
		local header, magic, stride, fullTurn = M.NetHeader, M.NetMagic, M.NetStride, 2 * math.pi
		if typeof(buf) ~= "buffer" then
			return
		end
		local length = buffer.len(buf)
		if length < header then
			return
		elseif buffer.readu8(buf, 0) ~= magic then
			return
		end
		local count, serverTime = buffer.readu16(buf, 9), buffer.readf64(buf, 1)
		if length ~= header + count * stride then
			return
		elseif serverTime ~= serverTime then
			return
		end
		for i = 0, count - 1 do
			local at = header + i * stride
			local userId, generation, yaw =
				buffer.readf64(buf, at), buffer.readu32(buf, at + 8), buffer.readu16(buf, at + 29) / 65536 * fullTurn
			local record = netStates[userId]
			if not record or record.Generation ~= generation then
				record = { Generation = generation, Rate = 0 }
				netStates[userId] = record
			elseif serverTime > record.T then
				local dt = serverTime - record.T
				record.Rate = dt <= 0.25 and ((yaw - record.Yaw + math.pi) % fullTurn - math.pi) / dt or 0
			else
				record = nil
			end
			if record then
				record.T = serverTime
				record.Yaw = yaw
				record.Attached = bit32.band(buffer.readu8(buf, at + 16), 1) ~= 0
				record.Pos = Vector3.new(buffer.readf32(buf, at + 17), buffer.readf32(buf, at + 21), buffer.readf32(buf, at + 25))
				record.Vel = Vector3.new(buffer.readi16(buf, at + 31) / 100, 0, buffer.readi16(buf, at + 33) / 100)
				record.Period = buffer.readu8(buf, at + 35) / 1000
			end
		end
	end

	-- what kind of attack is this animation? returns "swing" | "hold" | "delayed", window  (or nil)
	function F.classifyAttack(track, killerType, killerChar)
		if not track.Animation then
			return nil
		end
		local id = F.normalizeAnimationId(tostring(track.Animation.AnimationId or ""))
		if killerType == "Butcher" then
			if id == "83333467665074" then
				return "swing"
			end
			if id == "127417297154354" then
				return "hold"
			end
			return nil
		end
		local name = (track.Name or ""):lower()
		if id and M.IgnoredAnimationIds[id] then
			return nil
		end
		local ability = id and M.AbilityByAnimationId[id]
		if ability then
			if ability ~= killerType then
				return nil
			elseif S.ParryKillerAbilities then
				if not S.ParryKillerAbilities[ability] then
					return nil
				end
			else
				return nil
			end
		end
		if id and S._LungeHoldAnimIDs[id] then
			return "hold"
		elseif name:find("lungehold", 1, true) then
			return "hold"
		end
		if id and M.DelayedWindows[id] then
			return "delayed", M.DelayedWindows[id]
		end
		if id and M.KnownAttackAnimationIds[id] then
			return "swing"
		end
		local entry = killerChar and F.registry.EntryFor(killerChar)
		local cataloged = entry and id and entry.Catalog[id]
		if cataloged then
			return cataloged
		end
		if F.matchesAttackName(name) then
			return "swing"
		end
		return nil
	end

	-- the actual decision for one playing animation track of one killer
	-- returns true when a parry was fired
	function F.decide(track, killerChar, killerPlayer, myChar, myRoot, now)
		local record = trackStates[track]
		if not record then
			local cached = S._cachedKillerData[killerPlayer.Name]
			local kind, delayed = F.classifyAttack(
				track,
				cached and cached.char == killerChar and cached.killerType or D.detectKillerType(killerChar),
				killerChar
			)
			local id = track.Animation and F.normalizeAnimationId(track.Animation.AnimationId)
			record = {
				Kind = kind,
				Delayed = delayed,
				Ability = id and M.AbilityByAnimationId[id],
				Start = now - math.max(track.TimePosition, 0) / math.max(track.Speed, 0.01),
			}
			trackStates[track] = record
		end
		if record.Kind then
			if record.Fired then
				return false
			end
		else
			return false
		end
		if record.Ability then
			if S.ParryKillerAbilities then
				if not S.ParryKillerAbilities[record.Ability] then
					return false
				end
			else
				return false
			end
		end
		if record.Kind == "hold" then
			S._killerLungeState[killerPlayer.Name] = now
		end
		local killerRoot = killerChar:FindFirstChild("HumanoidRootPart")
		if not killerRoot then
			return false
		end
		local elapsed, distance = now - record.Start, (killerRoot.Position - myRoot.Position).Magnitude
		if record.Kind == "swing" then
			if elapsed > M.SwingTimeout then
				record.Kind = false
				return false
			end
			local lungeAt = S._killerLungeState[killerPlayer.Name]
			if lungeAt then
				if record.Start - lungeAt < 0.3 then
					if distance > M.ReachBase + M.LungeSpeed * timing.lunge then
						return false
					end
				end
			end
		elseif record.Kind == "hold" then
			if elapsed > M.HoldDuration * (tonumber(killerChar:GetAttribute("lungeboost")) or 1) + 0.35 then
				record.Kind = false
				return false
			end
		elseif elapsed < record.Delayed.From then
			return false
		elseif elapsed > record.Delayed.To then
			record.Kind = false
			return false
		end
		if distance > S.AutoParryDistance then
			return false
		end
		if S.FakeHitGuardEnabled ~= false then
			if not F.fakeHitGuard(killerPlayer, killerRoot, myRoot, now, distance) then
				return false
			end
		end
		local pos, look, predictedLook, rate, velocity = F.killerPose(killerPlayer, killerChar, killerRoot)
		if not F.killerFacesMe(pos, look, predictedLook, myRoot.Position, now) then
			record.FacingSince = nil
			return false
		end
		record.FacingSince = record.FacingSince or now
		if record.Kind == "hold" then
			if S.FakeHitGuardEnabled == false then
				local eta = math.max(distance - M.ReachBase, 0) / F.approachSpeed(killerPlayer, killerRoot, myRoot.Position)
				if eta > timing.lunge then
					return false
				end
			end
			if S.FakeHitGuardEnabled ~= false then
				if rate then
					if math.abs(F.turnRateRelative(pos, myRoot.Position, rate, velocity, now)) * timing.lunge > M.FacingMaxAngle then
						return false
					end
				end
			end
		end
		if not F.hasClearLine(myRoot, killerRoot, myChar, killerChar) then
			return false
		end
		F.fireFromAnimation(myChar, killerChar, killerPlayer, record)
		return true
	end

	-- parry caused by an animation: pick the facing target, call TriggerParry, remember the time
	function F.fireFromAnimation(myChar, killerChar, killerPlayer, record)
		S._parryDispatchPending = true
		record.Fired = true
		local entry = F.registry.EntryFor(killerChar)
		local function run()
			local ok, fired = pcall(function()
				if D.lifecycle.Unloaded then
					return false
				elseif S.AutoParryEnabled then
					if LocalPlayer.Character ~= myChar then
						return false
					elseif killerPlayer.Character ~= killerChar then
						return false
					elseif not helpers.CanParryInRound(myChar) then
						return false
					end
				else
					return false
				end
				if entry then
					if not entry.Active then
						return false
					end
				end
				if record.Ability then
					if S.ParryKillerAbilities then
						if not S.ParryKillerAbilities[record.Ability] then
							return false
						end
					else
						return false
					end
				end
				local killerRoot, myRoot = killerChar:FindFirstChild("HumanoidRootPart"), myChar:FindFirstChild("HumanoidRootPart")
				if not killerRoot or not myRoot then
					return false
				end
				local distance = (killerRoot.Position - myRoot.Position).Magnitude
				if distance > S.AutoParryDistance then
					return false
				end
				if S.FakeHitGuardEnabled ~= false then
					if not F.fakeHitGuard(killerPlayer, killerRoot, myRoot, tick(), distance) then
						return false
					end
				end
				return helpers.TriggerParry(killerRoot and killerRoot.Position)
			end)
			S._parryDispatchPending = false
			if ok then
				if fired ~= true then
					record.Fired = false
					return
				end
			else
				record.Fired = false
				return
			end
			local now = tick()
			S._lastEventParry = now
			_G.LastParryExecuted = now
		end
		if D.isMobile then
			task.defer(run)
		else
			run()
		end
	end

	-- refresh my character info and the cached list of killers around
	function F.refreshKillerCache()
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		S._cachedMyRoot = root
		S._cachedIsSurvivor = D.getRole() == "Survivor"
		S._cachedHasDagger = char and char:FindFirstChild("Parrying Dagger") ~= nil or false
		if root then
			if not S._cachedIsSurvivor then
				S._cachedKillerData = {}
				return
			end
		else
			S._cachedKillerData = {}
			return
		end
		local killers = {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				if D.isKiller(player) then
					if player.Character then
						local killerChar = player.Character
						local killerRoot = killerChar:FindFirstChild("HumanoidRootPart")
						if killerRoot then
							F.relativeVelocity(killerRoot, root, tick())
							killers[player.Name] = { char = killerChar, killerType = D.detectKillerType(killerChar) }
						end
					end
				end
			end
		end
		S._cachedKillerData = killers
	end

	-- per-frame preconditions; returns char, root, now or nil
	function F.preflight()
		if S.AutoParryEnabled then
			if S._parryDispatchPending then
				return nil
			elseif not helpers.CanParryInRound() then
				return nil
			end
		else
			return nil
		end
		if helpers.IsInVaultOrPalletTransition() then
			return nil
		elseif D.getRole() ~= "Survivor" then
			return nil
		elseif not F.parryReady() then
			return nil
		end
		local now, char = tick(), LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			if not char:FindFirstChild("Parrying Dagger") then
				return nil
			end
		else
			return nil
		end
		local ok, ping = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
		ping = ok and type(ping) == "number" and ping or 0
		timing.netLead = math.clamp(ping * 0.5, 0, 0.1)
		timing.historyGrace = math.clamp(ping + 0.05, 0.05, 0.3)
		timing.lunge = math.clamp(ping + 0.08, 0.1, 0.3)
		F.recordPosition(char, root, now)
		return char, root, now
	end

	-- scan every killer in range for a playing animation that warrants a parry
	function F.scan()
		for track in pairs(trackStates) do
			if not track.IsPlaying then
				trackStates[track] = nil
			end
		end
		local myChar, myRoot, now = F.preflight()
		if not myChar then
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local killerChar = player ~= LocalPlayer and D.isKiller(player) and player.Character
			local killerRoot = killerChar and killerChar:FindFirstChild("HumanoidRootPart")
			local humanoid = killerRoot and killerChar:FindFirstChildOfClass("Humanoid")
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if animator and (killerRoot.Position - myRoot.Position).Magnitude <= S.AutoParryDistance then
				local conn = S._killerAnimConns[player.Name]
				if conn and conn.char == killerChar and conn.FixedMelee then
					for track in pairs(conn.Tracks) do
						if track.IsPlaying then
							if F.decide(track, killerChar, player, myChar, myRoot, now) then
								return
							end
						else
							conn.Tracks[track] = nil
						end
					end
				else
					for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
						if F.decide(track, killerChar, player, myChar, myRoot, now) then
							return
						end
					end
				end
			end
		end
	end

	-- one tick of the feature (called from the heartbeat dispatcher)
	function F.step(hooks)
		hooks = hooks or F.hooks
		if not S.AutoParryEnabled or not helpers.CanParryInRound() then
			hooks.disconnectAll()
			hooks.setNetListener(false)
			table.clear(velocityCache)
			S._cachedKillerData = {}
			S._cachedIsSurvivor = false
			S._cachedHasDagger = false
			return
		end
		pcall(F.refreshKillerCache)
		if tick() - S._lastConnManage >= 0.3 then
			S._lastConnManage = tick()
			pcall(hooks.manageConnections)
			pcall(hooks.setNetListener, true)
			if S._cachedHasDagger then
				pcall(helpers.GetParryClient)
			end
		end
		F.scan()
	end

	-- settings callbacks (what the controls do)
	F.callbacks = {}
	-- toggle: only the "turn on" path exists in the recovered code (see NOTES). it looks for the game's own
	-- parry remote and announces the feature once that exists.
	function F.callbacks.AutoParry(v)
		S.AutoParryEnabled = v
		if v then
			if not S.ToF_SilentAim then
				local found = false
				pcall(function()
					local remotes = D.ReplicatedStorage:FindFirstChild("Remotes")
					local items = remotes and remotes:FindFirstChild("Items")
					local dagger = items and items:FindFirstChild("Parrying Dagger")
					if dagger and dagger:FindFirstChild("parry") then
						found = true
					end
				end)
				if found then
					D.Library:Notify("auto parry: enabled", 2)
				end
			end
		end
	end
	function F.callbacks.ParryRadiusFillColor(v) S.ParryRadiusFillColor = v end
	function F.callbacks.ParryRadiusOutlineColor(v) S.ParryRadiusOutlineColor = v end
	function F.callbacks.AutoParryDistance(v) S.AutoParryDistance = v end
	function F.callbacks.AutoParryMode(v)
		S.AutoParryMode = v
		D.Library:Notify("parry mode: " .. v, 2)
	end
	function F.callbacks.FakeHitGuard(v) S.FakeHitGuardEnabled = v end
	function F.callbacks.FaceKillerCheck(v)
		S.FaceKillerCheck = v
		local sensitivity = D.Options and D.Options.FaceKillerSensitivity
		if sensitivity then
			sensitivity:SetVisible(v)
		end
	end
	function F.callbacks.FaceKillerSensitivity(v) S.FaceKillerSensitivity = v end
	-- colour pickers also carry a transparency; these callbacks copy it over
	function F.callbacks.FaceKillerColorTransparency()
		S.FaceKillerTransparency = D.Options.FaceKillerColor.Transparency
	end
	function F.callbacks.ParryRadiusFillTransparency()
		S.ParryRadiusFillTransparency = D.Options.ParryRadiusFillColor.Transparency
	end
	function F.callbacks.ParryRadiusOutlineTransparency()
		S.ParryRadiusOutlineTransparency = D.Options.ParryRadiusOutlineColor.Transparency
	end
	function F.callbacks.FakeParry(v)
		S.FakeParryEnabled = v
		if v then
			D.Library:Notify("fake parry: on (press keybind to trigger)", 2)
		else
			helpers.StopFakeParry()
			D.Library:Notify("fake parry: off", 2)
		end
	end
	function F.callbacks.FakeParryKey(pressed)
		if S.FakeParryEnabled and pressed then
			if helpers.FakeParry then
				helpers.FakeParry()
			end
		end
	end
	-- dropdown "Parry Killer Ability": accepts a list or a {name = true} set
	function F.callbacks.ParryKillerAbility(value)
		local chosen = {}
		if type(value) == "table" then
			for key, entry in pairs(value) do
				if type(key) == "number" and entry then
					if type(entry) == "string" then
						chosen[entry] = true
					end
				elseif entry then
					if type(key) == "string" then
						chosen[key] = true
					end
				end
			end
		end
		S.ParryKillerAbilities = {
			Killer = chosen.Jeff == true,
			Hidden = chosen.Hidden == true,
			Masked = chosen.Masked == true,
			Abysswalker = chosen.Abysswalker == true,
		}
		if S._RefreshParryAbilityTracks then
			S._RefreshParryAbilityTracks()
		end
	end

	for _, install in ipairs(M.Installers) do
		install(F, D)
	end

	return F
end


-- ============================================================================================
-- stage 2a: killer type detection, animation catalog, per-killer animation hooks, connection manager
-- ============================================================================================

-- names the replicated killer folder / attributes use, in the order the detector tries them
M.KillerAttributeNames = { "Butcher", "Veil", "Abysswalker", "Slasher", "Masked", "Cure", "Stalker", "Hidden", "Killer" }
-- animation names that never describe an attack (matched as plain substrings of the lowercased name)
M.IgnoredAnimationNames = { "wipe", "wallhit", "parried", "stun", "recover", "break", "idle", "equip", "vault", "walk", "run" }

table.insert(M.Installers, function(F, D)
	local S = D.settings
	local helpers = D.helpers
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local trackStates = F.trackStates
	local registry = F.registry

	-- ---------------------------------------------------------------- killer type (guest 172 / 102883)
	-- works out which killer a character is: morph attribute, boolean attributes, the selected killer of the
	-- owning player, then characteristic attributes, then name matching
	local function detect(char)
		local RS = D.ReplicatedStorage
		local killers = RS:FindFirstChild("Killers")
		local morphed = char:GetAttribute("MorphedKiller")
		if type(morphed) == "string" and killers and killers:FindFirstChild(morphed) then
			return morphed
		end
		for _, name in ipairs(M.KillerAttributeNames) do
			if char:GetAttribute(name) == true then
				return name
			end
		end
		local owner = Players:GetPlayerFromCharacter(char)
		local selected = owner and owner:GetAttribute("SelectedKiller")
		if type(selected) == "string" and killers then
			if killers:FindFirstChild(selected) and killers[selected]:FindFirstChild("Frame") then
				return selected
			end
		end
		if char:GetAttribute("Butcher") == true then
			return "Butcher"
		end
		-- characteristic attributes
		if char:GetAttribute("spearmode") ~= nil then
			return "Veil"
		elseif char:GetAttribute("Spears") ~= nil then
			return "Veil"
		elseif char:GetAttribute("BloodBetweenWorlds") ~= nil then
			return "Veil"
		elseif char:GetAttribute("Mask") ~= nil then
			return "Masked"
		elseif char:GetAttribute("Wep") ~= nil then
			return "Masked"
		elseif char:GetAttribute("oneshot") ~= nil then
			return "Masked"
		end
		local lowered = char.Name:lower()
		if char:GetAttribute("Hidden") ~= nil then
			if char:GetAttribute("IsStunned") ~= nil and char:GetAttribute("isMoving") ~= nil then
				if lowered:find("stalk", 1, true) then
					return "Stalker"
				end
				return "Hidden"
			end
			return "Stalker"
		end
		-- by character name
		local byName = {
			{ "abyss", "Abysswalker" }, { "veil", "Veil" }, { "mask", "Masked" }, { "hidden", "Hidden" },
			{ "stalk", "Stalker" }, { "jason", "Slasher" }, { "slasher", "Slasher" }, { "jeff", "Killer" },
			{ "mayer", "Mayers" }, { "cure", "Cure" }, { "butcher", "Butcher" },
		}
		for _, pair in ipairs(byName) do
			if lowered:find(pair[1], 1, true) then
				return pair[2]
			end
		end
		-- last resort: what the owning player picked in the lobby
		local ownerNow = Players:GetPlayerFromCharacter(char)
		if ownerNow then
			local pick = tostring(ownerNow:GetAttribute("SelectedKiller") or ""):lower()
			local selectedByName = {
				{ "jason", "Slasher" }, { "slasher", "Slasher" }, { "jeff", "Killer" },
			}
			for _, pair in ipairs(selectedByName) do
				if pick:find(pair[1], 1, true) then
					return pair[2]
				end
			end
			if pick == "killer" then
				return "Killer"
			end
			local rest = {
				{ "veil", "Veil" }, { "mask", "Masked" }, { "stalk", "Stalker" }, { "hidden", "Hidden" },
				{ "abyss", "Abysswalker" }, { "mayer", "Mayers" }, { "cure", "Cure" }, { "butcher", "Butcher" },
			}
			for _, pair in ipairs(rest) do
				if pick:find(pair[1], 1, true) then
					return pair[2]
				end
			end
		end
		return "Unknown"
	end

	function F.detectKillerType(char)
		if not char then
			return "Unknown"
		end
		local ok, result = pcall(detect, char)
		if ok and result then
			return result
		end
		return "Unknown"
	end
	D.detectKillerType = D.detectKillerType or F.detectKillerType

	-- ---------------------------------------------------------------- animation catalog (guest 169-171, 188, 189)
	registry.IgnoredNames = M.IgnoredAnimationNames

	-- what an animation name says about the animation: "hold", "swing" or nothing (guest 169)
	function registry.Kind(name)
		local lowered = tostring(name or ""):lower()
		if lowered:find("vm", 1, true) then
			return nil
		elseif lowered:find("firstperson", 1, true) then
			return nil
		end
		for _, ignored in ipairs(registry.IgnoredNames) do
			if lowered:find(ignored, 1, true) then
				return nil
			end
		end
		if lowered:find("lunge", 1, true) or lowered:find("charge", 1, true) then
			return "hold"
		elseif lowered:find("attack", 1, true) or lowered:find("swing", 1, true) or lowered:find("slash", 1, true) then
			return "swing"
		end
		return nil
	end

	-- called for every descendant of a killer's character (guest 171).
	-- only the path "not a fixed-melee killer, not the Animations folder, not an Animation" was ever executed
	-- in the capture. what happens for an Animation instance is NOT in the recovered file; the branch below is
	-- the natural reading (file the animation id under what its name says) and is marked as inferred.
	function registry.Observe(entry, instance)
		if entry.FixedMelee then
			return
		end
		if instance.Name ~= "Animations" and instance:IsA("Animation") then
			-- INFERRED, see above
			local id = F.normalizeAnimationId(instance.AnimationId)
			local kind = registry.Kind(instance.Name)
			if id and kind then
				entry.Catalog[id] = kind
			end
		end
	end

	-- forget undecided records of the tracks a killer is playing right now so they get decided again (guest 189)
	function registry.CatalogReady(entry)
		local humanoid = entry.char:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return
		end
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			local record = trackStates[track]
			if record and not record.Kind then
				trackStates[track] = nil
			end
		end
	end

	-- ability animations that were queued but never fired get looked at again (guest 191)
	function F.refreshAbilityTracks()
		for track, record in pairs(trackStates) do
			local animation = track.Animation
			if animation then
				local id = F.normalizeAnimationId(animation.AnimationId)
				if id and M.AbilityByAnimationId[id] and not record.Fired then
					trackStates[track] = nil
				end
			end
		end
	end

	-- ---------------------------------------------------------------- animation events (native 5864 / 1831)
	-- one killer started playing an animation
	function F.onAnimationPlayed(track, char, player)
		trackStates[track] = nil
		if player.Character ~= char then
			return
		end
		local id = track.Animation and F.normalizeAnimationId(tostring(track.Animation.AnimationId or ""))
		local entry = S._killerAnimConns[player.Name]
		if entry and entry.FixedMelee then
			if F.classifyAttack(track, "Butcher", char) then
				entry.Tracks[track] = true
			end
		end
		if id and S._LungeHoldAnimIDs[id] or (track.Name or ""):lower():find("lungehold", 1, true) then
			S._killerLungeState[player.Name] = tick()
		end
		local myChar, myRoot, now = F.preflight()
		if not myChar then
			return
		end
		F.decide(track, char, player, myChar, myRoot, now)
	end

	-- ---------------------------------------------------------------- per-killer hooks (guest 185-188, 190)
	function F.connectKiller(player)
		local conns = S._killerAnimConns
		if conns[player.Name] then
			return
		end
		local char = player.Character
		if not char then
			return
		end
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return
		end
		local connection = animator.AnimationPlayed:Connect(function(track)
			pcall(F.onAnimationPlayed, track, char, player)
		end)
		local entry = {
			conn = connection,
			char = char,
			Player = player,
			Active = true,
			Catalog = {},
			Sources = setmetatable({}, { __mode = "k" }),
			Extra = {},
			FixedMelee = D.detectKillerType(char) == "Butcher",
			Tracks = {},
		}
		conns[player.Name] = entry
		if entry.FixedMelee then
			-- fixed-melee killers only ever swing one way, so tracks already playing are classified right away
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				if F.classifyAttack(track, "Butcher", char) then
					entry.Tracks[track] = true
				end
			end
		else
			for _, descendant in ipairs(char:GetDescendants()) do
				registry.Observe(entry, descendant)
			end
			entry.Extra[1] = char.DescendantAdded:Connect(function(descendant)
				registry.Observe(entry, descendant)
			end)
		end
	end

	function F.disconnectKiller(name)
		local entry = S._killerAnimConns[name]
		if entry then
			entry.Active = false
			for _, connection in ipairs(entry.Extra) do
				connection:Disconnect()
			end
			pcall(function()
				entry.conn:Disconnect()
			end)
			S._killerAnimConns[name] = nil
		end
	end

	function F.disconnectAll()
		local names = {}
		for name in pairs(S._killerAnimConns) do
			table.insert(names, name)
		end
		for _, name in ipairs(names) do
			F.disconnectKiller(name)
		end
	end

	-- keeps one hook per killer that is close enough to matter (every 0.3 s, called from `step`)
	function F.manageConnections()
		if not (S.AutoParryEnabled and helpers.CanParryInRound()) then
			F.disconnectAll()
			return
		end
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myRoot then
			F.disconnectAll()
			return
		end
		if D.getRole() ~= "Survivor" then
			F.disconnectAll()
			return
		end
		local near = {}
		local range = S.AutoParryDistance + S._LUNGE_EXTRA_RANGE + 10
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and D.isKiller(player) then
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - myRoot.Position).Magnitude <= range then
					near[player.Name] = true
				end
			end
		end
		-- drop hooks of killers that left range or respawned
		local stale = {}
		for name, entry in pairs(S._killerAnimConns) do
			if near[name] then
				local player = Players:FindFirstChild(name)
				if player and entry.char ~= player.Character then
					table.insert(stale, name)
				end
			else
				table.insert(stale, name)
			end
		end
		for _, name in ipairs(stale) do
			F.disconnectKiller(name)
		end
		-- hook the ones that are close and not hooked yet
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and D.isKiller(player) and near[player.Name] and not S._killerAnimConns[player.Name] then
				F.connectKiller(player)
			end
		end
	end

	-- ---------------------------------------------------------------- replicated state listener (guest 179 / 192)
	local netConnection = nil
	function F.setNetListener(enable)
		if not enable then
			if netConnection then
				netConnection:Disconnect()
			end
			netConnection = nil
			table.clear(F.netStates)
			return
		end
		if netConnection and netConnection.Connected then
			return
		end
		local remotes = D.ReplicatedStorage:FindFirstChild("Remotes")
		local mechanics = remotes and remotes:FindFirstChild("Mechanics")
		local remote = mechanics and mechanics:FindFirstChild("SnapshotRemote")
		if remote and remote:IsA("RemoteEvent") then
			netConnection = remote.OnClientEvent:Connect(F.ingestNetBuffer)
		end
	end
	F.stopServerPoseTracking = function() F.setNetListener(false) end

	F.hooks = {
		disconnectAll = F.disconnectAll,
		setNetListener = F.setNetListener,
		manageConnections = F.manageConnections,
	}
end)

-- ============================================================================================
-- stage 2b: parry client lookup, face-the-killer tween, parry slow, small state checks
-- ============================================================================================

table.insert(M.Installers, function(F, D)
	local S = D.settings
	local LocalPlayer = D.LocalPlayer
	local Players = D.Players
	local helpers = D.helpers

	-- ---------------------------------------------------------------- parry client (guest 60 / 61)
	-- the game keeps its parry logic in a table that lives on the heap (found with `getgc`). this recognises
	-- the one that belongs to the local player's current character
	function F.isParryClient(candidate, character)
		if type(candidate) ~= "table" then
			return false
		end
		if rawget(candidate, "player") ~= LocalPlayer then
			return false
		end
		if rawget(candidate, "character") ~= character then
			return false
		end
		local tool = rawget(candidate, "tool")
		if typeof(tool) ~= "Instance" or not tool:IsDescendantOf(character) then
			return false
		end
		if typeof(rawget(candidate, "parryEvent")) ~= "Instance" then
			return false
		end
		if type(candidate.Parry) ~= "function" then
			return false
		end
		return type(candidate.CanUse) == "function"
	end

	local clientState = {} -- `Client` is the cached parry client
	local nextScan = 0 -- os.clock() before which no new heap scan is started (scans are expensive)
	F.clientState = clientState

	function F.getParryClient()
		local character = LocalPlayer.Character
		if not character then
			return nil
		end
		local cached = clientState.Client
		if cached and F.isParryClient(cached, character) then
			return cached
		end
		clientState.Client = nil
		local now = os.clock()
		if type(getgc) ~= "function" then
			return nil
		end
		if now < nextScan then
			return nil
		end
		nextScan = now + 1
		local ok, objects = pcall(getgc, true)
		if not ok or type(objects) ~= "table" then
			return nil
		end
		for _, object in pairs(objects) do
			if type(object) == "table" and rawget(object, "parryResult") ~= nil and F.isParryClient(object, character) then
				clientState.Client = object
				return object
			end
		end
		return nil
	end

	-- ---------------------------------------------------------------- turn towards a position (guest 62 / 107782 / 105461, native 64)
	-- lookVector(position) returns the function the parry client calls with its state table; it swivels the
	-- character towards `position` over 0.2 s and then holds that direction for a short time
	function F.lookVector(position)
		return function(state)
			local root = state.rootPart
			if not root then
				return
			end
			if not root.Parent then
				return
			end
			local direction = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
			if direction.Magnitude <= 0 then
				return
			end
			local unit = direction.Unit
			state.faceToken = (state.faceToken or 0) + 1
			local token = state.faceToken
			local tween = (D.TweenService or game:GetService("TweenService")):Create(
				root,
				TweenInfo.new(0.2, Enum.EasingStyle.Linear),
				{ CFrame = CFrame.lookAt(root.Position, root.Position + unit) }
			)
			state.faceTween = tween
			tween:Play()
			tween.Completed:Connect(function()
				if state.faceToken ~= token then
					return
				end
				if state.humanoid and state.humanoid.Parent then
					state.humanoid.AutoRotate = true
					local started = tick()
					local connection
					connection = (D.RunService or game:GetService("RunService")).Heartbeat:Connect(function()
						if state.faceToken ~= token then
							connection:Disconnect()
							return
						elseif tick() - started >= (state.lockDuration or 0.8) then
							connection:Disconnect()
							return
						elseif not root.Parent then
							connection:Disconnect()
							return
						end
						root.CFrame = CFrame.lookAt(root.Position, root.Position + unit)
					end)
				end
			end)
		end
	end
	D.lookVector = D.lookVector or F.lookVector

	-- ---------------------------------------------------------------- parry slow (guest 59 / 104484)
	-- after a "No Animation" parry the character is held still for one second, like the real parry does
	function F.applyNativeParrySlow()
		local state = S
		if not state then
			return
		end
		if state.SurvivorNoSlowdownEnabled then
			return
		end
		if state.FakeKnockEnabled then
			return
		end
		if state._setSpeedLock and state._clearSpeedLock then
			if state._isSpeedLocked and state._isSpeedLocked() then
				return
			end
			local token = (state._parrySlowToken or 0) + 1
			state._parrySlowToken = token
			state._setSpeedLock(0)
			task.delay(1, function()
				if state._parrySlowToken ~= token then
					return
				end
				if state._speedLockTarget ~= 0 then
					return
				end
				state._clearSpeedLock()
			end)
		end
	end

	-- ---------------------------------------------------------------- state checks (natives 94 / 59)
	-- true while the character is vaulting, sliding or dropping a pallet
	function F.isInVaultOrPalletTransition()
		local character = Players.LocalPlayer.Character
		if not character then
			return false
		end
		local interact = character:FindFirstChild("CheckInterractable")
		if interact then
			if interact:GetAttribute("isVaulting") then
				return true
			end
			if interact:GetAttribute("isSliding") then
				return true
			end
			if interact:GetAttribute("isDroppingPallet") then
				return true
			end
		end
		if character:GetAttribute("isVaulting") then
			return true
		elseif character:GetAttribute("Vaulting") then
			return true
		end
		if character:GetAttribute("isSliding") then
			return true
		elseif character:GetAttribute("Sliding") then
			return true
		end
		if character:GetAttribute("isDroppingPallet") then
			return true
		elseif character:GetAttribute("DroppingPallet") then
			return true
		end
		return false
	end

	-- true while the character is busy with something (an interaction, being carried, healing ...)
	function F.isDoingAction()
		local character = Players.LocalPlayer.Character
		if not character then
			return false
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then
			return false
		end
		local tagged = false
		pcall(function()
			tagged = game:GetService("CollectionService"):HasTag(root, "doing action")
		end)
		if tagged then
			return true
		end
		if character:GetAttribute("IsCarried") then
			return true
		elseif character:GetAttribute("IsHooked") then
			return true
		end
		if character:GetAttribute("Interacting") then
			return true
		end
		if character:GetAttribute("IsBeingHealed") then
			return true
		elseif character:GetAttribute("Healing") then
			return true
		end
		local interact = character:FindFirstChild("CheckInterractable")
		if interact then
			for _, name in ipairs({ "isVaulting", "isSliding", "isDroppingPallet", "isRepairing", "isHealing", "isUnhooking", "isExiting" }) do
				if interact:GetAttribute(name) then
					return true
				end
			end
		end
		return false
	end
end)

-- ============================================================================================
-- stage 2b (part 2): fake parry (guest 63 / 64 / 65 / 100501 / 102985 / 105412)
-- ============================================================================================

-- animation played by the fake parry for each equipped dagger skin (guest 64, skin table captured from the host)
M.ParrySkinAnimations = {
	Default = "rbxassetid://110355011987939",
	Bloodshield = "rbxassetid://75939529748815",
	Enten = "rbxassetid://127096285501517",
	Feedbacker = "rbxassetid://126894569253341",
	StopWatch = "rbxassetid://81793464499285",
	Fih = "rbxassetid://123307242865945",
}

table.insert(M.Installers, function(F, D)
	local LocalPlayer = D.LocalPlayer
	local helpers = D.helpers

	-- the animation that is currently playing (`track`) and the connection that clears it when it stops
	local fake = { track = nil, connection = nil }
	F.fakeParryState = fake

	function F.stopFakeParry()
		local connection = fake.connection
		if connection then
			connection:Disconnect()
			fake.connection = nil
		end
		local track = fake.track
		if track then
			fake.track = nil
			pcall(function()
				track:Stop()
				track:Destroy()
			end)
		end
	end

	-- plays the parry animation on the local character without actually parrying
	function F.fakeParry()
		local character = LocalPlayer.Character
		if not character then
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return
		end
		if humanoid.Health <= 0 then
			return
		end
		if character:GetAttribute("Knocked") then
			return
		end
		if character:GetAttribute("IsKnocked") then
			return
		end
		if character:GetAttribute("IsCarried") then
			return
		end
		if character:GetAttribute("IsHooked") then
			return
		end

		helpers.StopFakeParry()
		local animation = Instance.new("Animation")
		local client = helpers.GetParryClient()

		-- prefer the animation the parry client itself is using; otherwise go by the equipped skin
		local digits = nil
		if client then
			digits = tostring(rawget(client, "animationId") or ""):match("%d+")
		end
		if digits then
			animation.AnimationId = "rbxassetid://" .. digits
		else
			local skins = M.ParrySkinAnimations
			local skin = LocalPlayer:GetAttribute("EquippedSkin_Parrying_Dagger")
			animation.AnimationId = skins[skin] or skins.Default
		end

		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		animation:Destroy()
		if not ok then
			warn("[sixsense] Fake Parry: " .. tostring(track))
			return
		end
		fake.track = track
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		fake.connection = track.Stopped:Connect(function()
			if fake.track == track then
				helpers.StopFakeParry()
			end
		end)
		track:Play()
	end

	-- the fake parry stops with the character; `onUnload(callback)` is the host's unload hook
	function F.hookCharacterRemoving(onUnload)
		local connection = LocalPlayer.CharacterRemoving:Connect(helpers.StopFakeParry)
		if onUnload then
			onUnload(function()
				connection:Disconnect()
				helpers.StopFakeParry()
			end)
		end
		return connection
	end
end)

-- ============================================================================================
-- stage 2c: visuals (parry radius ring, face-the-killer cone, radius warning)
-- guest 225 (setup), natives 13989, 13022, 12736, 11172, 5601, 12236, 7178, 12695, 16152, 8891, 15539, 5238, 15197;
-- guest 549-552, 103091, 107313, 103260
-- ============================================================================================

M.Visuals = {
	FolderName = "sixsense_ParryVisuals",
	DashLength = 1, -- studs of line per dash
	DashGap = 0.7, -- studs between dashes
	LineThickness = 0.06, -- Part height of a dash
	LineWidth = 0.12, -- Part depth of a dash
	FadeTime = 0.3, -- seconds for a ring to fade in / out
	GroundDepth = 20, -- how far below a character the ground is looked for
	FilterRefreshInterval = 0.5,
	FacePadding = 5, -- extra studs past the ring diameter in which killers get a cone
}

table.insert(M.Installers, function(F, D)
	local S = D.settings
	local helpers = D.helpers
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local V = M.Visuals
	local TAU = 6.283185307179586
	local HALF_PI = 1.5707963267948966
	-- (sic) the cone code compares against this rounded value, not math.pi
	local ALMOST_PI = 3.1405926535897932

	-- one table holds everything the ring owns: the folder with the parts, the ring record, one record per killer cone
	local ring = { Folder = nil, Radius = nil, Faces = {}, Seen = {}, LastUpdate = nil, FilterRefresh = 0 }
	F.ringState = ring
	local groundParams -- created on first use
	local function getGroundParams()
		if not groundParams then
			groundParams = RaycastParams.new()
			groundParams.FilterType = Enum.RaycastFilterType.Exclude
		end
		return groundParams
	end
	local fillRotation -- stands the cylinder up so its flat face lies on the ground (created on first use)

	-- -------------------------------------------------------------- building blocks
	-- a record is what a ring (or a cone) keeps between frames
	function F.newRingRecord()
		return { Parts = {}, Sizes = {}, Frames = {}, Moving = {}, Progress = 0 }
	end

	function F.destroyRingRecord(record)
		for _, part in ipairs(record.Parts) do
			part:Destroy()
		end
		if record.Fill then
			record.Fill:Destroy()
		end
	end

	-- removes the folder and every ring / cone
	function F.destroyVisuals()
		if ring.Folder then
			pcall(function()
				ring.Folder:Destroy()
			end)
		end
		ring.Folder = nil
		ring.Radius = nil
		ring.LastUpdate = nil
		table.clear(ring.Faces)
	end

	-- an invisible neon part inside the visuals folder (created on first use)
	function F.makeRingPart(shape)
		local folder = ring.Folder
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = V.FolderName
			folder.Parent = workspace
			ring.Folder = folder
			ring.FilterRefresh = 0
		end
		local part = Instance.new("Part")
		part.Shape = shape or Enum.PartType.Block
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Transparency = 1
		part.Parent = folder
		return part
	end

	-- height of the ground below a position (3 studs below when nothing is hit)
	function F.groundHeight(position)
		local hit = workspace:Raycast(position, Vector3.new(0, -V.GroundDepth, 0), getGroundParams())
		return hit and hit.Position.Y or position.Y - 3
	end

	-- appends one dash (centre x/z, direction x/z, length) to a layout
	local function addSegment(layout, x, z, dirX, dirZ, length)
		local index = #layout + 1
		local segment = { X = x, Z = z, Length = length }
		segment.Rotation, layout[index] = CFrame.Angles(0, -math.atan2(dirZ, dirX), 0), segment
	end
	F.addSegment = addSegment

	-- dashed straight line from (x0, z0) to (x1, z1)
	function F.dashLine(layout, x0, z0, x1, z1)
		local dx, dz = x1 - x0, z1 - z0
		local length = math.sqrt(dx * dx + dz * dz)
		if length < 0.05 then
			return
		end
		local count = math.max(1, math.floor((length + V.DashGap) / (V.DashLength + V.DashGap) + 0.5))
		local dash = length * V.DashLength / (count * V.DashLength + (count - 1) * V.DashGap)
		local step = dash * (V.DashLength + V.DashGap) / V.DashLength
		for index = 0, count - 1 do
			local t = (index * step + dash * 0.5) / length
			addSegment(layout, x0 + dx * t, z0 + dz * t, dx, dz, dash)
		end
	end

	-- dashed arc of `radius` from angle a0 to a1; `closed` spreads whole dashes evenly (full circles)
	function F.dashArc(layout, radius, a0, a1, closed)
		local sweep = a1 - a0
		local length = radius * math.abs(sweep)
		if length < 0.05 then
			return
		end
		local count, spacing, dashAngle
		if closed then
			count = math.max(8, math.floor(length / (V.DashLength + V.DashGap) + 0.5))
			spacing = sweep / count
			dashAngle = spacing * V.DashLength / (V.DashLength + V.DashGap)
		else
			count = math.max(1, math.floor((length + V.DashGap) / (V.DashLength + V.DashGap) + 0.5))
			dashAngle = sweep * V.DashLength / (count * V.DashLength + (count - 1) * V.DashGap)
			spacing = dashAngle * (V.DashLength + V.DashGap) / V.DashLength
		end
		local chord = 2 * radius * math.sin(math.abs(dashAngle) / 2)
		local inner = radius * math.cos(dashAngle / 2)
		for index = 0, count - 1 do
			local angle = a0 + index * spacing + dashAngle / 2
			local c, s = math.cos(angle), math.sin(angle)
			addSegment(layout, c * inner, s * inner, -s, c, chord)
		end
	end

	-- eases a record's fade in / out; returns the eased 0..1 value
	function F.easeProgress(record, fadingIn, dt)
		record.Progress = math.clamp(record.Progress + (fadingIn and dt or -dt) / V.FadeTime, 0, 1)
		local left = 1 - record.Progress
		return 1 - left * left * left
	end

	-- draws a layout: one part per dash, moved in a single bulk call
	function F.drawRing(record, layout, origin, scale, color, transparency)
		local parts, sizes, frames, moving, wanted = record.Parts, record.Sizes, record.Frames, record.Moving, #layout
		local restyle = record.Count ~= wanted or record.Color ~= color or record.Transparency ~= transparency
		if record.Count ~= wanted then
			local first = #parts + 1
			for index = first, wanted do
				parts[index] = F.makeRingPart()
			end
			table.clear(moving)
			table.clear(frames)
			for index = 1, wanted do
				moving[index] = parts[index]
			end
			for index = wanted + 1, #parts do
				parts[index].Transparency = 1
			end
		end
		for index = 1, wanted do
			local segment = layout[index]
			local length = segment.Length * scale
			if sizes[index] ~= length then
				sizes[index] = length
				parts[index].Size = Vector3.new(length, V.LineThickness, V.LineWidth)
			end
			frames[index] = origin * CFrame.new(segment.X * scale, 0, segment.Z * scale) * segment.Rotation
			if restyle then
				parts[index].Color = color
				parts[index].Transparency = transparency
			end
		end
		record.Count = wanted
		record.Color = color
		record.Transparency = transparency
		if wanted > 0 then
			workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end

	-- -------------------------------------------------------------- face-the-killer cone (native 13022)
	-- a wedge on the ground around a killer, `FaceKillerSensitivity` wide, pointing where the killer looks
	function F.updateFaceCone(record, player, character, root, near, dt)
		local fade = F.easeProgress(record, near, dt)
		if record.Progress <= 0 then
			return false
		end
		local reach = S._ParryHitReach or 6
		local sensitivity = math.clamp(S.FaceKillerSensitivity or 0.5, -1, 1)
		if record.LayoutRange ~= reach or record.LayoutSensitivity ~= sensitivity then
			local layout, angle = {}, math.acos(sensitivity)
			if angle >= ALMOST_PI then
				F.dashArc(layout, reach, 0, TAU, true)
			else
				local from, to = -HALF_PI - angle, -HALF_PI + angle
				F.dashLine(layout, 0, 0, math.cos(from) * reach, math.sin(from) * reach)
				F.dashArc(layout, reach, from, to, false)
				F.dashLine(layout, math.cos(to) * reach, math.sin(to) * reach, 0, 0)
			end
			record.Layout = layout
			record.LayoutRange = reach
			record.LayoutSensitivity = sensitivity
		end
		local look = root.CFrame.LookVector
		if S._KillerAim then
			local _, aimed = S._KillerAim(player, character, root)
			look = aimed or look
		end
		local yaw = math.atan2(look.X, look.Z)
		record.Yaw = record.Yaw and record.Yaw + ((yaw - record.Yaw + 3.141592653589793) % TAU - 3.141592653589793) * (1 - math.exp(-25 * dt))
			or yaw
		local position = root.Position
		local origin = CFrame.new(position.X, F.groundHeight(position) + 0.06, position.Z) * CFrame.Angles(0, record.Yaw + 3.141592653589793, 0)
		F.drawRing(record, record.Layout, origin, 1, S.FaceKillerColor, 1 - (1 - (S.FaceKillerTransparency or 0)) * fade)
		return true
	end

	-- -------------------------------------------------------------- parry radius ring (native 13989)
	-- called every heartbeat (published as `_UpdateParryRadius`)
	function F.updateParryRadius()
		local now = tick()
		local dt = math.clamp(now - (ring.LastUpdate or now), 0, 0.1)
		ring.LastUpdate = now
		if ring.Folder then
			if not ring.Folder.Parent then
				F.destroyVisuals()
			end
		end
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local active, radius = S.AutoParryEnabled and root ~= nil and helpers.CanParryInRound() and D.getRole() == "Survivor", ring.Radius
		if active then
		elseif radius then
			if not root then
				if radius then
					F.destroyVisuals()
				end
				return
			end
		else
			if radius then
				F.destroyVisuals()
			end
			return
		end
		if radius then
		else
			radius = F.newRingRecord()
			radius.Fill = F.makeRingPart(Enum.PartType.Cylinder)
			ring.Radius = radius
		end
		local fade = F.easeProgress(radius, active, dt)
		if radius.Progress <= 0 then
			if not active then
				F.destroyVisuals()
				return
			end
		end
		if now >= ring.FilterRefresh then
			ring.FilterRefresh = now + V.FilterRefreshInterval
			local filter = { ring.Folder }
			for _, player in ipairs(Players:GetPlayers()) do
				if player.Character then
					filter[#filter + 1] = player.Character
				end
			end
			getGroundParams().FilterDescendantsInstances = filter
		end
		local range = S.AutoParryDistance or 15
		if radius.LayoutRange ~= range then
			local layout = {}
			F.dashArc(layout, range, 0, TAU, true)
			radius.Layout = layout
			radius.LayoutRange = range
		end
		local shown = radius.ShownRange
		shown = shown and shown + (range - shown) * (1 - math.exp(-12 * dt)) or range
		radius.ShownRange = shown
		local scale, position = (0.35 + 0.65 * fade) * shown / range, root.Position
		local ground = F.groundHeight(position)
		F.drawRing(
			radius,
			radius.Layout,
			CFrame.new(position.X, ground + 0.05, position.Z),
			scale,
			S.ParryRadiusOutlineColor,
			1 - (1 - S.ParryRadiusOutlineTransparency) * fade
		)
		local fill, fillTransparency = radius.Fill, 1 - (1 - S.ParryRadiusFillTransparency) * fade
		if radius.FillTransparency ~= fillTransparency then
			radius.FillTransparency = fillTransparency
			fill.Transparency = fillTransparency
		end
		if fillTransparency < 1 then
			local diameter = range * 2 * scale
			if radius.FillDiameter ~= diameter then
				radius.FillDiameter = diameter
				fill.Size = Vector3.new(0.05, diameter, diameter)
			end
			if radius.FillColor ~= S.ParryRadiusFillColor then
				radius.FillColor = S.ParryRadiusFillColor
				fill.Color = S.ParryRadiusFillColor
			end
			fillRotation = fillRotation or CFrame.Angles(0, 0, HALF_PI)
			fill.CFrame = CFrame.new(position.X, ground + 0.04, position.Z) * fillRotation
		end
		-- face-the-killer cones: one per killer close enough, dropped when they stop being updated
		local faces, seen = ring.Faces, ring.Seen
		table.clear(seen)
		local coneOn = active and S.FaceKillerCheck
		if coneOn or next(faces) then
			local reach = range * 2 + V.FacePadding
			for _, other in ipairs(Players:GetPlayers()) do
				local otherCharacter = other ~= LocalPlayer and D.isKiller(other) and other.Character
				local otherRoot = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
				if otherRoot then
					local record, near = faces[other], coneOn and (otherRoot.Position - position).Magnitude <= reach
					if near then
						if record then
							if record.Character ~= otherCharacter then
								F.destroyRingRecord(record)
								record = nil
							else
							end
						else
						end
					else
					end
					if near then
						if record then
						else
							local created = F.newRingRecord()
							created.Character = otherCharacter
							faces[other] = created
							record = created
						end
					else
					end
					if record then
						if F.updateFaceCone(record, other, otherCharacter, otherRoot, near, dt) then
							seen[other] = true
						end
					end
				end
			end
		end
		for player, record in pairs(faces) do
			if not seen[player] then
				F.destroyRingRecord(record)
				faces[player] = nil
			end
		end
	end
end)

-- ============================================================================================
-- stage 2c (part 2): radius warning, a "!" over your head while a nearby killer is attacking
-- native 12736; guest 549 (create), 550 (hide), 551 (destroy), 552 / 103260 (is the killer attacking?)
-- ============================================================================================

M.Warning = {
	Size = 36, -- main "!" text size; it pulses by +-12 %
	OutlineSize = 38,
	PulseSpeed = 10,
	LiftStuds = 2.2, -- how far above the head the "!" is placed
	LungeMemory = 1.5, -- seconds a recent lunge animation keeps counting as an attack
}

table.insert(M.Installers, function(F, D)
	local S = D.settings
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local W = M.Warning

	-- two Drawing texts: the coloured "!" and a slightly bigger black one behind it
	local main, outline = nil, nil
	F.warningDrawings = function()
		return main, outline
	end

	local function ensureDrawings()
		if main then
			return
		end
		outline = Drawing.new("Text")
		outline.Center = true
		outline.Outline = true
		outline.Font = 2
		outline.Size = W.OutlineSize
		outline.Color = Color3.new(0, 0, 0)
		outline.Text = "!"
		outline.Visible = false
		main = Drawing.new("Text")
		main.Center = true
		main.Outline = true
		main.Font = 2
		main.Size = W.Size
		main.Color = S.RadiusWarningColor
		main.Text = "!"
		main.Visible = false
	end

	local function hideDrawings()
		if main then
			main.Visible = false
			if outline then
				outline.Visible = false
			end
		else
			if outline then
				outline.Visible = false
			end
		end
	end

	-- published as `_DestroyLungeIndicator`
	function F.destroyWarning()
		if main then
			pcall(function()
				main:Remove()
			end)
			main = nil
			if outline then
				pcall(function()
					outline:Remove()
				end)
				outline = nil
			end
		else
			if outline then
				pcall(function()
					outline:Remove()
				end)
				outline = nil
			end
		end
	end

	-- is this killer attacking right now? a lunge animation seen within the last 1.5 s counts, otherwise
	-- any playing animation that is a known attack / lunge hold / has an attack-like name
	function F.killerIsAttacking(character, name)
		local function scan()
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if not animator then
				return false
			end
			local found = false
			pcall(function()
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if track.IsPlaying then
						local animation = track.Animation
						if animation then
							local id = S._ExtractAnimID and S._ExtractAnimID(tostring(animation.AnimationId or "")) or nil
							if id then
								if S._KnownAttackAnimIDs and S._KnownAttackAnimIDs[id] then
									found = true
									return
								end
								if S._LungeHoldAnimIDs and S._LungeHoldAnimIDs[id] then
									found = true
									return
								end
							end
							local lowered = (track.Name or ""):lower()
							if S._MatchesAttackName and S._MatchesAttackName(lowered) then
								found = true
								return
							end
						end
					end
				end
			end)
			return found
		end
		if name then
			local lunges = S._killerLungeState
			if lunges and lunges[name] then
				if not (tick() - lunges[name] < W.LungeMemory) then
					return scan()
				else
					return true
				end
			end
		end
		return scan()
	end

	-- published as `_UpdateLungeIndicator`; called every frame
	function F.updateRadiusWarning()
		if not S.RadiusWarningEnabled then
			hideDrawings()
			return
		end
		if D.getRole() ~= "Survivor" then
			hideDrawings()
			return
		end
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local head = character and (character:FindFirstChild("Head") or root)
		if root then
			if not head then
				hideDrawings()
				return
			end
		else
			hideDrawings()
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			hideDrawings()
			return
		end
		local range, threatened = (S.AutoParryDistance or 16) + (S._LUNGE_EXTRA_RANGE or 12), false
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and D.isKiller(player) and player.Character then
				local killerRoot = player.Character:FindFirstChild("HumanoidRootPart")
				if killerRoot then
					local distance = (killerRoot.Position - root.Position).Magnitude
					if distance <= range then
						local facing = false
						if S._IsKillerFacingPlayer then
							local ok, result = pcall(S._IsKillerFacingPlayer, killerRoot, root)
							facing = ok and result or false
						else
						end
						facing = F.killerIsAttacking(player.Character, player.Name) or facing
						if facing then
							threatened = true
							break
						end
					end
				end
			end
		end
		if not threatened then
			hideDrawings()
			return
		end
		ensureDrawings()
		local screen = camera:WorldToViewportPoint((head.CFrame * CFrame.new(0, W.LiftStuds, 0)).Position)
		if screen.Z <= 0 then
			hideDrawings()
			return
		end
		local size = W.Size * (1 + 0.12 * math.sin(tick() * W.PulseSpeed))
		main.Color = S.RadiusWarningColor
		main.Size = size
		main.Position = Vector2.new(screen.X, screen.Y - size)
		main.Visible = true
		outline.Size = size + 2
		outline.Position = Vector2.new(screen.X, screen.Y - size)
		outline.Visible = true
	end

	-- one call each frame for the whole feature (the original splits this over two heartbeat hooks)
	function F.heartbeat()
		local ok, err = pcall(F.step)
		if not ok then
			warn("[sixsense] AutoParry: " .. tostring(err)) -- wording is ours; the original's safe-runner text was not recovered
		end
		if S._UpdateParryRadius then
			pcall(S._UpdateParryRadius)
		end
	end
end)

-- ============================================================================================
-- stage 2z: wiring (helper table and the settings exports other features read)
-- ============================================================================================

-- how far (studs) past the parry range a killer can still land a hit; exported to the host as _ParryHitReach
M.ParryHitReach = 6

table.insert(M.Installers, function(F, D)
	local S = D.settings
	local helpers = D.helpers

	-- fills `helpers` (the host's shared helper table) with everything rebuilt here. entries the host already
	-- provides are kept unless `force` is true
	function F.installHelpers(force)
		local implementations = {
			CanParryInRound = F.canParryInRound,
			IsDoingAction = F.isDoingAction,
			IsInVaultOrPalletTransition = F.isInVaultOrPalletTransition,
			GetParryClient = F.getParryClient,
			StopFakeParry = F.stopFakeParry,
			FakeParry = F.fakeParry,
			TriggerParry = F.triggerParry,
			_ApplyNativeParrySlow = F.applyNativeParrySlow,
		}
		for name, implementation in pairs(implementations) do
			if force or helpers[name] == nil then
				helpers[name] = implementation
			end
		end
	end

	-- publishes the entry points the rest of the script (and other features) look up on the settings table
	function F.publish()
		S.AutoParryFn = F.step
		S._ExtractAnimID = F.normalizeAnimationId
		S._AutoParryIgnoreAnimIDs = M.IgnoredAnimationIds
		S._ParryAbilityAnimIDs = M.AbilityByAnimationId
		S._KnownAttackAnimIDs = M.KnownAttackAnimationIds
		S._MatchesAttackName = F.matchesAttackName
		S._ClassifyAttackTrack = F.classifyAttack
		S._DetectKillerType = F.detectKillerType
		S._DisconnectAllKillerAnims = F.disconnectAll
		S._StopServerPoseTracking = F.stopServerPoseTracking
		S._KillerAim = F.killerPose
		S._ParryHitReach = M.ParryHitReach
		S._UpdateParryCacheRef = F.refreshKillerCache
		S._RefreshParryAbilityTracks = F.refreshAbilityTracks
		S._IsKillerFacingPlayer = F.isKillerFacingPlayer
		S._UpdateParryRadius = F.updateParryRadius
		S._DestroyParryVisuals = F.destroyVisuals
		S._UpdateLungeIndicator = F.updateRadiusWarning
		S._DestroyLungeIndicator = F.destroyWarning
		return F
	end

	-- everything the feature holds on to: killer hooks, the snapshot listener and the fake parry animation
	function F.unload()
		F.disconnectAll()
		F.setNetListener(false)
		F.stopFakeParry()
		F.destroyVisuals()
		F.destroyWarning()
	end
end)

return M

end

Modules.AutoDropPallet = function()
-- Auto Drop Pallet (survivor helper)
--   drops a nearby pallet when a killer gets close. Controls (setting keys / defaults, no UI code):
--     AutoDropPallet         toggle   "Auto Drop Pallet"   default false   tooltip: drop a nearby pallet automatically when a killer approaches.
--     AutoDropPalletTrigger  dropdown "Trigger"            default "Proximity"  values Proximity | On Attack
--                                                          tooltip: choose when a nearby killer triggers the pallet.
--     AutoDropPalletFacing   toggle   "Check Killer Facing" default false   tooltip: only drop when the killer faces the pallet.
--     AutoDropPalletRange    slider   "Trigger Range"      default 7  min 2  max 15  rounding 2  suffix studs
--                                                          tooltip: set the killer radius around the pallet; on attack adds two studs.
--     AutoDropPalletMode     dropdown "Drop Mode"          default "Opposite Side"  values Opposite Side | Any Direction
--   (the UI group is only shown to survivors; settings panel width 240)
--
-- Rebuilt from the lifted protos 582-590 (setup / callbacks), 584 (the 60 ms tick) and 583 (killer check).
-- D (dependencies from the host script):
--   library             :OnUnload(fn), .Unloaded
--   hub                 shared table: receives AutoDropPalletEnabled / AutoDropPalletMode / AutoDropPalletLastFire and holds
--                       the host's _ClassifyAttackTrack(track, killerType, character) -> kind, window and _DetectKillerType(character)
--   getRole()           returns "Survivor" while the local player is a survivor
--   LocalPlayer, Players, CollectionService, RunService
--   actionLocks         { isBlocked(character, reason) }       (reason "palletdrop")
--   actions             { IsDoingAction() }                     (survivor action state)
--   survivorActions     { startPalletDrop(ctx, dropPoint) }
--   proximity           { new(ctx) -> object with :findBestPalletDropPoint() }
--   palletOf(part)      the pallet model a drop point belongs to
--   isKiller(player)
--   guard(fn)           optional wrapper applied to the Heartbeat callback (default: none)
--   clock()             optional, default os.clock

local M = {}

M.Defaults = {
	AutoDropPallet = false,
	AutoDropPalletTrigger = "Proximity",
	AutoDropPalletFacing = false,
	AutoDropPalletRange = 7,
	AutoDropPalletMode = "Opposite Side",
}
M.TriggerValues = { "Proximity", "On Attack" }
M.ModeValues = { "Opposite Side", "Any Direction" }
M.RangeSlider = { Min = 2, Max = 15, Rounding = 2, Suffix = "studs" }

M.TickInterval = 0.06
M.Cooldown = 5
M.MaxPalletDistance = 4.5 -- own distance to the best drop point
M.MinHealth = 50 -- the tick only runs above this health
M.OnAttackRangeBonus = 2
M.FacingDot = 0.25
M.SideMinOffset = 0.5 -- both players must be this far from the pallet's centre line
M.SideMaxLateral = 3.25
M.MinAxisLength = 0.1

-- killer check (proto 583): can this player trigger the drop? --------------------------------------------------------------------------------
function M.makeKillerCheck(D, state)
	local hub = D.hub
	return function(player, rootPart, center)
		local character = player.Character
		if not character then
			return false
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return false
		end
		if humanoid.Health <= 0 then
			return false
		end
		if character:GetAttribute("IsStunned") then
			return false
		end
		if character:GetAttribute("IsCarrying") then
			return false
		end
		if state.facing then
			local head = character:FindFirstChild("Head")
			if not head then
				head = rootPart
			end
			local delta = center - head.Position
			local toPallet = Vector3.new(delta.X, 0, delta.Z)
			local look = head.CFrame.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			if toPallet.Magnitude >= 0.01 then
				if flatLook.Magnitude >= 0.01 then
					if flatLook.Unit:Dot(toPallet.Unit) <= M.FacingDot then
						return false
					end
				end
			end
		end
		if state.trigger ~= "On Attack" then
			return true
		end
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return false
		end
		if not hub._ClassifyAttackTrack then
			return false
		end
		local killerType = hub._DetectKillerType(character)
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			if track.IsPlaying then
				if track.Speed > 0 then
					local kind, window = hub._ClassifyAttackTrack(track, killerType, character)
					local elapsed = math.max(track.TimePosition, 0) / track.Speed
					if kind == "swing" and elapsed <= 0.25 then
						return true
					end
					if kind == "hold" then
						local boost = tonumber(character:GetAttribute("lungeboost"))
						if not boost then
							boost = 1
						end
						if elapsed <= 0.6 * boost + 0.35 then
							return true
						end
					elseif kind == "delayed" then
						if window.From <= elapsed then
							if elapsed <= window.To then
								return true
							end
						end
					end
				end
			end
		end
		return false
	end
end

function M.new(D)
	local library = D.library
	local hub = D.hub
	local LocalPlayer = D.LocalPlayer
	local clock = D.clock or os.clock

	local state = {
		trigger = M.Defaults.AutoDropPalletTrigger, -- cell written by the dropdown callback (proto 587)
		facing = M.Defaults.AutoDropPalletFacing, -- proto 588
		range = M.Defaults.AutoDropPalletRange, -- proto 589
		lastFire = -math.huge, -- time of the last drop
		context = nil, -- cached survivor context (see tick)
		connection = nil,
		accumulator = 0,
	}
	local F = { state = state }
	local killerCheck = M.makeKillerCheck(D, state)
	F.killerCheck = killerCheck

	-- the 60 ms tick (proto 584) ---------------------------------------------------------------------------------------------------------------
	function F.tick()
		if library.Unloaded then
			return
		end
		if not hub.AutoDropPalletEnabled then
			return
		end
		if D.getRole() ~= "Survivor" then
			return
		end
		local character = LocalPlayer.Character
		local root, humanoid, checkPart
		if character then
			root = character:FindFirstChild("HumanoidRootPart")
			humanoid = character:FindFirstChildOfClass("Humanoid")
			checkPart = character:FindFirstChild("CheckInterractable")
		end
		if not root then
			return
		end
		if not humanoid then
			return
		end
		if humanoid.Health <= M.MinHealth then
			return
		end
		if not checkPart then
			return
		end
		if character:GetAttribute("Trapped") then
			return
		end
		if character:GetAttribute("IsHooked") then
			return
		end
		if character:GetAttribute("IsCarried") then
			return
		end
		if D.actionLocks.isBlocked(character, "palletdrop") then
			return
		end
		if D.actions.IsDoingAction() then
			return
		end
		local now = clock()
		if now - state.lastFire < M.Cooldown then
			return
		end

		-- survivor context handed to the game's proximity helper; rebuilt when the character or its action part changes
		local context = state.context
		if not context or context.character ~= character or context.script ~= checkPart then
			local gui = LocalPlayer:FindFirstChild("PlayerGui")
			local promptsGui = gui and gui:FindFirstChild("pcprompts")
			local frame = promptsGui and promptsGui:FindFirstChild("Frame")
			local palletDrop = frame and frame:FindFirstChild("PalletDropPromptGui")
			context = {
				character = character,
				humanoidRootPart = root,
				humanoid = humanoid,
				script = checkPart,
				player = LocalPlayer,
				checkPartDoingAction = true,
				prompts = { palletDrop = palletDrop },
			}
			state.context = context
			context.proximity = D.proximity.new(context)
		end

		local dropPoint = context.proximity:findBestPalletDropPoint()
		if not dropPoint then
			return
		end
		if not dropPoint.Parent then
			return
		end
		local pallet = D.palletOf(dropPoint)
		if (root.Position - dropPoint.Position).Magnitude > M.MaxPalletDistance then
			return
		end

		-- the pallet's other drop point: the farthest one of the same pallet
		local otherPoint, otherDistance = nil, 0
		for _, point in ipairs(D.CollectionService:GetTagged("PalletPoint")) do
			if point:IsA("BasePart") then
				if point.Parent then
					if D.palletOf(point) == pallet then
						if point:FindFirstChild("PalletPoint") then
							if point:IsDescendantOf(workspace) then
								local distance = (point.Position - dropPoint.Position).Magnitude
								if otherDistance < distance then
									otherDistance, otherPoint = distance, point
								end
							end
						end
					end
				end
			end
		end
		local center
		if otherPoint then
			center = (dropPoint.Position + otherPoint.Position) * 0.5
		else
			center = dropPoint.Position
		end

		local range = state.range
		if state.trigger == "On Attack" then
			range = range + M.OnAttackRangeBonus
		end

		-- the nearest killer inside the radius that passes the killer check
		local killerRoot, bestDistance = nil, math.huge
		for _, player in ipairs(D.Players:GetPlayers()) do
			if player ~= LocalPlayer then
				if D.isKiller(player) then
					local killerCharacter = player.Character
					local part = killerCharacter and killerCharacter:FindFirstChild("HumanoidRootPart")
					if part then
						local distance = math.min((part.Position - dropPoint.Position).Magnitude, (part.Position - center).Magnitude)
						if distance <= range then
							if distance < bestDistance then
								if killerCheck(player, part, center) then
									bestDistance, killerRoot = distance, part
								end
							end
						end
					end
				end
			end
		end
		if not killerRoot then
			return
		end

		local mode = hub.AutoDropPalletMode
		if not mode then
			mode = "Opposite Side"
		end
		if mode == "Opposite Side" then
			-- only drop when you and the killer are on opposite sides of the pallet
			if not otherPoint then
				return
			end
			if not (otherDistance > M.MinAxisLength) then
				return
			end
			local axisDelta = otherPoint.Position - dropPoint.Position
			local axis = Vector3.new(axisDelta.X, 0, axisDelta.Z)
			if not (axis.Magnitude > M.MinAxisLength) then
				return
			end
			local axisUnit = axis.Unit
			local mid = (dropPoint.Position + otherPoint.Position) * 0.5
			local own = root.Position - mid
			local theirs = killerRoot.Position - mid
			local ownSide = own:Dot(axisUnit)
			local theirSide = theirs:Dot(axisUnit)
			if math.abs(ownSide) <= M.SideMinOffset then
				return
			end
			if math.abs(theirSide) <= M.SideMinOffset then
				return
			end
			if not (ownSide * theirSide < 0) then
				return
			end
			local lateral = theirs - axisUnit * theirSide
			local flat = Vector3.new(lateral.X, 0, lateral.Z)
			if M.SideMaxLateral < flat.Magnitude then
				return
			end
		end

		D.survivorActions.startPalletDrop(context, dropPoint)
		if checkPart:GetAttribute("isDroppingPallet") then
			state.lastFire = now
			hub.AutoDropPalletLastFire = now
		end
	end

	-- state reset (proto 585): used by the toggle callback and on unload ---------------------------------------------------------------------
	function F.reset()
		hub.AutoDropPalletEnabled = false
		if state.connection then
			state.connection:Disconnect()
			state.connection = nil
			state.context = nil
		else
			state.context = nil
		end
	end

	-- control callbacks (protos 586-590) -------------------------------------------------------------------------------------------------------
	function F.setEnabled(value)
		F.reset()
		hub.AutoDropPalletEnabled = value
		if value then
			state.lastFire = -math.huge
			state.accumulator = 0
			local function onHeartbeat(dt)
				state.accumulator = state.accumulator + dt
				if state.accumulator < M.TickInterval then
					return
				end
				state.accumulator = state.accumulator % M.TickInterval
				F.tick()
			end
			local callback = D.guard and D.guard(onHeartbeat) or onHeartbeat
			state.connection = D.RunService.Heartbeat:Connect(callback)
		end
	end
	function F.setTrigger(value)
		state.trigger = value
	end
	function F.setFacing(value)
		state.facing = value
	end
	function F.setRange(value)
		state.range = value
	end
	function F.setMode(value)
		hub.AutoDropPalletMode = value
	end

	library:OnUnload(F.reset)
	return F
end

return M

end

Modules.Easy360 = function()
-- Easy 360 (survivor movement helper)
--   Controls (no UI code):  toggle "Easy360" / "Easy 360", default off, tooltip: make movement turns quicker and smoother.
--
-- Rebuilt from the lifted protos 445-448 and native -8334 of the original (the setup sits in proto 225).
-- What it does: the game's SurvivorMovement module holds the tuning numbers for survivor turning. While Easy 360 is on (or while the auto dodge
-- asks for it), two of those numbers are replaced and the originals are kept so they can be put back:
--   BODY_TURN_TIME      0.25   (the game uses 0.8)
--   JITTER_MIN_CHANGES  math.huge  (the game uses 4; the jitter check can then never trigger)
--
-- D (dependencies from the host script):
--   ReplicatedStorage   service (Modules.Survivors.SurvivorMovement is looked up under it)
--   library             :Notify(text, seconds), :OnUnload(fn)
--   host                optional table; gets host.SetSpearDodgeEasy360(on) for the auto dodge (native -8334)
--   require             optional, default the global require

local M = {}

M.Tooltip = "make movement turns quicker and smoother."
M.Overrides = {
	BODY_TURN_TIME = 0.25,
	JITTER_MIN_CHANGES = math.huge,
}

function M.new(D)
	local requireFn = D.require or require
	local state = {
		enabled = false, -- the toggle (cell 12)
		dodge = false, -- asked for by the auto dodge (cell 14)
		module = nil, -- the SurvivorMovement table once found (cell 10)
		saved = nil, -- original values of the overridden keys (cell 11)
	}
	local F = { state = state }

	-- proto 445: put the original numbers back
	function F.restore()
		if state.module and state.saved then
			for key, value in pairs(state.saved) do
				state.module[key] = value
			end
			state.saved = nil
		end
	end

	-- proto 446: bring the module in line with the two flags
	function F.apply()
		if not state.enabled and not state.dodge then
			F.restore()
			return
		end
		if not state.module then
			local modules = D.ReplicatedStorage:FindFirstChild("Modules")
			local survivors = modules and modules:FindFirstChild("Survivors")
			local movement = survivors and survivors:FindFirstChild("SurvivorMovement")
			local ok, result = pcall(function() return requireFn(movement) end)
			if ok and type(result) == "table" then
				state.module = result
			end
		end
		if state.module then
			if not state.saved then
				state.saved = {}
				for key in pairs(M.Overrides) do
					state.saved[key] = state.module[key]
				end
			end
			for key, value in pairs(M.Overrides) do
				state.module[key] = value
			end
		end
	end

	-- proto 447: the toggle callback
	function F.setEnabled(value)
		state.enabled = value
		F.apply()
		if value and not state.module then
			D.library:Notify("easy 360 is unavailable in this session.", 3)
		end
	end

	-- native -8334: the auto dodge turns it on for the length of a dodge
	function F.setDodge(value)
		if state.dodge == value then
			return
		end
		state.dodge = value
		F.apply()
	end
	if D.host then
		D.host.SetSpearDodgeEasy360 = F.setDodge
	end

	-- proto 448: unload
	function F.unload()
		state.enabled = false
		state.dodge = false
		F.restore()
	end
	D.library:OnUnload(F.unload)
	return F
end

return M

end

Modules.AntiAim = function()
-- Anti-Aim (reconstruction)
--   Controls (flag - text - default), all in the "Anti-Aim" card:
--     AntiAim            toggle    "Anti-Aim"                    off    tooltip: confuse other players' aim      (+ key AntiAimKey, mode Hold, synced with the toggle)
--     RapidAAChange      toggle    "Rapid AA Mode Switch"        off    tooltip: cycle anti-aim modes rapidly
--     AntiAimMode        dropdown  Spin | Jitter | Random | Static   default Spin   tooltip: pick how your angle behaves
--     AntiAimSpeed       slider    "Speed (Spin/Jitter)"  100..5000  default 1000  rounding 0  suffix " deg/frame"  compact
--     PitchPreset        dropdown  "Pitch Preset": None | Up (90) | Down (-90) | Fake Up (45) | Fake Down (-45)   default None   tooltip: preset pitch angles
--     PitchSlider        slider    "Custom Pitch"  -90..90  default 0  suffix " deg"  tooltip: pitch angle, negative looks down  compact
--     YawSlider          slider    "Static Yaw (for Static mode)"  0..360  default 0  suffix " deg"  tooltip: yaw angle for static mode  compact
--
-- Rebuilt from the lifted protos 808-815 and 102076 (UI + callbacks) and native 3278 (the per-frame step).
-- What it does: every RenderStepped, while the toggle is on, the local HumanoidRootPart is rotated in place (position kept):
--   spin    yaw += speed (mod 360)
--   jitter  yaw += +speed or -speed (a coin flip each frame)
--   random  yaw = a random whole angle 0..360 each frame
--   static  yaw = the static yaw slider
--   the pitch is the current pitch value in every mode.
--
-- D (dependencies from the host script):
--   RunService, LocalPlayer
--   library             :Notify(text, seconds)
--   options             table of controls by flag (AntiAim, RapidAAChange, PitchSlider are read / written)
--   wrap                optional function(fn) -> fn (the host's protected-call wrapper, default identity)

local M = {}

M.Defaults = {
	enabled = false,
	conn = nil,
	mode = "spin",
	yaw = 0,
	pitch = 0,
	speed = 1000,
}

M.ModeValues = { "Spin", "Jitter", "Random", "Static" }
M.PitchPresets = { "None", "Up (90)", "Down (-90)", "Fake Up (45)", "Fake Down (-45)" }
M.PitchPresetValue = { ["None"] = 0, ["Up (90)"] = 90, ["Down (-90)"] = -90, ["Fake Up (45)"] = 45, ["Fake Down (-45)"] = -45 }
M.RapidModes = { "spin", "jitter", "random" }
M.RapidInterval = 0.5

function M.new(D)
	local RunService = D.RunService
	local LocalPlayer = D.LocalPlayer
	local wrap = D.wrap or function(fn) return fn end
	local options = D.options

	local S = {}
	for key, value in pairs(M.Defaults) do
		S[key] = value
	end
	local F = { state = S }

	-- native 3278: one frame
	function F.step()
		local toggle = options.AntiAim
		if not (toggle and toggle.Value) then
			if S.conn then
				S.conn:Disconnect()
			end
			S.conn = nil
			return
		end
		local character = LocalPlayer.Character
		if not character then
			return
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local position = root.CFrame.Position
		local mode = S.mode
		if mode == "spin" then
			S.yaw = (S.yaw + S.speed) % 360
			root.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(S.pitch), math.rad(S.yaw), 0)
		elseif mode == "jitter" then
			S.yaw = S.yaw + (math.random() > 0.5 and S.speed or -S.speed)
			root.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(S.pitch), math.rad(S.yaw), 0)
		elseif mode == "random" then
			root.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(S.pitch), math.rad(math.random(0, 360)), 0)
		elseif mode == "static" then
			root.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(S.pitch), math.rad(S.yaw), 0)
		end
	end

	F.callbacks = {}

	-- proto 809
	function F.callbacks.AntiAim(value)
		S.enabled = value
		if value then
			if S.conn then
				S.conn:Disconnect()
			end
			S.conn = RunService.RenderStepped:Connect(wrap(F.step))
			D.library:Notify("anti-aim: on (" .. S.mode .. ")", 2)
		else
			if S.conn then
				S.conn:Disconnect()
				S.conn = nil
			end
			D.library:Notify("anti-aim: off", 2)
		end
	end

	-- protos 810 + 102076: switch the mode at random every half second while the toggle stays on
	function F.callbacks.RapidAAChange(value)
		if value then
			task.spawn(function()
				while true do
					local toggle = options.RapidAAChange
					if not (toggle and toggle.Value) then
						return
					end
					S.mode = M.RapidModes[math.random(1, #M.RapidModes)]
					task.wait(M.RapidInterval)
				end
			end)
			D.library:Notify("rapid aa change: on", 2)
		else
			D.library:Notify("rapid aa change: off", 2)
		end
	end

	-- proto 811
	function F.callbacks.AntiAimMode(value)
		if value and value ~= "" then
			S.mode = string.lower(value)
			D.library:Notify("anti-aim mode: " .. value, 2)
		end
	end

	-- proto 812
	function F.callbacks.AntiAimSpeed(value)
		S.speed = value
	end

	-- proto 813: a preset sets the pitch and moves the custom pitch slider to it
	function F.callbacks.PitchPreset(value)
		local pitch = M.PitchPresetValue[value]
		if pitch == nil then
			return
		end
		S.pitch = pitch
		local slider = options.PitchSlider
		if slider then
			slider:SetValue(S.pitch)
		end
	end

	-- proto 814
	function F.callbacks.PitchSlider(value)
		S.pitch = value
	end

	-- proto 815: the yaw slider only counts in static mode
	function F.callbacks.YawSlider(value)
		if S.mode == "static" then
			S.yaw = value
		end
	end

	function F.unload()
		S.enabled = false
		if S.conn then
			S.conn:Disconnect()
			S.conn = nil
		end
	end
	return F
end

return M

end

Modules.FakeLag = function()
-- Fake Lag (rebuilt from SixSense v13, protos 797-807, 100309, 102923, 103327, 104755, 105536, 105706, 106267
-- and natives 1572, 1945, 7842, 12431, 13296).
--
-- What it does: while on, your real character is held in place and a local puppet clone walks around instead.
-- Every `Interval` seconds the real character jumps to where the puppet is, so other players see you move in
-- bursts. A neon "body reference" model shows where the real body currently is.
--
-- M.new(D) -> F
--   D.RunService, D.Players, D.LocalPlayer, D.Workspace, D.library (:Notify / :OnUnload), D.options (Options table)
--   D.toggles (Toggles table, optional), D.UserInputService (optional)
--   D.getsenv / D.getconnections (optional, default to the executor globals)
-- F.callbacks.FakeLag(on), F.callbacks.FakeLagChamsColor(color), F.callbacks.FakeLagInterval(seconds), F.unload()

local M = {}

M.Tooltip = "create a lag effect on your character."
M.IntervalTooltip = "adjust the lag effect interval."
M.ColorTitle = "body reference color"
M.DefaultColor = Color3.new(0, 1, 0)
M.DefaultTransparency = 0.3
M.IntervalMin, M.IntervalMax, M.IntervalDefault = 0.1, 3, 0.5

local BODY_PART_NAMES = {
	Head = true, Torso = true,
	["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, -- R6
	UpperTorso = true, LowerTorso = true,
	LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	RightUpperArm = true, RightLowerArm = true, RightHand = true,
	LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
	RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
}

local MAX_DRIFT = 12 -- studs the real root may be pulled away before it is put back

function M.new(D)
	local RunService = D.RunService
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local Workspace = D.Workspace
	local library = D.library
	local options = D.options
	local toggles = D.toggles
	local getsenvFn = D.getsenv or (getsenv)
	local getconnectionsFn = D.getconnections or (getconnections)

	local F = { callbacks = {} }
	local unloaded = false
	local active = false
	local interval = M.IntervalDefault
	local chamsColor, chamsTransparency = M.DefaultColor, M.DefaultTransparency
	local session = 0 -- bumped on every start so old render-step names never collide

	-- per-run state, reset by cleanup()
	local S

	local function notify(text)
		if library and not unloaded and library.Notify then
			pcall(function() library:Notify(text) end)
		end
	end

	local function setToggle(value)
		local t = toggles and toggles.FakeLag
		if t and t.Value ~= value and t.SetValue then
			pcall(function() t:SetValue(value) end)
		end
	end

	local function attr(name)
		local character = LocalPlayer.Character
		local v = character and character:GetAttribute(name)
		if v == nil then v = LocalPlayer:GetAttribute(name) end
		if v == nil and Workspace then v = Workspace:GetAttribute(name) end
		return v
	end

	-- proto 799
	local function canRun(character, root, humanoid)
		if character ~= LocalPlayer.Character then return false end
		if not (character and character.Parent) then return false end
		if not (root and root.Parent) then return false end
		if not (humanoid and humanoid.Health > 0) then return false end
		if attr("RoundScriptsActive") == false then return false end
		if attr("IsCarried") or attr("IsCarrying") or attr("IsHooked") then return false end
		if attr("Immobile") or attr("Trapped") or attr("Chained") then return false end
		return true
	end

	-- ---------------------------------------------------------------------------------------------------------------
	-- body reference (native 12431)
	-- ---------------------------------------------------------------------------------------------------------------

	local function destroyChams()
		if S and S.chamConns then
			for _, c in ipairs(S.chamConns) do pcall(function() c:Disconnect() end) end
			S.chamConns = {}
		end
		if S and S.chamModel then
			pcall(function() S.chamModel:Destroy() end)
			S.chamModel = nil
		end
		if S then S.chamEntries = {} end
	end

	local function refreshChams(character)
		if not S then return end
		if S.chamCharacter ~= character or S.chamDirty then
			destroyChams()
			S.chamModel = Instance.new("Model")
			S.chamModel.Name = "SixsenseFakeLagBodyReference"
			S.chamCharacter = character
			S.chamDirty = false
			S.chamEntries = {}

			local function addClone(source)
				local oldArchivable = source.Archivable
				source.Archivable = true
				local ok, clone = pcall(source.Clone, source)
				source.Archivable = oldArchivable
				if not ok or not clone then error("body geometry cannot be copied", 0) end
				for _, d in ipairs(clone:GetDescendants()) do
					if d:IsA("SpecialMesh") then
						d.TextureId = ""
					elseif not d:IsA("DataModelMesh") and not d:IsA("Bone") then
						d:Destroy()
					end
				end
				if clone:IsA("MeshPart") then clone.TextureID = "" end
				clone.Anchored = true
				clone.CanCollide = false
				clone.CanTouch = false
				clone.CanQuery = false
				clone.CastShadow = false
				clone.Massless = true
				clone.LocalTransparencyModifier = 0
				clone.Material = Enum.Material.Neon
				clone.MaterialVariant = ""
				clone.Reflectance = 0
				clone.Parent = S.chamModel
				S.chamEntries[#S.chamEntries + 1] = { Source = source, Clone = clone }
			end

			for _, child in ipairs(character:GetChildren()) do
				if child:IsA("BasePart") and BODY_PART_NAMES[child.Name] then
					addClone(child)
				elseif child:IsA("Accessory") then
					local handle = child:FindFirstChild("Handle")
					if handle and handle:IsA("BasePart") and handle.Transparency < 1
						and not handle:FindFirstChildOfClass("WrapLayer") then
						addClone(handle)
					end
				end
			end
			assert(#S.chamEntries > 0, "body geometry unavailable")

			local function markDirty(d)
				if d:IsA("BasePart") or d:IsA("DataModelMesh") or d:IsA("Bone") then S.chamDirty = true end
			end
			S.chamConns = {
				character.DescendantAdded:Connect(markDirty),
				character.DescendantRemoving:Connect(markDirty),
			}
			S.chamModel.Parent = Workspace
		end
		for _, e in ipairs(S.chamEntries) do
			e.Clone.CFrame = e.Source.CFrame
			e.Clone.Color, e.Clone.Transparency = chamsColor, chamsTransparency
		end
	end

	-- ---------------------------------------------------------------------------------------------------------------
	-- real-body part handling (proto 100309 / 800)
	-- ---------------------------------------------------------------------------------------------------------------

	local function hidePart(part)
		if not part:IsA("BasePart") then return end
		if not S.parts[part] then
			S.parts[part] = { Collide = part.CanCollide, Transparency = part.LocalTransparencyModifier }
		end
		part.CanCollide = false
		part.LocalTransparencyModifier = 1
	end

	local function restorePart(part)
		local saved = S.parts[part]
		if saved and part.Parent then
			part.CanCollide = saved.Collide
			part.LocalTransparencyModifier = saved.Transparency
		end
	end

	-- ---------------------------------------------------------------------------------------------------------------
	-- animation mirroring (proto 105706): the real character keeps playing its own animations; copy them on the puppet
	-- ---------------------------------------------------------------------------------------------------------------

	local function syncAnimations()
		local seen = {}
		for _, track in ipairs(S.realAnimator:GetPlayingAnimationTracks()) do
			if track.IsPlaying and track.Animation then
				seen[track] = true
				local mirror = S.tracks[track]
				if not mirror then
					mirror = S.puppetAnimator:LoadAnimation(track.Animation)
					S.tracks[track] = mirror
				end
				mirror.Priority = track.Priority
				mirror.Looped = track.Looped
				if mirror.IsPlaying then
					local delta = track.TimePosition - mirror.TimePosition
					if track.Looped and track.Length > 0 then
						delta = ((delta + track.Length * 0.5) % track.Length) - track.Length * 0.5
					end
					if math.abs(delta) > 0.12 then mirror.TimePosition = track.TimePosition end
					if mirror.Speed ~= track.Speed then mirror:AdjustSpeed(track.Speed) end
					if math.abs(mirror.WeightTarget - track.WeightCurrent) > 0.01 then
						mirror:AdjustWeight(track.WeightCurrent, 0.1)
					end
				else
					mirror:Play(0.1, track.WeightCurrent, track.Speed)
					mirror.TimePosition = track.TimePosition
				end
			end
		end
		for track, mirror in pairs(S.tracks) do
			if not seen[track] then
				mirror:Stop(0.1)
			end
		end
	end

	-- ---------------------------------------------------------------------------------------------------------------
	-- locomotion hook (proto 802 / 106267): feed the game's Animate script the puppet's movement instead of the held body
	-- ---------------------------------------------------------------------------------------------------------------

	local function hookLocomotion(character, humanoid, root)
		local animate = character:FindFirstChild("Animate")
		if not animate then return end
		if type(getsenvFn) ~= "function" or type(getconnectionsFn) ~= "function" then
			error("native locomotion callback unavailable", 0)
		end
		local ok, env = pcall(getsenvFn, animate)
		if not ok or type(env) ~= "table" then
			error("native locomotion callback unavailable", 0)
		end
		S.animateEnv = env
		S.nativeRunning = env.onRunning
		S.nativeMove = env.move
		-- disable the Animate script's own Running listeners so only the puppet drives it
		S.runningConnections = {}
		local connections = getconnectionsFn(humanoid.Running)
		for _, c in ipairs(connections) do
			if c.Function and c.Enabled ~= false then
				c:Disable()
				S.runningConnections[#S.runningConnections + 1] = c
				if not S.nativeRunning and type(c.Function) == "function" then S.nativeRunning = c.Function end
			end
		end
		assert(type(S.nativeRunning) == "function", "native locomotion callback unavailable")
		if type(S.nativeMove) == "function" then
			local nativeMove = S.nativeMove
			S.moveWrapper = function(...)
				local saved = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = S.velocity
				local results = table.pack(pcall(nativeMove, ...))
				root.AssemblyLinearVelocity = saved
				if not results[1] then error(results[2], 0) end
				return table.unpack(results, 2, results.n)
			end
			env.move = S.moveWrapper
		end
	end

	-- ---------------------------------------------------------------------------------------------------------------
	-- stop / cleanup (natives 13296, proto 801)
	-- ---------------------------------------------------------------------------------------------------------------

	local function cleanup(teleportBack)
		local s = S
		if not s then return end
		S = nil

		for _, c in ipairs(s.signals or {}) do pcall(function() c:Disconnect() end) end
		if s.renderName then
			pcall(function() RunService:UnbindFromRenderStep(s.renderName) end)
		end
		if s.animateEnv and s.moveWrapper and s.animateEnv.move == s.moveWrapper then
			s.animateEnv.move = s.nativeMove
		end
		for _, track in pairs(s.tracks or {}) do
			pcall(function() track:Stop(0) track:Destroy() end)
		end
		for _, c in ipairs(s.runningConnections or {}) do pcall(function() c:Enable() end) end
		if s.nativeRunning then pcall(s.nativeRunning, 0) end

		-- put the real character where the puppet ended up
		local root, humanoid = s.root, s.humanoid
		if humanoid and humanoid.Parent then
			if humanoid.CameraOffset ~= s.cameraOffset then humanoid.CameraOffset = s.cameraOffset end
		end
		if teleportBack and root and root.Parent and not root.Anchored and s.puppetRoot and s.puppetRoot.Parent then
			root.CFrame = s.puppetRoot.CFrame
			root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
		end
		for part in pairs(s.parts or {}) do
			if part.Parent then
				local saved = s.parts[part]
				part.CanCollide = saved.Collide
				part.LocalTransparencyModifier = saved.Transparency
			end
		end
		if humanoid and humanoid.Parent then
			humanoid.AutoRotate = s.autoRotate
			if humanoid.PlatformStand ~= s.platformStand then humanoid.PlatformStand = s.platformStand end
		end
		local camera = Workspace.CurrentCamera
		if camera and s.cameraSubject and s.cameraSubject.Parent then camera.CameraSubject = s.cameraSubject end

		S = s -- destroyChams reads S
		destroyChams()
		S = nil
		if s.puppet then pcall(function() s.puppet:Destroy() end) end
	end

	local function setActive(value)
		if value == active then return end
		active = value
		if not value then cleanup(true) end
	end

	-- ---------------------------------------------------------------------------------------------------------------
	-- start (proto 802)
	-- ---------------------------------------------------------------------------------------------------------------

	local function start()
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		assert(character and root and humanoid, "character unavailable")
		assert(canRun(character, root, humanoid), "cannot start right now")

		local playerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
		local playerModule = playerScripts and playerScripts:FindFirstChild("PlayerModule")
		assert(playerModule, "movement controls unavailable")
		local controls = require(playerModule):GetControls()
		assert(controls, "movement controls unavailable")

		local animator = humanoid:FindFirstChildOfClass("Animator")
		assert(animator, "native animator unavailable")

		session += 1
		S = {
			character = character, root = root, humanoid = humanoid, controls = controls,
			signals = {}, parts = {}, tracks = {}, velocity = Vector3.new(0, 0, 0),
			held = root.CFrame, elapsed = 0, realAnimator = animator,
			cameraSubject = Workspace.CurrentCamera and Workspace.CurrentCamera.CameraSubject,
			cameraOffset = humanoid.CameraOffset, autoRotate = humanoid.AutoRotate,
			platformStand = humanoid.PlatformStand, chamEntries = {}, chamConns = {},
			renderName = nil, lastCorrect = 0,
		}

		local oldArchivable = character.Archivable
		character.Archivable = true
		local okClone, puppet = pcall(character.Clone, character)
		character.Archivable = oldArchivable
		if not okClone or not puppet then
			S = nil
			error("character cannot be cloned", 0)
		end
		puppet.Name = "SixSenseFakeLagPuppet"
		S.puppet = puppet

		-- strip everything that is not geometry/animation
		for _, d in ipairs(puppet:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then
				d:Destroy()
			elseif d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Highlight") then
				d:Destroy()
			elseif d:IsA("Tool") then
				d:Destroy()
			end
		end
		local puppetRoot = puppet:FindFirstChild("HumanoidRootPart")
		local puppetHumanoid = puppet:FindFirstChildOfClass("Humanoid")
		if not puppetRoot then cleanup(false) error("puppet root missing", 0) end
		if not puppetHumanoid then cleanup(false) error("puppet humanoid missing", 0) end
		S.puppetRoot, S.puppetHumanoid = puppetRoot, puppetHumanoid
		for _, d in ipairs(puppet:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanTouch = false
				d.CanQuery = false
				d.LocalTransparencyModifier = 0
			end
		end
		puppetHumanoid.UseJumpPower = humanoid.UseJumpPower
		puppetHumanoid.JumpPower = humanoid.JumpPower
		puppetHumanoid.JumpHeight = humanoid.JumpHeight
		puppetHumanoid.AutoRotate = true
		puppetHumanoid.PlatformStand = false
		puppetHumanoid.WalkSpeed = math.max(humanoid.WalkSpeed, 0)
		puppetRoot.CanCollide = false
		local puppetAnimator = puppetHumanoid:FindFirstChildOfClass("Animator")
		if not puppetAnimator then
			puppetAnimator = Instance.new("Animator")
			puppetAnimator.Parent = puppetHumanoid
		end
		S.puppetAnimator = puppetAnimator
		for _, track in ipairs(puppetAnimator:GetPlayingAnimationTracks()) do track:Stop(0) end

		puppet:PivotTo(root.CFrame)
		puppet.PrimaryPart = puppetRoot
		puppet.Parent = Workspace

		-- hide the real body (it is held in place); keep it from colliding
		for _, d in ipairs(character:GetDescendants()) do hidePart(d) end
		S.signals[#S.signals + 1] = character.DescendantAdded:Connect(hidePart)
		humanoid.AutoRotate = false

		hookLocomotion(character, humanoid, root)

		-- jump requests go to the puppet (proto 104755)
		local uis = D.UserInputService
		if uis and uis.JumpRequest then
			S.signals[#S.signals + 1] = uis.JumpRequest:Connect(function()
				if S then S.puppetHumanoid.Jump = true end
			end)
		end

		S.signals[#S.signals + 1] = character.AncestryChanged:Connect(function()
			if not character:IsDescendantOf(Workspace) then F.callbacks._stop("character removed") end
		end)

		-- camera follows the puppet (native 1945)
		S.renderName = "SixSenseFakeLagCamera_" .. tostring(session)
		RunService:BindToRenderStep(S.renderName, Enum.RenderPriority.Camera.Value - 1, function()
			if not S then return end
			local camera = Workspace.CurrentCamera
			if camera and camera.CameraSubject ~= S.puppetHumanoid then camera.CameraSubject = S.puppetHumanoid end
			if S.humanoid.Parent and S.humanoid.CameraOffset ~= S.cameraOffset then S.humanoid.CameraOffset = S.cameraOffset end
			local ok, err = pcall(refreshChams, S.character)
			if not ok and not S.chamError then
				S.chamError = true
				notify("fake lag body reference unavailable: " .. tostring(err))
			end
		end)

		-- main step (natives 1572 / 7842)
		S.signals[#S.signals + 1] = RunService.PreSimulation:Connect(function(dt)
			local s = S
			if not s then return end
			if unloaded or not canRun(s.character, s.root, s.humanoid) or not (s.puppetRoot and s.puppetRoot.Parent)
				or s.puppetHumanoid.Health <= 0 or s.root.Anchored then
				F.callbacks._stop(nil)
				return
			end
			if (s.root.Position - s.held.Position).Magnitude > MAX_DRIFT and os.clock() - s.lastCorrect > 2 then
				s.lastCorrect = os.clock()
				notify("fake lag: position corrected")
			end

			s.puppetHumanoid.WalkSpeed = math.max(s.humanoid.WalkSpeed, 0)
			s.puppetHumanoid:Move(s.controls:GetMoveVector(), true)
			s.velocity = s.puppetRoot.AssemblyLinearVelocity
			if s.nativeRunning then
				local flat = Vector3.new(s.velocity.X, 0, s.velocity.Z).Magnitude
				pcall(s.nativeRunning, flat)
			end
			pcall(syncAnimations)

			for _, d in ipairs(s.puppet:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CanTouch = false
					d.CanQuery = false
				end
			end

			s.elapsed += dt
			if s.elapsed >= interval then
				s.elapsed = 0
				s.held = s.puppetRoot.CFrame
			end
			s.root.CFrame = s.held
			s.root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			s.root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
		end)
	end

	-- ---------------------------------------------------------------------------------------------------------------
	-- callbacks
	-- ---------------------------------------------------------------------------------------------------------------

	-- error / state-change stop (proto 103327, 806)
	function F.callbacks._stop(reason)
		setActive(false)
		setToggle(false)
		if reason and not unloaded then notify("fake lag stopped: " .. tostring(reason)) end
	end

	function F.callbacks.FakeLag(value)
		if unloaded then return end
		if value then
			setActive(true)
			local ok, err = pcall(start)
			if not ok then
				setActive(false)
				if S then cleanup(false) end
				notify("fake lag unavailable: " .. tostring(err))
				task.defer(function()
					if not unloaded then setToggle(false) end
				end)
			end
		else
			setActive(false)
		end
	end

	function F.callbacks.FakeLagChamsColor(color)
		if typeof(color) == "Color3" then chamsColor = color end
		local picker = options and options.FakeLagChamsColor
		if picker and picker.Transparency ~= nil then chamsTransparency = picker.Transparency end
	end

	function F.callbacks.FakeLagInterval(value)
		interval = math.clamp(tonumber(value) or M.IntervalDefault, M.IntervalMin, M.IntervalMax)
	end

	-- character respawn / removal (proto 806)
	local removing = LocalPlayer.CharacterRemoving:Connect(function()
		setActive(false)
		setToggle(false)
	end)

	function F.unload()
		if unloaded then return end
		setActive(false)
		unloaded = true
		pcall(function() removing:Disconnect() end)
	end

	if library and library.OnUnload then library:OnUnload(function() F.unload() end) end
	return F
end

return M

end

Modules.InvisibilityGhost = function()
-- Invisibility local ghost (readable rebuild of the recorded ghost helpers)
--
-- Plain Luau rewritten from the lifted guest protos 406 (ghost builder), 101285 (real <-> copy pairing), 106001 (hide the real character),
-- 106432 (keep the copy pinned) and 107430 (per-frame sync). All of them were seen running in the capture the lifted file came from.
-- They are compared against the originals in tests/test34.luau.
--
-- NOTE on 416 / 417: the lifted file builds them next to the First Person feature's own table of hidden parts (not next to Invisibility),
-- so they are First Person helpers. They are included below only because they are the same transparency step; using them for the
-- Invisibility teardown is an INFERENCE, not something that was recorded.
--
-- WHAT THIS DOES
--   createGhost(session) clones your character into a client-only copy, hides the real character from your own view, and keeps the copy
--   posed at the session's lift height every frame (PreSimulation keeps it pinned, RenderStepped repositions it). The copy gets a
--   Highlight ("SixSense_Final_FX", colours from the fill / outline colour pickers) and a small pulsing icon over its head.
--   Parts of the copy near the camera are made fully transparent so the copy never blocks the view.
--
-- WHAT IS NOT HERE
--   Who builds `session` (Character, Root, Humanoid, Connections, Before, Applied, BeforeSize, AppliedSize) and when createGhost /
--   restoreVisuals are called belongs to protos 407 / 412, whose "turn on" path was never recorded (see NOTES_INVISIBILITY_GHOST.md).
--   The shape of `session` below is what the recorded code reads and writes; how the numbers are produced is NOT known.
--   Guess (unconfirmed): Before / Applied look like the hip height before and after the helper sets it (the state object uses -2), and
--   BeforeSize / AppliedSize like the root part's size before and after, so the copy is lifted by the amount the real character sinks.
--
-- D (dependencies):
--   RunService     { PreSimulation, RenderStepped } signals
--   flags          table with InvisFillColor / InvisOutlineColor colour-picker objects ({ Value = Color3, Transparency = number }), read every frame
--   getSession()   returns the session that is currently active (the original compares its shared cell with the session the ghost was made for)
--   workspace      optional, defaults to the global

local M = {}

M.GhostName = "SixSenseInvisLocalVisual"
M.HighlightName = "SixSense_Final_FX"
M.IndicatorName = "SixSense_InvisIndicator"
M.IndicatorImage = "rbxthumb://type=Asset&id=90360040995764&w=150&h=150"
M.HumanoidName = "VisualOnlyHumanoid"
M.HiddenTransparency = 1
M.GhostTransparency = 0.5
M.HeadHideDistance = 4       -- camera within this many studs of the ghost head: head / hat / accessory parts are hidden
M.BodyHideDistance = 2.5     -- other (non arm / hand / weapon) ghost parts closer than this to the camera are hidden
M.IndicatorPulse = 0.35

-- classes removed from the copy (checked in this order after BasePart)
M.StripClasses = { "LuaSourceContainer", "JointInstance", "Constraint", "Sound", "BillboardGui", "Highlight", "ParticleEmitter", "Trail", "Beam" }

-- 417 (First Person helper, see the note at the top): hide one part and remember it
function M.hidePart(localTransparency, part)
	part.LocalTransparencyModifier = M.HiddenTransparency
	localTransparency[part] = true
end

-- 416 (First Person helper, see the note at the top): give every remembered part its normal look back
function M.restoreVisuals(localTransparency)
	for part in pairs(localTransparency) do
		if part.Parent then
			part.LocalTransparencyModifier = 0
		end
	end
	table.clear(localTransparency)
end

function M.new(D)
	local RunService = D.RunService
	local flags = D.flags
	local getSession = D.getSession
	local world = D.workspace or workspace

	local Ghost = {}

	-- 101285: pair every BasePart of the real character with its copy (children matched by ClassName:Name, in order)
	local function pairUp(pairs_, real, copy)
		if real:IsA("BasePart") then
			pairs_[#pairs_ + 1] = { Real = real, Copy = copy }
		end
		local buckets = {}
		for _, child in ipairs(copy:GetChildren()) do
			local key = child.ClassName .. ":" .. child.Name
			if not buckets[key] then
				buckets[key] = {}
			end
			table.insert(buckets[key], child)
		end
		for _, child in ipairs(real:GetChildren()) do
			local bucket = buckets[child.ClassName .. ":" .. child.Name]
			if bucket and #bucket > 0 then
				pairUp(pairs_, child, table.remove(bucket, 1))
			end
		end
	end

	-- 106001: hide the real character from the local camera (the original runs this on every descendant, and on new ones)
	local function hideOriginal(session, inst)
		if inst:IsA("BasePart") then
			if session.LocalTransparency[inst] == nil then
				session.LocalTransparency[inst] = inst.LocalTransparencyModifier
			end
			inst.LocalTransparencyModifier = M.HiddenTransparency
		end
	end

	-- 406
	function Ghost.create(session)
		local character = session.Character
		local root = session.Root
		local humanoid = session.Humanoid

		local oldArchivable = character.Archivable
		character.Archivable = true
		local ok, clone = pcall(character.Clone, character)
		character.Archivable = oldArchivable
		if not ok or not clone then
			error("cannot clone local visualizer")
		end
		session.Visual = clone
		clone.Name = M.GhostName

		local cloneHumanoid = clone:FindFirstChildOfClass("Humanoid")
		if cloneHumanoid then
			cloneHumanoid:Destroy()
		end

		local pairList = {}
		pairUp(pairList, character, clone)

		for _, inst in ipairs(clone:GetDescendants()) do
			if inst:IsA("BasePart") then
				inst.Anchored = true
				inst.Massless = true
				inst.CanCollide = false
				inst.CanTouch = false
				inst.CanQuery = false
				inst.LocalTransparencyModifier = M.GhostTransparency
			else
				for _, class in ipairs(M.StripClasses) do
					if inst:IsA(class) then
						inst:Destroy()
						break
					end
				end
			end
		end

		local visualHumanoid = Instance.new("Humanoid")
		visualHumanoid.Name = M.HumanoidName
		visualHumanoid.RequiresNeck = false
		visualHumanoid.BreakJointsOnDeath = false
		visualHumanoid.EvaluateStateMachine = false
		visualHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		visualHumanoid.Parent = clone

		session.LocalTransparency = {}
		for _, inst in ipairs(character:GetDescendants()) do
			hideOriginal(session, inst)
		end
		session.Connections[#session.Connections + 1] = character.DescendantAdded:Connect(function(inst)
			hideOriginal(session, inst)
		end)

		local highlight = Instance.new("Highlight")
		highlight.Name = M.HighlightName
		highlight.Adornee = clone
		highlight.FillColor = Color3.new(0, 0.6666666865348816, 1)
		highlight.FillTransparency = 0.5
		highlight.OutlineColor = Color3.new(1, 1, 1)
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Parent = clone

		local head = clone:FindFirstChild("Head")
		local icon
		if head then
			local billboard = Instance.new("BillboardGui")
			billboard.Name = M.IndicatorName
			billboard.Adornee = head
			billboard.Size = UDim2.new(0, 24, 0, 24)
			billboard.StudsOffset = Vector3.new(0, 2.5, 0)
			billboard.AlwaysOnTop = true
			billboard.Parent = head
			icon = Instance.new("ImageLabel")
			icon.Name = "Icon"
			icon.Size = UDim2.new(1, 0, 1, 0)
			icon.BackgroundTransparency = 1
			icon.Image = M.IndicatorImage
			icon.ScaleType = Enum.ScaleType.Fit
			icon.Parent = billboard
		end

		local lift = (session.Before - session.Applied) + (session.BeforeSize.Y - session.AppliedSize.Y) * 0.5
		session.VisualLift = lift

		-- 107430: per-frame sync of the copy onto the real parts
		local function sync()
			if getSession() ~= session then
				return
			end
			if not root.Parent then
				return
			end
			local offset = Vector3.new(0, (root.Position.Y + lift) - root.Position.Y, 0)
			local camera = world.CurrentCamera
			local near = head
			if near then
				near = head.Position
			end
			if camera then
				if near then
					near = (camera.CFrame.Position - near).Magnitude < M.HeadHideDistance
				end
			else
				near = camera
			end

			for _, pair in ipairs(pairList) do
				local real, copy = pair.Real, pair.Copy
				if real.Parent and copy.Parent then
					copy.Anchored = true
					copy.CanCollide = false
					copy.CanTouch = false
					copy.CanQuery = false
					copy.CFrame = real.CFrame + offset
					if real == root then
						copy.Size = session.BeforeSize or real.Size
					else
						copy.Size = real.Size
					end

					local name = real.Name:lower()
					local headLike = real.Name == "Head"
					if not headLike then
						headLike = real.Parent:IsA("Accessory")
						if not headLike then
							headLike = real.Parent:IsA("Hat")
						end
					end
					local matched = name:find("arm", 1, true) or name:find("hand", 1, true) or name:find("weapon", 1, true)
					local close
					if camera then
						if not matched then
							close = (camera.CFrame.Position - copy.Position).Magnitude < M.BodyHideDistance
						else
							close = false
						end
					else
						close = camera
					end
					local hidden
					if near then
						if headLike then
							hidden = true
						else
							hidden = close
						end
					else
						hidden = close
					end
					copy.LocalTransparencyModifier = hidden and M.HiddenTransparency or M.GhostTransparency
				end
			end

			for part in pairs(session.LocalTransparency) do
				if part:IsDescendantOf(character) then
					part.LocalTransparencyModifier = M.HiddenTransparency
				end
			end

			local fill = flags.InvisFillColor
			local outline = flags.InvisOutlineColor
			if fill then
				highlight.FillColor = fill.Value
				highlight.FillTransparency = fill.Transparency
			end
			if outline then
				highlight.OutlineColor = outline.Value
				highlight.OutlineTransparency = outline.Transparency
			end
			highlight.Enabled = not near
			if icon then
				icon.ImageTransparency = M.IndicatorPulse * (1 - math.cos(os.clock() * math.pi))
			end
		end

		-- 106432: keep the copy parts pinned between frames
		local function pin()
			for _, pair in ipairs(pairList) do
				local copy = pair.Copy
				if copy.Parent then
					copy.Anchored = true
					copy.CanCollide = false
					copy.CanTouch = false
					copy.CanQuery = false
				end
			end
		end

		sync()
		session.Connections[#session.Connections + 1] = RunService.PreSimulation:Connect(pin)
		clone.Parent = world
		sync()
		session.Connections[#session.Connections + 1] = RunService.RenderStepped:Connect(sync)
		return clone
	end

	Ghost.hidePart = M.hidePart
	Ghost.restoreVisuals = M.restoreVisuals
	return Ghost
end

return M

end

Modules.InvisibilityPartial = function()
-- Invisibility (PARTIAL reconstruction): "Invisibility" / auto underground-invisibility helper
--   toggle "Invisibility" (default off, Premium = true as data, tooltip: automatically hide while idle; moving or interacting makes you visible.)
--   colour pickers "visual fill color" / "visual outline color", key picker "Invisibility"
--
-- Plain Luau rewritten from the lifted guest protos 222, 399-405, 408-411, 413-415, 100843, 106395 and the native namecall hook (16199).
--
-- WHAT IS HERE (every piece below was seen running in the capture and is compared against the original in tests/test22.luau):
--   * the state object { Enabled, Active, Destroyed, HipHeight = -2, SetEnabled, Destroy } and the clean-up of an older copy of itself
--   * SetEnabled: blocked check, camera lock, idle check, the "waiting until stationary" message
--   * idle check: standing still (no move input, speeds under 0.25 / 1) and no interaction / action / repair state
--   * character check (alive, parented, has root, not hooked / carried / ragdolled, not blocked by the host)
--   * the fake "look" packet: five fixed lying-down joint poses + the camera look vector, and the 0.05 s sender with its failure handling
--   * the __namecall hook that rewrites the game's own UpdateCharacterLook packets while the helper is active
--   * the camera anchor (locks the camera on a small invisible part, follows the character, hands the camera back)
--   * CharacterRemoving clean-up, destroy, the toggle / unload callbacks and the notifications that exist
--
-- WHAT IS NOT HERE (never recorded in the capture the lifted file came from; marked "Unobserved" there):
--   * the "turn on" path of setActive (proto 407): moving into the hidden state, creating the session, the local ghost
--   * the real "turn off" path with a session (restoring the character), and the per-frame PreSimulation loop (proto 412)
--   * the ghost clone builder (proto 406, 101285, 106001, 106432, 107430), which belongs to the same missing activation path
--   The module therefore takes them as D.core.setActive(on) and D.core.step(). The defaults fail loudly (setActive(true)) or do nothing (step),
--   so the helper cannot be switched on by itself until those are recovered.
--
-- The host's licence state is not part of this file: D.canEnable() is the original's captured gate (proto 409 reads it before enabling).
-- It is required and is never defaulted here.
--
-- D (dependencies, supplied by the host script):
--   LocalPlayer, RunService, ReplicatedStorage, game (for hookmetamethod), workspace (default global)
--   library            :OnUnload(fn), :Notify(text, seconds)
--   isBlocked(player)  host predicate (true while the host considers the player unable to use it)
--   canEnable()        host gate (see above), required
--   flags              table that receives UndergroundInvisEnabled (default: the executor's global table)
--   genv               table used to find / store the running copy (default getgenv() or _G)
--   executor           { getnamecallmethod, setnamecallmethod, hookmetamethod, newcclosure } (default: the globals)
--   core               { setActive = function(on), step = function() } (optional, see above)

local M = {}

M.Defaults = {
	UndergroundInvisToggle = false,      -- toggle "Invisibility" (Premium = true, tooltip: automatically hide while idle; moving or interacting makes you visible.)
	UndergroundInvisKey = "None",        -- key picker, Mode Toggle, SyncToggleState, Text "Invisibility"
	InvisFillColor = { 0, 0.6666666865348816, 1, Transparency = 0.5 },   -- colour picker "visual fill color"
	InvisOutlineColor = { 1, 1, 1, Transparency = 0 },                   -- colour picker "visual outline color"
}

M.Premium = true -- data only: the toggle is declared Premium = true by the original
M.PremiumTooltip = "premium only \226\128\148 upgrade to use this feature."
M.ToggleTooltip = "automatically hide while idle; moving or interacting makes you visible."

M.HipHeight = -2
M.LookInterval = 0.05
M.CameraBindName = "SixSenseHubInvisCamera"
M.CameraTargetName = "SixSenseInvisCameraTarget"
M.RemoteName = "UpdateCharacterLook"
M.IdleMoveInput = 0.05
M.IdleHorizontalSpeed = 0.25
M.IdleVerticalSpeed = 1
M.CameraReleaseSpeed = 1
M.InteractionAttributes = {
	"isRepairing", "isHealing", "isUnhooking", "isExiting", "isVaulting", "isSliding", "isDroppingPallet", "interactYield",
}
M.WaitingMessage = "Auto Invis ON. Waiting until stationary and not interacting."
M.OffMessage = "Auto Invis OFF. Normal state restored."
M.ExecutorMessage = "executor hooks unavailable"

-- the five joint C0 values sent while hidden: Neck, RootJoint, Right Hip, Left Hip, Right Shoulder (lying-down pose)
local function lyingPose()
	return {
		CFrame.new(0, 1, 0, 4.371138828673793e-08, 1, 0, 0, 0, 1, 1, -4.371138828673793e-08, 0),
		CFrame.new(0, -1, 0, -1, 0, 0, 0, 1, -4.371138828673793e-08, 0, -4.371138828673793e-08, -1),
		CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
		CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
		CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	}
end

function M.new(D)
	assert(type(D.canEnable) == "function", "Invisibility needs the host's canEnable() gate (it is not defaulted)")
	local LocalPlayer = D.LocalPlayer
	local RunService = D.RunService
	local library = D.library
	local isBlocked = D.isBlocked
	local world = D.workspace or workspace
	local genv = D.genv or (getgenv and getgenv()) or _G
	local flags = D.flags or genv
	local ex = D.executor or {
		getnamecallmethod = getnamecallmethod,
		setnamecallmethod = setnamecallmethod,
		hookmetamethod = hookmetamethod,
		newcclosure = newcclosure,
	}

	-- clean-up of a copy that is already running ---------------------------------------------------------------------------------------
	local old = genv.SixSenseInvisibleTest
	if old then
		old:Destroy()
	end
	local trial = genv.SixSenseInvisTrial
	if trial then
		trial:Destroy()
	end

	local state = { Enabled = false, Active = false, Destroyed = false, HipHeight = M.HipHeight }
	local connections = {}

	assert(
		type(ex.getnamecallmethod) == "function"
			and type(ex.setnamecallmethod) == "function"
			and type(ex.hookmetamethod) == "function"
			and type(ex.newcclosure) == "function",
		M.ExecutorMessage
	)

	local remote = D.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Game"):WaitForChild(M.RemoteName)

	-- shared cells of the original ---------------------------------------------------------------------------------------------------------
	local S = {
		session = nil,       -- c15: the active session { Root, Character, Normal, Elapsed, ... } (created by the unrecovered activation)
		cameraState = nil,   -- c16: { Anchor, Subject, FocusHeight } while the camera is locked
		sending = false,     -- c22: true while this module sends its own look packet
		lastCharacter = nil, -- c21: character of the last look packet the game sent
		lastArgs = nil,      -- c20: that packet
		original = nil,      -- c8: the unhooked __namecall
	}
	local F = { state = state, S = S }

	local poses = lyingPose()

	-- notification (proto 404): only failures and stops are shown ---------------------------------------------------------------------------------
	function F.notify(text)
		if text:find("failed", 1, true) then
			library:Notify(text, 3)
			return
		end
		if text:find("stopped", 1, true) then
			library:Notify(text, 3)
		end
	end

	-- pcall guard around the sender (protos 401, 106395) ----------------------------------------------------------------------------------------
	function F.sendGuarded(args)
		S.sending = true
		local ok, err = pcall(function()
			remote:FireServer(table.unpack(args, 1, args.n))
		end)
		S.sending = false
		return ok, err
	end

	-- the fake packet: the game's own arguments with the five joints replaced (proto 402) ---------------------------------------------------------------
	function F.fakeLook(args)
		local copy = table.clone(args)
		for i = 1, 5 do
			copy[i] = poses[i]
		end
		return copy
	end

	-- the packet the hidden state starts from (proto 403) -------------------------------------------------------------------------------------------
	function F.buildLookArgs(character, root)
		if S.lastCharacter == character then
			if S.lastArgs then
				return table.clone(S.lastArgs)
			end
		end
		local torso = character:FindFirstChild("Torso")
		if torso then
			local joints = {
				torso:FindFirstChild("Neck"),
				root:FindFirstChild("RootJoint"),
				torso:FindFirstChild("Right Hip"),
				torso:FindFirstChild("Left Hip"),
				torso:FindFirstChild("Right Shoulder"),
			}
			local args = { n = 8 }
			for i = 1, 5 do
				if not joints[i] then
					return nil -- any missing joint: no packet can be built
				end
				args[i] = joints[i].C0
			end
			local camera = world.CurrentCamera
			if camera then
				args[6] = camera.CFrame.LookVector
			else
				args[6] = root.CFrame.LookVector
			end
			args[8] = false
			return args
		end
		return nil
	end

	-- character check (proto 405) ------------------------------------------------------------------------------------------------------------------------
	function F.getCharacter()
		local character = LocalPlayer.Character
		if not character then
			return nil
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not character.Parent then
			return nil
		end
		if not humanoid then
			return nil
		end
		if humanoid.Health <= 0 then
			return nil
		end
		if not root then
			return nil
		end
		if not isBlocked then
			return nil
		end
		if isBlocked(LocalPlayer) then
			return nil
		end
		if character:GetAttribute("IsHooked") then
			return nil
		end
		if character:GetAttribute("IsCarried") then
			return nil
		end
		if character:GetAttribute("Ragdolled") then
			return nil
		end
		return character, humanoid, root
	end

	-- idle check (proto 408) -------------------------------------------------------------------------------------------------------------------------------------
	function F.isIdle()
		local character, humanoid, root = F.getCharacter()
		if not character then
			return false
		end
		if root.Anchored then
			return false
		end
		if character:GetAttribute("overridelookscript") then
			return false
		end
		if root:HasTag("doing action") then
			return false
		end
		local action = character:GetAttribute("ActionState")
		if type(action) == "string" then
			if action ~= "" then
				return false
			end
		end
		local repairing = character:GetAttribute("repairing")
		if repairing == true then
			return false
		end
		if type(repairing) == "number" then
			if 0 < repairing then
				return false
			end
		end
		local interactable = character:FindFirstChild("CheckInterractable")
		if interactable then
			for _, name in ipairs(M.InteractionAttributes) do
				if interactable:GetAttribute(name) then
					return false
				end
			end
		end
		local velocity = root.AssemblyLinearVelocity
		if not (M.IdleMoveInput < humanoid.MoveDirection.Magnitude) then
			if state.Active then
				return true
			end
			local horizontal = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			if not (M.IdleHorizontalSpeed < horizontal) then
				if not (M.IdleVerticalSpeed < math.abs(velocity.Y)) then
					return true
				end
			end
		end
		return false
	end

	-- camera: hand it back (proto 399) ------------------------------------------------------------------------------------------------------------------------------
	function F.restoreCamera()
		local camState = S.cameraState
		if not camState then
			return
		end
		S.cameraState = nil
		RunService:UnbindFromRenderStep(M.CameraBindName)
		local camera = world.CurrentCamera
		if camera then
			if camera.CameraSubject == camState.Anchor then
				local cframe, focus = camera.CFrame, camera.Focus
				local subject = camState.Subject
				if not subject then
					local character = LocalPlayer.Character
					if character then
						subject = character:FindFirstChildOfClass("Humanoid")
					end
				end
				camera.CameraSubject = subject
				camera.CFrame = cframe
				camera.Focus = focus
			end
		end
		camState.Anchor:Destroy()
	end

	-- camera: follow the character through a small invisible part (protos 400, 100843) ------------------------------------------------------------------
	local function cameraStep(camState)
		return function(dt)
			if S.cameraState ~= camState then
				return
			end
			local character = LocalPlayer.Character
			local root, humanoid
			if character then
				root = character:FindFirstChild("HumanoidRootPart")
				humanoid = character:FindFirstChildOfClass("Humanoid")
			end
			if not root or not humanoid then
				F.restoreCamera()
				return
			end
			local session = S.session
			local lift = session and session.VisualLift or 0
			local target = root.Position + Vector3.new(0, camState.FocusHeight + lift, 0) + humanoid.CameraOffset
			camState.Anchor.CFrame = CFrame.new(target)
			if state.Enabled then
				return
			end
			if math.abs(root.AssemblyLinearVelocity.Y) >= M.CameraReleaseSpeed then
				return
			end
			if (camState.Anchor.Position - target).Magnitude < 0.03 then
				F.restoreCamera()
			end
		end
	end

	function F.lockCamera()
		if S.cameraState then
			return
		end
		local camera = world.CurrentCamera
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not camera then
			return
		end
		if not root then
			return
		end
		local subject = camera.CameraSubject
		if not subject then
			return
		end
		local anchor = Instance.new("Part")
		anchor.Name = M.CameraTargetName
		anchor.Size = Vector3.new(1, 1, 1) * 0.1
		anchor.Transparency = 1
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanTouch = false
		anchor.CanQuery = false
		anchor.CFrame = CFrame.new(camera.Focus.Position)
		anchor.Parent = world
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local cameraOffset = humanoid and humanoid.CameraOffset or Vector3.new(0, 0, 0)
		local camState = { Anchor = anchor }
		camState.Subject = camera.CameraSubject
		camState.FocusHeight = camera.Focus.Position.Y - root.Position.Y - cameraOffset.Y
		S.cameraState = camState
		camera.CameraSubject = anchor
		RunService:BindToRenderStep(M.CameraBindName, Enum.RenderPriority.Camera.Value - 1, cameraStep(camState))
	end

	-- the activation core (NOT recovered, see the header) ---------------------------------------------------------------------------------------------------------
	local core = D.core or {}
	function F.setActive(on)
		if core.setActive then
			return core.setActive(on, F)
		end
		if on then
			error("Invisibility: the activation path (proto 407, on) was not recovered; supply D.core.setActive")
		end
		-- the only recorded "off" path: no session existed
		if state.Destroyed then
			return false
		end
		state.Active = false
		S.session = nil
		if not state.Enabled then
			F.notify(M.OffMessage)
		end
		return true
	end

	-- state:SetEnabled (proto 409) -------------------------------------------------------------------------------------------------------------------------------------
	function state.SetEnabled(self, value)
		if self.Destroyed then
			return false
		end
		if value then
			if not D.canEnable() then
				return false
			end
		end
		self.Enabled = value == true
		flags.UndergroundInvisEnabled = self.Enabled
		if self.Enabled then
			if isBlocked(LocalPlayer) then
				if self.Active then
					F.setActive(false)
				end
				F.restoreCamera()
				return true
			end
			F.lockCamera()
			if self.Enabled then
				if F.isIdle() then
					local result = F.setActive(true)
					if result then
						return result
					end
					self.Enabled = false
					flags.UndergroundInvisEnabled = false
					return result
				end
				F.notify(M.WaitingMessage)
				return true
			end
			return F.setActive(false)
		end
		return F.setActive(false)
	end

	-- state:Destroy (proto 410) ------------------------------------------------------------------------------------------------------------------------------------------
	function state.Destroy(self)
		if self.Destroyed then
			return
		end
		self:SetEnabled(false)
		F.restoreCamera()
		self.Destroyed = true
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	-- CharacterRemoving (proto 411) -----------------------------------------------------------------------------------------------------------------------------------------
	function F.onCharacterRemoving()
		F.setActive(false)
		F.restoreCamera()
		S.lastCharacter = nil
		S.lastArgs = nil
	end

	-- the look sender, every Heartbeat (proto 413) --------------------------------------------------------------------------------------------------------------------------
	function F.onHeartbeat(dt)
		local session = S.session
		if session then
			session.Elapsed = session.Elapsed + dt
			if not (session.Elapsed < M.LookInterval) then
				session.Elapsed = 0
				local args = F.fakeLook(session.Normal)
				local camera = world.CurrentCamera
				if camera then
					args[6] = camera.CFrame.LookVector
				end
				local ok, err = F.sendGuarded(args)
				if ok then
					return
				end
				state:SetEnabled(false)
				F.notify("Look send failed: " .. tostring(err))
			end
		end
	end

	-- every PreSimulation frame (proto 412): only the "not enabled" return was recorded ---------------------------------------------------------------------------------------
	function F.onPreSimulation()
		if not state.Enabled then
			return
		end
		if core.step then
			core.step(F)
		end
	end

	-- the __namecall hook (native 16199) ---------------------------------------------------------------------------------------------------------------------------------------
	local function hook(self, ...)
		local method = ex.getnamecallmethod()
		if method == "Create" then
			if state.Active then
				if S.session then
					local target = ...
					if target == S.session.Root then
						F.setActive(false)
						ex.setnamecallmethod(method)
					end
				end
			end
		end
		if self ~= remote then
			return S.original(self, ...)
		elseif method ~= "FireServer" then
			return S.original(self, ...)
		elseif S.sending then
			return S.original(self, ...)
		elseif state.Destroyed then
			return S.original(self, ...)
		end
		local args = table.pack(...)
		if typeof(args[2]) == "CFrame" then
			S.lastCharacter, S.lastArgs = LocalPlayer.Character, table.clone(args)
			if state.Active then
				if S.session then
					if S.session.Character == LocalPlayer.Character then
						S.session.Normal = table.clone(args)
						args = F.fakeLook(args)
					end
				end
			end
		end
		ex.setnamecallmethod(method)
		return S.original(self, table.unpack(args, 1, args.n))
	end
	F.hook = hook

	-- start-up -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
	function F.install()
		local closure = ex.newcclosure(hook)
		S.original = ex.hookmetamethod(D.game or game, "__namecall", closure)
		F.hookClosure = closure
		connections[#connections + 1] = LocalPlayer.CharacterRemoving:Connect(F.onCharacterRemoving)
		connections[#connections + 1] = RunService.PreSimulation:Connect(F.onPreSimulation)
		connections[#connections + 1] = RunService.Heartbeat:Connect(F.onHeartbeat)
	end

	-- controls: toggle callback (414) and unload (415) ---------------------------------------------------------------------------------------------------------------------------------
	function F.setEnabled(value)
		state:SetEnabled(value)
	end

	function F.registerControls(group)
		local toggle = group:AddToggle("UndergroundInvisToggle", {
			Text = "Invisibility",
			Default = M.Defaults.UndergroundInvisToggle,
			Premium = M.Premium,
			PremiumTooltip = M.PremiumTooltip,
			Tooltip = M.ToggleTooltip,
			Callback = F.setEnabled,
		})
		toggle:AddColorPicker("InvisFillColor", {
			Default = Color3.new(0, 0.6666666865348816, 1),
			Title = "visual fill color",
			Transparency = 0.5,
		})
		toggle:AddColorPicker("InvisOutlineColor", {
			Default = Color3.new(1, 1, 1),
			Title = "visual outline color",
			Transparency = 0,
		})
		toggle:AddKeyPicker("UndergroundInvisKey", {
			Default = M.Defaults.UndergroundInvisKey,
			SyncToggleState = true,
			Mode = "Toggle",
			Text = "Invisibility",
		})
		return toggle
	end

	function F.unload()
		state:Destroy()
	end

	F.install()
	genv.SixSenseInvisibleTest = state
	library:OnUnload(F.unload)
	return F
end

return M

end

Modules.FlashlightSuite = function()
-- SixSense flashlight tools, rebuilt as plain Luau: Flashlight Aimbot + Killer Blind Indicator in one file.
-- (rebuilt from SixSense v13 by reading the lifted original; the validator / premium gate was not touched, and neither
-- feature is premium-flagged in the original.)
--
-- usage
--   local Suite = loadstring(readfile("FlashlightSuite.luau"))()      -- or paste the file
--   local tools = Suite.start()                                     -- builds its own settings from the Roblox services
--   tools.aimbot.setEnabled(true)                                   -- camera + flashlight arm aimed at the killer nearest your view
--   tools.blind.setEnabled(true)                                    -- icon above blinded killers
--   tools.blind.setColor(Color3.new(1, 1, 1)); tools.blind.setMaxDistance(1000)
--   tools.stop()                                                    -- turn both off and clean up
--
--   Suite.new(D) takes the same dependency table the loader passes instead:
--     D.Players, D.LocalPlayer, D.RunService, D.UserInputService, D.ReplicatedStorage, D.isKiller(player), D.getRole(),
--     D.library (optional, .Unloaded / .Toggled), D.gui / D.isStunShown (optional, for the blind indicator)
--
-- not tested in a real game; checked only against mock worlds (see the loader zip: t_flash.luau, t_blind.luau).

local Suite = {}

local BlindModule = (function()
-- Killer Blind Indicator (rebuilt from SixSense v13, guest proto 670 control + native factory 11476 / binding -8877)
--
-- Shows a small icon above a killer's on-screen box while that killer is blinded (for example by a flashlight).
--
-- What the original does, every RenderStepped while the toggle is on:
--   for every other player that passes the killer check, has a Head part and a living Humanoid, and whose Head has a
--   numeric "Blindness" attribute above 0, and who is within the range slider (default 1000 studs):
--     take the character's on-screen box; if it is on screen, put a 20x20 ImageLabel (icon tinted with the picker
--     colour) horizontally centred on the box, 26 px above its top (50 px if a stun icon is also showing).
--   labels of players that no longer qualify are destroyed.
--   the labels live in a ScreenGui called "SixSenseBlindOverlay" (DisplayOrder 999998, IgnoreGuiInset) in CoreGui.
--
-- Not confirmed: the original's own screen-box helper was not read (it is passed in from outside the function).
-- This rebuild projects the character's bounding box to the screen instead, so the exact icon position can differ by a few pixels.
--
-- M.new(D) -> F
--   D.Players, D.LocalPlayer, D.RunService, D.isKiller(player)
--   D.gui (optional parent), D.isStunShown(player) (optional, moves the icon up when a stun icon is showing)
-- F.setEnabled(bool), F.setColor(Color3), F.setMaxDistance(number), F.unload()

local M = {}

M.Image = "rbxthumb://type=Asset&id=90360040995764&w=150&h=150"
M.IconSize = 20
M.OffsetNormal = 26
M.OffsetWithStun = 50
M.DefaultMaxDistance = 1000
M.DefaultColor = Color3.new(1, 1, 1)
M.GuiName = "SixSenseBlindOverlay"
M.DisplayOrder = 999998

function M.new(D)
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local RunService = D.RunService
	local isKiller = D.isKiller

	local F = {}
	local enabled = false
	local color = M.DefaultColor
	local maxDistance = M.DefaultMaxDistance
	local labels = {} -- [Player] = ImageLabel
	local gui
	local conn

	local function guiParent()
		if D.gui then return D.gui end
		if typeof(gethui) == "function" then
			local ok, g = pcall(gethui)
			if ok and g then return g end
		end
		return game:GetService("CoreGui")
	end

	local function ensureGui()
		if gui and gui.Parent then return gui end
		gui = Instance.new("ScreenGui")
		gui.Name = M.GuiName
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = M.DisplayOrder
		gui.Parent = guiParent()
		return gui
	end

	-- on-screen 2D box of a character: returns topLeft (Vector2), size (Vector2), visible (bool)
	local function screenBox(camera, character)
		local ok, cf, size = pcall(function() return character:GetBoundingBox() end)
		if not ok or not cf then return nil, nil, false end
		local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
		local anyInFront = false
		for _, sx in ipairs({ -0.5, 0.5 }) do
			for _, sy in ipairs({ -0.5, 0.5 }) do
				for _, sz in ipairs({ -0.5, 0.5 }) do
					local world = cf:PointToWorldSpace(Vector3.new(size.X * sx, size.Y * sy, size.Z * sz))
					local v, inFront = camera:WorldToViewportPoint(world)
					if inFront then
						anyInFront = true
						minX, minY = math.min(minX, v.X), math.min(minY, v.Y)
						maxX, maxY = math.max(maxX, v.X), math.max(maxY, v.Y)
					end
				end
			end
		end
		if not anyInFront then return nil, nil, false end
		return Vector2.new(minX, minY), Vector2.new(maxX - minX, maxY - minY), true
	end

	local function blinded(character)
		local head = character and character:FindFirstChild("Head")
		local value = head and head:GetAttribute("Blindness")
		return head, type(value) == "number" and value > 0
	end

	local function clearLabels()
		for player, label in pairs(labels) do
			pcall(function() label:Destroy() end)
			labels[player] = nil
		end
	end

	local function step()
		local camera = workspace.CurrentCamera
		if not camera then
			for _, label in pairs(labels) do label.Visible = false end
			return
		end
		local seen = {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and isKiller(player) then
				local character = player.Character
				local head, isBlind = blinded(character)
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if head and head:IsA("BasePart") and humanoid and humanoid.Health > 0 and isBlind
					and (head.Position - camera.CFrame.Position).Magnitude <= maxDistance then
					local pos, size, visible = screenBox(camera, character)
					if visible then
						seen[player] = true
						local label = labels[player]
						if not label then
							label = Instance.new("ImageLabel")
							label.Name = "BlindIcon_" .. player.Name
							label.Image = M.Image
							label.BackgroundTransparency = 1
							label.Size = UDim2.fromOffset(M.IconSize, M.IconSize)
							label.AnchorPoint = Vector2.new(0.5, 0.5)
							label.ZIndex = 10000
							label.Parent = ensureGui()
							labels[player] = label
						end
						label.ImageColor3 = color
						local stunShown = D.isStunShown and D.isStunShown(player)
						label.Position = UDim2.fromOffset(pos.X + size.X * 0.5, pos.Y - (stunShown and M.OffsetWithStun or M.OffsetNormal))
						label.Visible = true
					end
				end
			end
		end
		for player, label in pairs(labels) do
			if not seen[player] then
				pcall(function() label:Destroy() end)
				labels[player] = nil
			end
		end
	end

	function F.setEnabled(value)
		value = value and true or false
		if value == enabled then return true end
		enabled = value
		if enabled then
			conn = RunService.RenderStepped:Connect(function()
				local ok, err = pcall(step)
				if not ok then warn("[BlindIndicator] " .. tostring(err)) end
			end)
		else
			if conn then conn:Disconnect() conn = nil end
			clearLabels()
			if gui then pcall(function() gui:Destroy() end) gui = nil end
		end
		return true
	end

	function F.setColor(c)
		if typeof(c) == "Color3" then color = c end
	end

	function F.setMaxDistance(n)
		if type(n) == "number" then maxDistance = n end
	end

	function F.unload()
		F.setEnabled(false)
	end

	F._step = step -- for tests
	return F
end
return M
end)()

local AimModule = (function()
-- Flashlight Aimbot (rebuilt from SixSense v13: proto 357 and its children 671-686/100952/104279,
-- natives 1001 (arm step), 2098 (can-aim check), 9731 (aim step), 11359 (shoulder solver), 13876 (target picker), 15104 (restore))
--
-- What it does, as read from the original:
--   While the Flashlight Aimbot toggle is on and you are a survivor holding your "item" key (or the mobile item
--   button) with a lit flashlight that still has charge:
--     1. the killer whose head is closest to the middle of your view (smallest angle from the camera look
--        direction, alive, killer check passes) becomes the aim target.
--     2. the camera is turned to look at that killer's head every frame (only if the camera type is Custom).
--     3. your R6 "Right Shoulder" joint is rotated so the flashlight's spotlight beam points at the head. The joint's
--        C0 is saved first and put back when aiming stops (or the joint changes).
--   The aim only runs while the game is in its "using the flashlight" state: your character has the "doing action"
--   tag (the game's own flashlight code adds it), is alive, is not silenced / trapped / carried / hooked, and the
--   flashlight's SpotLight is enabled with a "remaining" attribute above 0.
--   It stops while the menu is open, a text box is focused, or the UI library is unloaded / toggled.
--
-- Flashlights are recognised by name: "flashlight" plus the names of the children of
-- ReplicatedStorage.Items.Flashlight.Skins, lower-cased with everything but letters and digits removed.
-- Held items are looked up among the descendants of your character that are parts, models or tools.
--
-- Differences from the original (not confirmed in a real game):
--   * the original binds its aim loop only while the toggle and an item input are active; this one binds it while the
--     toggle is on and lets the same checks end it early. Behaviour should be the same.
--   * the mobile item-button hit test calls the game's CircularHitbox.inside(button, x, y); the game's own module only
--     reads the first argument, so the extra two are harmless. The mobile path is the least certain part.
--
-- M.new(D) -> F
--   D.Players, D.LocalPlayer, D.RunService, D.UserInputService, D.ReplicatedStorage, D.isKiller(player), D.getRole(),
--   D.library (optional; reads .Unloaded / .Toggled)
-- F.setEnabled(bool), F.unload(), F.getTarget()

local M = {}

M.AimPriorityOffset = 2 -- aim step runs at Enum.RenderPriority.Camera + 2
M.ArmPriorityOffset = 1 -- arm step runs at Enum.RenderPriority.Character + 1
M.AimName = "SixSense.FlashlightAim"
M.ArmName = "SixSense.FlashlightArm"
M.ActionTag = "doing action"
M.BaseNames = { flashlight = true }

local function normalise(name)
	local out = string.gsub(string.lower(name), "%W+", "")
	return out
end
M.normalise = normalise

-- direction of each SpotLight face in the light's own space (native 1001 / proto 357)
local function faceDirections()
	return {
		[Enum.NormalId.Front] = Vector3.new(0, 0, -1),
		[Enum.NormalId.Back] = Vector3.new(0, 0, 1),
		[Enum.NormalId.Top] = Vector3.new(0, 1, 0),
		[Enum.NormalId.Bottom] = -Vector3.new(0, 1, 0),
		[Enum.NormalId.Right] = Vector3.new(1, 0, 0),
		[Enum.NormalId.Left] = -Vector3.new(1, 0, 0),
	}
end

-- native 11359: new C0 for the shoulder joint so a ray from the light (origin = light position, direction = lightDir)
-- passes through targetPos. `lightCFrame` is the light's world CFrame, `lightDir` its beam direction in world space.
function M.solveShoulder(joint, lightCFrame, lightDir, targetPos)
	local jointWorld = joint.Part0.CFrame * joint.C0
	local lightLocal = jointWorld:PointToObjectSpace(lightCFrame.Position)
	local dirLocal = jointWorld:VectorToObjectSpace(lightDir).Unit
	local toTarget = targetPos - jointWorld.Position
	if toTarget.Magnitude <= 1e-6 then return nil end
	local along = lightLocal:Dot(dirLocal)
	local discriminant = along * along + toTarget:Dot(toTarget) - lightLocal:Dot(lightLocal)
	if discriminant < 0 then return nil end
	local distance = -along + math.sqrt(discriminant)
	if distance < 0 then return nil end
	local beamPoint = jointWorld:VectorToWorldSpace(lightLocal + dirLocal * distance).Unit
	local wanted = toTarget.Unit
	local axis = beamPoint:Cross(wanted)
	local cosine = math.clamp(beamPoint:Dot(wanted), -1, 1)
	local rotation = CFrame.identity
	if axis.Magnitude > 1e-6 then
		rotation = CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, cosine))
	elseif cosine < 0 then
		local side = beamPoint:Cross(math.abs(beamPoint.Y) < 0.9 and Vector3.new(0, 1, 0) or Vector3.new(1, 0, 0)).Unit
		rotation = CFrame.fromAxisAngle(side, math.pi)
	end
	return joint.Part0.CFrame.Rotation:Inverse() * rotation * jointWorld.Rotation + joint.C0.Position
end

function M.new(D)
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local RunService = D.RunService
	local UserInputService = D.UserInputService
	local ReplicatedStorage = D.ReplicatedStorage
	local library = D.library or {}

	local F = {}
	local enabled = false
	local aimTarget = nil
	local restore = nil -- { Joint, Before, Written }
	local candidates = {} -- [Instance] = true: parts / models / tools under your character
	local activeInputs = {} -- inputs currently holding the item key
	local flashNames = {}
	local connections = {}
	local characterConnections = {}
	local boundAim, boundArm = false, false
	local faces = faceDirections()
	local keybinds, hitbox -- game modules, loaded lazily

	for name in pairs(M.BaseNames) do flashNames[name] = true end

	local function track(list, connection)
		list[#list + 1] = connection
		return connection
	end

	local function disconnectAll(list)
		for i = #list, 1, -1 do
			pcall(function() list[i]:Disconnect() end)
			list[i] = nil
		end
	end

	local function loadModules()
		if keybinds then return true end
		local ok = pcall(function()
			local survivors = ReplicatedStorage:WaitForChild("Modules", 5):WaitForChild("Survivors", 5)
			keybinds = require(survivors:WaitForChild("KeybindsConfig", 5))
			hitbox = require(survivors:WaitForChild("CircularHitbox", 5))
		end)
		return ok and keybinds ~= nil
	end

	local function loadSkinNames()
		local items = ReplicatedStorage:FindFirstChild("Items")
		local flashlight = items and items:FindFirstChild("Flashlight")
		local skins = flashlight and flashlight:FindFirstChild("Skins")
		if not skins then return end
		for _, skin in ipairs(skins:GetChildren()) do
			flashNames[normalise(skin.Name)] = true
		end
	end

	-- native 15104
	local function restoreArm()
		local record = restore
		restore = nil
		if record and record.Joint.Parent and record.Joint.C0 == record.Written then
			record.Joint.C0 = record.Before
		end
	end

	-- proto 674: a flashlight-named item that is still part of your character
	local function hasFlashlight()
		if LocalPlayer.Character == nil then return false end
		for item in pairs(candidates) do
			if not item.Parent then
				candidates[item] = nil
			elseif flashNames[normalise(item.Name)] then
				return true
			end
		end
		return false
	end

	-- proto 675: general gate for starting to aim
	local function canAct()
		if not enabled or library.Unloaded or library.Toggled then return false end
		if UserInputService:GetFocusedTextBox() then return false end
		if D.getRole and D.getRole() ~= "Survivor" then return false end
		return hasFlashlight()
	end

	-- native 2098: are you really shining a flashlight right now?
	local function canAim()
		local character = LocalPlayer.Character
		if not enabled or next(activeInputs) == nil then return false end
		if not character or not character:IsDescendantOf(workspace) then return false end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not humanoid or humanoid.Health <= 0 or not root then return false end
		if not root:HasTag(M.ActionTag) then return false end
		if character:HasTag("Silenced") or character:GetAttribute("Trapped") or character:GetAttribute("IsCarried")
			or character:GetAttribute("IsHooked") then
			return false
		end
		for item in pairs(candidates) do
			if item.Parent and item:IsDescendantOf(character) and flashNames[normalise(item.Name)] then
				local remaining = item:GetAttribute("remaining")
				if remaining and remaining > 0 then
					local spot = item:FindFirstChildWhichIsA("SpotLight", true)
					if spot and spot.Enabled then return true end
				end
			end
		end
		return false
	end

	-- native 13876: killer closest to the middle of the view
	local function pickTarget()
		local camera = workspace.CurrentCamera
		if not camera then return nil end
		local best, bestAngle = nil, math.pi
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and D.isKiller(player) then
				local character = player.Character
				local head = character and character:FindFirstChild("Head")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if character and character.Parent and head and humanoid and humanoid.Health > 0 then
					local offset = head.Position - camera.CFrame.Position
					if offset.Magnitude > 1e-6 then
						local angle = math.acos(math.clamp(camera.CFrame.LookVector:Dot(offset.Unit), -1, 1))
						if angle < bestAngle then best, bestAngle = player, angle end
					end
				end
			end
		end
		return best
	end

	local function blocked()
		local camera = workspace.CurrentCamera
		return library.Unloaded or library.Toggled or game:GetService("GuiService").MenuIsOpen
			or UserInputService:GetFocusedTextBox() or not camera or camera.CameraType ~= Enum.CameraType.Custom
	end

	-- native 9731: camera step
	local function aimStep()
		if blocked() or not canAim() then
			aimTarget = nil
			restoreArm()
			return
		end
		local target = pickTarget()
		aimTarget = target
		local head = target and target.Character and target.Character:FindFirstChild("Head")
		local camera = workspace.CurrentCamera
		if head and (head.Position - camera.CFrame.Position).Magnitude > 1e-6 then
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, head.Position)
		end
	end

	-- native 1001: arm step
	local function armStep()
		if library.Unloaded or library.Toggled or game:GetService("GuiService").MenuIsOpen
			or UserInputService:GetFocusedTextBox() or not canAim() then
			restoreArm()
			return
		end
		local head = aimTarget and aimTarget.Character and aimTarget.Character:FindFirstChild("Head")
		local character = LocalPlayer.Character
		local torso = character and character:FindFirstChild("Torso")
		local joint = torso and torso:FindFirstChild("Right Shoulder")
		if not head or not joint or not joint.Part0 or not joint.Part1 then
			restoreArm()
			return
		end
		if restore and restore.Joint ~= joint then restoreArm() end
		for item in pairs(candidates) do
			if item.Parent and item:IsDescendantOf(character) and flashNames[normalise(item.Name)] then
				local spot = item:FindFirstChildWhichIsA("SpotLight", true)
				local holder = spot and spot.Parent
				local lightCFrame = holder and (holder:IsA("Attachment") and holder.WorldCFrame or holder:IsA("BasePart") and holder.CFrame)
				local faceDir = spot and faces[spot.Face]
				if lightCFrame and faceDir then
					local base = joint.C0
					if restore and base == restore.Written then base = restore.Before end
					local solved = M.solveShoulder(joint, lightCFrame, lightCFrame:VectorToWorldSpace(faceDir), head.Position)
					if solved then
						joint.C0 = solved
						restore = restore or {}
						restore.Joint, restore.Before, restore.Written = joint, base, solved
						return
					end
				end
			end
		end
		restoreArm()
	end

	local function priority(name, fallback)
		local ok, value = pcall(function() return Enum.RenderPriority[name].Value end)
		return ok and value or fallback
	end

	local function bindSteps()
		if boundAim then return end
		boundAim = true
		RunService:BindToRenderStep(M.AimName, priority("Camera", 200) + M.AimPriorityOffset, aimStep)
		boundArm = true
		RunService:BindToRenderStep(M.ArmName, priority("Character", 300) + M.ArmPriorityOffset, armStep)
	end

	local function unbindSteps()
		if boundAim then pcall(function() RunService:UnbindFromRenderStep(M.AimName) end) boundAim = false end
		if boundArm then pcall(function() RunService:UnbindFromRenderStep(M.ArmName) end) boundArm = false end
		aimTarget = nil
		restoreArm()
	end

	-- proto 671 / 673: keep a set of the parts, models and tools under your character
	local function considerItem(item)
		if item:IsA("BasePart") or item:IsA("Model") or item:IsA("Tool") then candidates[item] = true end
	end

	local function watchCharacter(character)
		disconnectAll(characterConnections)
		table.clear(candidates)
		if not character then return end
		for _, item in ipairs(character:GetDescendants()) do considerItem(item) end
		track(characterConnections, character.DescendantAdded:Connect(considerItem))
		track(characterConnections, character.DescendantRemoving:Connect(function(item) candidates[item] = nil end))
	end

	-- mobile item button: PlayerGui ... Survivor-mob.Controls."Gui-mob"
	local function watchMobileButton(button)
		if not button:IsA("ImageButton") or button.Name ~= "Gui-mob" then return end
		local controls = button.Parent
		if not controls or controls.Name ~= "Controls" then return end
		local root = controls.Parent
		if not root or root.Name ~= "Survivor-mob" then return end
		track(connections, button.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch or not canAct() then return end
			local ok, inside = pcall(function() return hitbox and hitbox.inside(button, input.Position.X, input.Position.Y) end)
			if ok and inside then activeInputs[input] = true end
		end))
	end

	local function connectAll()
		loadModules()
		loadSkinNames()
		watchCharacter(LocalPlayer.Character)
		track(connections, LocalPlayer.CharacterAdded:Connect(watchCharacter))
		track(connections, LocalPlayer.CharacterRemoving:Connect(function()
			disconnectAll(characterConnections)
			table.clear(candidates)
			table.clear(activeInputs)
			restore = nil
		end))
		track(connections, LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function() table.clear(activeInputs) end))
		track(connections, UserInputService.InputBegan:Connect(function(input, processed)
			if processed or not keybinds then return end
			local ok, matches = pcall(function() return keybinds.matches("item", input) end)
			if ok and matches and canAct() then activeInputs[input] = true end
		end))
		track(connections, UserInputService.InputEnded:Connect(function(input)
			activeInputs[input] = nil
			if keybinds then
				local ok, matches = pcall(function() return keybinds.matches("item", input) end)
				if ok and matches then table.clear(activeInputs) end
			end
		end))
		if UserInputService.WindowFocusReleased then
			track(connections, UserInputService.WindowFocusReleased:Connect(function() table.clear(activeInputs) end))
		end
		local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
		if playerGui then
			for _, item in ipairs(playerGui:GetDescendants()) do watchMobileButton(item) end
			track(connections, playerGui.DescendantAdded:Connect(watchMobileButton))
		end
	end

	function F.setEnabled(value)
		value = value and true or false
		if value == enabled then return true end
		enabled = value
		if enabled then
			connectAll()
			bindSteps()
		else
			unbindSteps()
			disconnectAll(connections)
			disconnectAll(characterConnections)
			table.clear(candidates)
			table.clear(activeInputs)
		end
		return true
	end

	function F.getTarget() return aimTarget end

	function F.unload() F.setEnabled(false) end

	-- exposed for tests
	F._canAim, F._pickTarget, F._armStep, F._aimStep = canAim, pickTarget, armStep, aimStep

	return F
end
return M
end)()

Suite.Blind, Suite.Aimbot = BlindModule, AimModule

function Suite.new(D)
	local tools = {}
	tools.blind = BlindModule.new(D)
	tools.aimbot = AimModule.new(D)
	function tools.stop()
		tools.aimbot.unload()
		tools.blind.unload()
	end
	return tools
end

-- default killer / role checks (team names first, then names, tags and speed), same idea as the loader
local KillerNames = { abysswalker = true, hidden = true, jason = true, jeff = true, masked = true, myers = true, ghostface = true, pighead = true }
local function defaultIsKiller(player)
	if not player then return false end
	if player.Team then
		local teamName = string.lower(player.Team.Name or "")
		if string.find(teamName, "killer") or string.find(teamName, "murder") or string.find(teamName, "hunter") then return true end
		if string.find(teamName, "survivor") or string.find(teamName, "victim") or string.find(teamName, "runner") then return false end
	end
	local name = string.lower(player.Name or "")
	if KillerNames[name] or string.find(name, "killer") then return true end
	local character = player.Character
	if character then
		local characterName = string.lower(character.Name or "")
		if KillerNames[characterName] or string.find(characterName, "killer") then return true end
		if character:FindFirstChild("KillerTag") or character:FindFirstChild("IsKiller") then return true end
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid and humanoid.WalkSpeed > 24 then return true end
	end
	return false
end

function Suite.start(overrides)
	local Players = game:GetService("Players")
	local LocalPlayer = Players.LocalPlayer
	local isKiller = defaultIsKiller
	local D = {
		Players = Players, LocalPlayer = LocalPlayer,
		RunService = game:GetService("RunService"), UserInputService = game:GetService("UserInputService"),
		ReplicatedStorage = game:GetService("ReplicatedStorage"),
		isKiller = isKiller,
		getRole = function()
			local character = LocalPlayer.Character
			if not character or not character:FindFirstChild("HumanoidRootPart") then return "Spectator" end
			local team = LocalPlayer.Team
			if not team then return "Spectator" end
			local teamName = string.lower(team.Name)
			if string.find(teamName, "spectator") or string.find(teamName, "lobby") or string.find(teamName, "waiting") then return "Spectator" end
			if isKiller(LocalPlayer) then return "Killer" end
			return "Survivor"
		end,
		library = {},
	}
	for key, value in pairs(overrides or {}) do D[key] = value end
	return Suite.new(D)
end

return Suite

end

Modules.StunIndicator = function()
-- Parry Stun Indicator (rebuilt from SixSense v13, guest protos 553-563 and natives 13343 / 11506)
--
-- When your own parry lands on a killer, a small red spinning icon is shown above that killer's head until the
-- stun animation ends (or 10 seconds pass).
--
-- How it decides (read from the original):
--   * the game's `Remotes.Items["Parrying Dagger"].parryResult` event tells you your parry result. On a success
--     (first argument true, fifth argument is your own character) the time is remembered and the nearest killer
--     within 25 studs is looked at: if it is not already stunned and is playing a "parried" animation, the icon shows.
--   * once per second every other killer's Animator gets an AnimationPlayed listener. When a killer starts a
--     "parried" animation while you parried within the last 1.5 s and you are within 25 studs, the icon shows. If
--     the parry result arrived first, a non-looping parried animation within 0.6 s of it also counts.
--   * an animation counts as "parried" when its id is in the known list or it (or its track) is named "Parried".
--
-- M.new(D) -> F
--   D.Players, D.LocalPlayer, D.RunService, D.ReplicatedStorage, D.isKiller(player), D.library (optional),
--   D.gui (optional parent for the icon, defaults to CoreGui / gethui)
-- F.setEnabled(bool), F.unload()

local M = {}

M.Image = "rbxassetid://97544096941083"
M.Color = Color3.new(1, 0.196, 0.196)
M.MaxLife = 10 -- seconds
M.RecentParryWindow = 1.5 -- seconds after your own parry
M.Radius = 25 -- studs
M.TrackWindow = 0.6
M.PollInterval = 1
M.IconSize = 28
M.IconOffset = Vector3.new(0, 2.6, 0)

M.ParriedAnimationIds = {
	["132493859298130"] = true,
	["128521136004279"] = true,
}

function M.new(D)
	local Players = D.Players
	local LocalPlayer = D.LocalPlayer
	local RunService = D.RunService
	local ReplicatedStorage = D.ReplicatedStorage
	local isKiller = D.isKiller

	local F = {}
	local enabled = false
	local lastParry = -math.huge -- os.clock() of your last successful parry result
	local icons = {} -- [character] = { Gui, Connections }
	local listeners = {} -- [character] = AnimationPlayed connection
	local parriedAt = {} -- [character] = os.clock() when your parry was seen to land on it
	local connections = {} -- heartbeat / remote connections

	local function guiParent()
		if D.gui then return D.gui end
		local ok, parent = pcall(function()
			if typeof(gethui) == "function" then return gethui() end
			return game:GetService("CoreGui")
		end)
		if ok and parent then return parent end
		return LocalPlayer:FindFirstChildOfClass("PlayerGui")
	end

	-- proto 553
	local function removeIcon(character)
		local entry = icons[character]
		if not entry then return end
		icons[character] = nil
		for _, c in ipairs(entry.Connections) do pcall(function() c:Disconnect() end) end
		pcall(function() entry.Gui:Destroy() end)
	end

	-- proto 557
	local function isParriedAnimation(track)
		local animation = track.Animation
		if animation then
			local id = string.match(tostring(animation.AnimationId), "%d+")
			if id and M.ParriedAnimationIds[id] then return true end
			return track.Name == "Parried" or animation.Name == "Parried"
		end
		return false
	end

	-- proto 555
	local function recentlyParried()
		if os.clock() - lastParry <= M.RecentParryWindow then return true end
		local executed = tonumber(_G.LastParryExecuted) or 0
		return tick() - executed <= M.RecentParryWindow
	end

	-- proto 556
	local function isNearby(character)
		local mine = LocalPlayer.Character
		local myRoot = mine and mine:FindFirstChild("HumanoidRootPart")
		local theirRoot = character:FindFirstChild("HumanoidRootPart")
		return myRoot ~= nil and theirRoot ~= nil and myRoot ~= theirRoot
			and (theirRoot.Position - myRoot.Position).Magnitude <= M.Radius
	end

	-- proto 554 + native 13343
	local function showIcon(character, track)
		removeIcon(character)
		local adornee = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
		if not adornee then return end

		local gui = Instance.new("BillboardGui")
		gui.Name = "SixSenseParryStun"
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.Size = UDim2.new(0, M.IconSize, 0, M.IconSize)
		gui.StudsOffsetWorldSpace = M.IconOffset
		gui.Adornee = adornee
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.new(1, 0, 1, 0)
		image.Image = M.Image
		image.ImageColor3 = M.Color
		image.Parent = gui
		gui.Parent = guiParent()

		local started = os.clock()
		local entry = { Gui = gui, Connections = {} }
		icons[character] = entry
		entry.Connections[1] = RunService.RenderStepped:Connect(function()
			local elapsed = os.clock() - started
			local playing = track and track.IsPlaying or character:GetAttribute("IsStunned") == true
			if not character.Parent then
				removeIcon(character)
			elseif elapsed > M.MaxLife then
				removeIcon(character)
			elseif elapsed > 0.2 and not playing then
				removeIcon(character)
			else
				image.Rotation = elapsed * 400 % 360
			end
		end)
	end

	-- proto 106614: a killer played an animation
	local function onAnimation(character, track)
		if not enabled then return end
		local now = os.clock()
		local previous = parriedAt[character]
		if isParriedAnimation(track) and recentlyParried() and isNearby(character) then
			parriedAt[character] = nil
			showIcon(character, track)
			return
		end
		if previous and now - previous <= M.TrackWindow and not track.Looped then
			parriedAt[character] = nil
			showIcon(character, track)
		end
	end

	-- proto 558: listen to a killer's animations
	local function listen(character)
		if listeners[character] then return end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local source = humanoid and (humanoid:FindFirstChildOfClass("Animator") or humanoid)
		if not source then return end
		listeners[character] = source.AnimationPlayed:Connect(function(track)
			onAnimation(character, track)
		end)
	end

	-- proto 559: result of your own parry
	local function onParryResult(success, _, _, _, character)
		if not enabled then return end
		if success ~= true then return end
		if character ~= LocalPlayer.Character then return end
		lastParry = os.clock()

		local myRoot = character and character:FindFirstChild("HumanoidRootPart")
		local best, bestDistance = nil, M.Radius
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and isKiller(player) and player.Character then
				local root = player.Character:FindFirstChild("HumanoidRootPart")
				if root and myRoot then
					local distance = (root.Position - myRoot.Position).Magnitude
					if distance <= bestDistance then
						bestDistance = distance
						best = player.Character
					end
				end
			end
		end
		if not best then return end

		parriedAt[best] = lastParry
		listen(best)
		if best:GetAttribute("IsStunned") ~= true then
			local humanoid = best:FindFirstChildOfClass("Humanoid")
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					if isParriedAnimation(track) and not track.Looped
						and (track.TimePosition <= M.TrackWindow or track.Length > M.TrackWindow) then
						parriedAt[best] = nil
						showIcon(best, track)
						return
					end
				end
			end
		end
	end

	-- native 11506: once a second, make sure every killer's animations are being watched
	local function poll()
		for character, connection in pairs(listeners) do
			if not character.Parent then
				connection:Disconnect()
				listeners[character] = nil
			end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and isKiller(player) and player.Character then
				listen(player.Character)
			end
		end
	end

	-- proto 561
	local function connect()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local items = remotes and remotes:FindFirstChild("Items")
		local dagger = items and items:FindFirstChild("Parrying Dagger")
		local result = dagger and dagger:FindFirstChild("parryResult")
		if not (result and result:IsA("RemoteEvent")) then
			if D.library and D.library.Notify then
				pcall(function() D.library:Notify("parry stun indicator unavailable: parry events not found.") end)
			end
			return false
		end
		connections[#connections + 1] = result.OnClientEvent:Connect(onParryResult)
		local lastPoll = 0
		connections[#connections + 1] = RunService.Heartbeat:Connect(function()
			local now = os.clock()
			if now - lastPoll < M.PollInterval then return end
			lastPoll = now
			poll()
		end)
		return true
	end

	-- proto 560
	local function disconnect()
		enabled = false
		for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
		table.clear(connections)
		for character, c in pairs(listeners) do
			pcall(function() c:Disconnect() end)
			listeners[character] = nil
		end
		table.clear(parriedAt)
		for character in pairs(icons) do removeIcon(character) end
	end

	function F.setEnabled(value)
		if value then
			if enabled then return end
			enabled = true
			if not connect() then
				enabled = false
				disconnect()
				return false
			end
			poll()
			return true
		end
		disconnect()
		return true
	end

	function F.unload()
		disconnect()
	end

	-- exposed for tests
	F._onParryResult, F._showIcon, F._isParriedAnimation = onParryResult, showIcon, isParriedAnimation
	F._icons = icons
	return F
end

return M

end


local cloneref = cloneref or clonereference or function(i) return i end
local function service(name) return cloneref(game:GetService(name)) end
local Players = service("Players")
local RunService = service("RunService")
local ReplicatedStorage = service("ReplicatedStorage")
local UserInputService = service("UserInputService")
local SoundService = service("SoundService")
local LocalPlayer = Players.LocalPlayer

local genv = (getgenv and getgenv()) or _G

-- run once: a second execution first unloads the previous one (lets you re-run after a UI problem)
if genv.SixSenseRebuiltUnload then
	pcall(genv.SixSenseRebuiltUnload)
	genv.SixSenseRebuiltUnload = nil
end

local OBSIDIAN_URL = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"

local function loadLibrary()
	local custom = genv.SixSenseUILib
	if type(custom) == "function" then custom = custom() end
	if type(custom) == "table" then return custom, nil, nil end
	local function fetch(name)
		return loadstring(game:HttpGet(OBSIDIAN_URL .. name))()
	end
	local Library = fetch("Library.lua")
	local Theme = select(2, pcall(fetch, "addons/ThemeManager.lua"))
	local Save = select(2, pcall(fetch, "addons/SaveManager.lua"))
	if type(Theme) ~= "table" then Theme = nil end
	if type(Save) ~= "table" then Save = nil end
	return Library, Theme, Save
end

local Library, ThemeManager, SaveManager = loadLibrary()
local Toggles, Options = Library.Toggles, Library.Options

-- Host helpers read from the original ----------------------------------------------------------------------------------

local Host = { hub = {}, state = { guiVaultConns = {} } }
local hub = Host.hub

-- killer check (proto 6372 neighbourhood of the original: team name, then player / character name, then tags, then speed)
local KillerNames = { abysswalker = true, hidden = true, jason = true, jeff = true, masked = true, myers = true, ghostface = true, pighead = true }
local function isKiller(plr)
	if not plr then return false end
	if plr.Team then
		local teamName = string.lower(plr.Team.Name or "")
		if string.find(teamName, "killer") or string.find(teamName, "murder") or string.find(teamName, "hunter") then return true end
		if string.find(teamName, "survivor") or string.find(teamName, "victim") or string.find(teamName, "runner") then return false end
	end
	local name = string.lower(plr.Name or "")
	if KillerNames[name] or string.find(name, "killer") then return true end
	local character = plr.Character
	if character then
		local cname = string.lower(character.Name or "")
		if KillerNames[cname] or string.find(cname, "killer") then return true end
		if character:FindFirstChild("KillerTag") or character:FindFirstChild("IsKiller") then return true end
		local humanoid = character:FindFirstChild("Humanoid")
		if humanoid and humanoid.WalkSpeed > 24 then return true end
	end
	return false
end

-- role (proto 1026): Spectator without a character / team (or in lobby / waiting), Killer, otherwise Survivor
local function getRole()
	local character = LocalPlayer.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return "Spectator" end
	local team = LocalPlayer.Team
	if not team then return "Spectator" end
	local teamName = team.Name:lower()
	if teamName:find("spectator") or teamName:find("lobby") or teamName:find("waiting") then return "Spectator" end
	if isKiller(LocalPlayer) then return "Killer" end
	return "Survivor"
end

-- speed lock (protos 173-176 and 100870): keeps WalkSpeed at a target until cleared
hub._speedLockTarget, hub._speedLockConn, hub._speedLockSettingSpeed = nil, nil, false
local function enforceSpeed(humanoid)
	return function()
		if hub._speedLockSettingSpeed then return end
		if hub._speedLockTarget and humanoid.WalkSpeed ~= hub._speedLockTarget then
			hub._speedLockSettingSpeed = true
			humanoid.WalkSpeed = hub._speedLockTarget
			hub._speedLockSettingSpeed = false
		end
	end
end
function hub._setSpeedLock(speed)
	hub._speedLockTarget = speed
	if hub._speedLockConn then
		hub._speedLockConn:Disconnect()
		hub._speedLockConn = nil
	end
	if not speed then return end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		hub._speedLockConn = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(enforceSpeed(humanoid))
		hub._speedLockSettingSpeed = true
		humanoid.WalkSpeed = speed
		hub._speedLockSettingSpeed = false
	end
end
function hub._clearSpeedLock()
	hub._speedLockTarget = nil
	if hub._speedLockConn then
		hub._speedLockConn:Disconnect()
		hub._speedLockConn = nil
	end
end
function hub._isSpeedLocked()
	return hub._speedLockTarget ~= nil
end

local failures = {}
local function guard(fn) return fn end

-- Feature table --------------------------------------------------------------------------------------------------------

-- look: dark grey with the green accent of the original (colours sampled from the screenshots) --------------------------------------
local Theme = {
	BackgroundColor = Color3.fromRGB(22, 22, 22),  -- #161616 window / sidebar
	MainColor = Color3.fromRGB(36, 36, 36),        -- #242424 cards
	OutlineColor = Color3.fromRGB(53, 53, 53),     -- #353535
	AccentColor = Color3.fromRGB(139, 255, 85),    -- #8bff55
	FontColor = Color3.fromRGB(235, 235, 235),
}
for key, value in pairs(Theme) do Library.Scheme[key] = value end
pcall(function() Library.Scheme.Font = Font.fromEnum(Enum.Font.GothamMedium) end)

local Window = Library:CreateWindow({
	Title = "sixsense",
	Footer = "rebuilt - waves 1-3",
	Center = true,
	AutoShow = true,
	ToggleKeybind = Enum.KeyCode.End,
	NotifySide = "Right",
	Resizable = true,
	EnableSidebarResize = true,
	Size = UDim2.fromOffset(780, 600),
	Font = Enum.Font.GothamMedium,
	CornerRadius = 4,
})
local Tabs = {
	Killer = Window:AddTab({ Name = "Killer", Icon = "swords", SubTabs = true }),
	Survivor = Window:AddTab({ Name = "Survivor", Icon = "hand", SubTabs = true }),
	AntiAim = Window:AddTab({ Name = "Anti-Aim", Icon = "compass", Description = "movement and aiming disruption" }),
	Teleport = Window:AddTab({ Name = "Teleport", Icon = "map-pin", Description = "generator and hook teleports" }),
	Misc = Window:AddTab({ Name = "Misc", Icon = "archive" }),
	Settings = Window:AddTab({ Name = "Settings", Icon = "settings" }),
}
local Pages = {
	KillerCombat = Tabs.Killer:AddSubTab({ Name = "Combat", Icon = "swords" }),
	KillerKiller = Tabs.Killer:AddSubTab({ Name = "Killer", Icon = "skull" }),
	SurvCombat = Tabs.Survivor:AddSubTab({ Name = "Combat", Icon = "swords" }),
	SurvItem = Tabs.Survivor:AddSubTab({ Name = "Item", Icon = "backpack" }),
}
-- a card like the original's: icon + title (+ small description), collapsible
local function card(page, side, name, icon, description, collapsed)
	return page:AddGroupbox({ Name = name, IconName = icon, Description = description, Side = side, Collapsed = collapsed == true })
end

local function feature(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		table.insert(failures, name .. ": " .. tostring(err))
		warn("[sixsense rebuilt] " .. name .. " failed to start: " .. tostring(err))
	end
end


local Cleanups = {}
local function onUnloadOff(setter)
	table.insert(Cleanups, function() setter(false) end)
end

-- Survivor > Combat
local SurvAbility = card(Pages.SurvCombat, 1, "Ability", "book-open")
local SurvAgility = card(Pages.SurvCombat, 1, "Agility", "footprints")
local SurvUtility = card(Pages.SurvCombat, 2, "Utility", "briefcase")
local SurvExploit = card(Pages.SurvCombat, 2, "Exploit", "shield-half")
local SurvDrop = card(Pages.SurvCombat, 2, "Auto Drop Pallet", "shield-check")
-- Killer > Combat
local KillerAgility = card(Pages.KillerCombat, 1, "Agility", "footprints")
local KillerUtility = card(Pages.KillerCombat, 2, "Utility", "briefcase")
local AttackBox = card(Pages.KillerCombat, 2, "Attack Aim", "crosshair")
-- Killer > Killer (feature cards)
local CureBox = card(Pages.KillerKiller, 1, "The Cure", "flask-conical", "flask throw aiming", true)
local ButcherBox = card(Pages.KillerKiller, 1, "Butcher", "link", "chain aiming and targeting", true)
local SpearBox = card(Pages.KillerKiller, 2, "Veil", "swords", "spear aiming and targeting", true)
local HiddenBox = card(Pages.KillerKiller, 2, "Hidden", "eye-off", "mark lunge aiming", true)
-- Survivor > Item
local FlashlightBox = card(Pages.SurvItem, 1, "Flashlight", "flashlight", "aim and blindness tools", true)
local ToFBox = card(Pages.SurvItem, 1, "ToF", "clover", "twist of fate aim and shooting", true)
local DaggerBox = card(Pages.SurvItem, 2, "Dagger", "sword", "parry and attack timing", true)
local RiotShieldBox = card(Pages.SurvItem, 2, "Riot Shield", "shield", "rush trigger, aim and collision safety", true)
-- Anti-Aim tab: both cards sit in the right column, Fake Lag first (as in the original)
local FakeLagBox = card(Tabs.AntiAim, 2, "Fake Lag", "wifi")
local AntiAimBox = card(Tabs.AntiAim, 2, "Anti-Aim", "compass")

local Controls = setmetatable({}, { __index = function(_, k) return Toggles[k] or Options[k] end })

local function baseD(extra)
	local D = {
		Players = Players, LocalPlayer = LocalPlayer, RunService = RunService, ReplicatedStorage = ReplicatedStorage, UserInputService = UserInputService,
		SoundService = SoundService, library = Library, toggles = Controls, options = Controls, controls = Controls, hub = hub, state = Host.state,
		getRole = getRole, isKiller = isKiller, guard = guard,
	}
	for k, v in pairs(extra or {}) do D[k] = v end
	return D
end

feature("Auto Skill Check", function()
	local M = Modules.AutoSkillCheck()
	local SC, SCH = {}, {}
	local env = {
		tostring = tostring, game = game, task = task, Enum = Enum, tick = tick, debug = debug,
		_G = {}, -- no host input helper: the key press goes through VirtualInputManager
		getconnections = getconnections or function() return {} end,
		getupvalues = getupvalues or (debug and debug.getupvalues) or function() return {} end,
	}
	local F = M.new({
		env = env, State = SC, Helpers = SCH, controls = Controls, checkboxes = Controls, tick = tick, wait = task.wait, typeof = typeof,
		root = ReplicatedStorage, player = LocalPlayer, heartbeat = RunService.Heartbeat, runService = RunService,
		userInputService = UserInputService, library = Library,
		options = hub, -- the original hands over its shared table here (it carries BypassTrapEnabled)
		spamFolder = Toggles, spamAmount = Options, -- optional "SkillCheckSpam" toggle / "SpamAmount" option; absent here, so spam stays off
	})
	F.install()
	SurvAbility:AddToggle("AutoSkillcheck", { Text = "Auto Skillcheck", Default = false, Tooltip = M.Controls[1].Tooltip, Callback = F.callbacks.AutoSkillcheck })
	SurvAbility:AddDropdown("AutoSkillcheckMode", { Text = "Skillcheck Mode", Values = { "Instant", "Legit" }, Default = "Instant", Tooltip = M.Controls[2].Tooltip, Callback = F.callbacks.AutoSkillcheckMode })
	SurvAbility:AddSlider("SkillcheckHitChance", { Text = "Hit Chance", Default = 100, Min = 0, Max = 100, Rounding = 0, Suffix = "%", Tooltip = M.Controls[3].Tooltip, Callback = F.callbacks.SkillcheckHitChance })
	SurvAbility:AddDropdown("AllowKingScourge", { Text = "Allow King's Scourge", Values = { "Yes", "No" }, Default = "Yes", Callback = F.callbacks.AllowKingScourge })
	SurvAbility:AddSlider("KingScourgeHitChance", { Text = "King's Scourge Hit Chance", Default = 100, Min = 0, Max = 100, Rounding = 0, Suffix = "%", Tooltip = M.Controls[5].Tooltip, Callback = F.callbacks.KingScourgeHitChance })
	SurvAbility:AddToggle("SkillcheckHitRandomizer", { Text = "Hit Randomizer", Default = false, Callback = F.callbacks.SkillcheckHitRandomizer })
	SurvAbility:AddSlider("SkillcheckRandomMin", { Text = "Randomizer Minimum", Default = 50, Min = 0, Max = 100, Rounding = 0, Suffix = "%", Tooltip = M.Controls[7].Tooltip, Callback = F.callbacks.SkillcheckRandomMin })
	F.syncUi()
	Cleanups[#Cleanups + 1] = function()
		SC.autoSkillUserToggle = false
		pcall(F.disable)
	end
end)

feature("Anti-Knockeddown", function()
	local M = Modules.AntiKnockeddown()
	local F = M.new(baseD())
	SurvUtility:AddToggle("SurvivorGodMode", { Text = "Anti-Knockeddown", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	onUnloadOff(F.setEnabled)
end)

feature("No Slowdown", function()
	local M = Modules.NoSlowdown()
	local F = M.new(baseD())
	SurvAbility:AddToggle("SurvivorNoSlowdown", { Text = "No Slowdown", Default = false, Tooltip = M.SurvivorTooltip, Callback = F.setSurvivorEnabled })
	KillerAgility:AddToggle("KillerNoSlowdown", { Text = "No Slowdown", Default = false, Tooltip = M.KillerTooltip, Callback = F.setKillerEnabled })
	onUnloadOff(F.setSurvivorEnabled)
	onUnloadOff(F.setKillerEnabled)
end)

feature("No Pallet Stun", function()
	local M = Modules.NoPalletStun()
	local F = M.new(baseD())
	KillerUtility:AddToggle("NoPalletStun", { Text = "No Pallet Stun", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	onUnloadOff(F.setEnabled)
end)

feature("Anti Blind", function()
	local M = Modules.AntiBlind()
	local F = M.new(baseD())
	KillerUtility:AddToggle("AntiBlind", { Text = "Anti Blind", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	onUnloadOff(F.setEnabled)
end)

feature("Anti Chase", function()
	local M = Modules.AntiChase()
	local F = M.new(baseD())
	SurvAgility:AddToggle("AntiChase", { Text = "Anti-Chase", Default = false, Tooltip = "mute chase and suspense music while keeping other sounds.", Callback = F.setEnabled })
	onUnloadOff(F.setEnabled)
end)

feature("Fake Knock", function()
	local M = Modules.FakeKnock()
	local F = M.new(baseD())
	SurvUtility:AddToggle("FakeKnock", { Text = "Fake Knock", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
		:AddKeyPicker("FakeKnockKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Fake Knock" })
	onUnloadOff(F.setEnabled)
end)

feature("Easy 360", function()
	local M = Modules.Easy360()
	local F = M.new(baseD({ host = hub }))
	SurvAgility:AddToggle("Easy360", { Text = "Easy 360", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	Cleanups[#Cleanups + 1] = function() F.unload() end
end)

feature("Anti Slow Vault", function()
	local M = Modules.AntiSlowVault()
	local F = M.new(baseD())
	SurvAgility:AddToggle("AntiSlowVault", { Text = "Anti Slow Vault", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	SurvAgility:AddSlider("VaultSpeedFactor", {
		Text = "Vault Speed Factor", Default = 1, Min = M.Slider.Min, Max = M.Slider.Max, Rounding = M.Slider.Rounding,
		Suffix = M.Slider.Suffix, Compact = M.Slider.Compact, Callback = F.setFactor,
	})
	onUnloadOff(F.setEnabled)
end)

feature("Auto Run", function()
	local M = Modules.AutoRun()
	local F = M.new(baseD())
	SurvAgility:AddToggle("AutoRun", { Text = "Auto Run", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	F.connect()
	onUnloadOff(F.setEnabled)
end)

feature("Auto Vault", function()
	local M = Modules.AutoVault()
	local F = M.new(baseD())
	SurvAbility:AddToggle("AutoVaultGUI", { Text = "Auto Vault", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	F.connect()
	onUnloadOff(F.setEnabled)
end)

feature("Perfect Vault", function()
	local M = Modules.PerfectVault()
	local controller = require(ReplicatedStorage.Modules.Survivors.SurvivorAnimationsController)
	local F = M.new(baseD({ controller = controller }))
	SurvAgility:AddToggle("PerfectVault", { Text = "Perfect Vault", Default = false, Tooltip = M.Tooltip, Callback = F.setEnabled })
	table.insert(Cleanups, function() F.setEnabled(false) pcall(F.uninstall) end)
end)


-- Wave 2: killer features that only need services + the recovered setters ------------------------------------------------------

local CollectionService = service("CollectionService")

-- on-screen box of a character (the original takes this from its ESP code, which is not part of the recovered features)
local function getScreenBox(character)
	local camera = workspace.CurrentCamera
	if not camera then return Vector2.zero, Vector2.zero, false end
	local ok, cf, size = pcall(function() return character:GetBoundingBox() end)
	if not ok then return Vector2.zero, Vector2.zero, false end
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local anyFront = false
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local world = (cf * CFrame.new(size.X * 0.5 * sx, size.Y * 0.5 * sy, size.Z * 0.5 * sz)).Position
				local point, inFront = camera:WorldToViewportPoint(world)
				if inFront then anyFront = true end
				minX, minY = math.min(minX, point.X), math.min(minY, point.Y)
				maxX, maxY = math.max(maxX, point.X), math.max(maxY, point.Y)
			end
		end
	end
	if not anyFront then return Vector2.zero, Vector2.zero, false end
	local view = camera.ViewportSize
	local onScreen = maxX > 0 and maxY > 0 and minX < view.X and minY < view.Y
	return Vector2.new(minX, minY), Vector2.new(maxX - minX, maxY - minY), onScreen
end


feature("Infinite Lunge", function()
	local M = Modules.InfiniteLunge()
	local F = M.new(baseD())
	KillerAgility:AddToggle("InfiniteLunge", { Text = "Infinite Lunge", Default = false, Tooltip = "extend lunges while holding attack.", Callback = F.setEnabled })
	onUnloadOff(F.setEnabled)
end)

feature("Attack Aim", function()
	local M = Modules.AttackAim()
	local F = M.new(baseD())
	AttackBox:AddToggle("KillerAttackAim", { Text = "Attack Aim", Default = false, Tooltip = "help track survivors while attacking.", Callback = F.setEnabled })
		:AddKeyPicker("KillerAttackAimKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Attack Aim" })
	AttackBox:AddSlider("KillerAttackAimFOV", { Text = "FOV Radius", Default = 180, Min = 25, Max = 180, Rounding = 0, Callback = F.setFOV })
	AttackBox:AddSlider("KillerAttackAimSmoothness", { Text = "Smoothness", Default = 6, Min = 1, Max = 20, Rounding = 0, Callback = F.setSmoothness })
	AttackBox:AddSlider("KillerAttackAimDistance", { Text = "Max Distance", Default = 30, Min = 5, Max = 60, Rounding = 0, Callback = F.setDistance })
	AttackBox:AddToggle("KillerAttackAimOnlyAttack", { Text = "Only While Attacking", Default = true, Tooltip = "assist only while holding attack or during the attack animation.", Callback = F.setOnlyAttack })
	AttackBox:AddToggle("KillerAttackAimStick", { Text = "Stick During Attack", Default = true, Tooltip = "keep the same target during an attack.", Callback = F.setStick })
	AttackBox:AddToggle("KillerAttackAimPrediction", { Text = "Movement Prediction", Default = true, Tooltip = "help follow moving survivors.", Callback = F.setPrediction })
	AttackBox:AddToggle("KillerAttackAimShowFOV", { Text = "Show FOV", Default = false, Callback = F.setShowFOV })
	AttackBox:AddDropdown("KillerAttackAimPart", { Text = "Aim Part", Values = M.AimParts, Default = "HumanoidRootPart", Callback = F.setAimPart })
	onUnloadOff(F.setEnabled)
end)

feature("Mark Aim", function()
	local M = Modules.MarkAim()
	local F = M.new(baseD())
	local D0 = M.Defaults
	HiddenBox:AddToggle("HiddenMarkSilentAim", { Text = "Mark Silent Aim", Default = false, Tooltip = "steer the mark lunge at a survivor near your crosshair.", Callback = F.setEnabled })
		:AddKeyPicker("HiddenMarkSilentAimKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Mark Silent Aim" })
	HiddenBox:AddToggle("HiddenMarkAutoSkill", { Text = "Auto Skill", Default = false, Tooltip = "automatically use mark when a survivor is in range and the dash path is clear.", Callback = F.setAutoSkill })
	HiddenBox:AddToggle("HiddenMarkSnapline", { Text = "Snapline", Default = true, Tooltip = "show the selected target line and ring; fill only when within mark range.", Callback = F.setSnapline })
		:AddColorPicker("HiddenMarkLineColor", { Default = D0.HiddenMarkLineColor, Title = "line color", Callback = F.setLineColor })
		:AddColorPicker("HiddenMarkFillColor", { Default = D0.HiddenMarkFillColor, Title = "fill color", Callback = F.setFillColor })
		:AddColorPicker("HiddenMarkOutlineColor", { Default = D0.HiddenMarkOutlineColor, Title = "outline color", Callback = F.setOutlineColor })
	HiddenBox:AddSlider("HiddenMarkFOV", { Text = "FOV", Default = 180, Min = 1, Max = 180, Rounding = 0, Tooltip = "adjust the mark targeting area.", Callback = F.setFOV })
	HiddenBox:AddSlider("HiddenMarkDistance", { Text = "Max Distance", Default = 41, Min = 5, Max = 41, Rounding = 0, Tooltip = "set the maximum mark targeting distance.", Callback = F.setDistance })
	onUnloadOff(F.setEnabled)
	onUnloadOff(F.setAutoSkill)
end)

feature("Chain Aim", function()
	local M = Modules.ChainAim()
	local F = M.new(baseD({ getScreenBox = getScreenBox }))
	local D0 = M.Defaults
	local maxRange = 100
	pcall(function()
		maxRange = require(ReplicatedStorage.Modules.Killers.Butcher:WaitForChild("ChainProjectile", 5)).MAX_RANGE or maxRange
	end)
	ButcherBox:AddToggle("ButcherAutoChain", { Text = "Auto Chain", Default = false, Tooltip = "throw a chain at a visible survivor in range when the ability is ready.", Callback = F.setAutoChain })
	ButcherBox:AddToggle("ButcherChainSilentAim", { Text = "Chain Silent Aim", Default = false, Tooltip = "help aim chain throws at your selected survivor.", Callback = F.setSilentAim })
		:AddKeyPicker("ButcherChainKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Chain Silent Aim" })
	ButcherBox:AddSlider("ButcherChainFOV", { Text = "FOV", Default = 180, Min = 1, Max = 180, Rounding = 0, Tooltip = "adjust the chain targeting area.", Callback = F.setFOV })
	ButcherBox:AddToggle("ButcherChainDrawFOV", { Text = "Draw FOV", Default = false, Tooltip = "show the chain targeting area around the crosshair.", Callback = F.setDrawFOV })
	ButcherBox:AddToggle("ButcherChainSnapline", { Text = "Snapline", Default = false, Tooltip = "highlight your selected chain target.", Callback = F.setSnapline })
		:AddColorPicker("ButcherChainLineColor", { Default = D0.ButcherChainLineColor, Title = "line color", Callback = F.setLineColor })
		:AddColorPicker("ButcherChainFillColor", { Default = D0.ButcherChainFillColor, Title = "fill color", Callback = F.setFillColor })
		:AddColorPicker("ButcherChainOutlineColor", { Default = D0.ButcherChainOutlineColor, Title = "outline color", Callback = F.setOutlineColor })
	ButcherBox:AddToggle("ButcherChainedIndicator", { Text = "Chained Indicator", Default = false, Tooltip = "show an icon above survivors caught by a chain.", Callback = F.setIndicator })
		:AddColorPicker("ButcherChainedIndicatorColor", { Default = D0.ButcherChainedIndicatorColor, Title = "indicator color", Callback = F.setIndicatorColor })
	ButcherBox:AddDropdown("ButcherChainTargetPriority", { Text = "Target Priority", Values = { "Nearest", "Farthest" }, Default = "Nearest", Callback = F.setPriority })
	ButcherBox:AddSlider("ButcherChainMaxDistance", { Text = "Max Distance", Default = maxRange, Min = 1, Max = maxRange, Rounding = 0, Tooltip = "set the maximum chain targeting distance.", Callback = F.setMaxDistance })
	onUnloadOff(F.setAutoChain)
	onUnloadOff(F.setSilentAim)
end)

feature("Traps", function()
	local M = Modules.Traps()
	local F = M.new(baseD({ CollectionService = CollectionService }))
	local disarmDefault = M.Defaults.AutoDisarmTrapColor
	if type(disarmDefault) == "table" then
		disarmDefault = Color3.new(disarmDefault[1] or 0, disarmDefault[2] or 0, disarmDefault[3] or 0)
	end
	SurvUtility:AddToggle("AutoDisarmTrap", { Text = "Auto Disarm Trap", Default = false, Tooltip = "automatically disarm nearby butcher traps and highlight the active target.", Callback = F.setAutoDisarm })
		:AddColorPicker("AutoDisarmTrapColor", { Default = disarmDefault, Title = "disarm target color", Callback = function(color)
			if type(color) == "table" then
				color = Color3.new(color[1] or 0, color[2] or 0, color[3] or 0)
			end
			F.setColor(color)
		end })
	SurvUtility:AddToggle("BypassTrap", { Text = "Bypass Trap", Default = false, Tooltip = "automatically help you escape butcher traps.", Callback = F.setBypass })
	SurvUtility:AddDropdown("BypassTrapMovementMode", { Text = "Movement Mode", Values = { "Lock", "Unlock" }, Default = "Unlock", Tooltip = "lock keeps native trap movement restrictions. unlock releases local body movement while escape runs.", Visible = false, Callback = F.setMovementMode })
	onUnloadOff(F.setAutoDisarm)
	onUnloadOff(F.setBypass)
end)


-- Wave 3: aim hooks (throw / twist of fate / veil) and the veil spear helpers -----------------------------------------------------

local S = hub -- stands in for the original's shared settings table (_G.GameFeatureState)

local NamedColors = { white = Color3.new(1, 1, 1), red = Color3.new(1, 0.2549019753932953, 0.29411765933036804), orange = Color3.new(1, 0.7215686440467834, 0.20000000298023224) }
local function toColor(v)
	if type(v) == "string" then return NamedColors[v] end
	if type(v) == "table" then return Color3.new(v[1], v[2], v[3]) end
	return v
end

local ControlTexts = { SpearAimPart = "Aim Part", SpearSnapline = "Snapline" }
local PREMIUM_NOTE = "" -- premium locks removed

-- builds the controls of a module from its `M.Controls` data. (premium locks removed — all free)
local function buildControls(box, list, callbacks, values)
	local made = {}
	for _, c in ipairs(list) do
		local cb = c.Callback and callbacks[c.Callback] or nil
		local opts = {
			Text = c.Text or ControlTexts[c.Flag] or c.Flag,
			Tooltip = c.Tooltip,
			Callback = cb,
			Disabled = nil,
			Visible = (c.VisibleWhen ~= nil) and false or nil,
		}
		local parent = c.Parent and made[c.Parent] or nil
		local control
		if c.Kind == "Toggle" then
			opts.Default = c.Default == true
			control = box:AddToggle(c.Flag, opts)
		elseif c.Kind == "Slider" then
			opts.Default, opts.Min, opts.Max = c.Default, c.Min, c.Max
			opts.Rounding, opts.Suffix, opts.Compact = c.Rounding, c.Suffix, c.Compact
			control = box:AddSlider(c.Flag, opts)
		elseif c.Kind == "Dropdown" then
			opts.Values = c.Values or (values and values[c.ValuesFrom]) or {}
			opts.Default, opts.Searchable = c.Default, c.Searchable
			control = box:AddDropdown(c.Flag, opts)
		elseif c.Kind == "Button" then
			control = box:AddButton({ Text = opts.Text, Tooltip = opts.Tooltip, Func = cb })
		elseif c.Kind == "KeyPicker" then
			local host = parent or box:AddLabel(opts.Text)
			control = host:AddKeyPicker(c.Flag, { Default = c.Default or "None", Text = c.Text or opts.Text, Mode = c.Mode or "Toggle", SyncToggleState = c.SyncToggleState })
		elseif c.Kind == "ColorPicker" then
			local host = parent or box:AddLabel(c.Title or opts.Text)
			control = host:AddColorPicker(c.Flag, { Default = toColor(c.Default) or Color3.new(1, 1, 1), Title = c.Title, Callback = cb })
		end
		if c.Flag then made[c.Flag] = control end
	end
	return made
end

-- tracer beam styling (the original's library.StyleTracerBeam / TracerEffects, native 41 + 114 and the texture table in the host)
local Styler = { TracerWidth = 0.35 }
local TracerTextures = {
	lightning = "rbxassetid://446111271", beam = "rbxassetid://12781852245", heartrate = "rbxassetid://5830549480",
	chain = "rbxassetid://9632168658", glitch = "rbxassetid://8089467613", swirl = "rbxassetid://5638168605", neon = "rbxassetid://6361963422",
	arrow1 = "rbxassetid://17476697388", bullets1 = "rbxassetid://9841273413", bullets2 = "rbxassetid://1858602290",
	laser1 = "rbxassetid://6091329339", laser2 = "rbxassetid://116093865393953", pattern1 = "rbxassetid://16892453445",
	pattern2 = "rbxassetid://9632168313", ray1 = "rbxassetid://14715282464", ray2 = "http://www.roblox.com/asset/?id=446111271",
	["none (solid)"] = "",
}
Styler.TracerEffects = { "Classic", "lightning", "beam", "heartrate", "chain", "glitch", "swirl", "neon", "arrow1", "bullets1", "bullets2",
	"laser1", "laser2", "pattern1", "pattern2", "ray1", "ray2", "none (solid)" }
function Styler.StyleTracerBeam(beam, effect, color)
	beam.Texture = TracerTextures[effect] or ""
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 3
	beam.TextureSpeed = 3
	beam.Brightness = 4
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.FaceCamera = true
	local lighter = color:Lerp(Color3.new(1, 1, 1), 0.35)
	beam.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(0.5, lighter), ColorSequenceKeypoint.new(1, color) })
end
Library.StyleTracerBeam = Styler.StyleTracerBeam
Library.TracerEffects = Styler.TracerEffects


local VeilF, ToFF, VeilTail

feature("Veil Silent Aim", function()
	local M = Modules.VeilSilentAim()
	M.applyDefaults(S)
	VeilF = M.new(baseD({
		settings = S, options = Controls, library = Library,
		getTofRemote = function()
			if not ToFF then return nil end
			if ToFF.getEquippedItem(LocalPlayer.Character) then return ToFF.getFireRemote() end
			return nil
		end,
		tofRedirect = function(args) if ToFF then return ToFF.redirect(args) end end,
		executor = {
			hookmetamethod = hookmetamethod, getnamecallmethod = getnamecallmethod, setnamecallmethod = setnamecallmethod,
			newcclosure = newcclosure, Drawing = Drawing,
		},
	}))
	VeilF.publish()
	VeilF.connect()
	-- same order as the original card: ... priority, gravity, speed, snapline, [tracer], through the veil
	local first, last = {}, nil
	local bySpeed, byGravity
	for _, c in ipairs(M.Controls) do
		if c.Flag == "SpearThruWall" then last = c
		elseif c.Flag == "SpearSpeed" then bySpeed = c
		elseif c.Flag == "SpearGravity" then byGravity = c
		else first[#first + 1] = c end
	end
	local ordered = {}
	for _, c in ipairs(first) do
		if c.Flag == "SpearSnapline" then
			ordered[#ordered + 1] = byGravity
			ordered[#ordered + 1] = bySpeed
		end
		ordered[#ordered + 1] = c
	end
	local made = buildControls(SpearBox, ordered, VeilF.callbacks)
	if made.SpearFOV then made.SpearFOV:SetVisible(false) end -- shown only while the toggle is on, like the original
	if made.SpearShowFOV then made.SpearShowFOV:SetVisible(false) end
	VeilTail = function() buildControls(SpearBox, { last }, VeilF.callbacks) end
	Cleanups[#Cleanups + 1] = function() S.SpearAimbotEnabled = false end
end)


feature("Flashlight Suite", function()
	local Suite = Modules.FlashlightSuite()
	local tools = Suite.new(baseD({
		Players = Players,
		LocalPlayer = LocalPlayer,
		RunService = RunService,
		UserInputService = UserInputService,
		ReplicatedStorage = ReplicatedStorage,
		isKiller = isKiller,
		getRole = getRole,
		library = Library,
		gui = (typeof(gethui) == "function" and gethui()) or nil,
		isStunShown = function(player)
			-- lift blind icon when a stun indicator is already shown for this killer
			return false
		end,
	}))

	FlashlightBox:AddToggle("FlashlightAimbot", {
		Text = "Flashlight Aimbot",
		Default = false,
		Tooltip = "aim the camera and flashlight arm at the killer nearest your view while shining.",
		Callback = function(value)
			tools.aimbot.setEnabled(value == true)
		end,
	})

	local blindToggle = FlashlightBox:AddToggle("KillerBlindIndicator", {
		Text = "Killer Blind Indicator",
		Default = false,
		Tooltip = "show an icon above blinded killers.",
		Callback = function(value)
			tools.blind.setEnabled(value == true)
		end,
	})
	blindToggle:AddColorPicker("KillerBlindIndicatorColor", {
		Default = Color3.new(1, 1, 1),
		Title = "blind indicator color",
		Transparency = 0,
		Callback = function(color)
			if type(color) == "table" then
				color = Color3.new(color[1] or 1, color[2] or 1, color[3] or 1)
			end
			tools.blind.setColor(color)
		end,
	})

	Cleanups[#Cleanups + 1] = function()
		pcall(function() tools.stop() end)
	end
end)


feature("Riot Shield Suite", function()
	local ShieldM = Modules.RiotShieldSuite()
	local F = ShieldM.new(baseD({
		Players = Players,
		LocalPlayer = LocalPlayer,
		RunService = RunService,
		ReplicatedStorage = ReplicatedStorage,
		UserInputService = UserInputService,
		CollectionService = CollectionService,
		library = Library,
		notify = function(text, seconds)
			pcall(function() Library:Notify(text, seconds or 3) end)
		end,
		setToggle = function(flag, value)
			local t = Toggles and Toggles[flag]
			if t and t.SetValue then
				pcall(function() t:SetValue(value == true) end)
			end
		end,
	}))

	RiotShieldBox:AddToggle("AutoRiotShield", {
		Text = "Auto Trigger",
		Default = false,
		Tooltip = "start a shield rush when a killer is in range and passes the checks.",
		Callback = function(value)
			F.setAutoTrigger(value == true)
		end,
	})
	RiotShieldBox:AddToggle("RiotShieldVisibleCheck", {
		Text = "Visible Check",
		Default = true,
		Tooltip = "only trigger on a clear, level, roughly faced target.",
		Callback = function(value)
			F.setVisibleCheck(value == true)
		end,
	})
	RiotShieldBox:AddSlider("AutoRiotShieldDistance", {
		Text = "Trigger Distance",
		Default = 50,
		Min = 5,
		Max = 100,
		Rounding = 0,
		Suffix = " studs",
		Callback = function(value)
			F.setTriggerDistance(value)
		end,
	})
	RiotShieldBox:AddToggle("RiotShieldAutoAim", {
		Text = "Auto Aim Rush",
		Default = false,
		Tooltip = "steer manual or automatic rushes toward the nearest killer around obstacles.",
		Callback = function(value)
			F.setAimRush(value == true)
		end,
	})

	Cleanups[#Cleanups + 1] = function()
		pcall(function() F.unload() end)
	end
end)

feature("Twist of Fate", function()
	local M = Modules.TwistOfFate()
	M.applyDefaults(S)
	ToFF = M.new(baseD({
		settings = S, options = Controls, library = Library, CollectionService = CollectionService,
		installHook = function(kind) return VeilF ~= nil and VeilF.installSilentAimHook(kind) or false end,
	}))
	local cb = ToFF.callbacks
	-- all ToF controls free (premium locks removed)
	ToFBox:AddToggle("ToF_ShootEverywhere", { Text = "Shoot Everywhere", Default = false, Tooltip = "fire the twist of fate item without the usual block states.", Callback = cb.shootEverywhere })
	ToFBox:AddToggle("ToF_SilentAim", { Text = "Silent Aim", Default = false, Tooltip = "redirect twist of fate shots toward the selected targets.", Callback = cb.silentAim })
	ToFBox:AddDropdown("ToF_TargetMode", { Text = "Target", Values = { "Killer", "Survivor", "Zombie" }, Multi = true, Default = { "Killer" }, Tooltip = "which target types silent aim may select.", Callback = cb.target })
	ToFBox:AddDropdown("ToF_PriorityMode", { Text = "Priority", Values = { "Killer", "Survivor", "Zombie" }, Default = nil, AllowNull = true, Tooltip = "choose which target type to prioritize.", Callback = cb.priority })
	ToFBox:AddDropdown("ToF_AimPart", { Text = "Aim Part", Values = { "Head", "HumanoidRootPart", "UpperTorso", "LowerTorso" }, Default = "HumanoidRootPart", Tooltip = "body part the shot is aimed at.", Callback = cb.aimPart })
	ToFBox:AddToggle("ToF_ShowFOV", { Text = "Show FOV Circle", Default = false, Tooltip = "draw the silent aim FOV circle.", Callback = cb.showFov })
		:AddColorPicker("ToF_FOVColor", { Default = Color3.new(1, 1, 1), Title = "fov circle color", Transparency = 0 })
	ToFBox:AddSlider("ToF_FOVDeg", { Text = "FOV", Default = 180, Min = 1, Max = 180, Rounding = 0, Suffix = " deg", Tooltip = "silent aim field of view.", Callback = cb.fov })
	ToFBox:AddToggle("ToF_SnapLine", { Text = "Snap Line", Default = false, Tooltip = "draw a snapline to the current target.", Callback = cb.snapLine })
	ToFBox:AddToggle("ToF_HitSound", { Text = "Hit Sound", Default = false, Tooltip = "play a hit sound on successful redirects.", Callback = cb.hitSound })
	ToFBox:AddDropdown("ToF_HitSoundSelect", { Text = "Hit Sound Select", Values = { "skeet", "bell" }, Default = "skeet", Tooltip = "hit sound preset.", Callback = cb.hitSoundSelect })
	ToFBox:AddToggle("ToF_BulletTracer", { Text = "Bullet Tracer", Default = false, Tooltip = "show a short tracer on redirected shots.", Callback = cb.bulletTracer })
		:AddColorPicker("ToF_TracerColor", { Default = Color3.new(1, 0.196, 0.196), Title = "tracer color", Transparency = 0 })
	ToFBox:AddDropdown("ToF_TracerEffect", { Text = "Tracer Effect", Values = Styler.TracerEffects, Default = "Classic", Tooltip = "tracer style.", Callback = cb.tracerEffect })
	Cleanups[#Cleanups + 1] = function() ToFF.unload() end
end)

feature("Throw Silent Aim", function()
	local M = Modules.ThrowSilentAim()
	local F = M.new(baseD({ drawing = Drawing, executor = {
		hookmetamethod = hookmetamethod, getrawmetatable = getrawmetatable, newcclosure = newcclosure,
		getnamecallmethod = getnamecallmethod, setnamecallmethod = setnamecallmethod,
	} }))
	local D0 = M.Defaults
	CureBox:AddToggle("CureThrowAim", { Text = "Throw Silent Aim", Default = false, Tooltip = "aim flask throws at the survivor closest to your crosshair.", Callback = F.setEnabled })
		:AddKeyPicker("CureThrowAimKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Throw Silent Aim" })
	CureBox:AddSlider("CureThrowAimFOV", { Text = "FOV", Default = 180, Min = 1, Max = 180, Rounding = 0, Compact = true, Callback = F.setFov })
	CureBox:AddSlider("CureThrowAimDistance", { Text = "Max Distance", Default = 60, Min = 5, Max = 100, Rounding = 0, Compact = true, Callback = F.setMaxDistance })
	CureBox:AddToggle("CureThrowAimPrediction", { Text = "Movement Prediction", Default = true, Callback = F.setPrediction })
	CureBox:AddToggle("CureThrowSnapline", { Text = "Snapline", Default = true, Callback = F.setSnapline })
		:AddColorPicker("CureThrowSnaplineLineColor", { Default = D0.LineColor, Title = "snapline line color", Callback = F.setLineColor })
		:AddColorPicker("CureThrowSnaplineFillColor", { Default = D0.FillColor, Title = "snapline fill color", Callback = F.setFillColor })
		:AddColorPicker("CureThrowSnaplineOutlineColor", { Default = D0.OutlineColor, Title = "snapline outline color", Callback = F.setOutlineColor })
	onUnloadOff(F.setEnabled)
	Cleanups[#Cleanups + 1] = function() F.unload() end
end)


feature("Auto Crouch Abysswalker", function()
	local M = Modules.AutoCrouchAbysswalker()
	local F = M.new(baseD({
		Players = Players,
		LocalPlayer = LocalPlayer,
		RunService = RunService,
		UserInputService = UserInputService,
		ReplicatedStorage = ReplicatedStorage,
		library = Library,
		getRole = getRole,
		isKiller = isKiller,
		settings = S,
		notify = function(text, seconds)
			pcall(function() Library:Notify(text, seconds or 3) end)
		end,
		setToggle = function(flag, value)
			local t = Toggles and Toggles[flag]
			if t and t.SetValue then
				pcall(function() t:SetValue(value == true) end)
			end
		end,
	}))

	SurvAbility:AddToggle("AutoCrouchDodge", {
		Text = "Auto Crouch Abysswalker",
		Default = false,
		Tooltip = M.Control.Tooltip or "automatically crouch against nearby abysswalker slashes.",
		Callback = function(value)
			F.setEnabled(value == true)
		end,
	})

	local removing = LocalPlayer.CharacterRemoving:Connect(function()
		pcall(F.characterRemoving)
	end)
	Cleanups[#Cleanups + 1] = function()
		pcall(function() removing:Disconnect() end)
		pcall(function() F.unload() end)
	end
end)

feature("Auto Dodge Veil Spear", function()
	local M = Modules.AutoDodge()
	local F = M.new(baseD({ settings = S, library = Library, options = Controls, host = hub }))
	local made = buildControls(SurvAbility, M.Controls, F.callbacks)
	S.AutoDodgeVeilSpearMode = made.AutoDodgeVeilSpearMode
	Cleanups[#Cleanups + 1] = function() F.stop() end
end)

feature("Veil Spear Tracer", function()
	local M = Modules.SpearTracer()
	local F = M.new(baseD({ settings = S, library = Library, styler = Styler }))
	local made = buildControls(SpearBox, M.Controls, F.callbacks, Styler)
	S.VeilSpearTracerEffect = made.VeilSpearTracerEffect
	Cleanups[#Cleanups + 1] = function() F.stop() end
end)

if VeilTail then pcall(VeilTail) end

feature("Veil Spear Warning", function()
	local M = Modules.SpearWarning()
	local F = M.new(baseD({ settings = S, library = Library, styler = Styler, options = Controls }))
	local made = buildControls(SurvUtility, M.Controls, F.callbacks, Styler)
	S.VeilSpearWarningEffect = made.VeilSpearWarningEffect
	Cleanups[#Cleanups + 1] = function() F.stop() end
end)

-- Survivor core: Auto Parry (Dagger card) and Auto Drop Pallet ----------------------------------------------------------------

local function palletOf(point) -- the pallet a drop point belongs to (same rule the game's proximity helper uses)
	local owner = point.Parent
	if owner and owner.Name == "Intact" and owner.Parent and owner.Parent:IsA("Model") then
		return owner.Parent
	end
	return owner
end

-- the survivor "doing an action" test (native 59 of the original)
local function isDoingAction()
	local character = LocalPlayer.Character
	if not character then return false end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local tagged = false
	pcall(function() tagged = CollectionService:HasTag(root, "doing action") end)
	if tagged then return true end
	for _, name in ipairs({ "IsCarried", "IsHooked", "Interacting", "IsBeingHealed", "Healing" }) do
		if character:GetAttribute(name) then return true end
	end
	local check = character:FindFirstChild("CheckInterractable")
	if check then
		for _, name in ipairs({ "isVaulting", "isSliding", "isDroppingPallet", "isRepairing", "isHealing", "isUnhooking", "isExiting" }) do
			if check:GetAttribute(name) then return true end
		end
	end
	return false
end

local function colorOption(owner, flag, title, default, transparency, apply)
	owner:AddColorPicker(flag, { Default = default, Transparency = transparency or 0, Title = title })
	local picker = Options[flag]
	apply(picker.Value or default, picker.Transparency or transparency or 0)
	picker:OnChanged(function() apply(picker.Value, picker.Transparency or 0) end)
	return picker
end

feature("Auto Parry", function()
	local M = Modules.AutoParry()
	for key, value in pairs(M.newState()) do
		if S[key] == nil then S[key] = value end
	end
	local helpers = {}
	local F = M.new({
		settings = S, helpers = helpers, Players = Players, LocalPlayer = LocalPlayer, getRole = getRole, isKiller = isKiller,
		lifecycle = Library, isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
		Library = Library, Options = Controls, ReplicatedStorage = ReplicatedStorage, RunService = RunService, TweenService = service("TweenService"),
	})
	F.installHelpers()
	F.publish() -- also sets hub._ClassifyAttackTrack / hub._DetectKillerType, which Auto Drop Pallet reads
	F.hookCharacterRemoving(function(fn) Library:OnUnload(fn) end)

	local toggle = DaggerBox:AddToggle("AutoParry", { Text = "Auto Parry", Default = false, Tooltip = M.Controls[1].Tooltip, Callback = F.callbacks.AutoParry })
	toggle:AddKeyPicker("AutoParryKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Auto Parry" })
	colorOption(toggle, "ParryRadiusFillColor", "radius fill", Theme.AccentColor, 0.85, function(c, a) S.ParryRadiusFillColor, S.ParryRadiusFillTransparency = c, a end)
	colorOption(toggle, "ParryRadiusOutlineColor", "radius outline", Theme.AccentColor, 0, function(c, a) S.ParryRadiusOutlineColor, S.ParryRadiusOutlineTransparency = c, a end)
	S.AutoParryDistance = 15
	DaggerBox:AddSlider("AutoParryDistance", { Text = "Parry Detection Range", Default = 15, Min = 5, Max = 30, Rounding = 0, Suffix = " studs", Tooltip = M.Controls[5].Tooltip, Callback = F.callbacks.AutoParryDistance })
	DaggerBox:AddDropdown("ParryKillerAbility", { Text = "Parry Killer Ability", Values = { "Jeff", "Hidden", "Masked", "Abysswalker" }, Default = {}, Multi = true, Tooltip = M.Controls[6].Tooltip, Callback = F.callbacks.ParryKillerAbility })
	DaggerBox:AddDropdown("AutoParryMode", { Text = "Parry Mode", Values = { "Animation", "No Animation" }, Default = "Animation", Tooltip = M.Controls[7].Tooltip, Callback = F.callbacks.AutoParryMode })
	DaggerBox:AddToggle("FakeHitGuard", { Text = "Fake Hit Guard", Default = true, Tooltip = M.Controls[8].Tooltip, Callback = F.callbacks.FakeHitGuard })
	local face = DaggerBox:AddToggle("FaceKillerCheck", { Text = "Face Killer", Default = true, Tooltip = M.Controls[9].Tooltip, Callback = F.callbacks.FaceKillerCheck })
	colorOption(face, "FaceKillerColor", "face killer cone", Theme.AccentColor, 0.6, function(c, a) S.FaceKillerColor, S.FaceKillerTransparency = c, a end)
	DaggerBox:AddSlider("FaceKillerSensitivity", { Text = "Face Killer Sensitivity", Default = 0.5, Min = -1, Max = 1, Rounding = 2, Tooltip = M.Controls[11].Tooltip, Callback = F.callbacks.FaceKillerSensitivity })
	S.FaceKillerCheck, S.FaceKillerSensitivity, S.FakeHitGuardEnabled = true, 0.5, true
	local fake = DaggerBox:AddToggle("FakeParry", { Text = "Fake Parry", Default = false, Tooltip = M.Controls[12].Tooltip, Callback = F.callbacks.FakeParry })
	fake:AddKeyPicker("FakeParryKey", { Default = "None", Mode = "Toggle", Text = "Fake Parry" })
	Options.FakeParryKey:OnClick(function() F.callbacks.FakeParryKey(true) end)
	local StunM = Modules.StunIndicator()
	local StunF = StunM.new(baseD({}))
	DaggerBox:AddToggle("ParryStunIndicator", { Text = "Parry Stun Indicator", Default = false, Tooltip = "shows the stun icon above a killer stunned by your parry.",
		Callback = function(v)
			local ok = StunF.setEnabled(v)
			if ok == false and Toggles.ParryStunIndicator and Toggles.ParryStunIndicator.Value then Toggles.ParryStunIndicator:SetValue(false) end
		end })
	Cleanups[#Cleanups + 1] = function() StunF.unload() end
	local warn_ = DaggerBox:AddToggle("RadiusWarning", { Text = "Radius Warning", Default = false, Tooltip = M.Controls[15].Tooltip, Callback = function(v) S.RadiusWarningEnabled = v end })
	colorOption(warn_, "RadiusWarningColor", "radius warning", Color3.fromRGB(255, 65, 75), 0, function(c) S.RadiusWarningColor = c end)

	local connection = RunService.Heartbeat:Connect(guard(F.heartbeat))
	Cleanups[#Cleanups + 1] = function()
		S.AutoParryEnabled = false
		connection:Disconnect()
		F.unload()
	end
end)


feature("Invisibility", function()
	local GhostM = Modules.InvisibilityGhost()
	local PartialM = Modules.InvisibilityPartial()

	local activeSession = nil
	local ghostApi = nil

	local function getSession()
		return activeSession
	end

	ghostApi = GhostM.new({
		RunService = RunService,
		flags = Controls, -- color pickers InvisFillColor / InvisOutlineColor once created
		getSession = getSession,
		workspace = workspace,
	})

	local function destroySession(session)
		if not session then return end
		for _, conn in ipairs(session.Connections or {}) do
			pcall(function() conn:Disconnect() end)
		end
		if session.Visual and session.Visual.Parent then
			pcall(function() session.Visual:Destroy() end)
		end
		if session.LocalTransparency then
			pcall(function() GhostM.restoreVisuals(session.LocalTransparency) end)
		end
		if session.Humanoid and session.Humanoid.Parent and session.Before ~= nil then
			pcall(function() session.Humanoid.HipHeight = session.Before end)
		end
		if session.Root and session.Root.Parent and session.BeforeSize then
			pcall(function() session.Root.Size = session.BeforeSize end)
		end
	end

	local core = {}
	function core.setActive(on, F)
		if on then
			if activeSession then
				return true
			end
			local character = LocalPlayer.Character
			if not character then return false end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local root = character:FindFirstChild("HumanoidRootPart")
			if not humanoid or not root then return false end

			local session = {
				Character = character,
				Root = root,
				Humanoid = humanoid,
				Connections = {},
				LocalTransparency = {},
				Before = humanoid.HipHeight,
				Applied = PartialM.HipHeight or -2,
				BeforeSize = root.Size,
				AppliedSize = root.Size,
				Normal = nil,
				Elapsed = 0,
			}
			pcall(function()
				humanoid.HipHeight = session.Applied
			end)
			local ok, err = pcall(function()
				ghostApi.create(session)
			end)
			if not ok then
				pcall(function() humanoid.HipHeight = session.Before end)
				Library:Notify("invisibility ghost failed: " .. tostring(err), 4)
				return false
			end
			-- seed look packet if possible
			if F and F.buildLookArgs then
				session.Normal = F.buildLookArgs(character, root)
			end
			activeSession = session
			if F and F.S then
				F.S.session = session
			end
			return true
		end
		-- off
		local session = activeSession
		activeSession = nil
		if F and F.S then
			F.S.session = nil
		end
		destroySession(session)
		return true
	end

	function core.step(F)
		if not F or not F.state then return end
		if not F.state.Enabled then return end
		if F.state.Active then
			if not F.isIdle() then
				F.setActive(false)
			end
		else
			if F.isIdle() then
				F.setActive(true)
			end
		end
	end

	local F = PartialM.new({
		LocalPlayer = LocalPlayer,
		RunService = RunService,
		ReplicatedStorage = ReplicatedStorage,
		game = game,
		workspace = workspace,
		library = Library,
		isBlocked = function()
			return false
		end,
		canEnable = function()
			return true -- no premium gate
		end,
		flags = hub,
		genv = genv,
		executor = {
			getnamecallmethod = getnamecallmethod,
			setnamecallmethod = setnamecallmethod,
			hookmetamethod = hookmetamethod,
			newcclosure = newcclosure,
		},
		core = core,
	})

	-- UI on Survivor > Combat > Exploit (matches original layout)
	local toggle = SurvExploit:AddToggle("UndergroundInvisToggle", {
		Text = "Invisibility",
		Default = false,
		Tooltip = PartialM.ToggleTooltip or "automatically hide while idle; moving or interacting makes you visible.",
		Callback = function(value)
			F.setEnabled(value == true)
		end,
	})
	toggle:AddColorPicker("InvisFillColor", {
		Default = Color3.new(0, 0.6666666865348816, 1),
		Title = "visual fill color",
		Transparency = 0.5,
	})
	toggle:AddColorPicker("InvisOutlineColor", {
		Default = Color3.new(1, 1, 1),
		Title = "visual outline color",
		Transparency = 0,
	})
	toggle:AddKeyPicker("UndergroundInvisKey", {
		Default = "None",
		Mode = "Toggle",
		SyncToggleState = true,
		Text = "Invisibility",
	})

	Cleanups[#Cleanups + 1] = function()
		pcall(function() F.unload() end)
		destroySession(activeSession)
		activeSession = nil
	end
end)

feature("Auto Drop Pallet", function()
	local M = Modules.AutoDropPallet()
	local Survivors = ReplicatedStorage:WaitForChild("Modules", 5):WaitForChild("Survivors", 5)
	local F = M.new(baseD({
		Players = Players, CollectionService = CollectionService,
		actionLocks = require(Survivors:WaitForChild("ActionLocks", 5)),
		survivorActions = require(Survivors:WaitForChild("SurvivorActions", 5)),
		proximity = require(Survivors:WaitForChild("SurvivorProximity", 5)),
		actions = { IsDoingAction = isDoingAction },
		palletOf = palletOf,
	}))
	local toggle = SurvDrop:AddToggle("AutoDropPallet", { Text = "Auto Drop Pallet", Default = false, Tooltip = "drop a nearby pallet automatically when a killer approaches.", Callback = F.setEnabled })
	SurvDrop:AddDropdown("AutoDropPalletTrigger", { Text = "Trigger", Values = M.TriggerValues, Default = M.Defaults.AutoDropPalletTrigger, Tooltip = "choose when a nearby killer triggers the pallet.", Callback = F.setTrigger })
	SurvDrop:AddToggle("AutoDropPalletFacing", { Text = "Check Killer Facing", Default = false, Tooltip = "only drop when the killer faces the pallet.", Callback = F.setFacing })
	SurvDrop:AddSlider("AutoDropPalletRange", { Text = "Trigger Range", Default = M.Defaults.AutoDropPalletRange, Min = M.RangeSlider.Min, Max = M.RangeSlider.Max, Rounding = M.RangeSlider.Rounding, Suffix = " " .. M.RangeSlider.Suffix, Tooltip = "set the killer radius around the pallet; on attack adds two studs.", Callback = F.setRange })
	SurvDrop:AddDropdown("AutoDropPalletMode", { Text = "Drop Mode", Values = M.ModeValues, Default = M.Defaults.AutoDropPalletMode, Callback = F.setMode })
	hub.AutoDropPalletMode = M.Defaults.AutoDropPalletMode
	Cleanups[#Cleanups + 1] = function() F.reset() end
end)

-- Misc exploit stubs (invisibility lives under Survivor > Combat > Exploit)
do
	local ExploitBox = card(Tabs.Misc, 2, "Exploit", "shield-half")
	ExploitBox:AddToggle("UnlockAllSkinsLocal", { Text = "Unlock All Skins", Default = false, Tooltip = "local skins unlock (logic not recovered in this rebuild wave)." })

	local TeleportBox = Tabs.Teleport:AddLeftGroupbox("Generator Teleport", "settings")
	local tp = TeleportBox:AddToggle("TPGeneratorKey", { Text = "TP Generator Keybind", Default = false, Tooltip = "teleport to generators (logic not recovered in this rebuild wave)." })
	pcall(function()
		tp:AddKeyPicker("TPGeneratorKeyPicker", { Default = "None", Mode = "Hold", Text = "TP Generator", SyncToggleState = false })
	end)
end

-- Anti-Aim tab -------------------------------------------------------------------------------------------------------------------

feature("Anti-Aim", function()
	local M = Modules.AntiAim()
	local F = M.new(baseD({ options = Controls }))
	local box = AntiAimBox
	local cb = F.callbacks
	box:AddToggle("AntiAim", { Text = "Anti-Aim", Default = false, Tooltip = "confuse other players' aim", Callback = cb.AntiAim })
		:AddKeyPicker("AntiAimKey", { Default = "None", Mode = "Hold", SyncToggleState = true, Text = "Anti-Aim" })
	box:AddToggle("RapidAAChange", { Text = "Rapid AA Mode Switch", Default = false, Tooltip = "cycle anti-aim modes rapidly", Callback = cb.RapidAAChange })
	box:AddDropdown("AntiAimMode", { Values = M.ModeValues, Default = "Spin", Tooltip = "pick how your angle behaves", Callback = cb.AntiAimMode })
	box:AddSlider("AntiAimSpeed", { Text = "Speed (Spin/Jitter)", Default = 1000, Min = 100, Max = 5000, Rounding = 0, Suffix = " deg/frame", Compact = true, Callback = cb.AntiAimSpeed })
	box:AddDropdown("PitchPreset", { Text = "Pitch Preset", Values = M.PitchPresets, Default = "None", Tooltip = "preset pitch angles", Callback = cb.PitchPreset })
	box:AddSlider("PitchSlider", { Text = "Custom Pitch", Default = 0, Min = -90, Max = 90, Rounding = 0, Suffix = " deg", Compact = true, Tooltip = "pitch angle, negative looks down", Callback = cb.PitchSlider })
	box:AddSlider("YawSlider", { Text = "Static Yaw (for Static mode)", Default = 0, Min = 0, Max = 360, Rounding = 0, Suffix = " deg", Compact = true, Tooltip = "yaw angle for static mode", Callback = cb.YawSlider })
	Cleanups[#Cleanups + 1] = function() F.callbacks.AntiAim(false) F.unload() end
end)

feature("Fake Lag", function()
	local M = Modules.FakeLag()
	local F = M.new(baseD({ Players = Players, Workspace = workspace, options = Options, toggles = Toggles }))
	local box = FakeLagBox
	local cb = F.callbacks
	box:AddToggle("FakeLag", { Text = "Fake Lag", Default = false, Tooltip = M.Tooltip, Callback = cb.FakeLag })
		:AddColorPicker("FakeLagChamsColor", { Default = M.DefaultColor, Title = M.ColorTitle, Transparency = M.DefaultTransparency, Callback = cb.FakeLagChamsColor })
		:AddKeyPicker("FakeLagKey", { Default = "None", Mode = "Toggle", SyncToggleState = true, Text = "Fake Lag" })
	box:AddSlider("FakeLagInterval", { Text = "Lag Interval", Default = M.IntervalDefault, Min = M.IntervalMin, Max = M.IntervalMax, Rounding = 2, Suffix = "s", Compact = true, Tooltip = M.IntervalTooltip, Callback = cb.FakeLagInterval })
	Cleanups[#Cleanups + 1] = function() F.unload() end
end)

-- Settings tab ---------------------------------------------------------------------------------------------------------------

local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu", "wrench")
MenuGroup:AddToggle("KeybindMenuOpen", { Default = Library.KeybindFrame and Library.KeybindFrame.Visible or false, Text = "Open Keybind Menu", Callback = function(value)
	if Library.KeybindFrame then Library.KeybindFrame.Visible = value end
end })
MenuGroup:AddButton("Unload", function() Library:Unload() end)
MenuGroup:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "End", NoUI = true, Text = "Menu keybind" })
Library.ToggleKeybind = Options.MenuKeybind
MenuGroup:AddToggle("WatermarkVisible", { Text = "Show Watermark", Default = false, Tooltip = "show the menu watermark when supported." })

if ThemeManager and SaveManager then
	pcall(function()
		ThemeManager:SetLibrary(Library)
		SaveManager:SetLibrary(Library)
		SaveManager:IgnoreThemeSettings()
		SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
		ThemeManager:SetFolder("SixSenseRebuilt")
		SaveManager:SetFolder("SixSenseRebuilt")
		ThemeManager:SetDefaultTheme({
			BackgroundColor = Theme.BackgroundColor, MainColor = Theme.MainColor, OutlineColor = Theme.OutlineColor,
			AccentColor = Theme.AccentColor, FontColor = Theme.FontColor, FontFace = "GothamMedium",
		})
		SaveManager:BuildConfigSection(Tabs.Settings)
		ThemeManager:ApplyToTab(Tabs.Settings)
		SaveManager:LoadAutoloadConfig()
	end)
end

Library:OnUnload(function()
	for _, cleanup in ipairs(Cleanups) do pcall(cleanup) end
	genv.SixSenseRebuiltUnload = nil
end)
genv.SixSenseRebuiltUnload = function() Library:Unload() end

if #failures > 0 then
	Library:Notify("some features did not start: " .. table.concat(failures, "; "), 8)
else
	Library:Notify("rebuilt features loaded. menu key: End", 4)
end
