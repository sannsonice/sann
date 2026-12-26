-- Deobfuscated by anonymous :v | discord.gg/aisense
-- This isnt complete, didnt bother fixing the erorrs because its a loader

local tbl = {}
local str = "https://api.sixsense.lol/v1/library/sixsense-uilib/"
local tbl2 = { ["library.lua"] = true, ["addons/ThemeManager.lua"] = true }
local tbl3 = {}
local v = game:GetService("HttpService"):GenerateGUID(false)

local function fn(libraryPath, arg)
	local str2 = str .. libraryPath
	local str3

	if tbl2[libraryPath] then
		str3 = str2 .. "?game_id=" .. tostring(game.PlaceId) .. "&v=" .. v
	else
		str3 = str2
	end

	local ok, result = pcall(function()
		return game:HttpGet(str3)
	end)

	if ok and type(result) == "string" and #result > 0 then
		return result
	end
	local request_

	if syn then
		request_ = syn.request

		if not request_ then
			if http then
				request_ = http.request or http_request or request or fluxus and fluxus.request
			else
				request_ = http_request or request or fluxus and fluxus.request
			end
		end
	elseif http then
		request_ = http.request or http_request or request or fluxus and fluxus.request
	else
		request_ = http_request or request or fluxus and fluxus.request
	end

	if type(request_) ~= "function" then
		assert(ok and type(result) == "string" and #result > 0, "[sixsense] Production library fetch failed: " .. arg)
		return result
	end
	local v2 = request_({ Url = str3, Method = "GET" })
	assert(type(v2) == "table", "[sixsense] Invalid library response: " .. arg)

	if v2.StatusCode == 403 then
		local genv

		if getgenv then
			genv = getgenv() or _G
		else
			genv = _G
		end

		local sixsenseKey = genv.SIXSENSE_KEY or _G.SIXSENSE_KEY
		local sixsenseHwid = genv.SIXSENSE_HWID or _G.SIXSENSE_HWID
		assert(type(sixsenseKey) == "string" and #sixsenseKey > 0, "[sixsense] Protected UI library requires the official key loader")

		if type(sixsenseHwid) ~= "string" or #sixsenseHwid < 8 then
			sixsenseHwid = game:GetService("RbxAnalyticsService"):GetClientId()
		end

		local HttpService = game:GetService("HttpService")
		local localPlayer = game:GetService("Players").LocalPlayer

		local tbl4 = {
			Url = "https://api.sixsense.lol/v1/validate",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
		}

		local v3 = HttpService
		local jsonEncode = HttpService.JSONEncode

		local tbl5 = {
			key = sixsenseKey,
			hwid = sixsenseHwid,
			game_id = game.PlaceId,
			place_id = game.PlaceId,
			player_id = localPlayer.UserId,
			player_name = localPlayer.Name,
		}

		local executor

		if type(identifyexecutor) ~= "function" then
			executor = "unknown"
		else
			executor = identifyexecutor() or "unknown"
		end

		tbl5.executor = executor
		tbl5.library_group = "sixsense-uilib"
		tbl5.library_path = libraryPath
		tbl4.Body = jsonEncode(v3, tbl5)
		local v4 = request_(tbl4)
		assert(type(v4) == "table" and v4.StatusCode == 200, "[sixsense] UI library key validation denied: " .. arg)
		local data = HttpService:JSONDecode(v4.Body)
		assert(data.success == true and type(data.script_token) == "string" and #data.script_token == 43 and data.script_token:match("^[A-Za-z0-9_-]+$"), "[sixsense] Invalid library authorization: " .. arg)
		local tbl6 = {}
		local str4

		if str3:find("?", 1, true) then
			str4 = "&st="
		else
			str4 = "?st="
		end

		tbl6.Url = str3 .. str4 .. data.script_token
		tbl6.Method = "GET"
		v2 = request_(tbl6)
	end

	assert(type(v2) == "table" and v2.StatusCode == 200 and type(v2.Body) == "string" and #v2.Body > 0, "[sixsense] Production library fetch failed: " .. arg)
	return v2.Body
end

tbl.LoadModule = function(arg)
	assert(tbl2[arg], "[sixsense] Unsupported production UI module: " .. tostring(arg))
	if tbl3[arg] ~= nil then
		return tbl3[arg]
	end
	local chunk, v2 = loadstring(fn(arg, arg), "@production/6sense-uilib/" .. arg)
	assert(chunk, "[sixsense] Production UI compile failed for " .. arg .. ": " .. tostring(v2))
	local v3 = chunk()
	assert(v3 ~= nil, "[sixsense] Production UI module returned nil: " .. arg)
	tbl3[arg] = v3
	return v3
end

local function deepCopy(arg)
	local tbl4 = {
		API_URL = "https://api.sixsense.lol/v1",
		SCRIPT_NAME = "sixsense",
		VERSION = "3.2.0",
		DISCORD = "https://discord.gg/sixsense",
		DEBUG = false,
		SECURITY_ENABLED = true,
		HMAC_STRICT = false,
		REQUIRE_SIGNATURE = true,
		VALIDATE_STRUCTURE = true,
		ANTI_REPLAY_ENABLED = true,
		REPLAY_WINDOW = 300,
		ENCODE_REQUEST = true,
		HEARTBEAT_ENABLED = true,
		HEARTBEAT_INTERVAL = 180,
		KICK_CHECK_INTERVAL = 8,
		FOLDER_NAME = "sixsense",
		CONFIG_FILE = "config.json",
	}

	local v2

	if type(arg) ~= "table" then
		v2 = nil
	else
		v2 = arg
	end

	local sIXSENSE_NO_VIRTUALIZE = SIXSENSE_NO_VIRTUALIZE or function(arg2)
		return arg2
	end

	local object = {}
	local now = os.clock()
	object._startTime = now
	object._step = 0
	object._totalSteps = 7
	object._barWidth = 20
	object._progress = 0
	object._message = "starting..."
	object._scriptName = "sixsense"
	object._spinnerFrames = { "-", "\\", "|", "/" }
	object._spinnerIndex = 1

	local fn2 = cloneref or clonereference or function(arg2)
		return arg2
	end

	local v3 = fn2(game:GetService("CoreGui"))
	local v4 = fn2(game:GetService("LogService"))
	local v5 = fn2(game:GetService("RunService"))
	local str2 = "_sixsense_console_message_counter"
	local genv

	if getgenv then
		genv = getgenv() or shared or _G or {}
	else
		genv = shared or _G or {}
	end

	if not genv[str2] then
		genv[str2] = 3000
	end

	local function fn3()
		genv[str2] = genv[str2] + 1
		local str3 = tostring(genv[str2])
		return str3 .. tostring(tick())
	end

	local function fn4(guid)
		local ok, result = pcall(function()
			return v4:GetLogHistory()
		end)

		if ok and type(result) == 'table' then
			for i, item in ipairs(result) do
				if tostring(item.message) == tostring(guid) then
					return i + 1
				end
			end
		end

		return nil
	end

	local function fn5()
		local devConsoleMaster = v3:FindFirstChild('DevConsoleMaster')
		if not devConsoleMaster then
			return false
		end
		local devConsoleWindow = devConsoleMaster:FindFirstChild('DevConsoleWindow')
		if not devConsoleWindow then
			return false
		end
		devConsoleMaster = devConsoleWindow:FindFirstChild('DevConsoleUI')
		if not devConsoleMaster then
			return false
		end
		return devConsoleMaster:FindFirstChild('MainView') and devConsoleMaster.MainView:FindFirstChild('ClientLog')
	end

	local function fn6(arg2, image, color)
		local tbl5 = {}
		tbl5.image = image or ''
		tbl5.color = color or Color3.fromRGB(255, 255, 255)
		tbl5.message = tostring(arg2 or '')
		tbl5.timestamp = os.date('%H:%M:%S')
		tbl5.guid = fn3()
		pcall(print, tbl5.guid)
		tbl5.index = fn4(tbl5.guid)
		local count = 0

		tbl5.connection = v5.RenderStepped:Connect(function()
			if not tbl5.index then
				count += 1
				tbl5.index = fn4(tbl5.guid)

				if not tbl5.index then
					if count >= 30 then
						tbl5.connection:Disconnect()
					end

					return
				end
			end

			if not (fn5()) then
				return
			end
			local consoleUi = tbl5.consoleUi

			if (if consoleUi then not tbl5.consoleUi.Parent else not consoleUi) or not tbl5.consoleUi:IsDescendantOf(v3) then
				tbl5.consoleUi = v3.DevConsoleMaster.DevConsoleWindow.DevConsoleUI
			end

			consoleUi = tbl5.consoleUi.MainView.ClientLog:FindFirstChild(tostring(tbl5.index))
			if not consoleUi then
				return
			end
			local msg, image2 = consoleUi:FindFirstChild('msg'), consoleUi:FindFirstChild('image')

			if msg then
				if not image2 then
					return
				end
			else
				return
			end

			msg.Text = tbl5.timestamp .. ' -- ' .. tbl5.message
			msg.TextColor3 = tbl5.color
			msg.TextWrapped = true
			image2.Image = tbl5.image

			if tbl5.brandLibrary then
				if tbl5.image == tbl5.brandLibrary:GetLogo() then
					if tbl5.brandImageLabel ~= image2 then
						tbl5.brandImageLabel = image2
						tbl5.brandLibrary:AddToRegistry(image2, { ImageColor3 = 'AccentColor' })
					end

					image2.ImageColor3 = tbl5.brandLibrary.Scheme.AccentColor
				else
					image2.ImageColor3 = tbl5.color
				end
			else
				image2.ImageColor3 = tbl5.color
			end
		end)

		tbl5.update_message = function(message, image2, color2)
			if typeof(message) == 'string' then
				tbl5.message = message
			end

			if typeof(image2) == 'string' then
				tbl5.image = image2
			end

			if typeof(color2) == 'Color3' then
				tbl5.color = color2
			end
		end

		return tbl5
	end

	object._buildBar = function(arg2)
		local n = math.floor(arg2._progress / 100 * arg2._barWidth)
		local str3, v6 = n > 0 and string.rep('=', n - 1) .. '>' .. string.rep('.', arg2._barWidth - n) or string.rep('.', arg2._barWidth), arg2._spinnerFrames[arg2._spinnerIndex]
		arg2._spinnerIndex = arg2._spinnerIndex % #arg2._spinnerFrames + 1
		return string.format('%s [%s]: [%s] (%d%%) - %s', v6, arg2._scriptName, str3, arg2._progress, arg2._message)
	end

	object._paint = function(arg2, arg3, arg4)
		if arg2._printState then
			arg2._printState.update_message(arg2:_buildBar(), arg4 or '', arg3 or Color3.fromRGB(34, 255, 50))
		end
	end

	object.log = function(arg2, arg3, arg4, arg5)
		arg2._step = math.min(arg2._step + 1, arg2._totalSteps)
		arg2._progress = math.min(math.floor(arg2._step / arg2._totalSteps * 85), 85)
		arg2._message = (arg4 or arg3 or 'loading...'):lower()

		if arg5 then
			arg2:_paint(Color3.fromRGB(255, 50, 50), '')
		else
			arg2:_paint(Color3.fromRGB(34, 255, 50), '')
		end
	end

	object.error = function(arg2, arg3, arg4)
		arg2._message = (arg4 or arg3 or 'error'):lower()
		arg2:_paint(Color3.fromRGB(255, 50, 50), '')
	end

	object.done = function(arg2, arg3)
		arg2._progress = 100
		arg2._message = (arg3 or 'loader complete'):lower()
		arg3 = os.clock() - arg2._startTime
		local str3 = string.format('[%s]: success - authenticated in %.2fs', arg2._scriptName, arg3)

		if arg2._printState then
			arg3 = genv.Library
			arg2._printState.brandLibrary = arg3 and type(arg3.GetLogo) == 'function' and arg3 or nil
			arg2._printState.update_message(str3, arg2._printState.brandLibrary and arg2._printState.brandLibrary:GetLogo() or '', Color3.fromRGB(51, 255, 85))
		end
	end

	object._printState = fn6(string.format("- [%s]: [%s] (0%%) - starting...", object._scriptName, string.rep(".", object._barWidth)), "", Color3.new(1, 1, 1))
	object:log("init", "sixsense v" .. tbl4.VERSION .. " starting")
	local flag = false
	local list = {}
	local list2 = {}

	pcall(function()
		if restorefunction and type(restorefunction) == "function" then
			pcall(restorefunction, loadstring)
			pcall(restorefunction, identifyexecutor)
		end
	end)

	local flag2 = false

	pcall(function()
		if identifyexecutor and type(identifyexecutor) == "function" then
			local v6 = identifyexecutor()
			if v6 == "Solara" then
				flag2 = true
				return
			end

			if v6 == "Wave" then
				flag2 = true
				return
			end

			if v6 == "Xeno" then
				flag2 = true
			end
		end
	end)

	pcall(function()
		if getgenv then
			local genv2 = getgenv()
			local tbl5 = {}

			for k, value in pairs({
				getgenv_dump_flags = {
					"_DUMP_ACTIVE",
					"_DUMPER_RUNNING",
					"DUMPER_ENABLED",
					"SCRIPT_DUMPER",
					"_SIXSENSE_DUMP",
					"_DUMP_LOGS",
					"_DUMPER",
					"_HOOK_ACTIVE",
					"__HOOKED",
					"_INTERCEPT",
					"CrackerTest",
					"ExtremeDumper",
					"UltimateDumper",
					"_HOOKED_FUNCTIONS",
					"_DEBUG",
				},
				getgenv_spy_flags = {
					"HttpSpy",
					"SimpleSpy",
					"RemoteSpy",
					"httpSpy",
					"HTTPSPY",
					"SIMPLESPY",
					"REMOTESPY",
					"HttpLogger",
					"httplogger",
					"NetworkLogger",
					"networklogger",
					"_httpspy",
					"_simplespy",
					"spy_enabled",
					"spy",
					"_SPY_ACTIVE",
				},
				getgenv_tool_flags = { "DeX", "dex_explorer", "InfiniteYield", "__saveinstance_loaded" },
				getgenv_env_flags = {
					"ENV_LOGGING",
					"DEOBFUSCATE",
					"DEOBF",
					"DEBUG_ENV",
					"TRACE_CALLS",
					"LOADSTRING_LOG",
					"HTTP_LOG",
					"_ENV_LOG",
					"LOG_ENV",
					"UNPACK",
					"DECRYPT",
					"DECODE",
					"CALL_LOG",
					"FUNC_LOG",
					"LS_INTERCEPT",
					"REQUEST_LOG",
				},
				getgenv_analysis_flags = {
					"SANDBOX_MODE",
					"ANALYSIS_MODE",
					"STATIC_ANALYSIS",
					"DYNAMIC_ANALYSIS",
					"EMULATOR",
					"VM_DETECT",
					"VIRTUALIZED",
					"INSTRUMENTED",
					"r2_deobf",
					"auto_deobf",
					"script_analysis",
					"bytecode_dump",
					"opcode_log",
					"instruction_trace",
					"execution_trace",
					"runtime_dump",
				},
				getgenv_metatable_flags = {
					"GETFENV_HOOKED",
					"SETFENV_HOOKED",
					"ENV_MODIFIED",
					"FENV_INTERCEPT",
					"MT_HOOK",
					"METATABLE_LOG",
					"__index_hooked",
					"__newindex_hooked",
					"__call_hooked",
				},
			}) do
				for _, item in ipairs(value) do
					if rawget(genv2, item) then
						flag = true
						table.insert(list, item)

						if not tbl5[k] then
							table.insert(list2, k)
							tbl5[k] = true
						end
					end
				end
			end
		end
	end)

	pcall(function()
		local tbl5 = {}

		for k, value in pairs({
			g_dump_flags = { "_DUMP_ACTIVE", "_DUMPER", "SCRIPT_DUMPER", "DUMPER_ENABLED" },
			g_spy_flags = { "HttpSpy", "SimpleSpy", "RemoteSpy" },
			g_env_flags = { "ENV_LOGGING", "DEOBFUSCATE" },
		}) do
			for _, item in ipairs(value) do
				if rawget(_G, item) then
					flag = true
					table.insert(list, "_G." .. item)

					if not tbl5[k] then
						table.insert(list2, k)
						tbl5[k] = true
					end
				end
			end
		end
	end)

	pcall(function()
		if getgenv and getgenv().hookfunction then
			local flag3 = type(getgenv().hookfunction) == "function"
		end

		local chunk = loadstring("return function() return 24680 end")

		if type(chunk) ~= "function" then
			flag = true
			table.insert(list2, "hook_loadstring")
			return
		end

		local v6 = chunk()
		if type(v6) == "function" and v6() == 24680 then
			return
		end
		flag = true
		table.insert(list2, "hook_loadstring_return")
	end)

	pcall(function()
		if type(game) ~= "userdata" then
			flag = true
			table.insert(list2, "env_tampering")
			return
		end

		if type(game.GetService) ~= "function" then
			flag = true
			table.insert(list2, "env_tampering")
			return
		end

		if type(game.HttpGet) ~= "function" then
			flag = true
			table.insert(list2, "env_tampering")
			return
		end

		if type(loadstring) ~= "function" then
			flag = true
			table.insert(list2, "function_integrity")
			return
		end

		if bit32 and type(bit32.bxor) ~= "function" then
			flag = true
			table.insert(list2, "hook_bit32")
		end
	end)

	pcall(function()
		local CoreGui = game:GetService("CoreGui")

		for _, item in ipairs({
			"HttpSpy",
			"SimpleSpy",
			"RemoteSpy",
			"Dex",
			"DEX",
			"InfiniteYield",
			"NetworkLog",
			"Cobalt",
			"cobalt",
			"COBALT",
			"CobaltUI",
			"CobaltMain",
		}) do
			if CoreGui:FindFirstChild(item) then
				flag = true
				table.insert(list2, "spy_gui")
				table.insert(list, "GUI:" .. item)

				pcall(function()
					CoreGui:FindFirstChild(item):Destroy()
				end)
			end
		end

		for _, child in ipairs(CoreGui:GetChildren()) do
			local str3 = child.Name:lower()

			if str3:find("spy") or str3:find("dump") or str3:find("sniff") or str3:find("intercept") or str3:find("httpsp") or str3:find("logger") or str3:find("cobalt") or str3:find("remote.mon") or str3:find("network.mon") then
				flag = true
				table.insert(list2, "spy_gui_scan")
				table.insert(list, "GUI:" .. child.Name)

				pcall(function()
					child:Destroy()
				end)
			end
		end
	end)

	pcall(function()
		for _, item in ipairs({
			"HttpSpy",
			"SimpleSpy",
			"RemoteSpy",
			"httpSpy",
			"spy_enabled",
			"NetworkLogger",
			"_httpspy",
			"_simplespy",
			"HttpLogger",
			"httplogger",
			"Cobalt",
			"cobalt",
			"CobaltAPI",
			"cobaltAPI",
			"CobaltPlugin",
			"CobaltPlugins",
			"CobaltMonitor",
			"CobaltIntercept",
		}) do
			if rawget(_G, item) ~= nil then
				flag = true
				table.insert(list2, "spy_global")
				table.insert(list, "_G." .. item)
			end

			if shared and type(shared) == "table" and rawget(shared, item) ~= nil then
				flag = true
				table.insert(list2, "spy_shared")
				table.insert(list, "shared." .. item)
			end
		end
	end)

	pcall(function()
		local localPlayer = game:GetService("Players").LocalPlayer

		if localPlayer then
			local playerGui = localPlayer:FindFirstChild("PlayerGui")

			if playerGui then
				for _, child in ipairs(playerGui:GetChildren()) do
					local str3 = child.Name:lower()

					if str3:find("spy") or str3:find("dump") or str3:find("logger") then
						flag = true
						table.insert(list2, "spy_playergui")
						table.insert(list, "PGui:" .. child.Name)

						pcall(function()
							child:Destroy()
						end)
					end
				end
			end
		end
	end)

	pcall(function()
		local list3 = {}

		local tbl5 = {
			"Cobalt",
			"cobalt",
			"COBALT",
			"CobaltUI",
			"cobalt_ui",
			"CobaltMain",
			"NetworkMonitor",
			"RemoteMonitor",
			"cobalt-main",
			"cobalt_container",
		}

		local list4 = {}
		local CoreGui = game:GetService("CoreGui")
		local playerGui = game:GetService("Players").LocalPlayer and game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
		local v6 = game
		local getService = v6.GetService
		local v7 = table.pack(getService(v6, "CoreGui"):FindFirstChild("RobloxGui"))
		list4[1] = CoreGui
		list4[2] = playerGui

		do
			local values = table.pack(table.unpack(v7, 1, v7.n))
			table.move(values, 1, values.n, 3, list4)
		end

		if gethui then
			local ok, result = pcall(gethui)

			if ok and result then
				table.insert(list4, result)
			end
		end

		for _, item in ipairs(list4) do
			if item and item:IsA("Instance") then
				for _, item2 in ipairs(tbl5) do
					local v8 = item:FindFirstChild(item2)

					if v8 then
						flag = true
						table.insert(list3, "gui:" .. item2)

						pcall(function()
							v8:Destroy()
						end)
					end
				end

				for _, child in ipairs(item:GetChildren()) do
					local str3 = child.Name:lower()

					if str3:find("cobalt") or str3:find("remote.monitor") or str3:find("network.intercept") then
						flag = true
						table.insert(list3, "gui_scan:" .. child.Name)

						pcall(function()
							child:Destroy()
						end)
					end
				end
			end
		end

		for _, item in ipairs({
			"Cobalt",
			"cobalt",
			"COBALT",
			"CobaltAPI",
			"cobalt_api",
			"cobaltAPI",
			"CobaltPlugin",
			"cobalt_plugin",
			"CobaltPlugins",
			"cobalt_plugins",
			"CobaltUI",
			"cobalt_ui",
			"CobaltNetwork",
			"cobalt_network",
			"CobaltMonitor",
			"cobalt_monitor",
			"CobaltIntercept",
			"cobalt_intercept",
			"CobaltLog",
			"cobalt_log",
			"CobaltHook",
			"cobalt_hook",
			"CobaltInitialized",
			"CobaltAutoExecuted",
			"COBALT_LATEST_URL",
			"_Cobalt",
			"_cobalt",
			"__Cobalt",
			"__cobalt",
			"wax",
		}) do
			if rawget(_G, item) ~= nil then
				flag = true
				table.insert(list3, "_G." .. item)
			end

			if getgenv and rawget(getgenv(), item) ~= nil then
				flag = true
				table.insert(list3, "getgenv." .. item)
			end

			if shared and type(shared) == "table" and rawget(shared, item) ~= nil then
				flag = true
				table.insert(list3, "shared." .. item)
			end
		end

		pcall(function()
			local v8 = getmetatable(game)
			if not v8 then
				return
			end

			if v8.__index and type(v8.__index) == "function" and debug and debug.info then
				local ok, result = pcall(debug.info, v8.__index, "s")

				if ok and result and type(result) == "string" then
					local str3 = result:lower()

					if not (str3:find("%[c%]") or str3:find("builtin") or str3:find("native")) then
						local remoteEvent = Instance.new("RemoteEvent")

						if remoteEvent.FireServer ~= remoteEvent.FireServer then
							if not flag2 then
								flag = true
							end

							table.insert(list3, "mt_index_remote_hook")
						end

						table.insert(list3, "mt_index_lua_source:" .. tostring(result):sub(1, 40))
					end
				end
			end

			if not (v8.__newindex and type(v8.__newindex) == "function" and debug and debug.info) then
				return
			end
			local ok, result = pcall(debug.info, v8.__newindex, "s")
			if not (ok and result and type(result) == "string") then
				return
			end
			local str3 = result:lower()
			if str3:find("%[c%]") or str3:find("builtin") or str3:find("native") then
				return
			end
			table.insert(list3, "mt_newindex_lua_source")
		end)

		pcall(function()
			if not debug then
				return
			end

			if not debug.info then
				return
			end
			local remoteEvent = Instance.new("RemoteEvent")
			local fireServer = remoteEvent.FireServer

			if fireServer and type(fireServer) == "function" then
				local ok, result = pcall(debug.info, fireServer, "s")

				if ok and result and type(result) == "string" then
					local str3 = result:lower()

					if not (str3:find("%[c%]") or str3:find("builtin") or str3:find("native")) then
						if remoteEvent.FireServer ~= remoteEvent.FireServer then
							if not flag2 then
								flag = true
							end

							table.insert(list3, "fireserver_wrapped")
						else
							table.insert(list3, "fireserver_lua_source")
						end
					end
				end
			end

			local remoteFunction = Instance.new("RemoteFunction")
			local invokeServer = remoteFunction.InvokeServer
			if not invokeServer or type(invokeServer) ~= "function" then
				return
			end
			local ok, result = pcall(debug.info, invokeServer, "s")
			if not (ok and result and type(result) == "string") then
				return
			end
			local str3 = result:lower()
			if str3:find("%[c%]") or str3:find("builtin") or str3:find("native") then
				return
			end

			if remoteFunction.InvokeServer ~= remoteFunction.InvokeServer then
				if not flag2 then
					flag = true
				end

				table.insert(list3, "invokeserver_wrapped")
				return
			end

			table.insert(list3, "invokeserver_lua_source")
		end)

		pcall(function()
			if not debug then
				return
			end

			if not debug.info then
				return
			end
			local v8 = getmetatable(game)
			if not (v8 and v8.__namecall and type(v8.__namecall) == "function") then
				return
			end
			local ok, result = pcall(debug.info, v8.__namecall, "s")
			if not (ok and result and type(result) == "string") then
				return
			end
			local str3 = result:lower()
			if str3:find("%[c%]") or str3:find("builtin") or str3:find("native") then
				return
			end
			table.insert(list3, "namecall_lua_source")
		end)

		pcall(function()
			if isfile and readfile then
				for _, item in ipairs({
					"cobalt_log.txt",
					"cobalt_logs.txt",
					"cobalt_dump.txt",
					"CobaltLog.txt",
					"CobaltLogs.txt",
					"remote_log.txt",
					"remote_logs.txt",
					"network_log.txt",
					"network_logs.txt",
					"intercept_log.txt",
					"intercept_logs.txt",
				}) do
					local ok, result = pcall(isfile, item)

					if ok and result then
						flag = true
						table.insert(list3, "logfile:" .. item)
					end
				end
			end
		end)

		pcall(function()
			if restorefunction then
				if type(restorefunction) ~= "function" then
					return
				end

				if not flag2 then
					local remoteEvent = Instance.new("RemoteEvent")
					local fireServer = remoteEvent.FireServer

					if pcall(restorefunction, remoteEvent.FireServer) and fireServer ~= remoteEvent.FireServer then
						flag = true
						table.insert(list3, "fireserver_hooked_restorable")
					end
				end
			end
		end)

		if #list3 > 0 then
			for _, item in ipairs(list3) do
				table.insert(list, item)
			end

			local flag3 = false

			for _, item in ipairs(list2) do
				if item == "cobalt_spy" then
					flag3 = true
					break
				end
			end

			if not flag3 then
				table.insert(list2, "cobalt_spy")
			end
		end
	end)

	local flag3 = false

	pcall(function()
		local v6 = loadstring

		if debug and debug.getupvalue then
			local v7, v8 = debug.getupvalue(v6, 1)

			if v7 ~= nil or v8 ~= nil then
				table.insert(list2, "loadstring_upvalue_hook")
			end
		end

		if debug and debug.info then
			local v7 = debug.info(v6, "s")

			if v7 and type(v7) == "string" then
				local str3 = v7:lower()

				if not (str3:find("%[C%]") or str3:find("builtin") or str3:find("native") or not (#v7 > 3)) then
					local flag4 = false

					pcall(function()
						local v8 = v6("return function() return 97531 end")

						if type(v8) == "function" then
							local v9 = v8()

							if type(v9) == "function" and v9() == 97531 then
								flag4 = true
							end
						end
					end)

					if not flag4 then
						flag = true
						table.insert(list2, "loadstring_lua_source")
					else
						flag3 = true
					end
				end
			end
		end

		local value = rawget(_G, "loadstring")

		if value and v6 ~= value then
			flag = true
			table.insert(list2, "loadstring_replaced")
		end
	end)

	pcall(function()
		if debug and debug.getinfo then
			if flag2 then
				return
			end
			local ok, result = pcall(debug.getinfo, debug.getinfo)

			if ok and result and result.what ~= "C" then
				flag = true
				table.insert(list2, "getinfo_self_hooked")
			end
		end
	end)

	pcall(function()
		if clonefunction then
			if type(clonefunction) ~= "function" then
				return
			end
			local ok, result = pcall(clonefunction, print)
			if ok and type(result) == "function" then
				return
			end
			flag = true
			table.insert(list2, "clonefunction_broken")
		end
	end)

	pcall(function()
		if hookfunction then
			if type(hookfunction) ~= "function" then
				return
			end

			if restorefunction then
				if type(restorefunction) ~= "function" then
					return
				end

				local function fn7()
					return 91827
				end

				if pcall(hookfunction, fn7, function()
					return 91828
				end) then
					fn7()
				end
			end
		end
	end)

	pcall(function()
		if identifyexecutor then
			if type(identifyexecutor) ~= "function" then
				return
			end

			if flag2 then
				return
			end

			if debug and debug.getinfo then
				local ok, result = pcall(debug.getinfo, identifyexecutor)

				if ok and result and result.what ~= "C" then
					flag = true
					table.insert(list2, "identifyexecutor_hooked")
				end
			end
		end
	end)

	pcall(function()
		if getfenv then
			local ok, result = pcall(getfenv, 0)

			if ok and type(result) == "table" then
				local v6 = getmetatable(result)

				if v6 and v6.__index and type(v6.__index) == "function" then
					local ok2, result2 = pcall(v6.__index, result, "loadstring")

					if ok2 then
						if result2 == nil then
							return
						end

						if result2 ~= loadstring then
							flag = true
							table.insert(list2, "env_metatable_hook")
							return
						end
					end
				end

				return
			end

			table.insert(list2, "getfenv_tampered")
		end
	end)

	pcall(function()
		if debug and debug.gethook and debug.gethook() then
			pcall(function()
				debug.sethook(nil)
			end)

			flag = true
			table.insert(list2, "debug_hook_active")
		end
	end)

	pcall(function()
		string.char(65, 66, 67)
		string.byte("A")

		if table.concat({ "A", "B", "C" }) ~= "ABC" then
			flag = true
			table.insert(list2, "table_concat_hooked")
		end
	end)

	if flag then
		pcall(function()
			local HttpService = game:GetService("HttpService")
			local hwid

			pcall(function()
				if gethwid then
					hwid = gethwid()
				end

				if not hwid and getexecutorhwid then
					hwid = getexecutorhwid()
				end

				if not hwid and syn and syn.hwid then
					hwid = syn.hwid
				end

				if not hwid and KRNL_HWID then
					hwid = KRNL_HWID
				end

				if not hwid then
					local ok, result = pcall(function()
						return game:GetService("RbxAnalyticsService"):GetClientId()
					end)

					if ok and result then
						hwid = result
					end
				end
			end)

			local str3 = "unknown"

			pcall(function()
				if identifyexecutor then
					str3 = identifyexecutor()
					return
				end

				if getexecutorname then
					str3 = getexecutorname()
					return
				end

				if syn then
					str3 = "Synapse"
					return
				end

				if KRNL_LOADED then
					str3 = "KRNL"
					return
				end

				if fluxus then
					str3 = "Fluxus"
				end
			end)

			local json = HttpService:JSONEncode({
				hwid = hwid,
				pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId,
				pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name,
				gid = game.PlaceId,
				exec = str3,
				dm = list2,
				fl = list,
				ts = os.time(),
			})

			local request_

			if syn then
				request_ = syn.request

				if request_ then
					request_({
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
						Body = json,
					})

					return
				end

				if http then
					request_ = http.request

					if request_ then
						request_({
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
							Body = json,
						})

						return
					end

					request_ = http_request

					if request_ then
						request_({
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
							Body = json,
						})

						return
					end

					request_ = request

					if request_ then
						request_({
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
							Body = json,
						})

						return
					end

					if fluxus then
						request_ = fluxus.request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = json,
							})
						end
					end
				else
					request_ = http_request

					if request_ then
						request_({
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
							Body = json,
						})

						return
					end

					request_ = request

					if request_ then
						request_({
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
							Body = json,
						})

						return
					end

					if fluxus then
						request_ = fluxus.request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = json,
							})
						end
					end
				end
			elseif http then
				request_ = http.request

				if request_ then
					request_({
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
						Body = json,
					})

					return
				end

				request_ = http_request

				if request_ then
					request_({
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
						Body = json,
					})

					return
				end

				request_ = request

				if request_ then
					request_({
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
						Body = json,
					})

					return
				end

				if fluxus then
					request_ = fluxus.request

					if request_ then
						request_({
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
							Body = json,
						})
					end
				end
			else
				request_ = http_request

				if request_ then
					request_({
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
						Body = json,
					})

					return
				end

				request_ = request

				if request_ then
					request_({
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
						Body = json,
					})

					return
				end

				if fluxus then
					request_ = fluxus.request

					if request_ then
						request_({
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
							Body = json,
						})
					end
				end
			end
		end)

		warn("[SixSense] Environment check failed. Aborting.")
		return
	end

	object:log("security", "environment checks passed")

	local function fn7(callback)
		local tbl5 = {}

		local function fn8(arg2)
			if type(arg2) == "table" and not tbl5[arg2] then
				tbl5[arg2] = true
				callback(arg2)
			end
		end

		fn8(_G)

		if getgenv then
			local ok, result = pcall(getgenv)

			if ok then
				fn8(result)
			end
		end

		fn8(shared)
	end

	local flag4 = false

	fn7(function(arg2)
		if arg2.SIXSENSE_LOADED ~= true then
			if arg2.SIXSENSE_LOADER_ACTIVE ~= true then
				return
			end
			flag4 = true
			return
		end

		flag4 = true
	end)

	if flag4 then
		object:error("already-loaded", "sixsense already loaded, rejoin before executing again")
		error("[sixsense] already loaded, rejoin before executing again", 0)
	end

	fn7(function(arg2)
		arg2.SIXSENSE_LOADER_ACTIVE = true
	end)

	local HttpService = game:GetService("HttpService")
	local Players = game:GetService("Players")
	local localPlayer = Players.LocalPlayer
	local str3 = "MarketplaceService"
	local service = game:GetService(str3)

	local tbl5 = {
		E001 = "E001",
		E002 = "E002",
		E003 = "E003",
		E004 = "E004",
		E101 = "E101",
		E102 = "E102",
		E103 = "E103",
		E104 = "E104",
		E105 = "E105",
		E201 = "E201",
		E202 = "E202",
		E203 = "E203",
		E204 = "E204",
		E205 = "E205",
		E206 = "E206",
		E207 = "E207",
		E208 = "E208",
		E209 = "E209",
		E210 = "E210",
		E501 = "E501",
		E301 = "E301",
		E302 = "E302",
		E303 = "E303",
		E304 = "E304",
		E401 = "E401",
		E402 = "E402",
		E403 = "E403",
	}

	local tbl6 = {
		KEY_NOT_FOUND = tbl5.E201,
		KEY_INVALID = tbl5.E201,
		INVALID_KEY = tbl5.E201,
		KEY_DOES_NOT_EXIST = tbl5.E201,
		KEY_EXPIRED = tbl5.E202,
		EXPIRED = tbl5.E202,
		KEY_IS_EXPIRED = tbl5.E202,
	}

	local e203 = tbl5.E203
	local n = now % 4294967296
	local v6 = table.pack(bit32.band(n, 4294967295))
	local v7 = table.pack(bit32.band(v6[1], 65535))
	local v8 = bit32.band(15686 * v7[1] + bit32.lshift(bit32.band(15686 * bit32.rshift(v6[1], 16) + 50590 * v7[1], 65535), 16), 4294967295)
	local v9 = table.pack(bit32.band(bit32.bnot(n), 4294967295))
	local v10 = table.pack(bit32.band(v9[1], 65535))
	local v11 = bit32.band(15686 * v10[1] + bit32.lshift(bit32.band(15686 * bit32.rshift(v9[1], 16) + 50590 * v10[1], 65535), 16), 4294967295)
	tbl6.KEY_NOT_REDEEMED = e203
	tbl6.NOT_REDEEMED = tbl5.E203
	tbl6.NEED_REDEEM = tbl5.E203
	tbl6.REDEEM_REQUIRED = tbl5.E203
	tbl6.HWID_MISMATCH = tbl5.E204
	tbl6.HWID_CONFLICT = tbl5.E204
	tbl6.DEVICE_MISMATCH = tbl5.E204
	tbl6.WRONG_DEVICE = tbl5.E204
	tbl6.ALREADY_BOUND = tbl5.E204
	tbl6.KEY_BANNED = tbl5.E205
	tbl6.BANNED = tbl5.E205
	tbl6.KEY_DISABLED = tbl5.E205
	tbl6.BLACKLISTED = tbl5.E205
	tbl6.USER_BANNED = tbl5.E205
	tbl6.HWID_BANNED = tbl5.E205
	tbl6.IP_BANNED = tbl5.E205
	tbl6.ROBLOX_BANNED = tbl5.E205
	tbl6.DEVICE_BANNED = tbl5.E205
	tbl6.GAME_NOT_SUPPORTED = tbl5.E206
	local n2 = ((3970167857 + (v8 + v11)) % 4294967296 + 80151396) % 4294967296
	tbl6.UNSUPPORTED_GAME = tbl5.E206
	tbl6.GAME_NOT_ALLOWED = tbl5.E206
	tbl6.GAME_LOCKED = tbl5.E207
	tbl6.KEY_GAME_LOCKED = tbl5.E207
	tbl6.GAME_MISMATCH = tbl5.E207
	tbl6.RESELLER_SUSPENDED = tbl5.E208
	tbl6.KEY_DEACTIVATED = tbl5.E209
	tbl6.DEACTIVATED = tbl5.E209
	tbl6.ORIGIN_NOT_ALLOWED = tbl5.E210
	tbl6.MAINTENANCE = tbl5.E501
	tbl6.UNDER_MAINTENANCE = tbl5.E501
	tbl6.INVALID_REQUEST = tbl5.E003
	tbl6.BAD_REQUEST = tbl5.E003
	tbl6.MISSING_FIELDS = tbl5.E003
	tbl6.RATE_LIMITED = tbl5.E004
	tbl6.TOO_MANY_REQUESTS = tbl5.E004

	local function fn8(arg2)
		local message = type(arg2) == "table" and (arg2.message or arg2.reason)
		if type(message) ~= "string" then
			return nil
		end
		local match, v12, v13 = message:match("^(%[[%a%-]+%]) code (0x%x%x%x%x%x%x%x%x)(.*)$")

		if match ~= "[auto-banned]" then
			if match == "[banned]" then
				if v13 == "" then
					return match .. " code " .. v12 .. "\nIf you think this was a mistake, open a ticket on Discord."
				end

				if v13:match("^%s") then
					return match .. " code " .. v12 .. "\nIf you think this was a mistake, open a ticket on Discord."
				end
			end

			return nil
		end

		if v13 ~= "" then
			if v13:match("^%s") then
				return match .. " code " .. v12 .. "\nIf you think this was a mistake, open a ticket on Discord."
			end
			return nil
		end

		return match .. " code " .. v12 .. "\nIf you think this was a mistake, open a ticket on Discord."
	end

	local function fn9(arg2)
		if fn8(arg2) then
			return tbl5.E205
		end
		local v12 = tbl6[arg2.error]
		if v12 then
			return v12
		end
		return tbl5.E201
	end

	local function fn10(arg2)
		return {
			Title = "User Banned",
			Description = fn8(arg2) or "You are banned from using SixSense.\nIf you think this was a mistake, open a ticket on Discord.",
			Time = 20,
		}
	end

	local list3 = {}
	local n3 = 100

	local function fn11(nonce)
		if nonce then
			for _, item in ipairs(list3) do
				if item ~= nonce then
					continue
				end
				return true
			end

			return false
		end

		return false
	end

	local function fn12(nonce)
		if nonce then
			table.insert(list3, nonce)

			while n3 < #list3 do
				table.remove(list3, 1)
			end
		end
	end

	local httpGet

	if not (rawget(_G, "request") or rawget(_G, "http_request") or rawget(_G, "syn") and rawget(_G, "syn").request or rawget(_G, "http") and rawget(_G, "http").request or not rawget(_G, "fluxus")) then
		local request_ = rawget(_G, "fluxus").request
	end

	pcall(function()
		httpGet = game.HttpGet
	end)

	local function fn13(arg2)
		if arg2 then
			if type(arg2) ~= "string" then
				return nil
			end
			local str4 = arg2:gsub("%s+", "")

			if #str4 ~= 64 or not str4:match("^[0-9a-fA-F]+$") then
				local tbl7

				if not (#str4 >= 43) or not (#str4 <= 48) then
					if #str4 ~= 32 or str4:match("^[0-9a-fA-F]+$") then
						if not (#str4 > 64) or not str4:match("^[0-9a-fA-F]+$") then
							return str4:lower()
						end
						return str4:sub(1, 64):lower()
					end

					tbl7 = {}

					for i = 1, 32 do
						tbl7[i] = string.format("%02x", string.byte(str4, i))
					end

					return table.concat(tbl7)
				end

				local v12

				pcall(function()
					if crypt and crypt.base64decode then
						v12 = crypt.base64decode(str4)
					end
				end)

				local tbl8

				if not v12 then
					pcall(function()
						if base64 and base64.decode then
							v12 = base64.decode(str4)
						end
					end)

					if v12 and #v12 == 32 then
						tbl8 = {}

						for i = 1, #v12 do
							tbl8[i] = string.format("%02x", string.byte(v12, i))
						end

						return table.concat(tbl8)
					end
				elseif #v12 == 32 then
					tbl8 = {}

					for i = 1, #v12 do
						tbl8[i] = string.format("%02x", string.byte(v12, i))
					end

					return table.concat(tbl8)
				end

				if #str4 ~= 32 or str4:match("^[0-9a-fA-F]+$") then
					if not (#str4 > 64) or not str4:match("^[0-9a-fA-F]+$") then
						return str4:lower()
					end
					return str4:sub(1, 64):lower()
				end

				tbl7 = {}

				for i = 1, 32 do
					tbl7[i] = string.format("%02x", string.byte(str4, i))
				end

				return table.concat(tbl7)
			end

			return str4:lower()
		end

		return nil
	end

	local v12 = n2

	sIXSENSE_NO_VIRTUALIZE(function(arg2, arg3)
		local tbl7 = {}
		local v13

		if type(crypt) ~= "table" then
			v13 = nil
		else
			v13 = crypt or nil
		end

		local v14

		if type(syn) ~= "table" then
			v14 = nil
		else
			v14 = syn or nil
		end

		if v13 and type(v13.hmac) == "function" then
			tbl7[#tbl7 + 1] = function(arg4, arg5)
				return v13.hmac(arg4, arg5, "sha256")
			end

			tbl7[#tbl7 + 1] = function(arg4, arg5)
				return v13.hmac("sha256", arg4, arg5)
			end

			tbl7[#tbl7 + 1] = function(arg4, arg5)
				return v13.hmac(arg5, arg4, "sha256")
			end

			tbl7[#tbl7 + 1] = function(arg4, arg5)
				return v13.hmac(arg5, arg4)
			end
		end

		if v14 and type(v14.crypt) == "table" and type(v14.crypt.hmac) == "function" then
			tbl7[#tbl7 + 1] = function(arg4, arg5)
				return v14.crypt.hmac("sha256", arg4, arg5)
			end

			tbl7[#tbl7 + 1] = function(arg4, arg5)
				return v14.crypt.hmac(arg4, arg5, "sha256")
			end
		end

		for _, item in ipairs(tbl7) do
			local ok, result = pcall(item, "The quick brown fox jumps over the lazy dog", "key")

			if ok and fn13(result) == "f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8" then
				local ok2, result2 = pcall(item, arg3, arg2)
				if ok2 then
					return fn13(result2)
				end
			end
		end

		local tbl8 = {}

		if v13 and type(v13.hash) == "function" then
			tbl8[#tbl8 + 1] = function(arg4)
				return v13.hash(arg4, "sha256")
			end

			tbl8[#tbl8 + 1] = function(arg4)
				return v13.hash("sha256", arg4)
			end

			tbl8[#tbl8 + 1] = function(arg4)
				return v13.hash(arg4)
			end
		end

		if v14 and type(v14.crypt) == "table" and type(v14.crypt.hash) == "function" then
			tbl8[#tbl8 + 1] = function(arg4)
				return v14.crypt.hash(arg4, "sha256")
			end

			tbl8[#tbl8 + 1] = function(arg4)
				return v14.crypt.hash("sha256", arg4)
			end

			tbl8[#tbl8 + 1] = function(arg4)
				return v14.crypt.hash(arg4)
			end
		end

		local v15

		for _, item in ipairs(tbl8) do
			local ok, result = pcall(item, "abc")
			if ok and fn13(result) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" then
				v15 = item
				break
			end
		end

		if v15 then
			local ok, result = pcall(function()
				local str4 = arg2

				if #arg2 > 64 then
					local v16 = fn13(v15(arg2))
					str4 = ""

					for i = 1, #v16, 2 do
						str4 ..= string.char(tonumber(v16:sub(i, i + 1), 16))
					end
				end

				if #str4 < 64 then
					str4 ..= string.rep("\0", 64 - #str4)
				end

				local str5 = ""
				local str6 = ""

				for i = 1, 64 do
					local n4 = string.byte(str4, i) or 0
					str5 ..= string.char(bit32.bxor(n4, 54))
					str6 ..= string.char(bit32.bxor(n4, 92))
				end

				local v16 = fn13(v15(str5 .. arg3))
				local str7 = ""

				for i = 1, #v16, 2 do
					str7 ..= string.char(tonumber(v16:sub(i, i + 1), 16))
				end

				return fn13(v15(str6 .. str7)):lower()
			end)

			if ok and result and type(result) == "string" and #result == 64 then
				return result
			end
		end

		return nil
	end)

	local v13 = sIXSENSE_NO_VIRTUALIZE(function(arg2, arg3)
		if arg2 then
			if type(arg2) ~= "table" then
				return false, "Invalid response structure"
			end

			local ok, result = pcall(function()
				return game:GetService("HttpService"):JSONDecode(arg3)
			end)

			if ok then
				if type(result) ~= "table" then
					return false, tbl5.E003, "invalid_json"
				end
				return true, "Server grant response"
			end

			return false, tbl5.E003, "invalid_json"
		end

		return false, "Invalid response structure"
	end)

	local str4 = "sixsense_url_key_2026"

	local function fn14(scriptUrl)
		if not scriptUrl or type(scriptUrl) ~= "string" then
			return nil
		end

		if #scriptUrl ~= 0 then
			local ok, result = pcall(function()
				local str5 = scriptUrl:gsub("-", "+"):gsub("_", "/")

				while #str5 % 4 ~= 0 do
					str5 ..= "="
				end

				local str6
				local n4, tbl7, tbl8, tbl9, tbl10, ok, result, v14

				if crypt then
					str6 = nil

					if crypt.base64decode then
						local ok2, result2 = pcall(function()
							return crypt.base64decode(str5)
						end)

						str6 = nil

						if ok2 then
							str6 = nil
							str6 = result2 or str6
						end

						if str6 then
							if not (#str6 < 5) then
								n4 = #str6
								tbl7 = {}

								for i = 1, n4 do
									tbl7[i] = 0
								end

								for i = 0, n4 - 1 do
									tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
								end

								tbl8 = {}

								for i = 5, n4 do
									tbl8[#tbl8 + 1] = tbl7[i]
								end

								tbl9 = {}

								for i = 1, #str4 do
									tbl9[i] = string.byte("sixsense_url_key_2026", i)
								end

								tbl10 = {}

								for i = 1, #tbl8 do
									tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
								end

								return table.concat(tbl10)
							end

							return nil
						end

						if str5 and str5.decode then
							ok, result = pcall(function()
								return str5:decode()
							end)

							if ok and result then
								str6 = result
							end

							if str6 then
								if not (#str6 < 5) then
									n4 = #str6
									tbl7 = {}

									for i = 1, n4 do
										tbl7[i] = 0
									end

									for i = 0, n4 - 1 do
										tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
									end

									tbl8 = {}

									for i = 5, n4 do
										tbl8[#tbl8 + 1] = tbl7[i]
									end

									tbl9 = {}

									for i = 1, #str4 do
										tbl9[i] = string.byte("sixsense_url_key_2026", i)
									end

									tbl10 = {}

									for i = 1, #tbl8 do
										tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
									end

									return table.concat(tbl10)
								end

								return nil
							end

							v14 = str5
							str5 = string.gsub
							str5 = str5(v14, "[^ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]", "")

							str6 = str5:gsub(".", function(arg2)
								if arg2 == "=" then
									return ""
								end
								local n5 = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):find(arg2) - 1
								local str7 = ""

								for i = 6, 1, -1 do
									local str8

									if n5 % 2 ^ i - n5 % 2 ^ (i - 1) > 0 then
										str8 = "1"
									else
										str8 = "0"
									end

									str7 ..= str8
								end

								return str7
							end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(dddddddd)
								if #dddddddd ~= 8 then
									return ""
								end
								local n5 = 0

								for i = 1, 8 do
									local n6

									if dddddddd:sub(i, i) == "1" then
										n6 = 2 ^ (8 - i) or 0
									else
										n6 = 0
										n5 += n6
										continue
									end

									n5 += n6
								end

								return string.char(n5)
							end)

							if str6 then
								if not (#str6 < 5) then
									n4 = #str6
									tbl7 = {}

									for i = 1, n4 do
										tbl7[i] = 0
									end

									for i = 0, n4 - 1 do
										tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
									end

									tbl8 = {}

									for i = 5, n4 do
										tbl8[#tbl8 + 1] = tbl7[i]
									end

									tbl9 = {}

									for i = 1, #str4 do
										tbl9[i] = string.byte("sixsense_url_key_2026", i)
									end

									tbl10 = {}

									for i = 1, #tbl8 do
										tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
									end

									return table.concat(tbl10)
								end

								return nil
							end

							return nil
						end

						v14 = str5
						str5 = string.gsub
						str5 = str5(v14, "[^ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]", "")

						str6 = str5:gsub(".", function(arg2)
							if arg2 == "=" then
								return ""
							end
							local n5 = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):find(arg2) - 1
							local str7 = ""

							for i = 6, 1, -1 do
								local str8

								if n5 % 2 ^ i - n5 % 2 ^ (i - 1) > 0 then
									str8 = "1"
								else
									str8 = "0"
								end

								str7 ..= str8
							end

							return str7
						end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(dddddddd)
							if #dddddddd ~= 8 then
								return ""
							end
							local n5 = 0

							for i = 1, 8 do
								local n6

								if dddddddd:sub(i, i) == "1" then
									n6 = 2 ^ (8 - i) or 0
								else
									n6 = 0
									n5 += n6
									continue
								end

								n5 += n6
							end

							return string.char(n5)
						end)

						if str6 then
							if not (#str6 < 5) then
								n4 = #str6
								tbl7 = {}

								for i = 1, n4 do
									tbl7[i] = 0
								end

								for i = 0, n4 - 1 do
									tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
								end

								tbl8 = {}

								for i = 5, n4 do
									tbl8[#tbl8 + 1] = tbl7[i]
								end

								tbl9 = {}

								for i = 1, #str4 do
									tbl9[i] = string.byte("sixsense_url_key_2026", i)
								end

								tbl10 = {}

								for i = 1, #tbl8 do
									tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
								end

								return table.concat(tbl10)
							end

							return nil
						end

						return nil
					end

					if str6 then
						if not (#str6 < 5) then
							n4 = #str6
							tbl7 = {}

							for i = 1, n4 do
								tbl7[i] = 0
							end

							for i = 0, n4 - 1 do
								tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
							end

							tbl8 = {}

							for i = 5, n4 do
								tbl8[#tbl8 + 1] = tbl7[i]
							end

							tbl9 = {}

							for i = 1, #str4 do
								tbl9[i] = string.byte("sixsense_url_key_2026", i)
							end

							tbl10 = {}

							for i = 1, #tbl8 do
								tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
							end

							return table.concat(tbl10)
						end

						return nil
					end

					if str5 and str5.decode then
						ok, result = pcall(function()
							return str5:decode()
						end)

						if ok and result then
							str6 = result
						end

						if str6 then
							if not (#str6 < 5) then
								n4 = #str6
								tbl7 = {}

								for i = 1, n4 do
									tbl7[i] = 0
								end

								for i = 0, n4 - 1 do
									tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
								end

								tbl8 = {}

								for i = 5, n4 do
									tbl8[#tbl8 + 1] = tbl7[i]
								end

								tbl9 = {}

								for i = 1, #str4 do
									tbl9[i] = string.byte("sixsense_url_key_2026", i)
								end

								tbl10 = {}

								for i = 1, #tbl8 do
									tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
								end

								return table.concat(tbl10)
							end

							return nil
						end

						v14 = str5
						str5 = string.gsub
						str5 = str5(v14, "[^ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]", "")

						str6 = str5:gsub(".", function(arg2)
							if arg2 == "=" then
								return ""
							end
							local n5 = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):find(arg2) - 1
							local str7 = ""

							for i = 6, 1, -1 do
								local str8

								if n5 % 2 ^ i - n5 % 2 ^ (i - 1) > 0 then
									str8 = "1"
								else
									str8 = "0"
								end

								str7 ..= str8
							end

							return str7
						end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(dddddddd)
							if #dddddddd ~= 8 then
								return ""
							end
							local n5 = 0

							for i = 1, 8 do
								local n6

								if dddddddd:sub(i, i) == "1" then
									n6 = 2 ^ (8 - i) or 0
								else
									n6 = 0
									n5 += n6
									continue
								end

								n5 += n6
							end

							return string.char(n5)
						end)

						if str6 then
							if not (#str6 < 5) then
								n4 = #str6
								tbl7 = {}

								for i = 1, n4 do
									tbl7[i] = 0
								end

								for i = 0, n4 - 1 do
									tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
								end

								tbl8 = {}

								for i = 5, n4 do
									tbl8[#tbl8 + 1] = tbl7[i]
								end

								tbl9 = {}

								for i = 1, #str4 do
									tbl9[i] = string.byte("sixsense_url_key_2026", i)
								end

								tbl10 = {}

								for i = 1, #tbl8 do
									tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
								end

								return table.concat(tbl10)
							end

							return nil
						end

						return nil
					end

					v14 = str5
					str5 = string.gsub
					str5 = str5(v14, "[^ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]", "")

					str6 = str5:gsub(".", function(arg2)
						if arg2 == "=" then
							return ""
						end
						local n5 = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):find(arg2) - 1
						local str7 = ""

						for i = 6, 1, -1 do
							local str8

							if n5 % 2 ^ i - n5 % 2 ^ (i - 1) > 0 then
								str8 = "1"
							else
								str8 = "0"
							end

							str7 ..= str8
						end

						return str7
					end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(dddddddd)
						if #dddddddd ~= 8 then
							return ""
						end
						local n5 = 0

						for i = 1, 8 do
							local n6

							if dddddddd:sub(i, i) == "1" then
								n6 = 2 ^ (8 - i) or 0
							else
								n6 = 0
								n5 += n6
								continue
							end

							n5 += n6
						end

						return string.char(n5)
					end)

					if str6 then
						if not (#str6 < 5) then
							n4 = #str6
							tbl7 = {}

							for i = 1, n4 do
								tbl7[i] = 0
							end

							for i = 0, n4 - 1 do
								tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
							end

							tbl8 = {}

							for i = 5, n4 do
								tbl8[#tbl8 + 1] = tbl7[i]
							end

							tbl9 = {}

							for i = 1, #str4 do
								tbl9[i] = string.byte("sixsense_url_key_2026", i)
							end

							tbl10 = {}

							for i = 1, #tbl8 do
								tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
							end

							return table.concat(tbl10)
						end

						return nil
					end

					return nil
				end

				if str6 then
					if not (#str6 < 5) then
						n4 = #str6
						tbl7 = {}

						for i = 1, n4 do
							tbl7[i] = 0
						end

						for i = 0, n4 - 1 do
							tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
						end

						tbl8 = {}

						for i = 5, n4 do
							tbl8[#tbl8 + 1] = tbl7[i]
						end

						tbl9 = {}

						for i = 1, #str4 do
							tbl9[i] = string.byte("sixsense_url_key_2026", i)
						end

						tbl10 = {}

						for i = 1, #tbl8 do
							tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
						end

						return table.concat(tbl10)
					end

					return nil
				end

				if str5 and str5.decode then
					ok, result = pcall(function()
						return str5:decode()
					end)

					if ok and result then
						str6 = result
					end

					if str6 then
						if not (#str6 < 5) then
							n4 = #str6
							tbl7 = {}

							for i = 1, n4 do
								tbl7[i] = 0
							end

							for i = 0, n4 - 1 do
								tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
							end

							tbl8 = {}

							for i = 5, n4 do
								tbl8[#tbl8 + 1] = tbl7[i]
							end

							tbl9 = {}

							for i = 1, #str4 do
								tbl9[i] = string.byte("sixsense_url_key_2026", i)
							end

							tbl10 = {}

							for i = 1, #tbl8 do
								tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
							end

							return table.concat(tbl10)
						end

						return nil
					end

					v14 = str5
					str5 = string.gsub
					str5 = str5(v14, "[^ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]", "")

					str6 = str5:gsub(".", function(arg2)
						if arg2 == "=" then
							return ""
						end
						local n5 = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):find(arg2) - 1
						local str7 = ""

						for i = 6, 1, -1 do
							local str8

							if n5 % 2 ^ i - n5 % 2 ^ (i - 1) > 0 then
								str8 = "1"
							else
								str8 = "0"
							end

							str7 ..= str8
						end

						return str7
					end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(dddddddd)
						if #dddddddd ~= 8 then
							return ""
						end
						local n5 = 0

						for i = 1, 8 do
							local n6

							if dddddddd:sub(i, i) == "1" then
								n6 = 2 ^ (8 - i) or 0
							else
								n6 = 0
								n5 += n6
								continue
							end

							n5 += n6
						end

						return string.char(n5)
					end)

					if str6 then
						if not (#str6 < 5) then
							n4 = #str6
							tbl7 = {}

							for i = 1, n4 do
								tbl7[i] = 0
							end

							for i = 0, n4 - 1 do
								tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
							end

							tbl8 = {}

							for i = 5, n4 do
								tbl8[#tbl8 + 1] = tbl7[i]
							end

							tbl9 = {}

							for i = 1, #str4 do
								tbl9[i] = string.byte("sixsense_url_key_2026", i)
							end

							tbl10 = {}

							for i = 1, #tbl8 do
								tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
							end

							return table.concat(tbl10)
						end

						return nil
					end

					return nil
				end

				v14 = str5
				str5 = string.gsub
				str5 = str5(v14, "[^ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]", "")

				str6 = str5:gsub(".", function(arg2)
					if arg2 == "=" then
						return ""
					end
					local n5 = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):find(arg2) - 1
					local str7 = ""

					for i = 6, 1, -1 do
						local str8

						if n5 % 2 ^ i - n5 % 2 ^ (i - 1) > 0 then
							str8 = "1"
						else
							str8 = "0"
						end

						str7 ..= str8
					end

					return str7
				end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(dddddddd)
					if #dddddddd ~= 8 then
						return ""
					end
					local n5 = 0

					for i = 1, 8 do
						local n6

						if dddddddd:sub(i, i) == "1" then
							n6 = 2 ^ (8 - i) or 0
						else
							n6 = 0
							n5 += n6
							continue
						end

						n5 += n6
					end

					return string.char(n5)
				end)

				if str6 then
					if not (#str6 < 5) then
						n4 = #str6
						tbl7 = {}

						for i = 1, n4 do
							tbl7[i] = 0
						end

						for i = 0, n4 - 1 do
							tbl7[i + 1] = string.byte(str6, (i * 71 + 3) % n4 + 1) or 0
						end

						tbl8 = {}

						for i = 5, n4 do
							tbl8[#tbl8 + 1] = tbl7[i]
						end

						tbl9 = {}

						for i = 1, #str4 do
							tbl9[i] = string.byte("sixsense_url_key_2026", i)
						end

						tbl10 = {}

						for i = 1, #tbl8 do
							tbl10[i] = string.char(bit32.bxor(tbl8[i], tbl9[(i - 1) % #tbl9 + 1]))
						end

						return table.concat(tbl10)
					end

					return nil
				end

				return nil
			end)

			if ok and result and #result > 0 then
				return result
			end
			return nil
		end

		return nil
	end

	local function fn15(arg2)
		if not arg2 or type(arg2) ~= "string" then
			return arg2
		end

		if tbl4.ENCODE_REQUEST then
			local v14
			local ok, result, ok2, result2

			if crypt then
				v14 = nil

				if crypt.base64encode then
					local ok3, result3 = pcall(function()
						return crypt.base64encode(arg2)
					end)

					v14 = nil

					if ok3 then
						v14 = nil

						if result3 then
							v14 = result3

							if not v14 then
								ok, result = pcall(function()
									return (arg2:gsub(".", function(arg3)
										local v15 = arg3:byte()
										local str5 = ""

										for i = 8, 1, -1 do
											local str6

											if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
												str6 = "1"
											else
												str6 = "0"
											end

											str5 ..= str6
										end

										return str5
									end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
										if not (#dddddd < 6) then
											local n4 = 0

											for i = 1, 6 do
												local n5

												if dddddd:sub(i, i) == "1" then
													n5 = 2 ^ (6 - i) or 0
												else
													n5 = 0
													n4 += n5
													continue
												end

												n4 += n5
											end

											return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
										end

										return ""
									end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
								end)

								if ok and result then
									v14 = result
								end

								if not v14 then
									return arg2
								end
							end
						elseif v14 or not (base64 and base64.encode) then
							if not v14 then
								ok, result = pcall(function()
									return (arg2:gsub(".", function(arg3)
										local v15 = arg3:byte()
										local str5 = ""

										for i = 8, 1, -1 do
											local str6

											if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
												str6 = "1"
											else
												str6 = "0"
											end

											str5 ..= str6
										end

										return str5
									end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
										if not (#dddddd < 6) then
											local n4 = 0

											for i = 1, 6 do
												local n5

												if dddddd:sub(i, i) == "1" then
													n5 = 2 ^ (6 - i) or 0
												else
													n5 = 0
													n4 += n5
													continue
												end

												n4 += n5
											end

											return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
										end

										return ""
									end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
								end)

								if ok and result then
									v14 = result
								end

								if not v14 then
									return arg2
								end
							end
						else
							ok2, result2 = pcall(function()
								return base64.encode(arg2)
							end)

							if ok2 and result2 then
								v14 = result2
							elseif not v14 then
								ok, result = pcall(function()
									return (arg2:gsub(".", function(arg3)
										local v15 = arg3:byte()
										local str5 = ""

										for i = 8, 1, -1 do
											local str6

											if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
												str6 = "1"
											else
												str6 = "0"
											end

											str5 ..= str6
										end

										return str5
									end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
										if not (#dddddd < 6) then
											local n4 = 0

											for i = 1, 6 do
												local n5

												if dddddd:sub(i, i) == "1" then
													n5 = 2 ^ (6 - i) or 0
												else
													n5 = 0
													n4 += n5
													continue
												end

												n4 += n5
											end

											return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
										end

										return ""
									end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
								end)

								if ok and result then
									v14 = result
								end

								if not v14 then
									return arg2
								end
							end
						end
					elseif v14 or not (base64 and base64.encode) then
						if not v14 then
							ok, result = pcall(function()
								return (arg2:gsub(".", function(arg3)
									local v15 = arg3:byte()
									local str5 = ""

									for i = 8, 1, -1 do
										local str6

										if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
											str6 = "1"
										else
											str6 = "0"
										end

										str5 ..= str6
									end

									return str5
								end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
									if not (#dddddd < 6) then
										local n4 = 0

										for i = 1, 6 do
											local n5

											if dddddd:sub(i, i) == "1" then
												n5 = 2 ^ (6 - i) or 0
											else
												n5 = 0
												n4 += n5
												continue
											end

											n4 += n5
										end

										return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
									end

									return ""
								end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
							end)

							if ok and result then
								v14 = result
							end

							if not v14 then
								return arg2
							end
						end
					else
						ok2, result2 = pcall(function()
							return base64.encode(arg2)
						end)

						if ok2 and result2 then
							v14 = result2
						elseif not v14 then
							ok, result = pcall(function()
								return (arg2:gsub(".", function(arg3)
									local v15 = arg3:byte()
									local str5 = ""

									for i = 8, 1, -1 do
										local str6

										if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
											str6 = "1"
										else
											str6 = "0"
										end

										str5 ..= str6
									end

									return str5
								end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
									if not (#dddddd < 6) then
										local n4 = 0

										for i = 1, 6 do
											local n5

											if dddddd:sub(i, i) == "1" then
												n5 = 2 ^ (6 - i) or 0
											else
												n5 = 0
												n4 += n5
												continue
											end

											n4 += n5
										end

										return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
									end

									return ""
								end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
							end)

							if ok and result then
								v14 = result
							end

							if not v14 then
								return arg2
							end
						end
					end
				elseif v14 or not (base64 and base64.encode) then
					if not v14 then
						ok, result = pcall(function()
							return (arg2:gsub(".", function(arg3)
								local v15 = arg3:byte()
								local str5 = ""

								for i = 8, 1, -1 do
									local str6

									if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
										str6 = "1"
									else
										str6 = "0"
									end

									str5 ..= str6
								end

								return str5
							end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
								if not (#dddddd < 6) then
									local n4 = 0

									for i = 1, 6 do
										local n5

										if dddddd:sub(i, i) == "1" then
											n5 = 2 ^ (6 - i) or 0
										else
											n5 = 0
											n4 += n5
											continue
										end

										n4 += n5
									end

									return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
								end

								return ""
							end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
						end)

						if ok and result then
							v14 = result
						end

						if not v14 then
							return arg2
						end
					end
				else
					ok2, result2 = pcall(function()
						return base64.encode(arg2)
					end)

					if ok2 and result2 then
						v14 = result2
					elseif not v14 then
						ok, result = pcall(function()
							return (arg2:gsub(".", function(arg3)
								local v15 = arg3:byte()
								local str5 = ""

								for i = 8, 1, -1 do
									local str6

									if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
										str6 = "1"
									else
										str6 = "0"
									end

									str5 ..= str6
								end

								return str5
							end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
								if not (#dddddd < 6) then
									local n4 = 0

									for i = 1, 6 do
										local n5

										if dddddd:sub(i, i) == "1" then
											n5 = 2 ^ (6 - i) or 0
										else
											n5 = 0
											n4 += n5
											continue
										end

										n4 += n5
									end

									return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
								end

								return ""
							end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
						end)

						if ok and result then
							v14 = result
						end

						if not v14 then
							return arg2
						end
					end
				end
			elseif v14 or not (base64 and base64.encode) then
				if not v14 then
					ok, result = pcall(function()
						return (arg2:gsub(".", function(arg3)
							local v15 = arg3:byte()
							local str5 = ""

							for i = 8, 1, -1 do
								local str6

								if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
									str6 = "1"
								else
									str6 = "0"
								end

								str5 ..= str6
							end

							return str5
						end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
							if not (#dddddd < 6) then
								local n4 = 0

								for i = 1, 6 do
									local n5

									if dddddd:sub(i, i) == "1" then
										n5 = 2 ^ (6 - i) or 0
									else
										n5 = 0
										n4 += n5
										continue
									end

									n4 += n5
								end

								return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
							end

							return ""
						end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
					end)

					if ok and result then
						v14 = result
					end

					if not v14 then
						return arg2
					end
				end
			else
				ok2, result2 = pcall(function()
					return base64.encode(arg2)
				end)

				if ok2 and result2 then
					v14 = result2
				elseif not v14 then
					ok, result = pcall(function()
						return (arg2:gsub(".", function(arg3)
							local v15 = arg3:byte()
							local str5 = ""

							for i = 8, 1, -1 do
								local str6

								if v15 % 2 ^ i - v15 % 2 ^ (i - 1) > 0 then
									str6 = "1"
								else
									str6 = "0"
								end

								str5 ..= str6
							end

							return str5
						end) .. "0000"):gsub("%d%d%d?%d?%d?%d?", function(dddddd)
							if not (#dddddd < 6) then
								local n4 = 0

								for i = 1, 6 do
									local n5

									if dddddd:sub(i, i) == "1" then
										n5 = 2 ^ (6 - i) or 0
									else
										n5 = 0
										n4 += n5
										continue
									end

									n4 += n5
								end

								return ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(n4 + 1, n4 + 1)
							end

							return ""
						end) .. ({ "", "==", "=" })[#arg2 % 3 + 1]
					end)

					if ok and result then
						v14 = result
					end

					if not v14 then
						return arg2
					end
				end
			end

			return string.reverse(v14)
		end

		return arg2
	end

	local flag5 = false
	local connection
	local key

	local function fn16()
		local request_ = request

		if not request_ then
			if syn then
				request_ = syn.request

				if not request_ then
					if http then
						request_ = http.request

						if not request_ then
							request_ = http_request

							if not request_ then
								request_ = fluxus
								if request_ then
									return fluxus.request
								end
							end
						end
					else
						request_ = http_request

						if not request_ then
							request_ = fluxus
							if request_ then
								return fluxus.request
							end
						end
					end
				end
			elseif http then
				request_ = http.request

				if not request_ then
					request_ = http_request

					if not request_ then
						request_ = fluxus
						if request_ then
							return fluxus.request
						end
					end
				end
			else
				request_ = http_request

				if not request_ then
					request_ = fluxus
					if request_ then
						return fluxus.request
					end
				end
			end
		end

		return request_
	end

	local function fn17(sixsenseKey, sixsenseHwid, executor)
		if tbl4.HEARTBEAT_ENABLED then
			if flag5 then
				return
			end
			local v14 = fn16()

			if not v14 then
				if tbl4.DEBUG then
					warn("[sixsense] Heartbeat disabled - no HTTP request function")
					return
				end
				return
			end

			flag5 = true
			key = sixsenseKey

			if tbl4.DEBUG then
				print("[sixsense] Heartbeat started - interval: " .. tbl4.HEARTBEAT_INTERVAL .. "s")
			end

			local function fn18(reason)
				local sixsenseKickReason = tostring(reason or "Session terminated by admin")
				_G.SIXSENSE_KICKED = true
				_G.SIXSENSE_KICK_REASON = sixsenseKickReason

				if getgenv then
					getgenv().SIXSENSE_KICKED = true
					getgenv().SIXSENSE_KICK_REASON = sixsenseKickReason
				end

				flag5 = false

				pcall(function()
					local localPlayer2 = localPlayer or Players.LocalPlayer

					if localPlayer2 then
						localPlayer2:Kick(sixsenseKickReason)
					end
				end)

				if tbl4.DEBUG then
					warn("[sixsense] Kicked by admin: " .. sixsenseKickReason)
				end
			end

			local function fn19(arg2)
				if not arg2 then
					return
				end

				pcall(function()
					local body = arg2.Body
					local data

					if body then
						if type(body) == "string" then
							if body == "" then
								return
							end
							data = HttpService:JSONDecode(body)

							if data then
								if data.kick == 1 then
									fn18(data.reason)
									return
								end

								if data.kick == true then
									fn18(data.reason)
								end
							end
						end
					else
						body = arg2.body

						if body then
							if type(body) == "string" then
								if body == "" then
									return
								end
								data = HttpService:JSONDecode(body)

								if data then
									if data.kick == 1 then
										fn18(data.reason)
										return
									end

									if data.kick == true then
										fn18(data.reason)
									end
								end
							end
						else
							body = arg2.Text

							if body then
								if type(body) == "string" then
									if body == "" then
										return
									end
									data = HttpService:JSONDecode(body)

									if data then
										if data.kick == 1 then
											fn18(data.reason)
											return
										end

										if data.kick == true then
											fn18(data.reason)
										end
									end
								end
							else
								body = arg2.text

								if body then
									if type(body) == "string" then
										if body == "" then
											return
										end
										data = HttpService:JSONDecode(body)

										if data then
											if data.kick == 1 then
												fn18(data.reason)
												return
											end

											if data.kick == true then
												fn18(data.reason)
											end
										end
									end
								else
									body = arg2.Content

									if body then
										if type(body) == "string" then
											if body == "" then
												return
											end
											data = HttpService:JSONDecode(body)

											if data then
												if data.kick == 1 then
													fn18(data.reason)
													return
												end

												if data.kick == true then
													fn18(data.reason)
												end
											end
										end
									else
										body = arg2.content

										if body and type(body) == "string" then
											if body == "" then
												return
											end
											data = HttpService:JSONDecode(body)

											if data then
												if data.kick == 1 then
													fn18(data.reason)
													return
												end

												if data.kick == true then
													fn18(data.reason)
												end
											end
										end
									end
								end
							end
						end
					end
				end)
			end

			local function fn20()
				local v15

				local ok, result = pcall(function()
					local tbl7 = {
						Url = tbl4.API_URL .. "/heartbeat",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json", ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION },
					}

					local v16 = HttpService
					local jsonEncode = HttpService.JSONEncode
					local tbl8 = { key = key, hwid = fn15(sixsenseHwid), game_id = game.PlaceId }
					local name

					if localPlayer then
						name = localPlayer.Name or "Unknown"
					else
						name = "Unknown"
					end

					tbl8.player_name = name
					tbl8.executor = executor
					local enc

					if tbl4.ENCODE_REQUEST then
						enc = 1
					else
						enc = nil
					end

					tbl8._enc = enc
					tbl7.Body = jsonEncode(v16, tbl8)
					v15 = v14(tbl7)
				end)

				if ok then
					fn19(v15)
				end

				if tbl4.DEBUG then
					if ok then
						print("[sixsense] Heartbeat sent successfully")
						return
					end
					warn("[sixsense] Heartbeat error: " .. tostring(result))
				end
			end

			local function fn21()
				local v15

				local ok = pcall(function()
					local tbl7 = {
						Url = tbl4.API_URL .. "/session/check",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json", ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION },
					}

					local v16 = HttpService
					local jsonEncode = HttpService.JSONEncode
					local tbl8 = { key = key, wait = true, hwid = fn15(sixsenseHwid), game_id = game.PlaceId }
					local name

					if localPlayer then
						name = localPlayer.Name or "Unknown"
					else
						name = "Unknown"
					end

					tbl8.player_name = name
					tbl8.executor = executor
					local enc

					if tbl4.ENCODE_REQUEST then
						enc = 1
					else
						enc = nil
					end

					tbl8._enc = enc
					tbl7.Body = jsonEncode(v16, tbl8)
					v15 = v14(tbl7)
				end)

				fn19(v15)
				if ok then
					return v15 ~= nil
				end
				return ok
			end

			task.spawn(function()
				fn20()
			end)

			task.spawn(function()
				while true do
					if flag5 then
						task.wait(tbl4.HEARTBEAT_INTERVAL)
						if flag5 then
							fn20()
							continue
						end
						break
					end

					break
				end

				if tbl4.DEBUG then
					print("[sixsense] Heartbeat loop ended")
				end
			end)

			task.spawn(function()
				while true do
					if flag5 then
						local v15 = fn21()

						if flag5 then
							if v15 then
								task.wait(0.1)
							else
								task.wait(tbl4.KICK_CHECK_INTERVAL)
							end

							continue
						end

						break
					end

					break
				end
			end)

			local function fn22()
				if key then
					pcall(function()
						v14({
							Url = tbl4.API_URL .. "/heartbeat",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json", ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION },
							Body = HttpService:JSONEncode({ key = key, action = "goodbye" }),
						})
					end)

					if tbl4.DEBUG then
						print("[sixsense] Goodbye signal sent")
					end
				end
			end

			pcall(function()
				connection = Players.PlayerRemoving:Connect(function(player)
					if player == localPlayer then
						flag5 = false
						fn22()

						if tbl4.DEBUG then
							print("[sixsense] Heartbeat stopped - player leaving")
						end
					end
				end)
			end)

			pcall(function()
				game:BindToClose(function()
					flag5 = false
					fn22()
				end)
			end)
		end
	end

	local function fn18()
		flag5 = false

		if connection then
			pcall(function()
				connection:Disconnect()
			end)

			connection = nil
		end
	end

	local tbl7 = {
		taskWait = task.wait,
		taskSpawn = task.spawn,
		debugInfo = debug and debug.info,
		getmetatable = getmetatable,
		pcall = pcall,
		rawget = rawget,
		rawset = rawset,
	}

	local n4 = (n2 + v12) % 4294967296
	tbl7.type = type
	tbl7.tostring = tostring
	tbl7.ipairs = ipairs
	tbl7.tableInsert = table.insert
	tbl7.stringFind = string.find
	tbl7.stringLower = string.lower
	tbl7.stringSub = string.sub
	tbl7.mathRandom = math.random
	tbl7.osTime = os.time
	tbl7.Instance = Instance

	pcall(function()
		local v14 = getmetatable(game)

		if v14 then
			if v14.__index and type(v14.__index) == "function" then
				tbl7.mtIndexFn = v14.__index
			end

			if v14.__namecall and type(v14.__namecall) == "function" then
				tbl7.mtNamecallFn = v14.__namecall
			end
		end
	end)

	pcall(function()
		tbl7.fireServerFn = Instance.new("RemoteEvent").FireServer
	end)

	setmetatable(tbl7, {
		__newindex = function()
		end,
		__metatable = "[sixsense baseline]",
	})

	local object2 = {
		_running = true,
		_reported = false,
		_alive = 0,
		_lastAlive = os.time(),
		_detections = 0,
		_confirmCount = 0,
	}

	local taskWait = tbl7.taskWait
	local taskSpawn = tbl7.taskSpawn
	local debugInfo = tbl7.debugInfo
	local getmetatable_ = tbl7.getmetatable
	local pcall_ = tbl7.pcall
	local rawget_ = tbl7.rawget
	local rawset_ = tbl7.rawset
	local type_ = tbl7.type
	local tostring_ = tbl7.tostring
	local ipairs_ = tbl7.ipairs
	local tableInsert = tbl7.tableInsert
	local stringFind = tbl7.stringFind
	local stringLower = tbl7.stringLower
	local stringSub = tbl7.stringSub
	local mathRandom = tbl7.mathRandom
	local osTime = tbl7.osTime
	local instance = tbl7.Instance
	local flag6 = false

	pcall_(function()
		if identifyexecutor and type_(identifyexecutor) == "function" then
			local v14 = identifyexecutor()

			if v14 and type_(v14) == "string" then
				local v15 = stringLower(v14)
				if stringFind(v15, "solara") then
					flag6 = true
					return
				end

				if stringFind(v15, "wave") then
					flag6 = true
					return
				end

				if stringFind(v15, "xeno") then
					flag6 = true
					return
				end

				if stringFind(v15, "potassium") then
					flag6 = true
				end
			end
		end
	end)

	object2.reportSpy = function(dm, fl)
		if object2._reported then
			return
		end
		object2._reported = true

		pcall_(function()
			local HttpService2 = game:GetService("HttpService")
			local request_, tbl8, v14, jsonEncode, tbl9, sixsenseHwid, exec

			if syn then
				request_ = syn.request

				if request_ then
					tbl8 = {
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
					}

					v14 = HttpService2
					jsonEncode = HttpService2.JSONEncode
					tbl9 = {}

					if getgenv then
						sixsenseHwid = getgenv().SIXSENSE_HWID

						if not sixsenseHwid then
							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = ""
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end
					else
						sixsenseHwid = _G.SIXSENSE_HWID or ""
					end

					tbl9.hwid = sixsenseHwid
					tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
					tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
					tbl9.gid = game.PlaceId

					if identifyexecutor then
						exec = identifyexecutor() or "unknown"
					else
						exec = "unknown"
						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					tbl9.exec = exec
					tbl9.dm = dm
					tbl9.fl = fl
					tbl9.ts = osTime()
					tbl9.source = "runtime_watchdog_v2"
					tbl8.Body = jsonEncode(v14, tbl9)
					request_(tbl8)
					return
				end

				if http then
					request_ = http.request

					if request_ then
						tbl8 = {
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
						}

						v14 = HttpService2
						jsonEncode = HttpService2.JSONEncode
						tbl9 = {}

						if getgenv then
							sixsenseHwid = getgenv().SIXSENSE_HWID

							if not sixsenseHwid then
								sixsenseHwid = _G.SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								sixsenseHwid = ""
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end
						else
							sixsenseHwid = _G.SIXSENSE_HWID or ""
						end

						tbl9.hwid = sixsenseHwid
						tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
						tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
						tbl9.gid = game.PlaceId

						if identifyexecutor then
							exec = identifyexecutor() or "unknown"
						else
							exec = "unknown"
							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					request_ = http_request

					if request_ then
						tbl8 = {
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
						}

						v14 = HttpService2
						jsonEncode = HttpService2.JSONEncode
						tbl9 = {}

						if getgenv then
							sixsenseHwid = getgenv().SIXSENSE_HWID

							if not sixsenseHwid then
								sixsenseHwid = _G.SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								sixsenseHwid = ""
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end
						else
							sixsenseHwid = _G.SIXSENSE_HWID or ""
						end

						tbl9.hwid = sixsenseHwid
						tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
						tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
						tbl9.gid = game.PlaceId

						if identifyexecutor then
							exec = identifyexecutor() or "unknown"
						else
							exec = "unknown"
							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					request_ = request

					if request_ then
						tbl8 = {
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
						}

						v14 = HttpService2
						jsonEncode = HttpService2.JSONEncode
						tbl9 = {}

						if getgenv then
							sixsenseHwid = getgenv().SIXSENSE_HWID

							if not sixsenseHwid then
								sixsenseHwid = _G.SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								sixsenseHwid = ""
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end
						else
							sixsenseHwid = _G.SIXSENSE_HWID or ""
						end

						tbl9.hwid = sixsenseHwid
						tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
						tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
						tbl9.gid = game.PlaceId

						if identifyexecutor then
							exec = identifyexecutor() or "unknown"
						else
							exec = "unknown"
							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					if fluxus then
						request_ = fluxus.request

						if request_ then
							tbl8 = {
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
							}

							v14 = HttpService2
							jsonEncode = HttpService2.JSONEncode
							tbl9 = {}

							if getgenv then
								sixsenseHwid = getgenv().SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								sixsenseHwid = _G.SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.hwid = ""
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.hwid = ""
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
						end
					end
				else
					request_ = http_request

					if request_ then
						tbl8 = {
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
						}

						v14 = HttpService2
						jsonEncode = HttpService2.JSONEncode
						tbl9 = {}

						if getgenv then
							sixsenseHwid = getgenv().SIXSENSE_HWID

							if not sixsenseHwid then
								sixsenseHwid = _G.SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								sixsenseHwid = ""
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end
						else
							sixsenseHwid = _G.SIXSENSE_HWID or ""
						end

						tbl9.hwid = sixsenseHwid
						tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
						tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
						tbl9.gid = game.PlaceId

						if identifyexecutor then
							exec = identifyexecutor() or "unknown"
						else
							exec = "unknown"
							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					request_ = request

					if request_ then
						tbl8 = {
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
						}

						v14 = HttpService2
						jsonEncode = HttpService2.JSONEncode
						tbl9 = {}

						if getgenv then
							sixsenseHwid = getgenv().SIXSENSE_HWID

							if not sixsenseHwid then
								sixsenseHwid = _G.SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								sixsenseHwid = ""
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end
						else
							sixsenseHwid = _G.SIXSENSE_HWID or ""
						end

						tbl9.hwid = sixsenseHwid
						tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
						tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
						tbl9.gid = game.PlaceId

						if identifyexecutor then
							exec = identifyexecutor() or "unknown"
						else
							exec = "unknown"
							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					if fluxus then
						request_ = fluxus.request

						if request_ then
							tbl8 = {
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
							}

							v14 = HttpService2
							jsonEncode = HttpService2.JSONEncode
							tbl9 = {}

							if getgenv then
								sixsenseHwid = getgenv().SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								sixsenseHwid = _G.SIXSENSE_HWID

								if sixsenseHwid then
									tbl9.hwid = sixsenseHwid
									tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
									tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
									tbl9.gid = game.PlaceId

									if identifyexecutor then
										exec = identifyexecutor() or "unknown"
									else
										exec = "unknown"
										tbl9.exec = exec
										tbl9.dm = dm
										tbl9.fl = fl
										tbl9.ts = osTime()
										tbl9.source = "runtime_watchdog_v2"
										tbl8.Body = jsonEncode(v14, tbl9)
										request_(tbl8)
										return
									end

									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.hwid = ""
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.hwid = ""
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
						end
					end
				end
			elseif http then
				request_ = http.request

				if request_ then
					tbl8 = {
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
					}

					v14 = HttpService2
					jsonEncode = HttpService2.JSONEncode
					tbl9 = {}

					if getgenv then
						sixsenseHwid = getgenv().SIXSENSE_HWID

						if not sixsenseHwid then
							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = ""
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end
					else
						sixsenseHwid = _G.SIXSENSE_HWID or ""
					end

					tbl9.hwid = sixsenseHwid
					tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
					tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
					tbl9.gid = game.PlaceId

					if identifyexecutor then
						exec = identifyexecutor() or "unknown"
					else
						exec = "unknown"
						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					tbl9.exec = exec
					tbl9.dm = dm
					tbl9.fl = fl
					tbl9.ts = osTime()
					tbl9.source = "runtime_watchdog_v2"
					tbl8.Body = jsonEncode(v14, tbl9)
					request_(tbl8)
					return
				end

				request_ = http_request

				if request_ then
					tbl8 = {
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
					}

					v14 = HttpService2
					jsonEncode = HttpService2.JSONEncode
					tbl9 = {}

					if getgenv then
						sixsenseHwid = getgenv().SIXSENSE_HWID

						if not sixsenseHwid then
							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = ""
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end
					else
						sixsenseHwid = _G.SIXSENSE_HWID or ""
					end

					tbl9.hwid = sixsenseHwid
					tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
					tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
					tbl9.gid = game.PlaceId

					if identifyexecutor then
						exec = identifyexecutor() or "unknown"
					else
						exec = "unknown"
						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					tbl9.exec = exec
					tbl9.dm = dm
					tbl9.fl = fl
					tbl9.ts = osTime()
					tbl9.source = "runtime_watchdog_v2"
					tbl8.Body = jsonEncode(v14, tbl9)
					request_(tbl8)
					return
				end

				request_ = request

				if request_ then
					tbl8 = {
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
					}

					v14 = HttpService2
					jsonEncode = HttpService2.JSONEncode
					tbl9 = {}

					if getgenv then
						sixsenseHwid = getgenv().SIXSENSE_HWID

						if not sixsenseHwid then
							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = ""
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end
					else
						sixsenseHwid = _G.SIXSENSE_HWID or ""
					end

					tbl9.hwid = sixsenseHwid
					tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
					tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
					tbl9.gid = game.PlaceId

					if identifyexecutor then
						exec = identifyexecutor() or "unknown"
					else
						exec = "unknown"
						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					tbl9.exec = exec
					tbl9.dm = dm
					tbl9.fl = fl
					tbl9.ts = osTime()
					tbl9.source = "runtime_watchdog_v2"
					tbl8.Body = jsonEncode(v14, tbl9)
					request_(tbl8)
					return
				end

				if fluxus then
					request_ = fluxus.request

					if request_ then
						tbl8 = {
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
						}

						v14 = HttpService2
						jsonEncode = HttpService2.JSONEncode
						tbl9 = {}

						if getgenv then
							sixsenseHwid = getgenv().SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.hwid = ""
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						sixsenseHwid = _G.SIXSENSE_HWID

						if sixsenseHwid then
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.hwid = ""
						tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
						tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
						tbl9.gid = game.PlaceId

						if identifyexecutor then
							exec = identifyexecutor() or "unknown"
						else
							exec = "unknown"
							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
					end
				end
			else
				request_ = http_request

				if request_ then
					tbl8 = {
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
					}

					v14 = HttpService2
					jsonEncode = HttpService2.JSONEncode
					tbl9 = {}

					if getgenv then
						sixsenseHwid = getgenv().SIXSENSE_HWID

						if not sixsenseHwid then
							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = ""
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end
					else
						sixsenseHwid = _G.SIXSENSE_HWID or ""
					end

					tbl9.hwid = sixsenseHwid
					tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
					tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
					tbl9.gid = game.PlaceId

					if identifyexecutor then
						exec = identifyexecutor() or "unknown"
					else
						exec = "unknown"
						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					tbl9.exec = exec
					tbl9.dm = dm
					tbl9.fl = fl
					tbl9.ts = osTime()
					tbl9.source = "runtime_watchdog_v2"
					tbl8.Body = jsonEncode(v14, tbl9)
					request_(tbl8)
					return
				end

				request_ = request

				if request_ then
					tbl8 = {
						Url = tbl4.API_URL .. "/report/crack",
						Method = "POST",
						Headers = { ["Content-Type"] = "application/json" },
					}

					v14 = HttpService2
					jsonEncode = HttpService2.JSONEncode
					tbl9 = {}

					if getgenv then
						sixsenseHwid = getgenv().SIXSENSE_HWID

						if not sixsenseHwid then
							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = ""
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end
					else
						sixsenseHwid = _G.SIXSENSE_HWID or ""
					end

					tbl9.hwid = sixsenseHwid
					tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
					tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
					tbl9.gid = game.PlaceId

					if identifyexecutor then
						exec = identifyexecutor() or "unknown"
					else
						exec = "unknown"
						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
						return
					end

					tbl9.exec = exec
					tbl9.dm = dm
					tbl9.fl = fl
					tbl9.ts = osTime()
					tbl9.source = "runtime_watchdog_v2"
					tbl8.Body = jsonEncode(v14, tbl9)
					request_(tbl8)
					return
				end

				if fluxus then
					request_ = fluxus.request

					if request_ then
						tbl8 = {
							Url = tbl4.API_URL .. "/report/crack",
							Method = "POST",
							Headers = { ["Content-Type"] = "application/json" },
						}

						v14 = HttpService2
						jsonEncode = HttpService2.JSONEncode
						tbl9 = {}

						if getgenv then
							sixsenseHwid = getgenv().SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							sixsenseHwid = _G.SIXSENSE_HWID

							if sixsenseHwid then
								tbl9.hwid = sixsenseHwid
								tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
								tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
								tbl9.gid = game.PlaceId

								if identifyexecutor then
									exec = identifyexecutor() or "unknown"
								else
									exec = "unknown"
									tbl9.exec = exec
									tbl9.dm = dm
									tbl9.fl = fl
									tbl9.ts = osTime()
									tbl9.source = "runtime_watchdog_v2"
									tbl8.Body = jsonEncode(v14, tbl9)
									request_(tbl8)
									return
								end

								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.hwid = ""
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						sixsenseHwid = _G.SIXSENSE_HWID

						if sixsenseHwid then
							tbl9.hwid = sixsenseHwid
							tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
							tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
							tbl9.gid = game.PlaceId

							if identifyexecutor then
								exec = identifyexecutor() or "unknown"
							else
								exec = "unknown"
								tbl9.exec = exec
								tbl9.dm = dm
								tbl9.fl = fl
								tbl9.ts = osTime()
								tbl9.source = "runtime_watchdog_v2"
								tbl8.Body = jsonEncode(v14, tbl9)
								request_(tbl8)
								return
							end

							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.hwid = ""
						tbl9.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
						tbl9.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
						tbl9.gid = game.PlaceId

						if identifyexecutor then
							exec = identifyexecutor() or "unknown"
						else
							exec = "unknown"
							tbl9.exec = exec
							tbl9.dm = dm
							tbl9.fl = fl
							tbl9.ts = osTime()
							tbl9.source = "runtime_watchdog_v2"
							tbl8.Body = jsonEncode(v14, tbl9)
							request_(tbl8)
							return
						end

						tbl9.exec = exec
						tbl9.dm = dm
						tbl9.fl = fl
						tbl9.ts = osTime()
						tbl9.source = "runtime_watchdog_v2"
						tbl8.Body = jsonEncode(v14, tbl9)
						request_(tbl8)
					end
				end
			end
		end)

		pcall_(function()
			local HttpService2 = game:GetService("HttpService")
			local v14 = HttpService2
			local jsonEncode = HttpService2.JSONEncode
			local tbl8 = {}
			local sixsenseHwid

			if getgenv then
				sixsenseHwid = getgenv().SIXSENSE_HWID or _G.SIXSENSE_HWID or ""
			else
				sixsenseHwid = _G.SIXSENSE_HWID or ""
			end

			tbl8.hwid = sixsenseHwid
			tbl8.pid = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
			tbl8.pn = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
			tbl8.gid = game.PlaceId
			local exec

			if identifyexecutor then
				exec = identifyexecutor() or "unknown"
			else
				exec = "unknown"
				tbl8.exec = exec
				tbl8.dm = dm
				tbl8.fl = fl
				tbl8.ts = osTime()
				tbl8.source = "runtime_watchdog_v2_backup"
				HttpService2:PostAsync(tbl4.API_URL .. "/report/crack", jsonEncode(v14, tbl8), Enum.HttpContentType.ApplicationJson, false)
				return
			end

			tbl8.exec = exec
			tbl8.dm = dm
			tbl8.fl = fl
			tbl8.ts = osTime()
			tbl8.source = "runtime_watchdog_v2_backup"
			HttpService2:PostAsync(tbl4.API_URL .. "/report/crack", jsonEncode(v14, tbl8), Enum.HttpContentType.ApplicationJson, false)
		end)
	end

	object2.disableAllFeatures = function()
		pcall_(function()
			local gameFeatureState = rawget_(_G, "GameFeatureState")

			if gameFeatureState then
				rawset_(gameFeatureState, "AutoParryEnabled", false)
				rawset_(gameFeatureState, "AutoWiggleEnabled", false)
				rawset_(gameFeatureState, "AutoAttackEnabled", false)
				rawset_(gameFeatureState, "AutoBreakEnabled", false)
				rawset_(gameFeatureState, "AutoBasicAttackEnabled", false)
				rawset_(gameFeatureState, "DoubleTapEnabled", false)
				rawset_(gameFeatureState, "SpearAimbotEnabled", false)
				rawset_(gameFeatureState, "AutoDropPalletEnabled", false)
				rawset_(gameFeatureState, "NoPalletStunEnabled", false)
				rawset_(gameFeatureState, "AntiBlindEnabled", false)
				rawset_(gameFeatureState, "FakeKnockEnabled", false)
				rawset_(gameFeatureState, "SurvivorNoSlowdownEnabled", false)
				rawset_(gameFeatureState, "KillerNoSlowdownEnabled", false)
				rawset_(gameFeatureState, "SkipCutsceneEnabled", false)
			end
		end)
	end

	object2.checkAntiTamper = function()
		local tbl8 = {}
		local flag7 = false

		pcall_(function()
			if task.wait ~= taskWait then
				flag7 = true
				tableInsert(tbl8, "tamper_taskwait_swapped")
			end

			if task.spawn ~= taskSpawn then
				flag7 = true
				tableInsert(tbl8, "tamper_taskspawn_swapped")
			end

			if debug and debug.info ~= debugInfo then
				flag7 = true
				tableInsert(tbl8, "tamper_debuginfo_swapped")
			end
		end)

		if not flag6 and debugInfo then
			pcall_(function()
				local v14, v15 = pcall_(debugInfo, task.wait, "s")

				if v14 and v15 and type_(v15) == "string" then
					local v16 = stringLower(v15)

					if not (stringFind(v16, "%[c%]") or stringFind(v16, "builtin") or stringFind(v16, "native") or not (#v15 > 3)) then
						flag7 = true
						tableInsert(tbl8, "tamper_taskwait_lua:" .. stringSub(tostring_(v15), 1, 30))
					end
				end
			end)
		end

		return flag7, tbl8
	end

	object2.checkMetatable = function()
		local tbl8 = {}
		local flag7 = false

		pcall_(function()
			if debugInfo then
				local v14 = getmetatable_(game)

				if v14 then
					if v14.__index and type_(v14.__index) == "function" and tbl7.mtIndexFn and v14.__index ~= tbl7.mtIndexFn then
						if not flag6 then
							flag7 = true
						end

						tableInsert(tbl8, "mt_index_fn_changed")
					end

					if v14.__namecall and type_(v14.__namecall) == "function" and tbl7.mtNamecallFn and v14.__namecall ~= tbl7.mtNamecallFn then
						if not flag6 then
							flag7 = true
						end

						tableInsert(tbl8, "mt_namecall_fn_changed")
					end

					if not flag6 and v14.__newindex and type_(v14.__newindex) == "function" then
						local v15, v16 = pcall_(debugInfo, v14.__newindex, "s")

						if v15 and v16 and type_(v16) == "string" then
							local v17 = stringLower(v16)

							if not (stringFind(v17, "%[c%]") or stringFind(v17, "builtin") or stringFind(v17, "native") or not (#v16 > 3)) then
								flag7 = true
								tableInsert(tbl8, "mt_newindex_hook:" .. stringSub(tostring_(v16), 1, 30))
							end
						end
					end
				end
			end
		end)

		return flag7, tbl8
	end

	object2.checkFireServer = function()
		local tbl8 = {}
		local flag7 = false

		pcall_(function()
			if debugInfo then
				local RemoteEvent = instance.new("RemoteEvent")
				local fireServer = RemoteEvent.FireServer

				if fireServer ~= RemoteEvent.FireServer then
					if not flag6 then
						flag7 = true
					end

					tableInsert(tbl8, "fireserver_wrap_identity")
					return
				end

				if tbl7.fireServerFn and fireServer ~= tbl7.fireServerFn then
					if not flag6 then
						flag7 = true
					end

					tableInsert(tbl8, "fireserver_fn_changed")
				end
			end
		end)

		return flag7, tbl8
	end

	object2.checkSpyGUI = function()
		local tbl8 = {}
		local flag7 = false

		pcall_(function()
			local tbl9 = {}
			local CoreGui = game:GetService("CoreGui")
			local playerGui = game.Players.LocalPlayer and game.Players.LocalPlayer:FindFirstChild("PlayerGui")
			tbl9[1] = CoreGui
			tbl9[2] = playerGui

			if gethui then
				local v14, v15 = pcall_(gethui)

				if v14 and v15 then
					tableInsert(tbl9, v15)
				end
			end

			for _, value in ipairs_(tbl9) do
				if value then
					for _, child in ipairs_(value:GetChildren()) do
						local v14 = stringLower(child.Name)

						if stringFind(v14, "cobalt") or stringFind(v14, "simplespy") or stringFind(v14, "httpspy") or stringFind(v14, "remotespy") or stringFind(v14, "remote.mon") or stringFind(v14, "network.intercept") or stringFind(v14, "remote.logger") then
							flag7 = true
							tableInsert(tbl8, "gui_spy:" .. child.Name)

							pcall_(function()
								child:Destroy()
							end)
						end
					end
				end
			end
		end)

		return flag7, tbl8
	end

	object2.checkSpyGlobals = function()
		local tbl8 = {}
		local flag7 = false

		pcall_(function()
			local tbl9 = {}
			tbl9[1] = "Cobalt"
			tbl9[2] = "cobalt"
			tbl9[3] = "CobaltAPI"
			tbl9[4] = "CobaltPlugin"
			tbl9[5] = "CobaltPlugins"
			tbl9[6] = "CobaltMonitor"
			tbl9[7] = "CobaltIntercept"
			tbl9[8] = "CobaltUI"
			tbl9[9] = "CobaltMain"
			tbl9[10] = "CobaltInitialized"
			tbl9[11] = "CobaltAutoExecuted"
			tbl9[12] = "COBALT_LATEST_URL"
			tbl9[13] = "SimpleSpy"
			tbl9[14] = "HttpSpy"
			tbl9[15] = "RemoteSpy"
			tbl9[16] = "RemoteMonitor"
			tbl9[17] = "NetworkInterceptor"
			tbl9[18] = "RemoteLogger"
			tbl9[19] = "CallLogger"
			tbl9[20] = "wax"

			for _, value in ipairs_(tbl9) do
				if rawget_(_G, value) ~= nil then
					flag7 = true
					tableInsert(tbl8, "G_spy:" .. value)
				end

				if getgenv and rawget_(getgenv(), value) ~= nil then
					flag7 = true
					tableInsert(tbl8, "genv_spy:" .. value)
				end
			end
		end)

		return flag7, tbl8
	end

	object2.checkLogFiles = function()
		local tbl8 = {}
		local flag7 = false

		pcall_(function()
			if isfile then
				for _, value in ipairs_({
					"cobalt_log.txt",
					"cobalt_logs.txt",
					"cobalt_dump.txt",
					"remote_log.txt",
					"network_log.txt",
					"intercept_log.txt",
					"spy_log.txt",
					"remotespy_log.txt",
				}) do
					local v14, v15 = pcall_(isfile, value)

					if v14 and v15 then
						flag7 = true
						tableInsert(tbl8, "logfile:" .. value)
					end
				end
			end
		end)

		return flag7, tbl8
	end

	object2.checkNamecallHook = function()
		local tbl8 = {}

		pcall_(function()
			if debugInfo then
				local v14 = getmetatable_(game)

				if v14 and v14.__namecall then
					if debug and debug.getupvalue then
						local v15, v16 = pcall_(debug.getupvalue, v14.__namecall, 1)

						if v15 and v16 ~= nil then
							tableInsert(tbl8, "namecall_has_upvalues")
						end
					end

					if v14.__newindex and type_(v14.__newindex) == "function" and debug and debug.getupvalue then
						local v15, v16 = pcall_(debug.getupvalue, v14.__newindex, 1)

						if v15 and v16 ~= nil then
							tableInsert(tbl8, "newindex_has_upvalues")
						end
					end

					if v14.__index and type_(v14.__index) == "function" and debug and debug.getupvalue then
						local v15, v16 = pcall_(debug.getupvalue, v14.__index, 1)

						if v15 and v16 ~= nil then
							tableInsert(tbl8, "index_has_upvalues")
						end
					end
				end
			end
		end)

		return false, tbl8
	end

	object2.checkFireServerHook = function()
		local tbl8 = {}

		pcall_(function()
			if debugInfo and debug and debug.getupvalue then
				local fireServer = instance.new("RemoteEvent").FireServer

				if fireServer and type_(fireServer) == "function" then
					local v14, v15 = pcall_(debug.getupvalue, fireServer, 1)

					if v14 and v15 ~= nil then
						tableInsert(tbl8, "fireserver_has_upvalues")
					end
				end

				local invokeServer = instance.new("RemoteFunction").InvokeServer

				if invokeServer and type_(invokeServer) == "function" then
					local v14, v15 = pcall_(debug.getupvalue, invokeServer, 1)

					if v14 and v15 ~= nil then
						tableInsert(tbl8, "invokeserver_has_upvalues")
					end
				end
			end
		end)

		return false, tbl8
	end

	object2.runAllChecks = function()
		local tbl8 = {}
		local count = 0

		for _, value in ipairs_({
			{ fn = object2.checkAntiTamper },
			{ fn = object2.checkMetatable },
			{ fn = object2.checkFireServer },
			{ fn = object2.checkSpyGUI },
			{ fn = object2.checkSpyGlobals },
			{ fn = object2.checkLogFiles },
			{ fn = object2.checkNamecallHook },
			{ fn = object2.checkFireServerHook },
		}) do
			local v14, v15, tbl9 = pcall_(value.fn)

			if v14 then
				tbl9 = tbl9 or {}

				for _, value2 in ipairs_(tbl9) do
					tableInsert(tbl8, value2)
				end

				if v15 then
					count += 1
				end
			end
		end

		local flag7 = count >= 2

		if count < 2 then
			local count2 = 0
			local flag8 = false

			for _, value in ipairs_(tbl8) do
				if stringFind(value, "genv_spy:CobaltInitialized") then
					count2 += 1
				elseif stringFind(value, "G_spy:CobaltInitialized") then
					count2 += 1
				elseif stringFind(value, "genv_spy:CobaltAutoExecuted") then
					count2 += 1
				elseif stringFind(value, "G_spy:CobaltAutoExecuted") then
					count2 += 1
				elseif stringFind(value, "genv_spy:Cobalt") or stringFind(value, "G_spy:Cobalt") then
					if not (stringFind(value, "CobaltInitialized") or stringFind(value, "CobaltAutoExecuted")) then
						count2 += 1
					end
				elseif stringFind(value, "genv_spy:wax") then
					count2 += 1
				elseif stringFind(value, "G_spy:wax") then
					count2 += 1
				elseif stringFind(value, "getgenv.Cobalt") then
					count2 += 1
				elseif stringFind(value, "getgenv.wax") then
					count2 += 1
				end

				if stringFind(value, "fireserver_has_upvalues") then
					flag8 = true
				elseif stringFind(value, "invokeserver_has_upvalues") then
					flag8 = true
				elseif stringFind(value, "namecall_has_upvalues") then
					flag8 = true
				elseif stringFind(value, "newindex_has_upvalues") then
					flag8 = true
				elseif stringFind(value, "index_has_upvalues") then
					flag8 = true
				end
			end

			if count2 >= 2 then
				return true, tbl8
			end

			if count2 >= 1 and flag8 then
				return true, tbl8
			end
		end

		return flag7, tbl8
	end

	taskSpawn(function()
		while true do
			if object2._running then
				taskWait(mathRandom(50, 100) / 10)

				if object2._running then
					object2._alive = object2._alive + 1
					object2._lastAlive = osTime()
					local v14, v15 = object2.runAllChecks()

					if v14 then
						object2._detections = object2._detections + 1
						object2.reportSpy({ "runtime_cobalt_spy" }, v15)
						object2.disableAllFeatures()
					end

					continue
				end

				break
			end

			break
		end
	end)

	local function fn19()
		local state = 1
		local tbl8, v14, n5, stateLoop1, v15, v16, stateLoop2, v17, v18, stateLoop3, v19, stateLoop4, v20, stateLoop5, v21, v22, stateLoop6, v23, count, flag7, stateLoop7, v24

		while true do
			if state < 34 then
				if state < 17 then
					if state == 1 then
						taskWait(mathRandom(30, 60) / 10)
						state = 2
					elseif state == 2 then
						if object2._running then
							state = 3
						else
							state = 4
						end
					elseif state == 3 then
						taskWait(mathRandom(70, 120) / 10)

						if object2._running then
							state = 5
						else
							state = 4
						end
					else
						if state == 4 then
							return
						end

						if state == 5 then
							object2._alive = object2._alive + 1
							object2._lastAlive = osTime()
							tbl8 = {}
							local v25
							v25, v14 = object2.checkMetatable()
							n5 = 0

							if v25 then
								state = 6
							else
								state = 9
							end
						elseif state == 6 then
							stateLoop1 = (function(...)
								local v25, v26, var = ...

								local v27 = coroutine.wrap(function()
									coroutine.yield()

									for k, value in v25, v26, var do
										coroutine.yield(true, k, value)
									end
								end)

								v27()
								return v27
							end)(ipairs_(v14))

							state = 7
						elseif state == 7 then
							local stateMore1, v25
							stateMore1, v25, v15 = stateLoop1()

							if stateMore1 then
								state = 66
							else
								state = 8
							end
						elseif state == 8 then
							n5 = 1
							state = 9
						elseif state == 9 then
							local v25
							v25, v16 = object2.checkFireServer()

							if v25 then
								state = 10
							else
								state = 12
							end
						elseif state == 10 then
							n5 += 1

							stateLoop2 = (function(...)
								local v25, v26, var = ...

								local v27 = coroutine.wrap(function()
									coroutine.yield()

									for k, value in v25, v26, var do
										coroutine.yield(true, k, value)
									end
								end)

								v27()
								return v27
							end)(ipairs_(v16))

							state = 11
						elseif state == 11 then
							local stateMore2, v25
							stateMore2, v25, v17 = stateLoop2()

							if stateMore2 then
								state = 65
							else
								state = 12
							end
						elseif state == 12 then
							local v25
							v25, v18 = object2.checkAntiTamper()

							if v25 then
								state = 13
							else
								state = 15
							end
						elseif state == 13 then
							n5 += 1

							stateLoop3 = (function(...)
								local v25, v26, var = ...

								local v27 = coroutine.wrap(function()
									coroutine.yield()

									for k, value in v25, v26, var do
										coroutine.yield(true, k, value)
									end
								end)

								v27()
								return v27
							end)(ipairs_(v18))

							state = 14
						elseif state == 14 then
							local stateMore3, v25
							stateMore3, v25, v19 = stateLoop3()

							if stateMore3 then
								state = 64
							else
								state = 15
							end
						elseif state == 15 then
							local v25, v26 = object2.checkNamecallHook()

							stateLoop4 = (function(...)
								local v27, v28, var = ...

								local v29 = coroutine.wrap(function()
									coroutine.yield()

									for k, value in v27, v28, var do
										coroutine.yield(true, k, value)
									end
								end)

								v29()
								return v29
							end)(ipairs_(v26))

							state = 16
						elseif state == 16 then
							local stateMore4, v25
							stateMore4, v25, v20 = stateLoop4()

							if stateMore4 then
								state = 63
							else
								state = 17
							end
						end
					end
				elseif state < 25 then
					if state == 17 then
						local v25, v26 = object2.checkFireServerHook()

						stateLoop5 = (function(...)
							local v27, v28, var = ...

							local v29 = coroutine.wrap(function()
								coroutine.yield()

								for k, value in v27, v28, var do
									coroutine.yield(true, k, value)
								end
							end)

							v29()
							return v29
						end)(ipairs_(v26))

						state = 18
					elseif state == 18 then
						local stateMore5, v25
						stateMore5, v25, v21 = stateLoop5()

						if stateMore5 then
							state = 62
						else
							state = 19
						end
					elseif state == 19 then
						local v25
						v25, v22 = object2.checkSpyGlobals()

						if v25 then
							state = 21
						else
							state = 20
						end
					elseif state == 20 then
						if not (n5 < 2) then
							state = 59
						else
							state = 24
						end
					elseif state == 21 then
						n5 += 1

						stateLoop6 = (function(...)
							local v25, v26, var = ...

							local v27 = coroutine.wrap(function()
								coroutine.yield()

								for k, value in v25, v26, var do
									coroutine.yield(true, k, value)
								end
							end)

							v27()
							return v27
						end)(ipairs_(v22))

						state = 22
					elseif state == 22 then
						local stateMore6, v25
						stateMore6, v25, v23 = stateLoop6()

						if stateMore6 then
							state = 61
						else
							state = 23
						end
					elseif state == 23 then
						if not (n5 < 2) then
							state = 59
						else
							state = 24
						end
					elseif state == 24 then
						count = 0
						flag7 = false

						stateLoop7 = (function(...)
							local v25, v26, var = ...

							local v27 = coroutine.wrap(function()
								coroutine.yield()

								for k, value in v25, v26, var do
									coroutine.yield(true, k, value)
								end
							end)

							v27()
							return v27
						end)(ipairs_(tbl8))

						state = 25
					end
				elseif state == 25 then
					local stateMore7, v25
					stateMore7, v25, v24 = stateLoop7()

					if stateMore7 then
						state = 30
					else
						state = 26
					end
				elseif state == 26 then
					if not (count >= 2) then
						state = 28
					else
						state = 27
					end
				elseif state == 27 then
					state = 60
				elseif state == 28 then
					if not (count >= 1) or not flag7 then
						state = 59
					else
						state = 29
					end
				elseif state == 29 then
					state = 60
				elseif state == 30 then
					if stringFind(v24, "genv_spy:CobaltInitialized") then
						state = 48
					else
						state = 31
					end
				elseif state == 31 then
					if stringFind(v24, "G_spy:CobaltInitialized") then
						state = 47
					else
						state = 32
					end
				elseif state == 32 then
					if stringFind(v24, "genv_spy:CobaltAutoExecuted") then
						state = 46
					else
						state = 33
					end
				elseif state == 33 then
					if stringFind(v24, "G_spy:CobaltAutoExecuted") then
						state = 45
					else
						state = 34
					end
				end
			elseif state < 50 then
				if state == 34 then
					if stringFind(v24, "genv_spy:Cobalt") or stringFind(v24, "G_spy:Cobalt") then
						state = 43
					else
						state = 35
					end
				elseif state == 35 then
					if stringFind(v24, "genv_spy:wax") then
						state = 42
					else
						state = 36
					end
				elseif state == 36 then
					if stringFind(v24, "G_spy:wax") then
						state = 41
					else
						state = 37
					end
				elseif state == 37 then
					if stringFind(v24, "getgenv.Cobalt") then
						state = 40
					else
						state = 38
					end
				elseif state == 38 then
					if stringFind(v24, "getgenv.wax") then
						state = 39
					else
						state = 49
					end
				elseif state == 39 then
					count += 1
					state = 49
				elseif state == 40 then
					count += 1
					state = 49
				elseif state == 41 then
					count += 1
					state = 49
				elseif state == 42 then
					count += 1
					state = 49
				elseif state == 43 then
					if stringFind(v24, "CobaltInitialized") or stringFind(v24, "CobaltAutoExecuted") then
						state = 49
					else
						state = 44
					end
				elseif state == 44 then
					count += 1
					state = 49
				elseif state == 45 then
					count += 1
					state = 49
				elseif state == 46 then
					count += 1
					state = 49
				elseif state == 47 then
					count += 1
					state = 49
				elseif state == 48 then
					count += 1
					state = 49
				elseif state == 49 then
					if stringFind(v24, "fireserver_has_upvalues") then
						state = 58
					else
						state = 50
					end
				end
			elseif state < 58 then
				if state == 50 then
					if stringFind(v24, "invokeserver_has_upvalues") then
						state = 57
					else
						state = 51
					end
				elseif state == 51 then
					if stringFind(v24, "namecall_has_upvalues") then
						state = 56
					else
						state = 52
					end
				elseif state == 52 then
					if stringFind(v24, "newindex_has_upvalues") then
						state = 55
					else
						state = 53
					end
				elseif state == 53 then
					if stringFind(v24, "index_has_upvalues") then
						state = 54
					else
						state = 25
					end
				elseif state == 54 then
					flag7 = true
					state = 25
				elseif state == 55 then
					flag7 = true
					state = 25
				elseif state == 56 then
					flag7 = true
					state = 25
				elseif state == 57 then
					flag7 = true
					state = 25
				end
			elseif state == 58 then
				flag7 = true
				state = 25
			elseif state == 59 then
				if not (n5 >= 2) then
					state = 2
				else
					state = 60
				end
			elseif state == 60 then
				object2._detections = object2._detections + 1
				object2.reportSpy({ "runtime_cobalt_spy_b" }, tbl8)
				object2.disableAllFeatures()
				state = 2
			elseif state == 61 then
				tableInsert(tbl8, v23)
				state = 22
			elseif state == 62 then
				tableInsert(tbl8, v21)
				state = 18
			elseif state == 63 then
				tableInsert(tbl8, v20)
				state = 16
			elseif state == 64 then
				tableInsert(tbl8, v19)
				state = 14
			elseif state == 65 then
				tableInsert(tbl8, v17)
				state = 11
			elseif state == 66 then
				tableInsert(tbl8, v15)
				state = 7
			end
		end
	end

	local n5 = 0
	taskSpawn(fn19)

	taskSpawn(function()
		taskWait(20)

		while true do
			if object2._running then
				taskWait(15)

				if object2._running then
					local n6 = osTime() - object2._lastAlive

					if n6 > 45 then
						object2.reportSpy({ "runtime_cobalt_spy_stale" }, { "watchdog_stale:" .. tostring_(n6) .. "s", "alive_count:" .. tostring_(object2._alive) })
						object2.disableAllFeatures()
					end

					continue
				end

				break
			end

			break
		end
	end)

	_G.SIXSENSE_WATCHDOG = {
		alive = function()
			return object2._alive
		end,
		detections = function()
			return object2._detections
		end,
		lastAlive = function()
			return object2._lastAlive
		end,
		reported = function()
			return object2._reported
		end,
	}

	local tbl8 = {
		start = function(arg2, arg3)
			arg2._startTime = os.clock()
			arg2._active = true
			object._progress = 85
			object._message = "loading: " .. tostring(arg3 or "unknown"):lower()
			object:_paint(Color3.fromRGB(34, 255, 50), "")
		end,
		finish = function(arg2, arg3, arg4)
			arg2._active = false
			if arg3 then
				object:done("key validated, script loaded")
				return
			end
			object._message = ("script failed: " .. tostring(arg4 or "unknown error")):lower()
			object:_paint(Color3.fromRGB(255, 50, 50), "")
		end,
	}

	local v14 = sIXSENSE_NO_VIRTUALIZE(function(url, arg2)
		local ok, result = pcall(function()
			return game:HttpGet(url, arg2 or false)
		end)

		if ok and result and type(result) == "string" and #result > 50 then
			return result
		end
		local v14 = request
		local request_, ok2, result2, ok3, result3

		if v14 then
			request_ = v14

			ok2, result2 = pcall(function()
				local tbl9 = { Url = url, Method = "GET" }
				local headers = { ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION }
				local str5

				if arg2 then
					str5 = "no-cache"
				else
					str5 = nil
				end

				headers["Cache-Control"] = str5
				tbl9.Headers = headers
				local v15 = request_(tbl9)
				local body = v15.Body

				if not body then
					body = v15.body

					if not body then
						body = v15.Text

						if not body then
							body = v15.text

							if not body then
								body = v15.Content

								if not body then
									body = v15.content

									if not body then
										body = v15.Data
										if not body then
											return v15.data
										end
									end
								end
							end
						end
					end
				end

				return body
			end)

			if ok2 and result2 then
				if type(result2) ~= "string" then
					ok3, result3 = pcall(function()
						return HttpService:GetAsync(url)
					end)

					if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
						return result3
					end
					return nil
				end

				if not (#result2 > 50) then
					ok3, result3 = pcall(function()
						return HttpService:GetAsync(url)
					end)

					if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
						return result3
					end
					return nil
				end

				return result2
			end

			ok3, result3 = pcall(function()
				return HttpService:GetAsync(url)
			end)

			if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
				return result3
			end
			return nil
		end

		local v15 = http_request

		if v15 then
			request_ = v15

			ok2, result2 = pcall(function()
				local tbl9 = { Url = url, Method = "GET" }
				local headers = { ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION }
				local str5

				if arg2 then
					str5 = "no-cache"
				else
					str5 = nil
				end

				headers["Cache-Control"] = str5
				tbl9.Headers = headers
				local v16 = request_(tbl9)
				local body = v16.Body

				if not body then
					body = v16.body

					if not body then
						body = v16.Text

						if not body then
							body = v16.text

							if not body then
								body = v16.Content

								if not body then
									body = v16.content

									if not body then
										body = v16.Data
										if not body then
											return v16.data
										end
									end
								end
							end
						end
					end
				end

				return body
			end)

			if ok2 and result2 then
				if type(result2) ~= "string" then
					ok3, result3 = pcall(function()
						return HttpService:GetAsync(url)
					end)

					if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
						return result3
					end
					return nil
				end

				if not (#result2 > 50) then
					ok3, result3 = pcall(function()
						return HttpService:GetAsync(url)
					end)

					if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
						return result3
					end
					return nil
				end

				return result2
			end

			ok3, result3 = pcall(function()
				return HttpService:GetAsync(url)
			end)

			if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
				return result3
			end
			return nil
		end

		if syn then
			local request_2 = syn.request

			if request_2 then
				request_ = request_2

				ok2, result2 = pcall(function()
					local tbl9 = { Url = url, Method = "GET" }
					local headers = { ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION }
					local str5

					if arg2 then
						str5 = "no-cache"
					else
						str5 = nil
					end

					headers["Cache-Control"] = str5
					tbl9.Headers = headers
					local v16 = request_(tbl9)
					local body = v16.Body

					if not body then
						body = v16.body

						if not body then
							body = v16.Text

							if not body then
								body = v16.text

								if not body then
									body = v16.Content

									if not body then
										body = v16.content

										if not body then
											body = v16.Data
											if not body then
												return v16.data
											end
										end
									end
								end
							end
						end
					end

					return body
				end)

				if ok2 and result2 then
					if type(result2) ~= "string" then
						ok3, result3 = pcall(function()
							return HttpService:GetAsync(url)
						end)

						if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
							return result3
						end
						return nil
					end

					if not (#result2 > 50) then
						ok3, result3 = pcall(function()
							return HttpService:GetAsync(url)
						end)

						if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
							return result3
						end
						return nil
					end

					return result2
				end

				ok3, result3 = pcall(function()
					return HttpService:GetAsync(url)
				end)

				if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
					return result3
				end
				return nil
			end
		end

		if not http then
			if fluxus then
				request_ = fluxus.request

				if request_ then
					ok2, result2 = pcall(function()
						local tbl9 = { Url = url, Method = "GET" }
						local headers = { ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION }
						local str5

						if arg2 then
							str5 = "no-cache"
						else
							str5 = nil
						end

						headers["Cache-Control"] = str5
						tbl9.Headers = headers
						local v16 = request_(tbl9)
						local body = v16.Body

						if not body then
							body = v16.body

							if not body then
								body = v16.Text

								if not body then
									body = v16.text

									if not body then
										body = v16.Content

										if not body then
											body = v16.content

											if not body then
												body = v16.Data
												if not body then
													return v16.data
												end
											end
										end
									end
								end
							end
						end

						return body
					end)

					if ok2 and result2 then
						if type(result2) ~= "string" then
							ok3, result3 = pcall(function()
								return HttpService:GetAsync(url)
							end)

							if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
								return result3
							end
							return nil
						end

						if not (#result2 > 50) then
							ok3, result3 = pcall(function()
								return HttpService:GetAsync(url)
							end)

							if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
								return result3
							end
							return nil
						end

						return result2
					end

					ok3, result3 = pcall(function()
						return HttpService:GetAsync(url)
					end)

					if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
						return result3
					end
					return nil
				end

				ok3, result3 = pcall(function()
					return HttpService:GetAsync(url)
				end)

				if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
					return result3
				end
				return nil
			end

			ok3, result3 = pcall(function()
				return HttpService:GetAsync(url)
			end)

			if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
				return result3
			end
			return nil
		end

		local request_2 = http.request

		if request_2 then
			request_ = request_2

			ok2, result2 = pcall(function()
				local tbl9 = { Url = url, Method = "GET" }
				local headers = { ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION }
				local str5

				if arg2 then
					str5 = "no-cache"
				else
					str5 = nil
				end

				headers["Cache-Control"] = str5
				tbl9.Headers = headers
				local v16 = request_(tbl9)
				local body = v16.Body

				if not body then
					body = v16.body

					if not body then
						body = v16.Text

						if not body then
							body = v16.text

							if not body then
								body = v16.Content

								if not body then
									body = v16.content

									if not body then
										body = v16.Data
										if not body then
											return v16.data
										end
									end
								end
							end
						end
					end
				end

				return body
			end)

			if ok2 and result2 then
				if type(result2) ~= "string" then
					ok3, result3 = pcall(function()
						return HttpService:GetAsync(url)
					end)

					if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
						return result3
					end
					return nil
				end

				if not (#result2 > 50) then
					ok3, result3 = pcall(function()
						return HttpService:GetAsync(url)
					end)

					if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
						return result3
					end
					return nil
				end

				return result2
			end

			ok3, result3 = pcall(function()
				return HttpService:GetAsync(url)
			end)

			if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
				return result3
			end
			return nil
		end

		if fluxus then
			request_ = fluxus.request

			if request_ then
				ok2, result2 = pcall(function()
					local tbl9 = { Url = url, Method = "GET" }
					local headers = { ["User-Agent"] = "sixsense-loader/" .. tbl4.VERSION }
					local str5

					if arg2 then
						str5 = "no-cache"
					else
						str5 = nil
					end

					headers["Cache-Control"] = str5
					tbl9.Headers = headers
					local v16 = request_(tbl9)
					local body = v16.Body

					if not body then
						body = v16.body

						if not body then
							body = v16.Text

							if not body then
								body = v16.text

								if not body then
									body = v16.Content

									if not body then
										body = v16.content

										if not body then
											body = v16.Data
											if not body then
												return v16.data
											end
										end
									end
								end
							end
						end
					end

					return body
				end)

				if ok2 and result2 then
					if type(result2) ~= "string" then
						ok3, result3 = pcall(function()
							return HttpService:GetAsync(url)
						end)

						if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
							return result3
						end
						return nil
					end

					if not (#result2 > 50) then
						ok3, result3 = pcall(function()
							return HttpService:GetAsync(url)
						end)

						if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
							return result3
						end
						return nil
					end

					return result2
				end

				ok3, result3 = pcall(function()
					return HttpService:GetAsync(url)
				end)

				if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
					return result3
				end
				return nil
			end

			ok3, result3 = pcall(function()
				return HttpService:GetAsync(url)
			end)

			if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
				return result3
			end
			return nil
		end

		ok3, result3 = pcall(function()
			return HttpService:GetAsync(url)
		end)

		if ok3 and result3 and type(result3) == "string" and #result3 > 50 then
			return result3
		end
		return nil
	end)

	local function fn20(arg2, scriptToken)
		if type(arg2) ~= "string" then
			return nil
		end

		if type(scriptToken) ~= "string" then
			return nil
		end

		if #scriptToken ~= 43 then
			return nil
		end

		if scriptToken:match("^[%w_-]+$") then
			local str5 = tbl4.API_URL .. "/script/"

			if arg2:sub(1, 32) == "https://sixsense.lol/api/script/" then
				arg2 = str5 .. arg2:sub(33)
			end

			if arg2:sub(1, #str5) ~= str5 then
				return nil
			end

			if arg2:sub(#str5 + 1):match("^[%w]+$") then
				return arg2 .. "?st=" .. scriptToken
			end
			return nil
		end

		return nil
	end

	local str5 = tbl4.API_URL .. "/library/sixsense-uilib/"

	local function fn21(key2)
		if v2 and v2.LoadModule then
			return v2.LoadModule(key2)
		end
		local str6 = str5 .. key2
		local v15 = v14(str6, true)

		if v15 and #v15 > 100 then
			local ok, result = pcall(function()
				return loadstring(v15)()
			end)

			if ok and result then
				if tbl4.DEBUG then
					print("[sixsense] Loaded: " .. key2)
					return result
				end
				return result
			end

			if tbl4.DEBUG then
				warn("[sixsense] Failed to loadstring " .. key2 .. ": " .. tostring(result))
			end

			return nil
		end

		if tbl4.DEBUG then
			local v16 = warn
			local v17 = tostring
			local str7

			if v15 then
				str7 = #v15 or "nil"
			else
				str7 = "nil"
				v16("[sixsense] Failed to fetch " .. str6 .. " (size: " .. v17(str7) .. ")")
				return nil
			end

			v16("[sixsense] Failed to fetch " .. str6 .. " (size: " .. v17(str7) .. ")")
			return nil
		end

		return nil
	end

	local function fn22(arg2)
		if arg2 then
			local body = arg2.Body

			if body then
				if type(body) == "string" then
					return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
				end
			else
				body = arg2.body

				if body then
					if type(body) == "string" then
						return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
					end
				else
					body = arg2.Text

					if body then
						if type(body) == "string" then
							return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
						end
					else
						body = arg2.text

						if body then
							if type(body) == "string" then
								return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
							end
						else
							body = arg2.Content

							if body then
								if type(body) == "string" then
									return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
								end
							else
								body = arg2.content

								if body then
									if type(body) == "string" then
										return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
									end
								else
									body = arg2.Data

									if body then
										if type(body) == "string" then
											return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
										end
									else
										body = arg2.data

										if body then
											if type(body) == "string" then
												return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
											end
										else
											body = arg2.StatusMessage

											if body then
												if type(body) == "string" then
													return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
												end
											else
												body = arg2.statusMessage
												if body and type(body) == "string" then
													return (body:gsub("^Xeno Server Error:%s*", ""):gsub("^Server Error:%s*", ""):gsub("^Error:%s*", ""))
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

			return nil
		end

		return nil
	end

	local function fn23(arg2)
		if tbl4.VALIDATE_STRUCTURE then
			if not arg2 or type(arg2) ~= "table" then
				return false, tbl5.E003
			end

			if arg2.success ~= true then
				local error_ = arg2.error or arg2.message or "unknown"
				return false, fn9(arg2), error_
			end

			if type(arg2.game) ~= "table" then
				return false, tbl5.E105
			end

			if type(arg2.game.script_url) ~= "string" then
				return false, tbl5.E105
			end

			if type(arg2.script_token) ~= "string" then
				return false, tbl5.E105
			end

			if #arg2.script_token ~= 43 then
				return false, tbl5.E105
			end

			if arg2.script_token:match("^[%w_-]+$") then
				if arg2.nonce and type(arg2.nonce) == "string" then
					if not (#arg2.nonce < 16) then
						if fn11(arg2.nonce) then
							if tbl4.DEBUG then
								warn("[sixsense] Replay attack detected - nonce already used")
							end

							return false, tbl5.E104
						end

						if arg2.timestamp then
							if type(arg2.timestamp) ~= "string" then
								return false, tbl5.E105
							end

							if tbl4.ANTI_REPLAY_ENABLED then
								local now2

								pcall(function()
									local match, v15, v16, v17, v18, v19 = arg2.timestamp:match("(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")

									if match then
										now2 = os.time({
											year = tonumber(match),
											month = tonumber(v15),
											day = tonumber(v16),
											hour = tonumber(v17),
											min = tonumber(v18),
											sec = tonumber(v19),
										})
									end
								end)

								if now2 then
									local n6 = math.abs(os.time() - now2)
									if n6 > tbl4.REPLAY_WINDOW then
										return false, tbl5.E104
									end

									if tbl4.DEBUG then
										print("[sixsense] Timestamp valid, age: " .. n6 .. "s")
									end
								elseif tbl4.DEBUG then
									warn("[sixsense] Could not parse timestamp: " .. tostring(arg2.timestamp))
								end
							end

							if arg2.user then
								if type(arg2.user) ~= "string" then
									return false, tbl5.E105
								end
								fn12(arg2.nonce)
								return true, "Valid"
							end

							return false, tbl5.E105
						end

						return false, tbl5.E105
					end

					return false, tbl5.E105
				end

				return false, tbl5.E105
			end

			return false, tbl5.E105
		end

		return true, "Structure validation disabled"
	end

	local function fn24()
		if makefolder then
			pcall(function()
				makefolder(tbl4.FOLDER_NAME)
			end)
		end
	end

	local function fn25(arg2)
		if type(arg2) ~= "string" then
			return nil
		end
		local str6 = arg2:gsub("%s+", "")
		if str6 ~= "" and str6 then
			return str6
		end
		return nil
	end

	local function fn26(sixsenseKey)
		fn24()
		local tbl9 = { key = sixsenseKey, lastUpdated = os.time(), version = tbl4.VERSION }

		return (pcall(function()
			if writefile then
				writefile(tbl4.FOLDER_NAME .. "/" .. tbl4.CONFIG_FILE, HttpService:JSONEncode(tbl9))

				if tbl4.DEBUG then
					print("[sixsense] Config saved")
				end
			end
		end))
	end

	local function fn27(arg2)
		local str6 = tbl4.FOLDER_NAME .. "/" .. tbl4.CONFIG_FILE
		local v15 = pcall
		local n6 = 243759008

		local function fn28()
			local v16 = delfile

			if bit32.bxor(n6, 231997039) == 177228694 then
				n6 = bit32.bxor(n6, 3039360249)
			end

			if v16 then
				delfile(str6)
			elseif writefile then
				writefile(str6, HttpService:JSONEncode({ key = nil, lastUpdated = os.time(), version = tbl4.VERSION, cleared = true }))
			end

			if tbl4.DEBUG then
				print("[sixsense] Config cleared (stale key removed)")
			end
		end

		local v16 = bit32.bxor(arg2, 275576159)
		n6 = bit32.bxor(243759008, v16)
		v15(fn28)
	end

	local function fn28()
		local str6 = tbl4.FOLDER_NAME .. "/" .. tbl4.CONFIG_FILE

		local ok, result = pcall(function()
			if type(readfile) ~= "function" then
				return nil
			end

			if isfile and not isfile(str6) then
				return nil
			end
			local v15 = readfile(str6)

			if v15 and v15 ~= "" then
				local data = HttpService:JSONDecode(v15)

				if type(data) ~= "table" then
					error("Invalid saved key config")
				end

				if data.cleared then
					return nil
				end
				local v16 = fn25(data.key)

				if data.key ~= nil then
					if v16 then
						return v16
					end
					error("Invalid saved key")
					return v16
				end

				return v16
			end

			return nil
		end)

		if ok then
			if result then
				return result
			end
			return nil
		end

		if tbl4.DEBUG then
			warn("[sixsense] Config corrupt, clearing")
		end

		fn27(306294651)
		return nil
	end

	local tbl9 = { PlaceId = game.PlaceId, GameId = game.GameId, Name = "Unknown" }

	pcall(function()
		local productInfo = service:GetProductInfo(game.PlaceId)

		if productInfo and productInfo.Name then
			tbl9.Name = productInfo.Name
		end
	end)

	local tbl10 = {}

	local function fn29()
		local n6 = 80

		local function fn30(match)
			if match then
				if type(match) ~= "string" then
					return false
				end

				if match ~= "" then
					if not (#match < 8) then
						if match:lower() ~= "unknown" then
							if match:lower() ~= "nil" then
								if match:lower() ~= "true" then
									if match:lower() ~= "false" then
										if match:match("_true$") then
											return false
										end

										if match:match("_false$") then
											return false
										end

										if ({
											bypass = true,
											spoof = true,
											spoofed = true,
											hwid = true,
											fakehwid = true,
											fake_hwid = true,
											bypasshwid = true,
											bypass_hwid = true,
											nohwid = true,
											random = true,
											none = true,
											null = true,
											undefined = true,
											["0"] = true,
											["00000000"] = true,
											["123456789"] = true,
										})[match:lower()] then
											return false
										end

										return true
									end

									return false
								end

								return false
							end

							return false
						end

						return false
					end

					return false
				end

				return false
			end

			return false
		end

		local function fn31(match, arg2)
			if match then
				local str6 = tostring(match)

				if not (#str6 <= n6) then
					local str7

					pcall(function()
						if crypt and crypt.hash then
							local v15 = crypt.hash(str6, "sha256")

							if v15 then
								str7 = (arg2 or "LONG") .. "_" .. v15:sub(1, 64)
							end
						end
					end)

					if str7 and #str7 <= n6 then
						return str7
					end

					local function fn32(arg3)
						local n7 = 5381

						for i = 1, #arg3 do
							n7 = (n7 * 33 + string.byte(arg3, i)) % 4294967296
						end

						return string.format("%08X", n7)
					end

					str7 = (arg2 or "HASH") .. "_" .. fn32(str6) .. fn32(str6 .. "salt1") .. fn32(str6 .. "salt2") .. fn32(str6 .. "salt3")
					return str7
				end

				return str6
			end

			return nil
		end

		local function fn32()
			local ok, result = pcall(function()
				return game:GetService("RbxAnalyticsService"):GetClientId()
			end)

			if ok and result and #tostring(result) >= 8 then
				return tostring(result)
			end
			return nil
		end

		local function fn33()
			local v15 = gethwid
			if v15 then
				return (gethwid())
			end
			return v15
		end

		local function fn34()
			local v15 = get_hwid
			if v15 then
				return (get_hwid())
			end
			return v15
		end

		local function fn35()
			local v15 = getdeviceid
			if v15 then
				return (getdeviceid())
			end
			return v15
		end

		local function fn36()
			local v15 = get_device_id
			if v15 then
				return (get_device_id())
			end
			return v15
		end

		local function fn37()
			local v15 = gethardwareid
			if v15 then
				return (gethardwareid())
			end
			return v15
		end

		local function fn38()
			local v15 = get_hardware_id
			if v15 then
				return (get_hardware_id())
			end
			return v15
		end

		local function fn39()
			local v15 = getmachineid
			if v15 then
				return (getmachineid())
			end
			return v15
		end

		local function fn40()
			local v15 = get_machine_id
			if v15 then
				return (get_machine_id())
			end
			return v15
		end

		local function fn41()
			local hwid = syn

			if hwid then
				hwid = syn.hwid
				if hwid then
					return (syn.hwid())
				end
			end

			return hwid
		end

		local function fn42()
			local hwid = fluxus

			if hwid then
				hwid = fluxus.hwid
				if hwid then
					return (fluxus.hwid())
				end
			end

			return hwid
		end

		local str6

		for i, item in ipairs({
			fn32,
			fn33,
			fn34,
			fn35,
			fn36,
			fn37,
			fn38,
			fn39,
			fn40,
			fn41,
			fn42,
			function()
				local value = rawget(_G, "HWID")

				if value then
					if type(value) == "string" then
						if value ~= "" then
							return value
						end
						return nil
					end
				else
					local v15 = rawget
					local genv2

					if getgenv then
						genv2 = getgenv() or {}
					else
						genv2 = {}
					end

					value = v15(genv2, "HWID")

					if value and type(value) == "string" then
						if value ~= "" then
							return value
						end
						return nil
					end
				end

				return nil
			end,
			function()
				local ok, result = pcall(function()
					return game:GetService("UserInputService"):GetDeviceId()
				end)

				if ok and result then
					return "UIS_" .. tostring(result)
				end
				return nil
			end,
		}) do
			local ok, result = pcall(item)
			local ok2, result2 = pcall(item)

			if ok and ok2 and result and result2 then
				local match = tostring(result):match("^%s*(.-)%s*$")
				if match == tostring(result2):match("^%s*(.-)%s*$") and fn30(match) then
					str6 = fn31(match, "M" .. i)
					break
				end
			end
		end

		pcall(function()
			if debug and (debug.info or debug.getinfo) then
				local list4 = {}

				local function fn43(value)
					if type(value) ~= "function" then
						return true
					end

					if debug.info then
						local ok, result = pcall(debug.info, value, "s")

						if ok and type(result) == "string" then
							local str7 = result:lower()
							local flag7 = str7:find("%[c%]") ~= nil

							if not flag7 then
								flag7 = str7:find("builtin") ~= nil
								if not flag7 then
									return str7:find("native") ~= nil
								end
							end

							return flag7
						end
					end

					if debug.getinfo then
						local ok, result = pcall(debug.getinfo, value)
						if ok and type(result) == "table" and result.what then
							return result.what == "C"
						end
					end

					return true
				end

				for _, item in ipairs({
					"gethwid",
					"get_hwid",
					"getdeviceid",
					"get_device_id",
					"gethardwareid",
					"get_hardware_id",
					"getmachineid",
					"get_machine_id",
					"getguid",
					"GetGUID",
				}) do
					local v15 = rawget
					local genv2

					if getgenv then
						genv2 = getgenv() or _G
					else
						genv2 = _G
					end

					local value = v15(genv2, item) or rawget(_G, item)

					if type(value) == "function" and not fn43(value) then
						table.insert(list4, "hwid_fn_override:" .. item)
					end
				end

				pcall(function()
					if syn and type(syn) == "table" and type(rawget(syn, "hwid")) == "string" then
						table.insert(list4, "hwid_field_override:syn.hwid")
					end
				end)

				pcall(function()
					if fluxus and type(fluxus) == "table" and type(rawget(fluxus, "hwid")) == "string" then
						table.insert(list4, "hwid_field_override:fluxus.hwid")
					end
				end)

				pcall(function()
					local v15 = rawget
					local genv2

					if getgenv then
						genv2 = getgenv() or _G
					else
						genv2 = _G
					end

					local krnlHwid = v15(genv2, "KRNL_HWID") or rawget(_G, "KRNL_HWID")
					if type(krnlHwid) ~= "string" or krnlHwid:lower() ~= "bypass" and not (#krnlHwid < 8) then
						return
					end
					table.insert(list4, "hwid_field_override:KRNL_HWID")
				end)

				if not (#list4 > 0) then
					return
				end
				tbl10 = list4

				pcall(function()
					local HttpService2 = game:GetService("HttpService")
					local hwid = str6
					local str7 = "unknown"

					pcall(function()
						if identifyexecutor then
							str7 = identifyexecutor()
							return
						end

						if getexecutorname then
							str7 = getexecutorname()
						end
					end)

					local userId = game.Players.LocalPlayer and game.Players.LocalPlayer.UserId
					local name = game.Players.LocalPlayer and game.Players.LocalPlayer.Name
					local request_

					if syn then
						request_ = syn.request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = HttpService2:JSONEncode({
									hwid = hwid,
									pid = userId,
									pn = name,
									gid = game.PlaceId,
									exec = str7,
									dm = list4,
									fl = { "hwid_spoof" },
									ts = os.time(),
								}),
							})

							return
						end

						if http then
							request_ = http.request

							if request_ then
								request_({
									Url = tbl4.API_URL .. "/report/crack",
									Method = "POST",
									Headers = { ["Content-Type"] = "application/json" },
									Body = HttpService2:JSONEncode({
										hwid = hwid,
										pid = userId,
										pn = name,
										gid = game.PlaceId,
										exec = str7,
										dm = list4,
										fl = { "hwid_spoof" },
										ts = os.time(),
									}),
								})

								return
							end

							request_ = http_request

							if request_ then
								request_({
									Url = tbl4.API_URL .. "/report/crack",
									Method = "POST",
									Headers = { ["Content-Type"] = "application/json" },
									Body = HttpService2:JSONEncode({
										hwid = hwid,
										pid = userId,
										pn = name,
										gid = game.PlaceId,
										exec = str7,
										dm = list4,
										fl = { "hwid_spoof" },
										ts = os.time(),
									}),
								})

								return
							end

							request_ = request

							if request_ then
								request_({
									Url = tbl4.API_URL .. "/report/crack",
									Method = "POST",
									Headers = { ["Content-Type"] = "application/json" },
									Body = HttpService2:JSONEncode({
										hwid = hwid,
										pid = userId,
										pn = name,
										gid = game.PlaceId,
										exec = str7,
										dm = list4,
										fl = { "hwid_spoof" },
										ts = os.time(),
									}),
								})

								return
							end

							if fluxus then
								request_ = fluxus.request

								if request_ then
									request_({
										Url = tbl4.API_URL .. "/report/crack",
										Method = "POST",
										Headers = { ["Content-Type"] = "application/json" },
										Body = HttpService2:JSONEncode({
											hwid = hwid,
											pid = userId,
											pn = name,
											gid = game.PlaceId,
											exec = str7,
											dm = list4,
											fl = { "hwid_spoof" },
											ts = os.time(),
										}),
									})
								end
							end
						else
							request_ = http_request

							if request_ then
								request_({
									Url = tbl4.API_URL .. "/report/crack",
									Method = "POST",
									Headers = { ["Content-Type"] = "application/json" },
									Body = HttpService2:JSONEncode({
										hwid = hwid,
										pid = userId,
										pn = name,
										gid = game.PlaceId,
										exec = str7,
										dm = list4,
										fl = { "hwid_spoof" },
										ts = os.time(),
									}),
								})

								return
							end

							request_ = request

							if request_ then
								request_({
									Url = tbl4.API_URL .. "/report/crack",
									Method = "POST",
									Headers = { ["Content-Type"] = "application/json" },
									Body = HttpService2:JSONEncode({
										hwid = hwid,
										pid = userId,
										pn = name,
										gid = game.PlaceId,
										exec = str7,
										dm = list4,
										fl = { "hwid_spoof" },
										ts = os.time(),
									}),
								})

								return
							end

							if fluxus then
								request_ = fluxus.request

								if request_ then
									request_({
										Url = tbl4.API_URL .. "/report/crack",
										Method = "POST",
										Headers = { ["Content-Type"] = "application/json" },
										Body = HttpService2:JSONEncode({
											hwid = hwid,
											pid = userId,
											pn = name,
											gid = game.PlaceId,
											exec = str7,
											dm = list4,
											fl = { "hwid_spoof" },
											ts = os.time(),
										}),
									})
								end
							end
						end
					elseif http then
						request_ = http.request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = HttpService2:JSONEncode({
									hwid = hwid,
									pid = userId,
									pn = name,
									gid = game.PlaceId,
									exec = str7,
									dm = list4,
									fl = { "hwid_spoof" },
									ts = os.time(),
								}),
							})

							return
						end

						request_ = http_request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = HttpService2:JSONEncode({
									hwid = hwid,
									pid = userId,
									pn = name,
									gid = game.PlaceId,
									exec = str7,
									dm = list4,
									fl = { "hwid_spoof" },
									ts = os.time(),
								}),
							})

							return
						end

						request_ = request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = HttpService2:JSONEncode({
									hwid = hwid,
									pid = userId,
									pn = name,
									gid = game.PlaceId,
									exec = str7,
									dm = list4,
									fl = { "hwid_spoof" },
									ts = os.time(),
								}),
							})

							return
						end

						if fluxus then
							request_ = fluxus.request

							if request_ then
								request_({
									Url = tbl4.API_URL .. "/report/crack",
									Method = "POST",
									Headers = { ["Content-Type"] = "application/json" },
									Body = HttpService2:JSONEncode({
										hwid = hwid,
										pid = userId,
										pn = name,
										gid = game.PlaceId,
										exec = str7,
										dm = list4,
										fl = { "hwid_spoof" },
										ts = os.time(),
									}),
								})
							end
						end
					else
						request_ = http_request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = HttpService2:JSONEncode({
									hwid = hwid,
									pid = userId,
									pn = name,
									gid = game.PlaceId,
									exec = str7,
									dm = list4,
									fl = { "hwid_spoof" },
									ts = os.time(),
								}),
							})

							return
						end

						request_ = request

						if request_ then
							request_({
								Url = tbl4.API_URL .. "/report/crack",
								Method = "POST",
								Headers = { ["Content-Type"] = "application/json" },
								Body = HttpService2:JSONEncode({
									hwid = hwid,
									pid = userId,
									pn = name,
									gid = game.PlaceId,
									exec = str7,
									dm = list4,
									fl = { "hwid_spoof" },
									ts = os.time(),
								}),
							})

							return
						end

						if fluxus then
							request_ = fluxus.request

							if request_ then
								request_({
									Url = tbl4.API_URL .. "/report/crack",
									Method = "POST",
									Headers = { ["Content-Type"] = "application/json" },
									Body = HttpService2:JSONEncode({
										hwid = hwid,
										pid = userId,
										pn = name,
										gid = game.PlaceId,
										exec = str7,
										dm = list4,
										fl = { "hwid_spoof" },
										ts = os.time(),
									}),
								})
							end
						end
					end
				end)
			end
		end)

		if not str6 then
			local str7 = tostring(localPlayer.UserId)
			local name = localPlayer.Name
			local str8 = "Unknown"

			pcall(function()
				local v15

				if identifyexecutor then
					v15 = identifyexecutor()
					if v15 then
						str8 = v15
						return
					end

					if getexecutorname then
						v15 = getexecutorname()

						if v15 then
							str8 = v15
						end
					end
				elseif getexecutorname then
					v15 = getexecutorname()

					if v15 then
						str8 = v15
					end
				end
			end)

			local str9 = str8 .. "_" .. str7 .. "_" .. name .. "_sixsense"

			local function fn43(arg2)
				local n7 = 0

				for i = 1, #arg2 do
					n7 = (n7 * 31 + string.byte(arg2, i)) % 2147483647
				end

				return string.format("%08X", n7)
			end

			local str10 = ""

			if not pcall(function()
				if crypt and crypt.hash then
					str10 = crypt.hash(str9, "md5"):sub(1, 16)
				end
			end) or str10 == "" then
				str10 = fn43(str9) .. fn43(str9 .. "extra")
			end

			str6 = "FALLBACK_" .. str8 .. "_" .. str7 .. "_" .. str10
			return str6
		end

		return str6
	end

	local function fn30()
		local v15

		pcall(function()
			local UserGameSettings = UserSettings():GetService("UserGameSettings")
			local str6 = "_ss_dvc_root"

			if UserGameSettings:GetTutorialState("_ss_dvc_root") then
				local count = 0
				local str7 = ""

				for i = 1, 16 do
					local n6 = 0
					local n7 = 1

					for i2 = 1, 5 do
						local flag7 = false

						pcall(function()
							local flag8

							if UserGameSettings:GetTutorialState(str6 .. tostring(count)) then
								flag8 = true
							else
								flag8 = false
							end

							flag7 = flag8
						end)

						local n8

						if flag7 then
							n8 = 1
						else
							n8 = 0
						end

						n6 += n8 * n7
						n7 *= 2
						count += 1
					end

					str7 ..= ("qwertyuiopasdfghjklzxcvbnm0123456789"):sub(n6 % 36 + 1, n6 % 36 + 1)
				end

				v15 = str7
				return
			end

			local now2 = tick()
			local n6 = 12345
			local n7 = 2147483647
			local n8 = (math.floor((now2 - math.floor(now2)) * 1e9) + os.time()) % 2147483647

			local function fn31()
				n8 = (1103515245 * n8 + n6) % 2147483647
				return n8
			end

			local count = 0
			local str7 = ""

			for i = 1, 16 do
				local n9 = 0
				local n10 = 1

				for i2 = 1, 5 do
					local flag7 = fn31() % 100 > 50

					pcall(function()
						UserGameSettings:SetTutorialState(str6 .. tostring(count), flag7)
					end)

					local n11

					if flag7 then
						n11 = 1
					else
						n11 = 0
					end

					n9 += n11 * n10
					n10 *= 2
					count += 1
				end

				str7 ..= ("qwertyuiopasdfghjklzxcvbnm0123456789"):sub(n9 % 36 + 1, n9 % 36 + 1)
			end

			pcall(function()
				UserGameSettings:SetTutorialState("_ss_dvc_root", true)
			end)

			v15 = str7
		end)

		if v15 and #v15 >= 8 then
			return "DVC_" .. v15
		end
		return nil
	end

	local function fn31()
		local ok, result, result2 = pcall(function()
			if identifyexecutor then
				return identifyexecutor()
			end
			return nil, nil
		end)

		if ok and result then
			return result, result2
		end
		local str6 = "Unknown"

		for _, item in ipairs({
			{
				check = function()
					return syn
				end,
				name = "Synapse X",
			},
			{
				check = function()
					return fluxus
				end,
				name = "Fluxus",
			},
			{
				check = function()
					return KRNL_LOADED
				end,
				name = "KRNL",
			},
			{
				check = function()
					return is_sirhurt_closure
				end,
				name = "SirHurt",
			},
			{
				check = function()
					return Delta
				end,
				name = "Delta",
			},
			{
				check = function()
					return Arceus
				end,
				name = "Arceus X",
			},
			{
				check = function()
					return Codex
				end,
				name = "Codex",
			},
			{
				check = function()
					return Hydrogen
				end,
				name = "Hydrogen",
			},
			{
				check = function()
					return getgenv().executor_name
				end,
				name = getgenv().executor_name,
			},
			{
				check = function()
					return is_sentinel_closure
				end,
				name = "Sentinel",
			},
			{
				check = function()
					return PROTOSMASHER_LOADED
				end,
				name = "ProtoSmasher",
			},
			{
				check = function()
					return is_electron_closure
				end,
				name = "Electron",
			},
			{
				check = function()
					return pebc_execute
				end,
				name = "Electron",
			},
			{
				check = function()
					return jit
				end,
				name = "EasyExploits/Luau",
			},
			{
				check = function()
					local drawing = Drawing
					if drawing then
						return Drawing.new
					end
					return drawing
				end,
				name = "Drawing Supported",
			},
		}) do
			local ok2, result3 = pcall(item.check)
			if ok2 and result3 then
				str6 = item.name
				break
			end
		end

		return str6, nil
	end

	local v15 = sIXSENSE_NO_VIRTUALIZE(function(url, arg2, arg3, arg4)
		local headers = arg4 or {}
		headers["Content-Type"] = "application/json"
		local v15 = request
		local request_

		if v15 then
			request_ = v15
		elseif syn then
			local request_2 = syn.request

			if request_2 then
				request_ = request_2
			elseif http then
				request_ = http.request or http_request or fluxus and fluxus.request
			else
				request_ = http_request or fluxus and fluxus.request
			end
		elseif http then
			request_ = http.request or http_request or fluxus and fluxus.request
		else
			request_ = http_request or fluxus and fluxus.request
		end

		if not request_ then
			if arg2 == "GET" then
				local ok, result = pcall(function()
					return HttpService:GetAsync(url)
				end)

				if ok then
					return { StatusCode = 200, Body = result }
				end
			end

			return nil, "No HTTP request function available"
		end

		local ok, result = pcall(function()
			local tbl11 = { Url = url, Method = arg2 or "GET", Headers = headers }
			local json

			if arg3 then
				json = HttpService:JSONEncode(arg3) or nil
			else
				json = nil
				tbl11.Body = json
				return request_(tbl11)
			end

			tbl11.Body = json
			return request_(tbl11)
		end)

		if ok then
			return result
		end
		return nil, tostring(result)
	end)

	local function fn32(key2)
		local sixsenseLoading

		if getgenv then
			sixsenseLoading = getgenv().SIXSENSE_LOADING or _G.SIXSENSE_LOADING
		else
			sixsenseLoading = _G.SIXSENSE_LOADING
		end

		if not sixsenseLoading or type(sixsenseLoading) ~= "table" then
			return false
		end

		if sixsenseLoading.Destroyed then
			return false
		end

		if type(sixsenseLoading.ShowErrorPage) ~= "function" then
			return false
		end

		return (pcall(function()
			sixsenseLoading:ShowErrorPage(true)

			if type(sixsenseLoading.SetErrorMessage) == "function" then
				sixsenseLoading:SetErrorMessage(key2 or "Failed to load.")
			end

			if type(sixsenseLoading.SetErrorButtons) ~= "function" then
				return
			end

			sixsenseLoading:SetErrorButtons({
				Close = {
					Title = "Close",
					LayoutOrder = 2,
					Callback = function()
						pcall(function()
							sixsenseLoading:Destroy()
						end)
					end,
				},
			})
		end))
	end

	local v16
	local flag7 = false
	local flag8 = false
	local flag9 = false

	local tbl11 = {
		"SIXSENSE_KEY",
		"SIXSENSE_LOADED",
		"SIXSENSE_IS_PREMIUM",
		"SIXSENSE_KEY_TYPE",
		"SIXSENSE_PREMIUM_TOKEN",
		"SIXSENSE_KEY_EXPIRY",
		"SIXSENSE_LOADER_SIGNATURE",
		"SIXSENSE_HWID",
		"SIXSENSE_GAME_NAME",
		"SIXSENSE_GAME_VERSION",
	}

	local function fn33()
		fn7(function(arg2)
			for _, item in ipairs(tbl11) do
				arg2[item] = nil
			end
		end)
	end

	local function fn34()
		if flag9 then
			return
		end
		flag9 = true
		flag8 = false
		fn18()
		object2._running = false
		fn33()

		fn7(function(arg2)
			arg2.SIXSENSE_LOADER_ACTIVE = nil
			arg2.SIXSENSE_VALIDATION_LEASE = nil
			arg2.SIXSENSE_WATCHDOG = nil
		end)
	end

	local function fn35(sixsenseKey, sixsenseHwid, arg2, arg3, arg4)
		flag7 = true
		local keyType = arg3.key_type or "free"
		local flag10 = keyType == "premium"
		local sixsenseIsPremium, v17

		if flag10 then
			sixsenseIsPremium = flag10
			v17 = fn15(sixsenseKey .. "|" .. keyType .. "|" .. os.time() .. "|" .. sixsenseHwid) or nil
		else
			local flag11 = keyType == "admin"

			if flag11 then
				sixsenseIsPremium = flag11
				v17 = fn15(sixsenseKey .. "|" .. keyType .. "|" .. os.time() .. "|" .. sixsenseHwid) or nil
			else
				sixsenseIsPremium = keyType == "developer"

				if sixsenseIsPremium then
					v17 = fn15(sixsenseKey .. "|" .. keyType .. "|" .. os.time() .. "|" .. sixsenseHwid) or nil
				else
					v17 = nil
				end
			end
		end

		fn7(function(arg5)
			arg5.SIXSENSE_KEY = sixsenseKey
			arg5.SIXSENSE_LOADED = nil
			arg5.SIXSENSE_IS_PREMIUM = sixsenseIsPremium
			arg5.SIXSENSE_KEY_TYPE = keyType
			arg5.SIXSENSE_PREMIUM_TOKEN = v17
			arg5.SIXSENSE_KEY_EXPIRY = arg3.expires_at or arg3.expiry
			arg5.SIXSENSE_LOADER_SIGNATURE = "SXS_LOADER_v" .. tbl4.VERSION .. "_" .. os.time()
			arg5.SIXSENSE_HWID = sixsenseHwid
			arg5.SIXSENSE_GAME_NAME = arg3.game and arg3.game.name
			arg5.SIXSENSE_GAME_VERSION = arg3.game and arg3.game.version
		end)

		fn26(sixsenseKey)

		if v16 then
			v16:Unload()
		end

		local v18 = tbl8
		local start = tbl8.start
		local name

		if arg3.game then
			name = arg3.game.name or tbl9.Name
		else
			name = tbl9.Name
		end

		start(v18, name)

		local ok, result = pcall(function()
			local v19 = v14(arg4, true)

			if v19 then
				if v19 == "" then
					error("Empty script response")
				end
			else
				error("Empty script response")
			end

			local chunk, v20 = loadstring(v19)

			if not chunk then
				error("Failed to compile: " .. tostring(v20))
			end

			chunk()
		end)

		flag7 = false
		tbl8:finish(ok, result)

		if ok then
			flag8 = true

			fn7(function(arg5)
				arg5.SIXSENSE_LOADED = true
			end)

			fn17(sixsenseKey, sixsenseHwid, arg2)
			local library

			if getgenv then
				library = getgenv().Library or shared and shared.Library
			else
				library = shared and shared.Library
			end

			if type(library) == "table" then
				if library == v16 then
					return true
				end

				if type(library.OnUnload) == "function" then
					library:OnUnload(fn34)
					return true
				end
			end

			return true
		end

		warn("[sixsense] Failed to load game script: " .. tostring(result))
		fn33()

		if v16 then
			fn34()
		end

		fn32("Failed to load. Close and execute the loader again to revalidate.")
		return false
	end

	local sixsenseKey

	if getgenv then
		sixsenseKey = getgenv().SIXSENSE_KEY or _G.SIXSENSE_KEY
	else
		sixsenseKey = _G.SIXSENSE_KEY
	end

	local key2 = fn25(sixsenseKey)
	local flag10 = true
	local scriptToken

	if key2 and key2 ~= "" then
		object:log("preset-key", "found preset key, validating...")

		if tbl4.DEBUG then
			print("[sixsense] Validating preset key...")
		end

		local v17 = fn29()
		local executor = fn31()
		local str6 = tbl4.API_URL .. "/validate"
		local tbl12 = { key = key2, hwid = fn15(v17), device_id = fn30() }
		local v18

		if not (#tbl10 > 0) then
			v18 = nil
		else
			v18 = tbl10 or nil
		end

		tbl12.hwid_spoof = v18
		tbl12.executor = executor
		tbl12.place_id = tbl9.PlaceId
		tbl12.game_name = tbl9.Name
		tbl12.player_name = localPlayer.Name
		tbl12.player_id = localPlayer.UserId
		local n6 = (0 - n4) % 4294967296
		local enc

		if tbl4.ENCODE_REQUEST then
			enc = 1
		else
			enc = nil
		end

		tbl12._enc = enc
		str3 = v15(str6, "POST", tbl12)
		local v19 = str3

		if v19 then
			local v20 = fn22(v19)
			local statusCode = v19.StatusCode
			local v21, ok, result, v22, v23, v24, v25, ok2, result2, error_, v26, n7, str7, v27, v28, notify, message, message2

			if statusCode then
				if not (statusCode >= 400) then
					v21, str3 = v13(v19, v20)

					if v21 then
						ok, result = pcall(function()
							return HttpService:JSONDecode(v20)
						end)

						if ok and result then
							v22, v23 = fn23(result)

							if v22 then
								if result.success then
									v24 = nil

									if result.game then
										v24 = nil

										if result.game.script_url then
											v25 = fn14(result.game.script_url)
											v24 = nil

											if v25 then
												v24 = nil

												if #v25 > 0 then
													scriptToken = result.script_token
													v24 = fn20(v25, scriptToken)
												end
											end

											n6 = 2825292642
										end
									end

									if v24 then
										flag10 = not fn35(key2, v17, executor, result, v24)
									else
										warn("[sixsense] No script URL provided by server")
									end
								elseif tbl4.DEBUG then
									warn("[sixsense] Validation failed: " .. tostring(result.error or result.message))
								end
							else
								if tbl4.DEBUG then
									warn("[sixsense] Data validation: " .. tostring(v23))
									n4 = (n4 + 3681427421) % 4294967296 + 613539875
								end

								if v23 == tbl5.E205 then
									object:error("preset-key", "E205: " .. fn10(result).Description)
								end
							end
						elseif tbl4.DEBUG then
							warn("[sixsense] Failed to parse response")
						end
					elseif tbl4.DEBUG then
						warn("[sixsense] Security check failed: " .. tostring(str3))
					end
				else
					if tbl4.DEBUG then
						warn("[sixsense] Preset key: Server returned status " .. statusCode)
					end

					ok2, result2 = pcall(function()
						return HttpService:JSONDecode(v20)
					end)

					if ok2 and type(result2) == "table" and result2.error then
						error_ = result2.error
						v26 = fn9(result2)
						n7 = (1469674654 - n6) % 4294967296

						str3 = {
							[tbl5.E201] = "key not found or invalid.",
							[tbl5.E202] = "key has expired. get a new key from discord.",
							[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
							[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
							[tbl5.E205] = "key has been banned by admin.",
							[tbl5.E206] = "this game is not supported by your key.",
							[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
							[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
							[tbl5.E209] = "this key has been deactivated.",
							[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
							[tbl5.E501] = "this game is currently under maintenance. please try again later.",
							[tbl5.E003] = "invalid request format.",
						}

						if v26 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
							if v26 ~= tbl5.E204 then
								if v26 ~= tbl5.E205 then
									if error_ ~= "KEY_NOT_REDEEMED" then
										str7 = str3[v26] or "validation failed. check your key."
										object:error("preset-key", v26 .. ": " .. str7)

										if Library then
											v27 = Library
											v28 = v27
											notify = v27.Notify
											str3 = { Title = "Error " .. v26, Description = str7, Time = 5 }
											notify(v28, str3)
										end
									else
										object:error("preset-key", "E203: key not activated! use /redeem in discord")

										if Library then
											Library:Notify({
												Title = "Error " .. tbl5.E203,
												Description = "key not activated yet!\n1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
												Time = 15,
											})
										end
									end
								else
									object:error("preset-key", "E205: " .. fn10(result2).Description)
								end
							else
								message = result2.message or "this key is bound to another device. if you are a premium user contact support for hwid reset."
								object:error("preset-key", "E204: " .. message)

								if Library then
									Library:Notify({ Title = "Error " .. tbl5.E204, Description = message, Time = 10 })
									n4 = (n4 + n7) % 4294967296 + 1355617988
								end

								n6 = 2825292642
							end
						else
							message2 = result2.message or "this key is locked to another game."
							object:error("preset-key", "E207: " .. message2)

							if Library then
								str3 = "Error " .. tbl5.E207

								Library:Notify({
									Title = str3,
									Description = message2 .. "\n\neach key can only be used in one game.",
									Time = 10,
								})
							end
						end
					end
				end
			else
				statusCode = v19.status_code

				if statusCode then
					if not (statusCode >= 400) then
						v21, str3 = v13(v19, v20)

						if v21 then
							ok, result = pcall(function()
								return HttpService:JSONDecode(v20)
							end)

							if ok and result then
								v22, v23 = fn23(result)

								if v22 then
									if result.success then
										v24 = nil

										if result.game then
											v24 = nil

											if result.game.script_url then
												v25 = fn14(result.game.script_url)
												v24 = nil

												if v25 then
													v24 = nil

													if #v25 > 0 then
														scriptToken = result.script_token
														v24 = fn20(v25, scriptToken)
													end
												end

												n6 = 2825292642
											end
										end

										if v24 then
											flag10 = not fn35(key2, v17, executor, result, v24)
										else
											warn("[sixsense] No script URL provided by server")
										end
									elseif tbl4.DEBUG then
										warn("[sixsense] Validation failed: " .. tostring(result.error or result.message))
									end
								else
									if tbl4.DEBUG then
										warn("[sixsense] Data validation: " .. tostring(v23))
										n4 = (n4 + 3681427421) % 4294967296 + 613539875
									end

									if v23 == tbl5.E205 then
										object:error("preset-key", "E205: " .. fn10(result).Description)
									end
								end
							elseif tbl4.DEBUG then
								warn("[sixsense] Failed to parse response")
							end
						elseif tbl4.DEBUG then
							warn("[sixsense] Security check failed: " .. tostring(str3))
						end
					else
						if tbl4.DEBUG then
							warn("[sixsense] Preset key: Server returned status " .. statusCode)
						end

						ok2, result2 = pcall(function()
							return HttpService:JSONDecode(v20)
						end)

						if ok2 and type(result2) == "table" and result2.error then
							error_ = result2.error
							v26 = fn9(result2)
							n7 = (1469674654 - n6) % 4294967296

							str3 = {
								[tbl5.E201] = "key not found or invalid.",
								[tbl5.E202] = "key has expired. get a new key from discord.",
								[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
								[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
								[tbl5.E205] = "key has been banned by admin.",
								[tbl5.E206] = "this game is not supported by your key.",
								[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
								[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
								[tbl5.E209] = "this key has been deactivated.",
								[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
								[tbl5.E501] = "this game is currently under maintenance. please try again later.",
								[tbl5.E003] = "invalid request format.",
							}

							if v26 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
								if v26 ~= tbl5.E204 then
									if v26 ~= tbl5.E205 then
										if error_ ~= "KEY_NOT_REDEEMED" then
											str7 = str3[v26] or "validation failed. check your key."
											object:error("preset-key", v26 .. ": " .. str7)

											if Library then
												v27 = Library
												v28 = v27
												notify = v27.Notify

												str3 = {
													Title = "Error " .. v26,
													Description = str7,
													Time = 5,
												}

												notify(v28, str3)
											end
										else
											object:error("preset-key", "E203: key not activated! use /redeem in discord")

											if Library then
												Library:Notify({
													Title = "Error " .. tbl5.E203,
													Description = "key not activated yet!\n1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
													Time = 15,
												})
											end
										end
									else
										object:error("preset-key", "E205: " .. fn10(result2).Description)
									end
								else
									message = result2.message or "this key is bound to another device. if you are a premium user contact support for hwid reset."
									object:error("preset-key", "E204: " .. message)

									if Library then
										Library:Notify({ Title = "Error " .. tbl5.E204, Description = message, Time = 10 })
										n4 = (n4 + n7) % 4294967296 + 1355617988
									end

									n6 = 2825292642
								end
							else
								message2 = result2.message or "this key is locked to another game."
								object:error("preset-key", "E207: " .. message2)

								if Library then
									str3 = "Error " .. tbl5.E207

									Library:Notify({
										Title = str3,
										Description = message2 .. "\n\neach key can only be used in one game.",
										Time = 10,
									})
								end
							end
						end
					end
				else
					statusCode = v19.Status

					if statusCode then
						if not (statusCode >= 400) then
							v21, str3 = v13(v19, v20)

							if v21 then
								ok, result = pcall(function()
									return HttpService:JSONDecode(v20)
								end)

								if ok and result then
									v22, v23 = fn23(result)

									if v22 then
										if result.success then
											v24 = nil

											if result.game then
												v24 = nil

												if result.game.script_url then
													v25 = fn14(result.game.script_url)
													v24 = nil

													if v25 then
														v24 = nil

														if #v25 > 0 then
															scriptToken = result.script_token
															v24 = fn20(v25, scriptToken)
														end
													end

													n6 = 2825292642
												end
											end

											if v24 then
												flag10 = not fn35(key2, v17, executor, result, v24)
											else
												warn("[sixsense] No script URL provided by server")
											end
										elseif tbl4.DEBUG then
											warn("[sixsense] Validation failed: " .. tostring(result.error or result.message))
										end
									else
										if tbl4.DEBUG then
											warn("[sixsense] Data validation: " .. tostring(v23))
											n4 = (n4 + 3681427421) % 4294967296 + 613539875
										end

										if v23 == tbl5.E205 then
											object:error("preset-key", "E205: " .. fn10(result).Description)
										end
									end
								elseif tbl4.DEBUG then
									warn("[sixsense] Failed to parse response")
								end
							elseif tbl4.DEBUG then
								warn("[sixsense] Security check failed: " .. tostring(str3))
							end
						else
							if tbl4.DEBUG then
								warn("[sixsense] Preset key: Server returned status " .. statusCode)
							end

							ok2, result2 = pcall(function()
								return HttpService:JSONDecode(v20)
							end)

							if ok2 and type(result2) == "table" and result2.error then
								error_ = result2.error
								v26 = fn9(result2)
								n7 = (1469674654 - n6) % 4294967296

								str3 = {
									[tbl5.E201] = "key not found or invalid.",
									[tbl5.E202] = "key has expired. get a new key from discord.",
									[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
									[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
									[tbl5.E205] = "key has been banned by admin.",
									[tbl5.E206] = "this game is not supported by your key.",
									[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
									[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
									[tbl5.E209] = "this key has been deactivated.",
									[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
									[tbl5.E501] = "this game is currently under maintenance. please try again later.",
									[tbl5.E003] = "invalid request format.",
								}

								if v26 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
									if v26 ~= tbl5.E204 then
										if v26 ~= tbl5.E205 then
											if error_ ~= "KEY_NOT_REDEEMED" then
												str7 = str3[v26] or "validation failed. check your key."
												object:error("preset-key", v26 .. ": " .. str7)

												if Library then
													v27 = Library
													v28 = v27
													notify = v27.Notify

													str3 = {
														Title = "Error " .. v26,
														Description = str7,
														Time = 5,
													}

													notify(v28, str3)
												end
											else
												object:error("preset-key", "E203: key not activated! use /redeem in discord")

												if Library then
													Library:Notify({
														Title = "Error " .. tbl5.E203,
														Description = "key not activated yet!\n1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
														Time = 15,
													})
												end
											end
										else
											object:error("preset-key", "E205: " .. fn10(result2).Description)
										end
									else
										message = result2.message or "this key is bound to another device. if you are a premium user contact support for hwid reset."
										object:error("preset-key", "E204: " .. message)

										if Library then
											Library:Notify({
												Title = "Error " .. tbl5.E204,
												Description = message,
												Time = 10,
											})

											n4 = (n4 + n7) % 4294967296 + 1355617988
										end

										n6 = 2825292642
									end
								else
									message2 = result2.message or "this key is locked to another game."
									object:error("preset-key", "E207: " .. message2)

									if Library then
										str3 = "Error " .. tbl5.E207

										Library:Notify({
											Title = str3,
											Description = message2 .. "\n\neach key can only be used in one game.",
											Time = 10,
										})
									end
								end
							end
						end
					else
						v21, str3 = v13(v19, v20)

						if v21 then
							ok, result = pcall(function()
								return HttpService:JSONDecode(v20)
							end)

							if ok and result then
								v22, v23 = fn23(result)

								if v22 then
									if result.success then
										v24 = nil

										if result.game then
											v24 = nil

											if result.game.script_url then
												v25 = fn14(result.game.script_url)
												v24 = nil

												if v25 then
													v24 = nil

													if #v25 > 0 then
														scriptToken = result.script_token
														v24 = fn20(v25, scriptToken)
													end
												end

												n6 = 2825292642
											end
										end

										if v24 then
											flag10 = not fn35(key2, v17, executor, result, v24)
										else
											warn("[sixsense] No script URL provided by server")
										end
									elseif tbl4.DEBUG then
										warn("[sixsense] Validation failed: " .. tostring(result.error or result.message))
									end
								else
									if tbl4.DEBUG then
										warn("[sixsense] Data validation: " .. tostring(v23))
										n4 = (n4 + 3681427421) % 4294967296 + 613539875
									end

									if v23 == tbl5.E205 then
										object:error("preset-key", "E205: " .. fn10(result).Description)
									end
								end
							elseif tbl4.DEBUG then
								warn("[sixsense] Failed to parse response")
							end
						elseif tbl4.DEBUG then
							warn("[sixsense] Security check failed: " .. tostring(str3))
						end
					end
				end
			end
		elseif tbl4.DEBUG then
			error("devirt: corrupt/encrypted register store 15365 (at 128:1934)")
		end

		n5 = n6 - 2825292642
	end

	if flag10 then
		local key3 = fn28((n5 - 4045070705) % 4294967296)
		local lua, lua2, v17, sixsenseWindow, str6, fn36, fn37, keyTab, str7, flag11, sixsenseValidationLease, enterButton, fn38, fn39, fn40, input, fn41, hovering, dragging, imageLabel, fn42, backgroundColor3, textColor3, updateColors, addTooltip, v18, n6, tbl12, addButton, tbl13, tbl14, holder, lucideChevronUnavailable, fn43, v19, v20, frame, textButton, v21, tbl15, n7, giveSignal, signal, tbl16, tbl17, tbl18

		if key3 then
			if key3 == key2 then
				object:log("ui", "loader connected")

				if getgenv then
					getgenv().Library = nil
				end

				lua = fn21("library.lua")

				if not lua then
					object:error("ui", "failed to load UI library from " .. str5)
					fn34()
					error("[sixsense] Failed to load Library. Check your internet or try a different executor.")
				end

				v16 = lua

				lua:OnUnload(function()
					if flag7 or flag8 then
						return
					end
					fn34()
				end)

				lua2 = fn21("addons/ThemeManager.lua")
				v17 = n5

				if lua2 then
					lua2:SetLibrary(lua)
					lua2:SetFolder("sixsense")
					lua2:LoadDefault(true)
				elseif tbl4.DEBUG then
					warn("[sixsense] ThemeManager unavailable")
				end

				sixsenseWindow = lua:CreateWindow({
					Title = "sixsense",
					Version = "feel the sense",
					Footer = "v" .. tbl4.VERSION .. " | " .. tbl4.DISCORD,
					Size = UDim2.new(0, 670, 0, 320),
					Position = UDim2.new(0.5, 0, 0.5, 0),
					Center = true,
					AutoShow = true,
					Resizable = false,
					Font = lua.Scheme.Font,
					ToggleKeybind = Enum.KeyCode.End,
					Icon = lua:GetLogo(),
				})

				str6 = "https://sixsense.lol"

				fn36 = function(arg2, className, list4)
					local instance2 = Instance.new(className)
					local guiObject = {}
					local guiObject2 = { DPIOffset = {} }

					if instance2:IsA("GuiObject") then
						instance2.BorderSizePixel = 0
						instance2.BackgroundTransparency = 1
					end

					if instance2:IsA("TextLabel") or instance2:IsA("TextButton") then
						instance2.FontFace = lua.Scheme.Font
						instance2.TextColor3 = lua.Scheme.FontColor
						instance2.TextSize = 12 * lua.DPIScale
						guiObject.FontFace = "Font"
						guiObject.TextColor3 = "FontColor"
						guiObject2.TextSize = 12
						error("devirt: symbolic value store into proto array: T81_159_16[1] (at 88:81)")
					end

					for k, value in pairs(list4) do
						if k ~= "Text" and type(value) == "string" and lua.Scheme[value] then
							guiObject[k] = value
							instance2[k] = lua.Scheme[value]
						elseif type(value) ~= "function" then
							if (k == "Size" or k == "Position") and typeof(value) == "UDim2" then
								guiObject2[k] = value
								instance2[k] = UDim2.new(value.X.Scale, value.X.Offset * lua.DPIScale, value.Y.Scale, value.Y.Offset * lua.DPIScale)
							elseif typeof(value) ~= "UDim" then
								if k ~= "TextSize" then
									instance2[k] = value
								else
									guiObject2[k] = value
									instance2[k] = value * lua.DPIScale
								end
							else
								guiObject2[k] = value
								instance2[k] = UDim.new(value.Scale, value.Offset * lua.DPIScale)
							end
						else
							guiObject[k] = value
							instance2[k] = value()
						end
					end

					lua:AddToRegistry(instance2, guiObject)
					lua.DPIRegistry[instance2] = guiObject2
					return instance2
				end

				fn37 = function()
					local function fn44(arg2)
						if arg2 <= 0.04045 then
							local n8 = arg2 / 12.92
							if n8 then
								return n8
							end
						end

						return ((arg2 + 0.055) / 1.055) ^ 2.4
					end

					local accentColor = lua.Scheme.AccentColor
					if not (0.2126 * fn44(accentColor.R) + 0.7152 * fn44(accentColor.G) + 0.0722 * fn44(accentColor.B) > 0.179) then
						return Color3.new(1, 1, 1)
					end
					return Color3.new(0, 0, 0)
				end

				keyTab = sixsenseWindow:AddKeyTab({ Name = "Key System", Icon = "key" })
				keyTab:AddLabel({ Text = "Authentication", Size = 14 })
				str7 = ""
				flag11 = false
				sixsenseValidationLease = nil
				enterButton = nil

				fn38 = function()
					local flag12 = false

					fn7(function(arg2)
						if rawget(arg2, "SIXSENSE_VALIDATION_LEASE") ~= nil then
							flag12 = true
							return
						end
					end)

					if flag12 then
						return false
					end
					sixsenseValidationLease = {}

					fn7(function(arg2)
						arg2.SIXSENSE_VALIDATION_LEASE = sixsenseValidationLease
					end)

					return true
				end

				fn39 = function(arg2)
					if sixsenseValidationLease ~= arg2 then
						return
					end

					fn7(function(arg3)
						if arg3.SIXSENSE_VALIDATION_LEASE ~= arg2 then
							return
						end
						arg3.SIXSENSE_VALIDATION_LEASE = nil
					end)

					sixsenseValidationLease = nil

					if enterButton and not lua.Unloaded then
						enterButton:SetDisabled(false)
					end
				end

				fn40 = function(arg2)
					local v22 = sixsenseValidationLease

					arg2.OnClose = function()
						fn39(v22)
					end

					return lua:Notify(arg2)
				end

				input = keyTab:AddInput("KeyInput", {
					Text = "",
					Default = "",
					Placeholder = "Key",
					MaxLength = 18,
					Finished = false,
					ClearTextOnFocus = false,
					Callback = function(arg2)
						str7 = fn25(arg2) or ""
					end,
				})

				fn41 = function(key4)
					if key4 then
						local v22 = lua:Notify({ Title = "Validating", Description = "checking your key...", Time = 10 })
						local v23 = fn29()
						local executor = fn31()
						local str8 = tbl4.API_URL .. "/validate"
						local tbl19 = { key = key4, hwid = fn15(v23), device_id = fn30() }
						local v24

						if not (#tbl10 > 0) then
							v24 = nil
						else
							v24 = tbl10 or nil
						end

						tbl19.hwid_spoof = v24
						tbl19.executor = executor
						tbl19.place_id = tbl9.PlaceId
						tbl19.game_name = tbl9.Name
						tbl19.player_name = localPlayer.Name
						tbl19.player_id = localPlayer.UserId
						local enc

						if tbl4.ENCODE_REQUEST then
							enc = 1
						else
							enc = nil
						end

						tbl19._enc = enc
						local post = v15(str8, "POST", tbl19)
						if flag9 then
							return
						end

						if lua.Unloaded then
							return
						end
						local statusCode, v25, ok, result, error_, v26, tbl20, e002, str9, v27, v28, v29, v30, name, v31, v32, str10, error_2, v33, tbl21, str11

						if v22 then
							if v22.Destroy then
								v22:Destroy()
							end

							if post then
								statusCode = post.StatusCode or post.status_code or post.Status or 0
								v25 = fn22(post)

								ok, result = pcall(function()
									return HttpService:JSONDecode(v25)
								end)

								if statusCode >= 400 then
									if ok and result and result.error then
										error_ = result.error
										v26 = fn9(result)

										tbl20 = {
											[tbl5.E201] = "key not found or invalid.",
											[tbl5.E202] = "key has expired. get a new key from discord.",
											[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
											[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
											[tbl5.E205] = "key has been banned by admin.",
											[tbl5.E206] = "this game is not supported by your key.",
											[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
											[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
											[tbl5.E209] = "this key has been deactivated.",
											[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
											[tbl5.E501] = "this game is currently under maintenance. please try again later.",
											[tbl5.E003] = "invalid request format.",
										}

										if error_ ~= "KEY_NOT_REDEEMED" then
											if v26 ~= tbl5.E205 then
												if v26 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
													if v26 ~= tbl5.E208 and error_ ~= "RESELLER_SUSPENDED" then
														if v26 ~= tbl5.E204 then
															fn40({
																Title = "Error " .. v26,
																Description = tbl20[v26] or "validation failed. check your key.",
																Time = 5,
															})

															if tbl4.DEBUG then
																warn("[sixsense] Server error: " .. error_ .. " (status: " .. statusCode .. ")")
																return
															end
															return
														end

														fn40({
															Title = "Error " .. tbl5.E204,
															Description = result.message or "this key is bound to another device.",
															Time = 10,
														})

														return
													end

													fn40({
														Title = "Error " .. tbl5.E208,
														Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
														Time = 15,
													})

													return
												end

												fn40({
													Title = "Error " .. tbl5.E207,
													Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
													Time = 10,
												})

												return
											end

											fn40(fn10(result))
											return
										end

										fn40({
											Title = "Error " .. tbl5.E203,
											Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
											Time = 15,
										})

										pcall(function()
											if setclipboard then
												setclipboard("https://" .. tbl4.DISCORD)
											end
										end)

										return
									end

									e002 = tbl5.E002

									if statusCode ~= 400 then
										if statusCode ~= 401 then
											if statusCode ~= 403 then
												if statusCode ~= 404 then
													if statusCode ~= 409 then
														if statusCode ~= 410 then
															if statusCode ~= 429 then
																str9 = "server error. try again later."

																if statusCode >= 500 and statusCode < 600 then
																	e002 = tbl5.E002
																	str9 = "server unavailable. try again later."
																end
															else
																e002 = tbl5.E004
																str9 = "rate limited. wait a moment and retry."
															end
														else
															e002 = tbl5.E202
															str9 = "key has expired. get a new key."
														end
													else
														e002 = tbl5.E204
														str9 = "hwid conflict. key used on another device."
													end
												else
													e002 = tbl5.E201
													str9 = "key not found in database."
												end
											else
												e002 = tbl5.E201
												str9 = "key rejected by server."
											end
										else
											e002 = tbl5.E201
											str9 = "key authentication failed."
										end
									else
										e002 = tbl5.E003
										str9 = "bad request. check your input."
									end

									fn40({ Title = "Error " .. e002, Description = str9, Time = 5 })
									if tbl4.DEBUG then
										warn("[sixsense] Server returned status: " .. statusCode)
										return
									end
									return
								end

								v27, v28 = v13(post, v25)

								if v27 then
									if ok and result then
										if result.success and not result.error then
											if result.success then
												v29, v30 = fn23(result)

												if v29 then
													name = tbl9.Name
													v31 = nil

													if result.game then
														v31 = nil

														if not result.game.script_url then
															if v31 then
																fn40({
																	Title = "Success!",
																	Description = "key validated for " .. name .. "! loading script...",
																	Time = 3,
																})

																fn35(key4, v23, executor, result, v31)
																return
															end

															fn40({
																Title = "Error " .. tbl5.E301,
																Description = "script not available for this game.",
																Time = 5,
															})

															return
														end

														v32 = fn14(result.game.script_url)
														v31 = nil

														if v32 then
															v31 = nil

															if #v32 > 0 then
																v31 = fn20(v32, result.script_token)
															end
														end

														name = result.game.name or name
													end

													if v31 then
														fn40({
															Title = "Success!",
															Description = "key validated for " .. name .. "! loading script...",
															Time = 3,
														})

														fn35(key4, v23, executor, result, v31)
														return
													end

													fn40({
														Title = "Error " .. tbl5.E301,
														Description = "script not available for this game.",
														Time = 5,
													})

													return
												end

												if v30 ~= tbl5.E104 then
													if v30 ~= tbl5.E105 then
														str10 = "response structure invalid."

														if v30 == tbl5.E201 then
															str10 = "key validation failed."
														end
													else
														str10 = "missing security fields in response."
													end
												else
													str10 = "response expired or replayed. try again."
												end

												fn40({ Title = "Error " .. (v30 or tbl5.E105), Description = str10, Time = 5 })
												return
											end

											return
										end

										error_2 = result.error or "unknown"
										v33 = fn9(result)

										tbl21 = {
											[tbl5.E201] = "key not found or invalid.",
											[tbl5.E202] = "key has expired. get a new key from discord.",
											[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
											[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
											[tbl5.E205] = "key has been banned by admin.",
											[tbl5.E206] = "this game is not supported by your key.",
											[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
											[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
											[tbl5.E209] = "this key has been deactivated.",
											[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
											[tbl5.E501] = "this game is currently under maintenance. please try again later.",
											[tbl5.E003] = "invalid request format.",
										}

										if error_2 ~= "KEY_NOT_REDEEMED" then
											if v33 ~= tbl5.E205 then
												if v33 ~= tbl5.E207 and error_2 ~= "GAME_LOCKED" then
													if v33 == tbl5.E208 or error_2 == "RESELLER_SUSPENDED" then
														fn40({
															Title = "Error " .. tbl5.E208,
															Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
															Time = 15,
														})

														return
													end

													if v33 ~= tbl5.E204 then
														fn40({
															Title = "Error " .. v33,
															Description = tbl21[v33] or "validation failed. check your key.",
															Time = 5,
														})

														if tbl4.DEBUG then
															warn("[sixsense] Server error: " .. error_2)
															return
														end
														return
													end

													fn40({
														Title = "Error " .. tbl5.E204,
														Description = result.message or "this key is bound to another device.",
														Time = 10,
													})

													return
												end

												fn40({
													Title = "Error " .. tbl5.E207,
													Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
													Time = 10,
												})

												return
											end

											fn40(fn10(result))
											return
										end

										fn40({
											Title = "Error " .. tbl5.E203,
											Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
											Time = 15,
										})

										pcall(function()
											if setclipboard then
												setclipboard("https://" .. tbl4.DISCORD)
											end
										end)

										return
									end

									fn40({
										Title = "Error " .. tbl5.E003,
										Description = "invalid response format from server.",
										Time = 5,
									})

									return
								end

								if v28 == tbl5.E003 then
									str11 = "invalid response format from server"
								elseif v28 ~= tbl5.E101 then
									if v28 ~= tbl5.E102 then
										str11 = "security verification failed."

										if v28 == tbl5.E403 then
											str11 = "executor incompatible with security features."
										end
									else
										str11 = "response tampered. avoid public wifi."
									end
								else
									str11 = "response signature mismatch. use trusted network."
								end

								fn40({ Title = "Error " .. (v28 or tbl5.E101), Description = str11, Time = 7 })
								return
							end
						elseif post then
							statusCode = post.StatusCode or post.status_code or post.Status or 0
							v25 = fn22(post)

							ok, result = pcall(function()
								return HttpService:JSONDecode(v25)
							end)

							if statusCode >= 400 then
								if ok and result and result.error then
									error_ = result.error
									v26 = fn9(result)

									tbl20 = {
										[tbl5.E201] = "key not found or invalid.",
										[tbl5.E202] = "key has expired. get a new key from discord.",
										[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
										[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
										[tbl5.E205] = "key has been banned by admin.",
										[tbl5.E206] = "this game is not supported by your key.",
										[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
										[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
										[tbl5.E209] = "this key has been deactivated.",
										[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
										[tbl5.E501] = "this game is currently under maintenance. please try again later.",
										[tbl5.E003] = "invalid request format.",
									}

									if error_ ~= "KEY_NOT_REDEEMED" then
										if v26 ~= tbl5.E205 then
											if v26 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
												if v26 ~= tbl5.E208 and error_ ~= "RESELLER_SUSPENDED" then
													if v26 ~= tbl5.E204 then
														fn40({
															Title = "Error " .. v26,
															Description = tbl20[v26] or "validation failed. check your key.",
															Time = 5,
														})

														if tbl4.DEBUG then
															warn("[sixsense] Server error: " .. error_ .. " (status: " .. statusCode .. ")")
															return
														end
														return
													end

													fn40({
														Title = "Error " .. tbl5.E204,
														Description = result.message or "this key is bound to another device.",
														Time = 10,
													})

													return
												end

												fn40({
													Title = "Error " .. tbl5.E208,
													Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
													Time = 15,
												})

												return
											end

											fn40({
												Title = "Error " .. tbl5.E207,
												Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
												Time = 10,
											})

											return
										end

										fn40(fn10(result))
										return
									end

									fn40({
										Title = "Error " .. tbl5.E203,
										Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
										Time = 15,
									})

									pcall(function()
										if setclipboard then
											setclipboard("https://" .. tbl4.DISCORD)
										end
									end)

									return
								end

								e002 = tbl5.E002

								if statusCode ~= 400 then
									if statusCode ~= 401 then
										if statusCode ~= 403 then
											if statusCode ~= 404 then
												if statusCode ~= 409 then
													if statusCode ~= 410 then
														if statusCode ~= 429 then
															str9 = "server error. try again later."

															if statusCode >= 500 and statusCode < 600 then
																e002 = tbl5.E002
																str9 = "server unavailable. try again later."
															end
														else
															e002 = tbl5.E004
															str9 = "rate limited. wait a moment and retry."
														end
													else
														e002 = tbl5.E202
														str9 = "key has expired. get a new key."
													end
												else
													e002 = tbl5.E204
													str9 = "hwid conflict. key used on another device."
												end
											else
												e002 = tbl5.E201
												str9 = "key not found in database."
											end
										else
											e002 = tbl5.E201
											str9 = "key rejected by server."
										end
									else
										e002 = tbl5.E201
										str9 = "key authentication failed."
									end
								else
									e002 = tbl5.E003
									str9 = "bad request. check your input."
								end

								fn40({ Title = "Error " .. e002, Description = str9, Time = 5 })
								if tbl4.DEBUG then
									warn("[sixsense] Server returned status: " .. statusCode)
									return
								end
								return
							end

							v27, v28 = v13(post, v25)

							if v27 then
								if ok and result then
									if result.success and not result.error then
										if result.success then
											v29, v30 = fn23(result)

											if v29 then
												name = tbl9.Name
												v31 = nil

												if result.game then
													v31 = nil

													if result.game.script_url then
														v32 = fn14(result.game.script_url)
														v31 = nil

														if v32 then
															v31 = nil

															if #v32 > 0 then
																v31 = fn20(v32, result.script_token)
															end
														end

														name = result.game.name or name

														if v31 then
															fn40({
																Title = "Success!",
																Description = "key validated for " .. name .. "! loading script...",
																Time = 3,
															})

															fn35(key4, v23, executor, result, v31)
															return
														end

														fn40({
															Title = "Error " .. tbl5.E301,
															Description = "script not available for this game.",
															Time = 5,
														})

														return
													end

													if v31 then
														fn40({
															Title = "Success!",
															Description = "key validated for " .. name .. "! loading script...",
															Time = 3,
														})

														fn35(key4, v23, executor, result, v31)
														return
													end

													fn40({
														Title = "Error " .. tbl5.E301,
														Description = "script not available for this game.",
														Time = 5,
													})

													return
												end

												if v31 then
													fn40({
														Title = "Success!",
														Description = "key validated for " .. name .. "! loading script...",
														Time = 3,
													})

													fn35(key4, v23, executor, result, v31)
													return
												end

												fn40({
													Title = "Error " .. tbl5.E301,
													Description = "script not available for this game.",
													Time = 5,
												})

												return
											end

											if v30 ~= tbl5.E104 then
												if v30 ~= tbl5.E105 then
													str10 = "response structure invalid."

													if v30 == tbl5.E201 then
														str10 = "key validation failed."
													end
												else
													str10 = "missing security fields in response."
												end
											else
												str10 = "response expired or replayed. try again."
											end

											fn40({ Title = "Error " .. (v30 or tbl5.E105), Description = str10, Time = 5 })
											return
										end

										return
									end

									error_2 = result.error or "unknown"
									v33 = fn9(result)

									tbl21 = {
										[tbl5.E201] = "key not found or invalid.",
										[tbl5.E202] = "key has expired. get a new key from discord.",
										[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
										[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
										[tbl5.E205] = "key has been banned by admin.",
										[tbl5.E206] = "this game is not supported by your key.",
										[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
										[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
										[tbl5.E209] = "this key has been deactivated.",
										[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
										[tbl5.E501] = "this game is currently under maintenance. please try again later.",
										[tbl5.E003] = "invalid request format.",
									}

									if error_2 ~= "KEY_NOT_REDEEMED" then
										if v33 ~= tbl5.E205 then
											if v33 ~= tbl5.E207 and error_2 ~= "GAME_LOCKED" then
												if v33 == tbl5.E208 or error_2 == "RESELLER_SUSPENDED" then
													fn40({
														Title = "Error " .. tbl5.E208,
														Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
														Time = 15,
													})

													return
												end

												if v33 ~= tbl5.E204 then
													fn40({
														Title = "Error " .. v33,
														Description = tbl21[v33] or "validation failed. check your key.",
														Time = 5,
													})

													if tbl4.DEBUG then
														warn("[sixsense] Server error: " .. error_2)
														return
													end
													return
												end

												fn40({
													Title = "Error " .. tbl5.E204,
													Description = result.message or "this key is bound to another device.",
													Time = 10,
												})

												return
											end

											fn40({
												Title = "Error " .. tbl5.E207,
												Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
												Time = 10,
											})

											return
										end

										fn40(fn10(result))
										return
									end

									fn40({
										Title = "Error " .. tbl5.E203,
										Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
										Time = 15,
									})

									pcall(function()
										if setclipboard then
											setclipboard("https://" .. tbl4.DISCORD)
										end
									end)

									return
								end

								fn40({
									Title = "Error " .. tbl5.E003,
									Description = "invalid response format from server.",
									Time = 5,
								})

								return
							end

							if v28 == tbl5.E003 then
								str11 = "invalid response format from server"
							elseif v28 ~= tbl5.E101 then
								if v28 ~= tbl5.E102 then
									str11 = "security verification failed."

									if v28 == tbl5.E403 then
										str11 = "executor incompatible with security features."
									end
								else
									str11 = "response tampered. avoid public wifi."
								end
							else
								str11 = "response signature mismatch. use trusted network."
							end

							fn40({ Title = "Error " .. (v28 or tbl5.E101), Description = str11, Time = 7 })
							return
						end

						fn40({
							Title = "Error " .. tbl5.E001,
							Description = "connection failed. check your internet connection.",
							Time = 5,
						})

						return
					end

					fn40({ Title = "Error", Description = "please enter a key!", Time = 3 })
				end

				enterButton = keyTab:AddButton({
					Text = "Enter",
					Func = function()
						if flag11 then
							return
						end

						if sixsenseValidationLease then
							return
						end

						if flag9 then
							return
						end

						if lua.Unloaded then
							return
						end

						if fn38() then
							flag11 = true
							enterButton:SetDisabled(true)
							local v22 = fn25(str7)
							local ok, result = pcall(fn41, v22)
							flag11 = false

							if ok or flag9 or lua.Unloaded then
								if lua.Unloaded then
									fn39(sixsenseValidationLease)
									return
								end
								return
							end

							warn("[sixsense] Validation failed: " .. tostring(result))
							fn40({ Title = "Error", Description = "validation failed. try again.", Time = 5 })
						end
					end,
					DoubleClick = false,
				})

				hovering = false
				dragging = false
				imageLabel = nil

				fn42 = function()
					local disabled = enterButton.Disabled
					local flag12 = not disabled

					if not disabled then
						flag12 = hovering
						if not hovering then
							return dragging
						end
					end

					return flag12
				end

				backgroundColor3 = function()
					local backgroundColor

					if enterButton.Disabled then
						backgroundColor = lua.Scheme.BackgroundColor

						if not backgroundColor then
							if fn42() then
								backgroundColor = lua.Scheme.AccentColor
								if backgroundColor then
									return backgroundColor
								end
							end

							return lua.Scheme.MainColor
						end
					else
						if fn42() then
							backgroundColor = lua.Scheme.AccentColor
							if backgroundColor then
								return backgroundColor
							end
						end

						return lua.Scheme.MainColor
					end

					return backgroundColor
				end

				textColor3 = function()
					local fontColor

					if enterButton.Disabled then
						fontColor = lua.Scheme.FontColor

						if not fontColor then
							if fn42() then
								fontColor = fn37()
								if fontColor then
									return fontColor
								end
							end

							return lua.Scheme.AccentColor
						end
					else
						if fn42() then
							fontColor = fn37()
							if fontColor then
								return fontColor
							end
						end

						return lua.Scheme.AccentColor
					end

					return fontColor
				end

				updateColors = enterButton.UpdateColors

				enterButton.UpdateColors = function(arg2)
					updateColors(arg2)

					if arg2.Disabled then
						hovering = false
						dragging = false
					end

					arg2.Base.BackgroundColor3 = backgroundColor3()
					arg2.Base.TextColor3 = textColor3()
					local base = arg2.Base
					local textTransparency

					if arg2.Disabled then
						textTransparency = 0.8
					else
						textTransparency = 0
					end

					base.TextTransparency = textTransparency
					local stroke = arg2.Stroke
					local outlineColor

					if arg2.Disabled then
						outlineColor = lua.Scheme.OutlineColor or lua.Scheme.AccentColor
					else
						outlineColor = lua.Scheme.AccentColor
					end

					stroke.Color = outlineColor
					lua.Registry[arg2.Base].BackgroundColor3 = backgroundColor3
					lua.Registry[arg2.Base].TextColor3 = textColor3

					lua.Registry[arg2.Stroke].Color = function()
						if arg2.Disabled then
							local outlineColor2 = lua.Scheme.OutlineColor
							if outlineColor2 then
								return outlineColor2
							end
						end

						return lua.Scheme.AccentColor
					end

					if imageLabel then
						imageLabel.ImageColor3 = textColor3()
						local v22 = imageLabel
						local imageTransparency

						if arg2.Disabled then
							imageTransparency = 0.6
						else
							imageTransparency = 0
						end

						v22.ImageTransparency = imageTransparency
					end
				end

				enterButton.Base.AutoButtonColor = false
				enterButton:UpdateColors()

				lua:GiveSignal(enterButton.Base.MouseEnter:Connect(function()
					hovering = true
					enterButton:UpdateColors()
				end))

				lua:GiveSignal(enterButton.Base.MouseLeave:Connect(function()
					hovering = false
					enterButton:UpdateColors()
				end))

				lua:GiveSignal(enterButton.Base.InputBegan:Connect(function(input2)
					if input2.UserInputType ~= Enum.UserInputType.MouseButton1 and input2.UserInputType ~= Enum.UserInputType.Touch then
						return
					end
					dragging = true
					enterButton:UpdateColors()
				end))

				lua:GiveSignal(game:GetService("UserInputService").InputEnded:Connect(function(input2)
					if input2.UserInputType ~= Enum.UserInputType.MouseButton1 and input2.UserInputType ~= Enum.UserInputType.Touch then
						return
					end
					dragging = false
					enterButton:UpdateColors()
				end))

				addTooltip = lua.AddTooltip
				addTooltip(lua, "Enter", "Enter", enterButton.Base)
				v18 = assert(lua:GetCustomIcon("log-in"), "Lucide log-in icon unavailable")
				n6 = (n4 + 3359479154) % 4294967296 + 361326192

				imageLabel = fn36(427189588, "ImageLabel", {
					Name = "LoginIcon",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0, 14, 0.5, 0),
					Size = UDim2.new(0, 12, 0, 12),
					Image = v18.Url,
					ImageRectOffset = v18.ImageRectOffset,
					ImageRectSize = v18.ImageRectSize,
					ImageColor3 = textColor3,
					Parent = enterButton.Base,
				})

				tbl12 = { Parent = enterButton.Base }
				fn36(bit32.bxor(n6, 739644884), "UIPadding", tbl12)
				addButton = keyTab.AddButton

				tbl13 = {
					Text = "Get key",
					Func = function()
						lua:CopyLink(str6 .. "/get-key")
					end,
				}

				tbl14 = {
					Text = "Discord",
					Func = function()
						lua:CopyLink(tbl4.DISCORD)
					end,
				}

				addButton(keyTab, tbl13):AddButton(tbl14)
				input.Holder:FindFirstChildWhichIsA("TextBox")
				holder = input.Holder

				if n6 ~= 42350250 then
					holder:FindFirstChildWhichIsA("TextLabel").Visible = false
					error("devirt: corrupt/encrypted register index 14604 (at 98:1812)")
				end

				lucideChevronUnavailable = tbl14(nil, "Lucide chevron unavailable")
				fn43 = nil

				for s4_17_in, s5_10_in in ipairs(holder) do
					v19 = s4_17_in
					v20 = s5_10_in

					frame = fn36(-468323116, "Frame", {
						Name = "FAQ" .. v19,
						BackgroundColor3 = "MainColor",
						BackgroundTransparency = 0,
						Size = UDim2.new(1, 0, 0, 28),
						Parent = str3,
					})

					fn36(v17 + 400631349, "UICorner", { CornerRadius = UDim.new(0, 4), Parent = frame })
					fn36(1899016958, "UIStroke", { Color = "OutlineColor", Parent = frame })
					textButton = fn36(739644884, "TextButton", { Text = "", Size = UDim2.new(1, 0, 0, 28), Parent = frame })
					v21 = assert(lua:GetCustomIcon(v20.Icon), "Lucide FAQ icon unavailable: " .. v20.Icon)

					fn36(417552971, "ImageLabel", {
						Image = v21.Url,
						ImageRectOffset = v21.ImageRectOffset,
						ImageRectSize = v21.ImageRectSize,
						ImageColor3 = "AccentColor",
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 10, 0.5, 0),
						Size = UDim2.new(0, 14, 0, 14),
						Parent = textButton,
					})

					fn36(1899016958, "TextLabel", {
						Text = v20.Title,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Position = UDim2.new(0, 32, 0, 0),
						Size = UDim2.new(1, -60, 1, 0),
						Parent = textButton,
					})

					tbl15 = {
						Card = frame,
						Header = textButton,
						Chevron = fn36(739644884, "ImageLabel", {
							Image = lucideChevronUnavailable.Url,
							ImageRectOffset = lucideChevronUnavailable.ImageRectOffset,
							ImageRectSize = lucideChevronUnavailable.ImageRectSize,
							ImageColor3 = "FontColor",
							ImageTransparency = 0.35,
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.new(1, -10, 0.5, 0),
							Size = UDim2.new(0, 12, 0, 12),
							Parent = textButton,
						}),
						Answer = fn36((v17 - 3894335947) % 4294967296, "TextLabel", {
							Text = v20.Answer,
							TextWrapped = true,
							TextTransparency = 0.15,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							Position = UDim2.new(0, 12, 0, 36),
							Size = UDim2.new(1, -24, 0, 18),
							Visible = v19 == 1,
							Parent = frame,
						}),
						Open = v19 == 1,
					}

					table.insert(sixsenseWindow, tbl15)

					lua:GiveSignal(textButton.MouseButton1Click:Connect(function()
						local open = not tbl15.Open

						for _, item in ipairs(sixsenseWindow) do
							item.Open = false
						end

						tbl15.Open = open
						fn43()
					end))
				end

				n7 = 997340440

				fn43 = function()
					local dpiScale = lua.DPIScale
					local n8 = 0

					for _, item in ipairs(sixsenseWindow) do
						item.Answer.Visible = item.Open
						local chevron = item.Chevron
						local rotation

						if item.Open then
							rotation = 90
						else
							rotation = 0
						end

						chevron.Rotation = rotation
						local n9 = 28

						if item.Open then
							local textBounds, v22 = lua:GetTextBounds(item.Answer.Text, item.Answer.FontFace, item.Answer.TextSize, math.max(1, str3.AbsoluteSize.X - 24 * dpiScale))
							item.Answer.Position = UDim2.fromOffset(12 * dpiScale, 36 * dpiScale)
							lua:UpdateDPI(item.Answer, { Position = UDim2.new(0, 12, 0, 36) })
							addTooltip(item.Answer, UDim2.new(1, -24, 0, v22 / dpiScale))
							n9 = 28 + (v22 / dpiScale + 18)
						end

						item.Card.Position = UDim2.fromOffset(0, n8 * dpiScale)
						lua:UpdateDPI(item.Card, { Position = UDim2.fromOffset(0, n8) })
						addTooltip(item.Card, UDim2.new(1, 0, 0, n9))
						n8 += n9 + 6
					end

					local guiObject = str3

					if bit32.bxor(n7, 173322255) ~= 71759255 then
						n7 = bit32.bxor(n7, 4059622183)
					end

					guiObject.CanvasSize = UDim2.fromOffset(0, n8 * dpiScale)
				end

				lua:GiveSignal(str3:GetPropertyChangedSignal("AbsoluteSize"):Connect(fn43))
				lua:GiveSignal(sixsenseWindow[1].Answer:GetPropertyChangedSignal("TextSize"):Connect(fn43))
				giveSignal = lua.GiveSignal
				signal = sixsenseWindow[1].Answer:GetPropertyChangedSignal("FontFace")
				giveSignal(lua, signal:Connect(fn43))
				fn43()

				tbl16 = {
					Name = "Free",
					Price = "$0",
					Period = "",
					Action = "Get key",
					URL = "https://sixsense.lol/get-key",
					Features = {
						"Daily/weekly keys via ads",
						"Free script access",
						"Community support",
						"No HWID reset",
					},
				}

				tbl17 = {
					Name = "Premium",
					Price = "$1.99",
					Period = "/ month",
					Popular = true,
					Action = "Buy now",
				}
				;("No HWID reset")(scriptToken, nil)
				tbl17.Features = {}

				tbl18 = {
					Name = "Premium",
					Price = "$8.49",
					Period = "/ 6 months",
					Action = "Buy now",
					URL = str6,
					Features = {
						"6 months key",
						"Selected game scripts",
						"Priority support",
						"Unlimited HWID resets",
						"Unlock all features",
						"Exclusive Discord role",
					},
				}

				if not (fn20 > 31) then
					error("devirt: symbolic next pc/mode: (r0 Add 1) / 98 (at 98:56)")
				end

				signal[1] = tbl16
				signal[2] = tbl17
				signal[3] = tbl18
				error("devirt: corrupt/encrypted register index 1411 (at 98:750)")
			end

			object:log("saved-key", "found saved key, validating...")

			if tbl4.DEBUG then
				print("[sixsense] Checking saved key...")
			end

			local v22 = fn29()
			local executor = fn31()
			local str8 = tbl4.API_URL .. "/validate"
			local tbl19 = { key = key3, hwid = fn15(v22), device_id = fn30() }
			local v23

			if not (#tbl10 > 0) then
				v23 = nil
			else
				v23 = tbl10 or nil
			end

			tbl19.hwid_spoof = v23
			tbl19.executor = executor
			tbl19.place_id = tbl9.PlaceId
			tbl19.game_name = tbl9.Name
			tbl19.player_name = localPlayer.Name
			tbl19.player_id = localPlayer.UserId
			local enc

			if tbl4.ENCODE_REQUEST then
				enc = 1
			else
				enc = nil
			end

			tbl19._enc = enc
			str3 = v15(str8, "POST", tbl19)
			local result = str3
			local n8 = 1469674654

			if result then
				do
					local v24 = fn22(result)
					local statusCode = result.StatusCode
					local v25, ok, v26, v27, v28, v29, ok2, result2, error_, v30, tbl20, str9, message, message2, v31, flag12, n9, n10, v32

					if statusCode then
						if not (statusCode >= 400) then
							v25, str3 = v13(result, v24)

							if v25 then
								ok, result = pcall(function()
									return HttpService:JSONDecode(v24)
								end)

								if ok and result then
									v26, v27 = fn23(result)

									if v26 then
										if result.success then
											v28 = nil

											if result.game then
												v28 = nil

												if result.game.script_url then
													v29 = fn14(result.game.script_url)
													v28 = nil

													if v29 then
														v28 = nil

														if #v29 > 0 then
															scriptToken = result.script_token
															v28 = fn20(v29, scriptToken)
														end
													end
												end
											end

											if v28 then
												flag10 = not fn35(key3, v22, executor, result, v28)
											elseif tbl4.DEBUG then
												warn("[sixsense] No script URL provided")
											end
										else
											if tbl4.DEBUG then
												warn("[sixsense] Saved key invalid: " .. tostring(result.error or result.message))
											end

											fn27(306294651)
										end
									else
										if tbl4.DEBUG then
											warn("[sixsense] Saved key data validation: " .. tostring(v27))
										end

										if v27 == tbl5.E205 then
											object:error("saved-key", "E205: " .. fn10(result).Description)
											fn27(306294651)
										end
									end
								elseif tbl4.DEBUG then
									warn("[sixsense] Failed to parse saved key response")
								end
							elseif tbl4.DEBUG then
								warn("[sixsense] Saved key security check failed: " .. tostring(str3))
							end
						else
							if tbl4.DEBUG then
								warn("[sixsense] Saved key: Server returned status " .. statusCode)
							end

							ok2, result2 = pcall(function()
								return HttpService:JSONDecode(v24)
							end)

							if ok2 and type(result2) == "table" and result2.error then
								error_ = result2.error
								v30 = fn9(result2)

								tbl20 = {
									[tbl5.E201] = "saved key is no longer valid.",
									[tbl5.E202] = "saved key has expired. get a new key from discord.",
									[tbl5.E204] = "hwid mismatch. saved key is bound to another device.",
									[tbl5.E205] = "your account has been banned.",
									[tbl5.E206] = "this game is not supported by your key.",
									[tbl5.E207] = "this key is locked to another game.",
									[tbl5.E209] = "this key has been deactivated.",
									[tbl5.E210] = "your key is not eligible for this script.",
									[tbl5.E501] = "this game is currently under maintenance. please try again later.",
								}

								if v30 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
									if v30 ~= tbl5.E205 then
										if v30 ~= tbl5.E204 then
											str9 = tbl20[v30] or "saved key validation failed."
											object:error("saved-key", v30 .. ": " .. str9)

											if Library then
												Library:Notify({
													Title = "Error " .. v30,
													Description = str9,
													Time = 5,
												})
											end
										else
											message = result2.message or "this key is bound to another device."
											object:error("saved-key", "E204: " .. message)

											if Library then
												Library:Notify({
													Title = "Error " .. tbl5.E204,
													Description = message,
													Time = 10,
												})
											end
										end
									else
										object:error("saved-key", "E205: " .. fn10(result2).Description)
									end
								else
									message2 = result2.message or "this key is locked to another game."
									object:error("saved-key", "E207: " .. message2)

									if Library then
										str3 = tbl5.E207

										Library:Notify({
											Title = "Error " .. str3,
											Description = message2 .. "\n\neach key can only be used in one game.",
											Time = 10,
										})
									end
								end

								if type(result2) == "table" then
									v31 = fn9(result2)

									if v31 ~= tbl5.E201 then
										if v31 ~= tbl5.E202 then
											flag12 = v31 == tbl5.E205
											n9 = n4 + 1469674654

											if n4 + 12249086 ~= 359622061 then
												n10 = n9 % 4294967296

												if flag12 then
													v32 = bit32.bxor(n10, 3178448455)
													fn27(v32)
												elseif v31 == tbl5.E209 then
													fn27(306294651)
												end

												n4 = (n10 + 2825292642) % 4294967296
											else
												v29 = fn14(result.game.script_url)
												v28 = nil

												if v29 then
													v28 = nil

													if #v29 > 0 then
														scriptToken = result.script_token
														v28 = fn20(v29, scriptToken)
													end
												end

												if v28 then
													flag10 = not fn35(key3, v22, executor, result, v28)
												elseif tbl4.DEBUG then
													warn("[sixsense] No script URL provided")
												end
											end
										else
											fn27(306294651)
											n8 = n4
										end
									else
										fn27(306294651)
									end
								end
							elseif ok2 and type(result2) == "table" then
								v31 = fn9(result2)

								if v31 ~= tbl5.E201 then
									if v31 ~= tbl5.E202 then
										flag12 = v31 == tbl5.E205
										n9 = n4 + 1469674654

										if n4 + 12249086 ~= 359622061 then
											n10 = n9 % 4294967296

											if flag12 then
												v32 = bit32.bxor(n10, 3178448455)
												fn27(v32)
											elseif v31 == tbl5.E209 then
												fn27(306294651)
											end

											n4 = (n10 + 2825292642) % 4294967296
										else
											v29 = fn14(result.game.script_url)
											v28 = nil

											if v29 then
												v28 = nil

												if #v29 > 0 then
													scriptToken = result.script_token
													v28 = fn20(v29, scriptToken)
												end
											end

											if v28 then
												flag10 = not fn35(key3, v22, executor, result, v28)
											elseif tbl4.DEBUG then
												warn("[sixsense] No script URL provided")
											end
										end
									else
										fn27(306294651)
										n8 = n4
									end
								else
									fn27(306294651)
								end
							end
						end
					else
						statusCode = result.status_code

						if statusCode then
							if not (statusCode >= 400) then
								v25, str3 = v13(result, v24)

								if v25 then
									ok, result = pcall(function()
										return HttpService:JSONDecode(v24)
									end)

									if ok and result then
										v26, v27 = fn23(result)

										if v26 then
											if result.success then
												v28 = nil

												if result.game then
													v28 = nil

													if result.game.script_url then
														v29 = fn14(result.game.script_url)
														v28 = nil

														if v29 then
															v28 = nil

															if #v29 > 0 then
																scriptToken = result.script_token
																v28 = fn20(v29, scriptToken)
															end
														end
													end
												end

												if v28 then
													flag10 = not fn35(key3, v22, executor, result, v28)
												elseif tbl4.DEBUG then
													warn("[sixsense] No script URL provided")
												end
											else
												if tbl4.DEBUG then
													warn("[sixsense] Saved key invalid: " .. tostring(result.error or result.message))
												end

												fn27(306294651)
											end
										else
											if tbl4.DEBUG then
												warn("[sixsense] Saved key data validation: " .. tostring(v27))
											end

											if v27 == tbl5.E205 then
												object:error("saved-key", "E205: " .. fn10(result).Description)
												fn27(306294651)
											end
										end
									elseif tbl4.DEBUG then
										warn("[sixsense] Failed to parse saved key response")
									end
								elseif tbl4.DEBUG then
									warn("[sixsense] Saved key security check failed: " .. tostring(str3))
								end
							else
								if tbl4.DEBUG then
									warn("[sixsense] Saved key: Server returned status " .. statusCode)
								end

								ok2, result2 = pcall(function()
									return HttpService:JSONDecode(v24)
								end)

								if ok2 and type(result2) == "table" and result2.error then
									error_ = result2.error
									v30 = fn9(result2)

									tbl20 = {
										[tbl5.E201] = "saved key is no longer valid.",
										[tbl5.E202] = "saved key has expired. get a new key from discord.",
										[tbl5.E204] = "hwid mismatch. saved key is bound to another device.",
										[tbl5.E205] = "your account has been banned.",
										[tbl5.E206] = "this game is not supported by your key.",
										[tbl5.E207] = "this key is locked to another game.",
										[tbl5.E209] = "this key has been deactivated.",
										[tbl5.E210] = "your key is not eligible for this script.",
										[tbl5.E501] = "this game is currently under maintenance. please try again later.",
									}

									if v30 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
										if v30 ~= tbl5.E205 then
											if v30 ~= tbl5.E204 then
												str9 = tbl20[v30] or "saved key validation failed."
												object:error("saved-key", v30 .. ": " .. str9)

												if Library then
													Library:Notify({
														Title = "Error " .. v30,
														Description = str9,
														Time = 5,
													})
												end
											else
												message = result2.message or "this key is bound to another device."
												object:error("saved-key", "E204: " .. message)

												if Library then
													Library:Notify({
														Title = "Error " .. tbl5.E204,
														Description = message,
														Time = 10,
													})
												end
											end
										else
											object:error("saved-key", "E205: " .. fn10(result2).Description)
										end
									else
										message2 = result2.message or "this key is locked to another game."
										object:error("saved-key", "E207: " .. message2)

										if Library then
											str3 = tbl5.E207

											Library:Notify({
												Title = "Error " .. str3,
												Description = message2 .. "\n\neach key can only be used in one game.",
												Time = 10,
											})
										end
									end

									if type(result2) == "table" then
										v31 = fn9(result2)

										if v31 ~= tbl5.E201 then
											if v31 ~= tbl5.E202 then
												flag12 = v31 == tbl5.E205
												n9 = n4 + 1469674654

												if n4 + 12249086 ~= 359622061 then
													n10 = n9 % 4294967296

													if flag12 then
														v32 = bit32.bxor(n10, 3178448455)
														fn27(v32)
													elseif v31 == tbl5.E209 then
														fn27(306294651)
													end

													n4 = (n10 + 2825292642) % 4294967296
												else
													v29 = fn14(result.game.script_url)
													v28 = nil

													if v29 then
														v28 = nil

														if #v29 > 0 then
															scriptToken = result.script_token
															v28 = fn20(v29, scriptToken)
														end
													end

													if v28 then
														flag10 = not fn35(key3, v22, executor, result, v28)
													elseif tbl4.DEBUG then
														warn("[sixsense] No script URL provided")
													end
												end
											else
												fn27(306294651)
												n8 = n4
											end
										else
											fn27(306294651)
										end
									end
								elseif ok2 and type(result2) == "table" then
									v31 = fn9(result2)

									if v31 ~= tbl5.E201 then
										if v31 ~= tbl5.E202 then
											flag12 = v31 == tbl5.E205
											n9 = n4 + 1469674654

											if n4 + 12249086 ~= 359622061 then
												n10 = n9 % 4294967296

												if flag12 then
													v32 = bit32.bxor(n10, 3178448455)
													fn27(v32)
												elseif v31 == tbl5.E209 then
													fn27(306294651)
												end

												n4 = (n10 + 2825292642) % 4294967296
											else
												v29 = fn14(result.game.script_url)
												v28 = nil

												if v29 then
													v28 = nil

													if #v29 > 0 then
														scriptToken = result.script_token
														v28 = fn20(v29, scriptToken)
													end
												end

												if v28 then
													flag10 = not fn35(key3, v22, executor, result, v28)
												elseif tbl4.DEBUG then
													warn("[sixsense] No script URL provided")
												end
											end
										else
											fn27(306294651)
											n8 = n4
										end
									else
										fn27(306294651)
									end
								end
							end
						else
							statusCode = result.Status

							if statusCode then
								if not (statusCode >= 400) then
									v25, str3 = v13(result, v24)

									if v25 then
										ok, result = pcall(function()
											return HttpService:JSONDecode(v24)
										end)

										if ok and result then
											v26, v27 = fn23(result)

											if v26 then
												if result.success then
													v28 = nil

													if result.game then
														v28 = nil

														if result.game.script_url then
															v29 = fn14(result.game.script_url)
															v28 = nil

															if v29 then
																v28 = nil

																if #v29 > 0 then
																	scriptToken = result.script_token
																	v28 = fn20(v29, scriptToken)
																end
															end
														end
													end

													if v28 then
														flag10 = not fn35(key3, v22, executor, result, v28)
													elseif tbl4.DEBUG then
														warn("[sixsense] No script URL provided")
													end
												else
													if tbl4.DEBUG then
														warn("[sixsense] Saved key invalid: " .. tostring(result.error or result.message))
													end

													fn27(306294651)
												end
											else
												if tbl4.DEBUG then
													warn("[sixsense] Saved key data validation: " .. tostring(v27))
												end

												if v27 == tbl5.E205 then
													object:error("saved-key", "E205: " .. fn10(result).Description)
													fn27(306294651)
												end
											end
										elseif tbl4.DEBUG then
											warn("[sixsense] Failed to parse saved key response")
										end
									elseif tbl4.DEBUG then
										warn("[sixsense] Saved key security check failed: " .. tostring(str3))
									end
								else
									if tbl4.DEBUG then
										warn("[sixsense] Saved key: Server returned status " .. statusCode)
									end

									ok2, result2 = pcall(function()
										return HttpService:JSONDecode(v24)
									end)

									if ok2 and type(result2) == "table" and result2.error then
										error_ = result2.error
										v30 = fn9(result2)

										tbl20 = {
											[tbl5.E201] = "saved key is no longer valid.",
											[tbl5.E202] = "saved key has expired. get a new key from discord.",
											[tbl5.E204] = "hwid mismatch. saved key is bound to another device.",
											[tbl5.E205] = "your account has been banned.",
											[tbl5.E206] = "this game is not supported by your key.",
											[tbl5.E207] = "this key is locked to another game.",
											[tbl5.E209] = "this key has been deactivated.",
											[tbl5.E210] = "your key is not eligible for this script.",
											[tbl5.E501] = "this game is currently under maintenance. please try again later.",
										}

										if v30 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
											if v30 ~= tbl5.E205 then
												if v30 ~= tbl5.E204 then
													str9 = tbl20[v30] or "saved key validation failed."
													object:error("saved-key", v30 .. ": " .. str9)

													if Library then
														Library:Notify({
															Title = "Error " .. v30,
															Description = str9,
															Time = 5,
														})
													end
												else
													message = result2.message or "this key is bound to another device."
													object:error("saved-key", "E204: " .. message)

													if Library then
														Library:Notify({
															Title = "Error " .. tbl5.E204,
															Description = message,
															Time = 10,
														})
													end
												end
											else
												object:error("saved-key", "E205: " .. fn10(result2).Description)
											end
										else
											message2 = result2.message or "this key is locked to another game."
											object:error("saved-key", "E207: " .. message2)

											if Library then
												str3 = tbl5.E207

												Library:Notify({
													Title = "Error " .. str3,
													Description = message2 .. "\n\neach key can only be used in one game.",
													Time = 10,
												})
											end
										end

										if type(result2) == "table" then
											v31 = fn9(result2)

											if v31 ~= tbl5.E201 then
												if v31 ~= tbl5.E202 then
													flag12 = v31 == tbl5.E205
													n9 = n4 + 1469674654

													if n4 + 12249086 ~= 359622061 then
														n10 = n9 % 4294967296

														if flag12 then
															v32 = bit32.bxor(n10, 3178448455)
															fn27(v32)
														elseif v31 == tbl5.E209 then
															fn27(306294651)
														end

														n4 = (n10 + 2825292642) % 4294967296
													else
														v29 = fn14(result.game.script_url)
														v28 = nil

														if v29 then
															v28 = nil

															if #v29 > 0 then
																scriptToken = result.script_token
																v28 = fn20(v29, scriptToken)
															end
														end

														if v28 then
															flag10 = not fn35(key3, v22, executor, result, v28)
														elseif tbl4.DEBUG then
															warn("[sixsense] No script URL provided")
														end
													end
												else
													fn27(306294651)
													n8 = n4
												end
											else
												fn27(306294651)
											end
										end
									elseif ok2 and type(result2) == "table" then
										v31 = fn9(result2)

										if v31 ~= tbl5.E201 then
											if v31 ~= tbl5.E202 then
												flag12 = v31 == tbl5.E205
												n9 = n4 + 1469674654

												if n4 + 12249086 ~= 359622061 then
													n10 = n9 % 4294967296

													if flag12 then
														v32 = bit32.bxor(n10, 3178448455)
														fn27(v32)
													elseif v31 == tbl5.E209 then
														fn27(306294651)
													end

													n4 = (n10 + 2825292642) % 4294967296
												else
													v29 = fn14(result.game.script_url)
													v28 = nil

													if v29 then
														v28 = nil

														if #v29 > 0 then
															scriptToken = result.script_token
															v28 = fn20(v29, scriptToken)
														end
													end

													if v28 then
														flag10 = not fn35(key3, v22, executor, result, v28)
													elseif tbl4.DEBUG then
														warn("[sixsense] No script URL provided")
													end
												end
											else
												fn27(306294651)
												n8 = n4
											end
										else
											fn27(306294651)
										end
									end
								end
							else
								v25, str3 = v13(result, v24)

								if v25 then
									ok, result = pcall(function()
										return HttpService:JSONDecode(v24)
									end)

									if ok and result then
										v26, v27 = fn23(result)

										if v26 then
											if result.success then
												v28 = nil

												if result.game then
													v28 = nil

													if result.game.script_url then
														v29 = fn14(result.game.script_url)
														v28 = nil

														if v29 then
															v28 = nil

															if #v29 > 0 then
																scriptToken = result.script_token
																v28 = fn20(v29, scriptToken)
															end
														end
													end
												end

												if v28 then
													flag10 = not fn35(key3, v22, executor, result, v28)
												elseif tbl4.DEBUG then
													warn("[sixsense] No script URL provided")
												end
											else
												if tbl4.DEBUG then
													warn("[sixsense] Saved key invalid: " .. tostring(result.error or result.message))
												end

												fn27(306294651)
											end
										else
											if tbl4.DEBUG then
												warn("[sixsense] Saved key data validation: " .. tostring(v27))
											end

											if v27 == tbl5.E205 then
												object:error("saved-key", "E205: " .. fn10(result).Description)
												fn27(306294651)
											end
										end
									elseif tbl4.DEBUG then
										warn("[sixsense] Failed to parse saved key response")
									end
								elseif tbl4.DEBUG then
									warn("[sixsense] Saved key security check failed: " .. tostring(str3))
								end
							end
						end
					end
				end
			elseif tbl4.DEBUG then
				warn("[sixsense] Connection error")
			end

			n5 = n8 - 1469674654

			if flag10 then
				object:log("ui", "loader connected")

				if getgenv then
					getgenv().Library = nil
				end

				lua = fn21("library.lua")

				if not lua then
					object:error("ui", "failed to load UI library from " .. str5)
					fn34()
					error("[sixsense] Failed to load Library. Check your internet or try a different executor.")
				end

				v16 = lua

				lua:OnUnload(function()
					if flag7 or flag8 then
						return
					end
					fn34()
				end)

				lua2 = fn21("addons/ThemeManager.lua")
				v17 = n5

				if lua2 then
					lua2:SetLibrary(lua)
					lua2:SetFolder("sixsense")
					lua2:LoadDefault(true)
				elseif tbl4.DEBUG then
					warn("[sixsense] ThemeManager unavailable")
				end

				sixsenseWindow = lua:CreateWindow({
					Title = "sixsense",
					Version = "feel the sense",
					Footer = "v" .. tbl4.VERSION .. " | " .. tbl4.DISCORD,
					Size = UDim2.new(0, 670, 0, 320),
					Position = UDim2.new(0.5, 0, 0.5, 0),
					Center = true,
					AutoShow = true,
					Resizable = false,
					Font = lua.Scheme.Font,
					ToggleKeybind = Enum.KeyCode.End,
					Icon = lua:GetLogo(),
				})

				str6 = "https://sixsense.lol"

				fn36 = function(arg2, className, list4)
					local instance2 = Instance.new(className)
					local guiObject = {}
					local guiObject2 = { DPIOffset = {} }

					if instance2:IsA("GuiObject") then
						instance2.BorderSizePixel = 0
						instance2.BackgroundTransparency = 1
					end

					if instance2:IsA("TextLabel") or instance2:IsA("TextButton") then
						instance2.FontFace = lua.Scheme.Font
						instance2.TextColor3 = lua.Scheme.FontColor
						instance2.TextSize = 12 * lua.DPIScale
						guiObject.FontFace = "Font"
						guiObject.TextColor3 = "FontColor"
						guiObject2.TextSize = 12
						error("devirt: symbolic value store into proto array: T81_159_16[1] (at 88:81)")
					end

					for k, value in pairs(list4) do
						if k ~= "Text" and type(value) == "string" and lua.Scheme[value] then
							guiObject[k] = value
							instance2[k] = lua.Scheme[value]
						elseif type(value) ~= "function" then
							if (k == "Size" or k == "Position") and typeof(value) == "UDim2" then
								guiObject2[k] = value
								instance2[k] = UDim2.new(value.X.Scale, value.X.Offset * lua.DPIScale, value.Y.Scale, value.Y.Offset * lua.DPIScale)
							elseif typeof(value) ~= "UDim" then
								if k ~= "TextSize" then
									instance2[k] = value
								else
									guiObject2[k] = value
									instance2[k] = value * lua.DPIScale
								end
							else
								guiObject2[k] = value
								instance2[k] = UDim.new(value.Scale, value.Offset * lua.DPIScale)
							end
						else
							guiObject[k] = value
							instance2[k] = value()
						end
					end

					lua:AddToRegistry(instance2, guiObject)
					lua.DPIRegistry[instance2] = guiObject2
					return instance2
				end

				fn37 = function()
					local function fn44(arg2)
						if arg2 <= 0.04045 then
							local n9 = arg2 / 12.92
							if n9 then
								return n9
							end
						end

						return ((arg2 + 0.055) / 1.055) ^ 2.4
					end

					local accentColor = lua.Scheme.AccentColor
					if not (0.2126 * fn44(accentColor.R) + 0.7152 * fn44(accentColor.G) + 0.0722 * fn44(accentColor.B) > 0.179) then
						return Color3.new(1, 1, 1)
					end
					return Color3.new(0, 0, 0)
				end

				keyTab = sixsenseWindow:AddKeyTab({ Name = "Key System", Icon = "key" })
				keyTab:AddLabel({ Text = "Authentication", Size = 14 })
				str7 = ""
				flag11 = false
				sixsenseValidationLease = nil
				enterButton = nil

				fn38 = function()
					local flag12 = false

					fn7(function(arg2)
						if rawget(arg2, "SIXSENSE_VALIDATION_LEASE") ~= nil then
							flag12 = true
							return
						end
					end)

					if flag12 then
						return false
					end
					sixsenseValidationLease = {}

					fn7(function(arg2)
						arg2.SIXSENSE_VALIDATION_LEASE = sixsenseValidationLease
					end)

					return true
				end

				fn39 = function(arg2)
					if sixsenseValidationLease ~= arg2 then
						return
					end

					fn7(function(arg3)
						if arg3.SIXSENSE_VALIDATION_LEASE ~= arg2 then
							return
						end
						arg3.SIXSENSE_VALIDATION_LEASE = nil
					end)

					sixsenseValidationLease = nil

					if enterButton and not lua.Unloaded then
						enterButton:SetDisabled(false)
					end
				end

				fn40 = function(arg2)
					local v24 = sixsenseValidationLease

					arg2.OnClose = function()
						fn39(v24)
					end

					return lua:Notify(arg2)
				end

				input = keyTab:AddInput("KeyInput", {
					Text = "",
					Default = "",
					Placeholder = "Key",
					MaxLength = 18,
					Finished = false,
					ClearTextOnFocus = false,
					Callback = function(arg2)
						str7 = fn25(arg2) or ""
					end,
				})

				fn41 = function(key4)
					if key4 then
						local v24 = lua:Notify({ Title = "Validating", Description = "checking your key...", Time = 10 })
						local v25 = fn29()
						local executor2 = fn31()
						local str9 = tbl4.API_URL .. "/validate"
						local tbl20 = { key = key4, hwid = fn15(v25), device_id = fn30() }
						local v26

						if not (#tbl10 > 0) then
							v26 = nil
						else
							v26 = tbl10 or nil
						end

						tbl20.hwid_spoof = v26
						tbl20.executor = executor2
						tbl20.place_id = tbl9.PlaceId
						tbl20.game_name = tbl9.Name
						tbl20.player_name = localPlayer.Name
						tbl20.player_id = localPlayer.UserId
						local enc2

						if tbl4.ENCODE_REQUEST then
							enc2 = 1
						else
							enc2 = nil
						end

						tbl20._enc = enc2
						local post = v15(str9, "POST", tbl20)
						if flag9 then
							return
						end

						if lua.Unloaded then
							return
						end
						local statusCode, v27, ok, result2, error_, v28, tbl21, e002, str10, v29, v30, v31, v32, name, v33, v34, str11, error_2, v35, tbl22, str12

						if v24 then
							if v24.Destroy then
								v24:Destroy()
							end

							if post then
								statusCode = post.StatusCode or post.status_code or post.Status or 0
								v27 = fn22(post)

								ok, result2 = pcall(function()
									return HttpService:JSONDecode(v27)
								end)

								if statusCode >= 400 then
									if ok and result2 and result2.error then
										error_ = result2.error
										v28 = fn9(result2)

										tbl21 = {
											[tbl5.E201] = "key not found or invalid.",
											[tbl5.E202] = "key has expired. get a new key from discord.",
											[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
											[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
											[tbl5.E205] = "key has been banned by admin.",
											[tbl5.E206] = "this game is not supported by your key.",
											[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
											[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
											[tbl5.E209] = "this key has been deactivated.",
											[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
											[tbl5.E501] = "this game is currently under maintenance. please try again later.",
											[tbl5.E003] = "invalid request format.",
										}

										if error_ ~= "KEY_NOT_REDEEMED" then
											if v28 ~= tbl5.E205 then
												if v28 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
													if v28 ~= tbl5.E208 and error_ ~= "RESELLER_SUSPENDED" then
														if v28 ~= tbl5.E204 then
															fn40({
																Title = "Error " .. v28,
																Description = tbl21[v28] or "validation failed. check your key.",
																Time = 5,
															})

															if tbl4.DEBUG then
																warn("[sixsense] Server error: " .. error_ .. " (status: " .. statusCode .. ")")
																return
															end
															return
														end

														fn40({
															Title = "Error " .. tbl5.E204,
															Description = result2.message or "this key is bound to another device.",
															Time = 10,
														})

														return
													end

													fn40({
														Title = "Error " .. tbl5.E208,
														Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
														Time = 15,
													})

													return
												end

												fn40({
													Title = "Error " .. tbl5.E207,
													Description = (result2.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
													Time = 10,
												})

												return
											end

											fn40(fn10(result2))
											return
										end

										fn40({
											Title = "Error " .. tbl5.E203,
											Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
											Time = 15,
										})

										pcall(function()
											if setclipboard then
												setclipboard("https://" .. tbl4.DISCORD)
											end
										end)

										return
									end

									e002 = tbl5.E002

									if statusCode ~= 400 then
										if statusCode ~= 401 then
											if statusCode ~= 403 then
												if statusCode ~= 404 then
													if statusCode ~= 409 then
														if statusCode ~= 410 then
															if statusCode ~= 429 then
																str10 = "server error. try again later."

																if statusCode >= 500 and statusCode < 600 then
																	e002 = tbl5.E002
																	str10 = "server unavailable. try again later."
																end
															else
																e002 = tbl5.E004
																str10 = "rate limited. wait a moment and retry."
															end
														else
															e002 = tbl5.E202
															str10 = "key has expired. get a new key."
														end
													else
														e002 = tbl5.E204
														str10 = "hwid conflict. key used on another device."
													end
												else
													e002 = tbl5.E201
													str10 = "key not found in database."
												end
											else
												e002 = tbl5.E201
												str10 = "key rejected by server."
											end
										else
											e002 = tbl5.E201
											str10 = "key authentication failed."
										end
									else
										e002 = tbl5.E003
										str10 = "bad request. check your input."
									end

									fn40({ Title = "Error " .. e002, Description = str10, Time = 5 })
									if tbl4.DEBUG then
										warn("[sixsense] Server returned status: " .. statusCode)
										return
									end
									return
								end

								v29, v30 = v13(post, v27)

								if v29 then
									if ok and result2 then
										if result2.success and not result2.error then
											if result2.success then
												v31, v32 = fn23(result2)

												if v31 then
													name = tbl9.Name
													v33 = nil

													if result2.game then
														v33 = nil

														if not result2.game.script_url then
															if v33 then
																fn40({
																	Title = "Success!",
																	Description = "key validated for " .. name .. "! loading script...",
																	Time = 3,
																})

																fn35(key4, v25, executor2, result2, v33)
																return
															end

															fn40({
																Title = "Error " .. tbl5.E301,
																Description = "script not available for this game.",
																Time = 5,
															})

															return
														end

														v34 = fn14(result2.game.script_url)
														v33 = nil

														if v34 then
															v33 = nil

															if #v34 > 0 then
																v33 = fn20(v34, result2.script_token)
															end
														end

														name = result2.game.name or name
													end

													if v33 then
														fn40({
															Title = "Success!",
															Description = "key validated for " .. name .. "! loading script...",
															Time = 3,
														})

														fn35(key4, v25, executor2, result2, v33)
														return
													end

													fn40({
														Title = "Error " .. tbl5.E301,
														Description = "script not available for this game.",
														Time = 5,
													})

													return
												end

												if v32 ~= tbl5.E104 then
													if v32 ~= tbl5.E105 then
														str11 = "response structure invalid."

														if v32 == tbl5.E201 then
															str11 = "key validation failed."
														end
													else
														str11 = "missing security fields in response."
													end
												else
													str11 = "response expired or replayed. try again."
												end

												fn40({ Title = "Error " .. (v32 or tbl5.E105), Description = str11, Time = 5 })
												return
											end

											return
										end

										error_2 = result2.error or "unknown"
										v35 = fn9(result2)

										tbl22 = {
											[tbl5.E201] = "key not found or invalid.",
											[tbl5.E202] = "key has expired. get a new key from discord.",
											[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
											[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
											[tbl5.E205] = "key has been banned by admin.",
											[tbl5.E206] = "this game is not supported by your key.",
											[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
											[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
											[tbl5.E209] = "this key has been deactivated.",
											[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
											[tbl5.E501] = "this game is currently under maintenance. please try again later.",
											[tbl5.E003] = "invalid request format.",
										}

										if error_2 ~= "KEY_NOT_REDEEMED" then
											if v35 ~= tbl5.E205 then
												if v35 ~= tbl5.E207 and error_2 ~= "GAME_LOCKED" then
													if v35 == tbl5.E208 or error_2 == "RESELLER_SUSPENDED" then
														fn40({
															Title = "Error " .. tbl5.E208,
															Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
															Time = 15,
														})

														return
													end

													if v35 ~= tbl5.E204 then
														fn40({
															Title = "Error " .. v35,
															Description = tbl22[v35] or "validation failed. check your key.",
															Time = 5,
														})

														if tbl4.DEBUG then
															warn("[sixsense] Server error: " .. error_2)
															return
														end
														return
													end

													fn40({
														Title = "Error " .. tbl5.E204,
														Description = result2.message or "this key is bound to another device.",
														Time = 10,
													})

													return
												end

												fn40({
													Title = "Error " .. tbl5.E207,
													Description = (result2.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
													Time = 10,
												})

												return
											end

											fn40(fn10(result2))
											return
										end

										fn40({
											Title = "Error " .. tbl5.E203,
											Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
											Time = 15,
										})

										pcall(function()
											if setclipboard then
												setclipboard("https://" .. tbl4.DISCORD)
											end
										end)

										return
									end

									fn40({
										Title = "Error " .. tbl5.E003,
										Description = "invalid response format from server.",
										Time = 5,
									})

									return
								end

								if v30 == tbl5.E003 then
									str12 = "invalid response format from server"
								elseif v30 ~= tbl5.E101 then
									if v30 ~= tbl5.E102 then
										str12 = "security verification failed."

										if v30 == tbl5.E403 then
											str12 = "executor incompatible with security features."
										end
									else
										str12 = "response tampered. avoid public wifi."
									end
								else
									str12 = "response signature mismatch. use trusted network."
								end

								fn40({ Title = "Error " .. (v30 or tbl5.E101), Description = str12, Time = 7 })
								return
							end
						elseif post then
							statusCode = post.StatusCode or post.status_code or post.Status or 0
							v27 = fn22(post)

							ok, result2 = pcall(function()
								return HttpService:JSONDecode(v27)
							end)

							if statusCode >= 400 then
								if ok and result2 and result2.error then
									error_ = result2.error
									v28 = fn9(result2)

									tbl21 = {
										[tbl5.E201] = "key not found or invalid.",
										[tbl5.E202] = "key has expired. get a new key from discord.",
										[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
										[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
										[tbl5.E205] = "key has been banned by admin.",
										[tbl5.E206] = "this game is not supported by your key.",
										[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
										[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
										[tbl5.E209] = "this key has been deactivated.",
										[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
										[tbl5.E501] = "this game is currently under maintenance. please try again later.",
										[tbl5.E003] = "invalid request format.",
									}

									if error_ ~= "KEY_NOT_REDEEMED" then
										if v28 ~= tbl5.E205 then
											if v28 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
												if v28 ~= tbl5.E208 and error_ ~= "RESELLER_SUSPENDED" then
													if v28 ~= tbl5.E204 then
														fn40({
															Title = "Error " .. v28,
															Description = tbl21[v28] or "validation failed. check your key.",
															Time = 5,
														})

														if tbl4.DEBUG then
															warn("[sixsense] Server error: " .. error_ .. " (status: " .. statusCode .. ")")
															return
														end
														return
													end

													fn40({
														Title = "Error " .. tbl5.E204,
														Description = result2.message or "this key is bound to another device.",
														Time = 10,
													})

													return
												end

												fn40({
													Title = "Error " .. tbl5.E208,
													Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
													Time = 15,
												})

												return
											end

											fn40({
												Title = "Error " .. tbl5.E207,
												Description = (result2.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
												Time = 10,
											})

											return
										end

										fn40(fn10(result2))
										return
									end

									fn40({
										Title = "Error " .. tbl5.E203,
										Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
										Time = 15,
									})

									pcall(function()
										if setclipboard then
											setclipboard("https://" .. tbl4.DISCORD)
										end
									end)

									return
								end

								e002 = tbl5.E002

								if statusCode ~= 400 then
									if statusCode ~= 401 then
										if statusCode ~= 403 then
											if statusCode ~= 404 then
												if statusCode ~= 409 then
													if statusCode ~= 410 then
														if statusCode ~= 429 then
															str10 = "server error. try again later."

															if statusCode >= 500 and statusCode < 600 then
																e002 = tbl5.E002
																str10 = "server unavailable. try again later."
															end
														else
															e002 = tbl5.E004
															str10 = "rate limited. wait a moment and retry."
														end
													else
														e002 = tbl5.E202
														str10 = "key has expired. get a new key."
													end
												else
													e002 = tbl5.E204
													str10 = "hwid conflict. key used on another device."
												end
											else
												e002 = tbl5.E201
												str10 = "key not found in database."
											end
										else
											e002 = tbl5.E201
											str10 = "key rejected by server."
										end
									else
										e002 = tbl5.E201
										str10 = "key authentication failed."
									end
								else
									e002 = tbl5.E003
									str10 = "bad request. check your input."
								end

								fn40({ Title = "Error " .. e002, Description = str10, Time = 5 })
								if tbl4.DEBUG then
									warn("[sixsense] Server returned status: " .. statusCode)
									return
								end
								return
							end

							v29, v30 = v13(post, v27)

							if v29 then
								if ok and result2 then
									if result2.success and not result2.error then
										if result2.success then
											v31, v32 = fn23(result2)

											if v31 then
												name = tbl9.Name
												v33 = nil

												if result2.game then
													v33 = nil

													if result2.game.script_url then
														v34 = fn14(result2.game.script_url)
														v33 = nil

														if v34 then
															v33 = nil

															if #v34 > 0 then
																v33 = fn20(v34, result2.script_token)
															end
														end

														name = result2.game.name or name

														if v33 then
															fn40({
																Title = "Success!",
																Description = "key validated for " .. name .. "! loading script...",
																Time = 3,
															})

															fn35(key4, v25, executor2, result2, v33)
															return
														end

														fn40({
															Title = "Error " .. tbl5.E301,
															Description = "script not available for this game.",
															Time = 5,
														})

														return
													end

													if v33 then
														fn40({
															Title = "Success!",
															Description = "key validated for " .. name .. "! loading script...",
															Time = 3,
														})

														fn35(key4, v25, executor2, result2, v33)
														return
													end

													fn40({
														Title = "Error " .. tbl5.E301,
														Description = "script not available for this game.",
														Time = 5,
													})

													return
												end

												if v33 then
													fn40({
														Title = "Success!",
														Description = "key validated for " .. name .. "! loading script...",
														Time = 3,
													})

													fn35(key4, v25, executor2, result2, v33)
													return
												end

												fn40({
													Title = "Error " .. tbl5.E301,
													Description = "script not available for this game.",
													Time = 5,
												})

												return
											end

											if v32 ~= tbl5.E104 then
												if v32 ~= tbl5.E105 then
													str11 = "response structure invalid."

													if v32 == tbl5.E201 then
														str11 = "key validation failed."
													end
												else
													str11 = "missing security fields in response."
												end
											else
												str11 = "response expired or replayed. try again."
											end

											fn40({ Title = "Error " .. (v32 or tbl5.E105), Description = str11, Time = 5 })
											return
										end

										return
									end

									error_2 = result2.error or "unknown"
									v35 = fn9(result2)

									tbl22 = {
										[tbl5.E201] = "key not found or invalid.",
										[tbl5.E202] = "key has expired. get a new key from discord.",
										[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
										[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
										[tbl5.E205] = "key has been banned by admin.",
										[tbl5.E206] = "this game is not supported by your key.",
										[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
										[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
										[tbl5.E209] = "this key has been deactivated.",
										[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
										[tbl5.E501] = "this game is currently under maintenance. please try again later.",
										[tbl5.E003] = "invalid request format.",
									}

									if error_2 ~= "KEY_NOT_REDEEMED" then
										if v35 ~= tbl5.E205 then
											if v35 ~= tbl5.E207 and error_2 ~= "GAME_LOCKED" then
												if v35 == tbl5.E208 or error_2 == "RESELLER_SUSPENDED" then
													fn40({
														Title = "Error " .. tbl5.E208,
														Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
														Time = 15,
													})

													return
												end

												if v35 ~= tbl5.E204 then
													fn40({
														Title = "Error " .. v35,
														Description = tbl22[v35] or "validation failed. check your key.",
														Time = 5,
													})

													if tbl4.DEBUG then
														warn("[sixsense] Server error: " .. error_2)
														return
													end
													return
												end

												fn40({
													Title = "Error " .. tbl5.E204,
													Description = result2.message or "this key is bound to another device.",
													Time = 10,
												})

												return
											end

											fn40({
												Title = "Error " .. tbl5.E207,
												Description = (result2.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
												Time = 10,
											})

											return
										end

										fn40(fn10(result2))
										return
									end

									fn40({
										Title = "Error " .. tbl5.E203,
										Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
										Time = 15,
									})

									pcall(function()
										if setclipboard then
											setclipboard("https://" .. tbl4.DISCORD)
										end
									end)

									return
								end

								fn40({
									Title = "Error " .. tbl5.E003,
									Description = "invalid response format from server.",
									Time = 5,
								})

								return
							end

							if v30 == tbl5.E003 then
								str12 = "invalid response format from server"
							elseif v30 ~= tbl5.E101 then
								if v30 ~= tbl5.E102 then
									str12 = "security verification failed."

									if v30 == tbl5.E403 then
										str12 = "executor incompatible with security features."
									end
								else
									str12 = "response tampered. avoid public wifi."
								end
							else
								str12 = "response signature mismatch. use trusted network."
							end

							fn40({ Title = "Error " .. (v30 or tbl5.E101), Description = str12, Time = 7 })
							return
						end

						fn40({
							Title = "Error " .. tbl5.E001,
							Description = "connection failed. check your internet connection.",
							Time = 5,
						})

						return
					end

					fn40({ Title = "Error", Description = "please enter a key!", Time = 3 })
				end

				enterButton = keyTab:AddButton({
					Text = "Enter",
					Func = function()
						if flag11 then
							return
						end

						if sixsenseValidationLease then
							return
						end

						if flag9 then
							return
						end

						if lua.Unloaded then
							return
						end

						if fn38() then
							flag11 = true
							enterButton:SetDisabled(true)
							local v24 = fn25(str7)
							local ok, result2 = pcall(fn41, v24)
							flag11 = false

							if ok or flag9 or lua.Unloaded then
								if lua.Unloaded then
									fn39(sixsenseValidationLease)
									return
								end
								return
							end

							warn("[sixsense] Validation failed: " .. tostring(result2))
							fn40({ Title = "Error", Description = "validation failed. try again.", Time = 5 })
						end
					end,
					DoubleClick = false,
				})

				hovering = false
				dragging = false
				imageLabel = nil

				fn42 = function()
					local disabled = enterButton.Disabled
					local flag12 = not disabled

					if not disabled then
						flag12 = hovering
						if not hovering then
							return dragging
						end
					end

					return flag12
				end

				backgroundColor3 = function()
					local backgroundColor

					if enterButton.Disabled then
						backgroundColor = lua.Scheme.BackgroundColor

						if not backgroundColor then
							if fn42() then
								backgroundColor = lua.Scheme.AccentColor
								if backgroundColor then
									return backgroundColor
								end
							end

							return lua.Scheme.MainColor
						end
					else
						if fn42() then
							backgroundColor = lua.Scheme.AccentColor
							if backgroundColor then
								return backgroundColor
							end
						end

						return lua.Scheme.MainColor
					end

					return backgroundColor
				end

				textColor3 = function()
					local fontColor

					if enterButton.Disabled then
						fontColor = lua.Scheme.FontColor

						if not fontColor then
							if fn42() then
								fontColor = fn37()
								if fontColor then
									return fontColor
								end
							end

							return lua.Scheme.AccentColor
						end
					else
						if fn42() then
							fontColor = fn37()
							if fontColor then
								return fontColor
							end
						end

						return lua.Scheme.AccentColor
					end

					return fontColor
				end

				updateColors = enterButton.UpdateColors

				enterButton.UpdateColors = function(arg2)
					updateColors(arg2)

					if arg2.Disabled then
						hovering = false
						dragging = false
					end

					arg2.Base.BackgroundColor3 = backgroundColor3()
					arg2.Base.TextColor3 = textColor3()
					local base = arg2.Base
					local textTransparency

					if arg2.Disabled then
						textTransparency = 0.8
					else
						textTransparency = 0
					end

					base.TextTransparency = textTransparency
					local stroke = arg2.Stroke
					local outlineColor

					if arg2.Disabled then
						outlineColor = lua.Scheme.OutlineColor or lua.Scheme.AccentColor
					else
						outlineColor = lua.Scheme.AccentColor
					end

					stroke.Color = outlineColor
					lua.Registry[arg2.Base].BackgroundColor3 = backgroundColor3
					lua.Registry[arg2.Base].TextColor3 = textColor3

					lua.Registry[arg2.Stroke].Color = function()
						if arg2.Disabled then
							local outlineColor2 = lua.Scheme.OutlineColor
							if outlineColor2 then
								return outlineColor2
							end
						end

						return lua.Scheme.AccentColor
					end

					if imageLabel then
						imageLabel.ImageColor3 = textColor3()
						local v24 = imageLabel
						local imageTransparency

						if arg2.Disabled then
							imageTransparency = 0.6
						else
							imageTransparency = 0
						end

						v24.ImageTransparency = imageTransparency
					end
				end

				enterButton.Base.AutoButtonColor = false
				enterButton:UpdateColors()

				lua:GiveSignal(enterButton.Base.MouseEnter:Connect(function()
					hovering = true
					enterButton:UpdateColors()
				end))

				lua:GiveSignal(enterButton.Base.MouseLeave:Connect(function()
					hovering = false
					enterButton:UpdateColors()
				end))

				lua:GiveSignal(enterButton.Base.InputBegan:Connect(function(input2)
					if input2.UserInputType ~= Enum.UserInputType.MouseButton1 and input2.UserInputType ~= Enum.UserInputType.Touch then
						return
					end
					dragging = true
					enterButton:UpdateColors()
				end))

				lua:GiveSignal(game:GetService("UserInputService").InputEnded:Connect(function(input2)
					if input2.UserInputType ~= Enum.UserInputType.MouseButton1 and input2.UserInputType ~= Enum.UserInputType.Touch then
						return
					end
					dragging = false
					enterButton:UpdateColors()
				end))

				addTooltip = lua.AddTooltip
				addTooltip(lua, "Enter", "Enter", enterButton.Base)
				v18 = assert(lua:GetCustomIcon("log-in"), "Lucide log-in icon unavailable")
				n6 = (n4 + 3359479154) % 4294967296 + 361326192

				imageLabel = fn36(427189588, "ImageLabel", {
					Name = "LoginIcon",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0, 14, 0.5, 0),
					Size = UDim2.new(0, 12, 0, 12),
					Image = v18.Url,
					ImageRectOffset = v18.ImageRectOffset,
					ImageRectSize = v18.ImageRectSize,
					ImageColor3 = textColor3,
					Parent = enterButton.Base,
				})

				tbl12 = { Parent = enterButton.Base }
				fn36(bit32.bxor(n6, 739644884), "UIPadding", tbl12)
				addButton = keyTab.AddButton

				tbl13 = {
					Text = "Get key",
					Func = function()
						lua:CopyLink(str6 .. "/get-key")
					end,
				}

				tbl14 = {
					Text = "Discord",
					Func = function()
						lua:CopyLink(tbl4.DISCORD)
					end,
				}

				addButton(keyTab, tbl13):AddButton(tbl14)
				input.Holder:FindFirstChildWhichIsA("TextBox")
				holder = input.Holder

				if n6 ~= 42350250 then
					holder:FindFirstChildWhichIsA("TextLabel").Visible = false
					error("devirt: corrupt/encrypted register index 14604 (at 98:1812)")
				end

				lucideChevronUnavailable = tbl14(nil, "Lucide chevron unavailable")
				fn43 = nil

				for s4_17_in, s5_10_in in ipairs(holder) do
					v19 = s4_17_in
					v20 = s5_10_in

					frame = fn36(-468323116, "Frame", {
						Name = "FAQ" .. v19,
						BackgroundColor3 = "MainColor",
						BackgroundTransparency = 0,
						Size = UDim2.new(1, 0, 0, 28),
						Parent = str3,
					})

					fn36(v17 + 400631349, "UICorner", { CornerRadius = UDim.new(0, 4), Parent = frame })
					fn36(1899016958, "UIStroke", { Color = "OutlineColor", Parent = frame })
					textButton = fn36(739644884, "TextButton", { Text = "", Size = UDim2.new(1, 0, 0, 28), Parent = frame })
					v21 = assert(lua:GetCustomIcon(v20.Icon), "Lucide FAQ icon unavailable: " .. v20.Icon)

					fn36(417552971, "ImageLabel", {
						Image = v21.Url,
						ImageRectOffset = v21.ImageRectOffset,
						ImageRectSize = v21.ImageRectSize,
						ImageColor3 = "AccentColor",
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 10, 0.5, 0),
						Size = UDim2.new(0, 14, 0, 14),
						Parent = textButton,
					})

					fn36(1899016958, "TextLabel", {
						Text = v20.Title,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Position = UDim2.new(0, 32, 0, 0),
						Size = UDim2.new(1, -60, 1, 0),
						Parent = textButton,
					})

					tbl15 = {
						Card = frame,
						Header = textButton,
						Chevron = fn36(739644884, "ImageLabel", {
							Image = lucideChevronUnavailable.Url,
							ImageRectOffset = lucideChevronUnavailable.ImageRectOffset,
							ImageRectSize = lucideChevronUnavailable.ImageRectSize,
							ImageColor3 = "FontColor",
							ImageTransparency = 0.35,
							AnchorPoint = Vector2.new(1, 0.5),
							Position = UDim2.new(1, -10, 0.5, 0),
							Size = UDim2.new(0, 12, 0, 12),
							Parent = textButton,
						}),
						Answer = fn36((v17 - 3894335947) % 4294967296, "TextLabel", {
							Text = v20.Answer,
							TextWrapped = true,
							TextTransparency = 0.15,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							Position = UDim2.new(0, 12, 0, 36),
							Size = UDim2.new(1, -24, 0, 18),
							Visible = v19 == 1,
							Parent = frame,
						}),
						Open = v19 == 1,
					}

					table.insert(sixsenseWindow, tbl15)

					lua:GiveSignal(textButton.MouseButton1Click:Connect(function()
						local open = not tbl15.Open

						for _, item in ipairs(sixsenseWindow) do
							item.Open = false
						end

						tbl15.Open = open
						fn43()
					end))
				end

				n7 = 997340440

				fn43 = function()
					local dpiScale = lua.DPIScale
					local n9 = 0

					for _, item in ipairs(sixsenseWindow) do
						item.Answer.Visible = item.Open
						local chevron = item.Chevron
						local rotation

						if item.Open then
							rotation = 90
						else
							rotation = 0
						end

						chevron.Rotation = rotation
						local n10 = 28

						if item.Open then
							local textBounds, v24 = lua:GetTextBounds(item.Answer.Text, item.Answer.FontFace, item.Answer.TextSize, math.max(1, str3.AbsoluteSize.X - 24 * dpiScale))
							item.Answer.Position = UDim2.fromOffset(12 * dpiScale, 36 * dpiScale)
							lua:UpdateDPI(item.Answer, { Position = UDim2.new(0, 12, 0, 36) })
							addTooltip(item.Answer, UDim2.new(1, -24, 0, v24 / dpiScale))
							n10 = 28 + (v24 / dpiScale + 18)
						end

						item.Card.Position = UDim2.fromOffset(0, n9 * dpiScale)
						lua:UpdateDPI(item.Card, { Position = UDim2.fromOffset(0, n9) })
						addTooltip(item.Card, UDim2.new(1, 0, 0, n10))
						n9 += n10 + 6
					end

					local guiObject = str3

					if bit32.bxor(n7, 173322255) ~= 71759255 then
						n7 = bit32.bxor(n7, 4059622183)
					end

					guiObject.CanvasSize = UDim2.fromOffset(0, n9 * dpiScale)
				end

				lua:GiveSignal(str3:GetPropertyChangedSignal("AbsoluteSize"):Connect(fn43))
				lua:GiveSignal(sixsenseWindow[1].Answer:GetPropertyChangedSignal("TextSize"):Connect(fn43))
				giveSignal = lua.GiveSignal
				signal = sixsenseWindow[1].Answer:GetPropertyChangedSignal("FontFace")
				giveSignal(lua, signal:Connect(fn43))
				fn43()

				tbl16 = {
					Name = "Free",
					Price = "$0",
					Period = "",
					Action = "Get key",
					URL = "https://sixsense.lol/get-key",
					Features = {
						"Daily/weekly keys via ads",
						"Free script access",
						"Community support",
						"No HWID reset",
					},
				}

				tbl17 = {
					Name = "Premium",
					Price = "$1.99",
					Period = "/ month",
					Popular = true,
					Action = "Buy now",
				}
				;("No HWID reset")(scriptToken, nil)
				tbl17.Features = {}

				tbl18 = {
					Name = "Premium",
					Price = "$8.49",
					Period = "/ 6 months",
					Action = "Buy now",
					URL = str6,
					Features = {
						"6 months key",
						"Selected game scripts",
						"Priority support",
						"Unlimited HWID resets",
						"Unlock all features",
						"Exclusive Discord role",
					},
				}

				if not (fn20 > 31) then
					error("devirt: symbolic next pc/mode: (r0 Add 1) / 98 (at 98:56)")
				end

				signal[1] = tbl16
				signal[2] = tbl17
				signal[3] = tbl18
				error("devirt: corrupt/encrypted register index 1411 (at 98:750)")
			end
		else
			object:log("ui", "loader connected")

			if getgenv then
				getgenv().Library = nil
			end

			lua = fn21("library.lua")

			if not lua then
				object:error("ui", "failed to load UI library from " .. str5)
				fn34()
				error("[sixsense] Failed to load Library. Check your internet or try a different executor.")
			end

			v16 = lua

			lua:OnUnload(function()
				if flag7 or flag8 then
					return
				end
				fn34()
			end)

			lua2 = fn21("addons/ThemeManager.lua")
			v17 = n5

			if lua2 then
				lua2:SetLibrary(lua)
				lua2:SetFolder("sixsense")
				lua2:LoadDefault(true)
			elseif tbl4.DEBUG then
				warn("[sixsense] ThemeManager unavailable")
			end

			sixsenseWindow = lua:CreateWindow({
				Title = "sixsense",
				Version = "feel the sense",
				Footer = "v" .. tbl4.VERSION .. " | " .. tbl4.DISCORD,
				Size = UDim2.new(0, 670, 0, 320),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Center = true,
				AutoShow = true,
				Resizable = false,
				Font = lua.Scheme.Font,
				ToggleKeybind = Enum.KeyCode.End,
				Icon = lua:GetLogo(),
			})

			str6 = "https://sixsense.lol"

			fn36 = function(arg2, className, list4)
				local instance2 = Instance.new(className)
				local guiObject = {}
				local guiObject2 = { DPIOffset = {} }

				if instance2:IsA("GuiObject") then
					instance2.BorderSizePixel = 0
					instance2.BackgroundTransparency = 1
				end

				if instance2:IsA("TextLabel") or instance2:IsA("TextButton") then
					instance2.FontFace = lua.Scheme.Font
					instance2.TextColor3 = lua.Scheme.FontColor
					instance2.TextSize = 12 * lua.DPIScale
					guiObject.FontFace = "Font"
					guiObject.TextColor3 = "FontColor"
					guiObject2.TextSize = 12
					error("devirt: symbolic value store into proto array: T81_159_16[1] (at 88:81)")
				end

				for k, value in pairs(list4) do
					if k ~= "Text" and type(value) == "string" and lua.Scheme[value] then
						guiObject[k] = value
						instance2[k] = lua.Scheme[value]
					elseif type(value) ~= "function" then
						if (k == "Size" or k == "Position") and typeof(value) == "UDim2" then
							guiObject2[k] = value
							instance2[k] = UDim2.new(value.X.Scale, value.X.Offset * lua.DPIScale, value.Y.Scale, value.Y.Offset * lua.DPIScale)
						elseif typeof(value) ~= "UDim" then
							if k ~= "TextSize" then
								instance2[k] = value
							else
								guiObject2[k] = value
								instance2[k] = value * lua.DPIScale
							end
						else
							guiObject2[k] = value
							instance2[k] = UDim.new(value.Scale, value.Offset * lua.DPIScale)
						end
					else
						guiObject[k] = value
						instance2[k] = value()
					end
				end

				lua:AddToRegistry(instance2, guiObject)
				lua.DPIRegistry[instance2] = guiObject2
				return instance2
			end

			fn37 = function()
				local function fn44(arg2)
					if arg2 <= 0.04045 then
						local n8 = arg2 / 12.92
						if n8 then
							return n8
						end
					end

					return ((arg2 + 0.055) / 1.055) ^ 2.4
				end

				local accentColor = lua.Scheme.AccentColor
				if not (0.2126 * fn44(accentColor.R) + 0.7152 * fn44(accentColor.G) + 0.0722 * fn44(accentColor.B) > 0.179) then
					return Color3.new(1, 1, 1)
				end
				return Color3.new(0, 0, 0)
			end

			keyTab = sixsenseWindow:AddKeyTab({ Name = "Key System", Icon = "key" })
			keyTab:AddLabel({ Text = "Authentication", Size = 14 })
			str7 = ""
			flag11 = false
			sixsenseValidationLease = nil
			enterButton = nil

			fn38 = function()
				local flag12 = false

				fn7(function(arg2)
					if rawget(arg2, "SIXSENSE_VALIDATION_LEASE") ~= nil then
						flag12 = true
						return
					end
				end)

				if flag12 then
					return false
				end
				sixsenseValidationLease = {}

				fn7(function(arg2)
					arg2.SIXSENSE_VALIDATION_LEASE = sixsenseValidationLease
				end)

				return true
			end

			fn39 = function(arg2)
				if sixsenseValidationLease ~= arg2 then
					return
				end

				fn7(function(arg3)
					if arg3.SIXSENSE_VALIDATION_LEASE ~= arg2 then
						return
					end
					arg3.SIXSENSE_VALIDATION_LEASE = nil
				end)

				sixsenseValidationLease = nil

				if enterButton and not lua.Unloaded then
					enterButton:SetDisabled(false)
				end
			end

			fn40 = function(arg2)
				local v22 = sixsenseValidationLease

				arg2.OnClose = function()
					fn39(v22)
				end

				return lua:Notify(arg2)
			end

			input = keyTab:AddInput("KeyInput", {
				Text = "",
				Default = "",
				Placeholder = "Key",
				MaxLength = 18,
				Finished = false,
				ClearTextOnFocus = false,
				Callback = function(arg2)
					str7 = fn25(arg2) or ""
				end,
			})

			fn41 = function(key4)
				if key4 then
					local v22 = lua:Notify({ Title = "Validating", Description = "checking your key...", Time = 10 })
					local v23 = fn29()
					local executor = fn31()
					local str8 = tbl4.API_URL .. "/validate"
					local tbl19 = { key = key4, hwid = fn15(v23), device_id = fn30() }
					local v24

					if not (#tbl10 > 0) then
						v24 = nil
					else
						v24 = tbl10 or nil
					end

					tbl19.hwid_spoof = v24
					tbl19.executor = executor
					tbl19.place_id = tbl9.PlaceId
					tbl19.game_name = tbl9.Name
					tbl19.player_name = localPlayer.Name
					tbl19.player_id = localPlayer.UserId
					local enc

					if tbl4.ENCODE_REQUEST then
						enc = 1
					else
						enc = nil
					end

					tbl19._enc = enc
					local post = v15(str8, "POST", tbl19)
					if flag9 then
						return
					end

					if lua.Unloaded then
						return
					end
					local statusCode, v25, ok, result, error_, v26, tbl20, e002, str9, v27, v28, v29, v30, name, v31, v32, str10, error_2, v33, tbl21, str11

					if v22 then
						if v22.Destroy then
							v22:Destroy()
						end

						if post then
							statusCode = post.StatusCode or post.status_code or post.Status or 0
							v25 = fn22(post)

							ok, result = pcall(function()
								return HttpService:JSONDecode(v25)
							end)

							if statusCode >= 400 then
								if ok and result and result.error then
									error_ = result.error
									v26 = fn9(result)

									tbl20 = {
										[tbl5.E201] = "key not found or invalid.",
										[tbl5.E202] = "key has expired. get a new key from discord.",
										[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
										[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
										[tbl5.E205] = "key has been banned by admin.",
										[tbl5.E206] = "this game is not supported by your key.",
										[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
										[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
										[tbl5.E209] = "this key has been deactivated.",
										[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
										[tbl5.E501] = "this game is currently under maintenance. please try again later.",
										[tbl5.E003] = "invalid request format.",
									}

									if error_ ~= "KEY_NOT_REDEEMED" then
										if v26 ~= tbl5.E205 then
											if v26 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
												if v26 ~= tbl5.E208 and error_ ~= "RESELLER_SUSPENDED" then
													if v26 ~= tbl5.E204 then
														fn40({
															Title = "Error " .. v26,
															Description = tbl20[v26] or "validation failed. check your key.",
															Time = 5,
														})

														if tbl4.DEBUG then
															warn("[sixsense] Server error: " .. error_ .. " (status: " .. statusCode .. ")")
															return
														end
														return
													end

													fn40({
														Title = "Error " .. tbl5.E204,
														Description = result.message or "this key is bound to another device.",
														Time = 10,
													})

													return
												end

												fn40({
													Title = "Error " .. tbl5.E208,
													Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
													Time = 15,
												})

												return
											end

											fn40({
												Title = "Error " .. tbl5.E207,
												Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
												Time = 10,
											})

											return
										end

										fn40(fn10(result))
										return
									end

									fn40({
										Title = "Error " .. tbl5.E203,
										Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
										Time = 15,
									})

									pcall(function()
										if setclipboard then
											setclipboard("https://" .. tbl4.DISCORD)
										end
									end)

									return
								end

								e002 = tbl5.E002

								if statusCode ~= 400 then
									if statusCode ~= 401 then
										if statusCode ~= 403 then
											if statusCode ~= 404 then
												if statusCode ~= 409 then
													if statusCode ~= 410 then
														if statusCode ~= 429 then
															str9 = "server error. try again later."

															if statusCode >= 500 and statusCode < 600 then
																e002 = tbl5.E002
																str9 = "server unavailable. try again later."
															end
														else
															e002 = tbl5.E004
															str9 = "rate limited. wait a moment and retry."
														end
													else
														e002 = tbl5.E202
														str9 = "key has expired. get a new key."
													end
												else
													e002 = tbl5.E204
													str9 = "hwid conflict. key used on another device."
												end
											else
												e002 = tbl5.E201
												str9 = "key not found in database."
											end
										else
											e002 = tbl5.E201
											str9 = "key rejected by server."
										end
									else
										e002 = tbl5.E201
										str9 = "key authentication failed."
									end
								else
									e002 = tbl5.E003
									str9 = "bad request. check your input."
								end

								fn40({ Title = "Error " .. e002, Description = str9, Time = 5 })
								if tbl4.DEBUG then
									warn("[sixsense] Server returned status: " .. statusCode)
									return
								end
								return
							end

							v27, v28 = v13(post, v25)

							if v27 then
								if ok and result then
									if result.success and not result.error then
										if result.success then
											v29, v30 = fn23(result)

											if v29 then
												name = tbl9.Name
												v31 = nil

												if result.game then
													v31 = nil

													if not result.game.script_url then
														if v31 then
															fn40({
																Title = "Success!",
																Description = "key validated for " .. name .. "! loading script...",
																Time = 3,
															})

															fn35(key4, v23, executor, result, v31)
															return
														end

														fn40({
															Title = "Error " .. tbl5.E301,
															Description = "script not available for this game.",
															Time = 5,
														})

														return
													end

													v32 = fn14(result.game.script_url)
													v31 = nil

													if v32 then
														v31 = nil

														if #v32 > 0 then
															v31 = fn20(v32, result.script_token)
														end
													end

													name = result.game.name or name
												end

												if v31 then
													fn40({
														Title = "Success!",
														Description = "key validated for " .. name .. "! loading script...",
														Time = 3,
													})

													fn35(key4, v23, executor, result, v31)
													return
												end

												fn40({
													Title = "Error " .. tbl5.E301,
													Description = "script not available for this game.",
													Time = 5,
												})

												return
											end

											if v30 ~= tbl5.E104 then
												if v30 ~= tbl5.E105 then
													str10 = "response structure invalid."

													if v30 == tbl5.E201 then
														str10 = "key validation failed."
													end
												else
													str10 = "missing security fields in response."
												end
											else
												str10 = "response expired or replayed. try again."
											end

											fn40({ Title = "Error " .. (v30 or tbl5.E105), Description = str10, Time = 5 })
											return
										end

										return
									end

									error_2 = result.error or "unknown"
									v33 = fn9(result)

									tbl21 = {
										[tbl5.E201] = "key not found or invalid.",
										[tbl5.E202] = "key has expired. get a new key from discord.",
										[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
										[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
										[tbl5.E205] = "key has been banned by admin.",
										[tbl5.E206] = "this game is not supported by your key.",
										[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
										[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
										[tbl5.E209] = "this key has been deactivated.",
										[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
										[tbl5.E501] = "this game is currently under maintenance. please try again later.",
										[tbl5.E003] = "invalid request format.",
									}

									if error_2 ~= "KEY_NOT_REDEEMED" then
										if v33 ~= tbl5.E205 then
											if v33 ~= tbl5.E207 and error_2 ~= "GAME_LOCKED" then
												if v33 == tbl5.E208 or error_2 == "RESELLER_SUSPENDED" then
													fn40({
														Title = "Error " .. tbl5.E208,
														Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
														Time = 15,
													})

													return
												end

												if v33 ~= tbl5.E204 then
													fn40({
														Title = "Error " .. v33,
														Description = tbl21[v33] or "validation failed. check your key.",
														Time = 5,
													})

													if tbl4.DEBUG then
														warn("[sixsense] Server error: " .. error_2)
														return
													end
													return
												end

												fn40({
													Title = "Error " .. tbl5.E204,
													Description = result.message or "this key is bound to another device.",
													Time = 10,
												})

												return
											end

											fn40({
												Title = "Error " .. tbl5.E207,
												Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
												Time = 10,
											})

											return
										end

										fn40(fn10(result))
										return
									end

									fn40({
										Title = "Error " .. tbl5.E203,
										Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
										Time = 15,
									})

									pcall(function()
										if setclipboard then
											setclipboard("https://" .. tbl4.DISCORD)
										end
									end)

									return
								end

								fn40({
									Title = "Error " .. tbl5.E003,
									Description = "invalid response format from server.",
									Time = 5,
								})

								return
							end

							if v28 == tbl5.E003 then
								str11 = "invalid response format from server"
							elseif v28 ~= tbl5.E101 then
								if v28 ~= tbl5.E102 then
									str11 = "security verification failed."

									if v28 == tbl5.E403 then
										str11 = "executor incompatible with security features."
									end
								else
									str11 = "response tampered. avoid public wifi."
								end
							else
								str11 = "response signature mismatch. use trusted network."
							end

							fn40({ Title = "Error " .. (v28 or tbl5.E101), Description = str11, Time = 7 })
							return
						end
					elseif post then
						statusCode = post.StatusCode or post.status_code or post.Status or 0
						v25 = fn22(post)

						ok, result = pcall(function()
							return HttpService:JSONDecode(v25)
						end)

						if statusCode >= 400 then
							if ok and result and result.error then
								error_ = result.error
								v26 = fn9(result)

								tbl20 = {
									[tbl5.E201] = "key not found or invalid.",
									[tbl5.E202] = "key has expired. get a new key from discord.",
									[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
									[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
									[tbl5.E205] = "key has been banned by admin.",
									[tbl5.E206] = "this game is not supported by your key.",
									[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
									[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
									[tbl5.E209] = "this key has been deactivated.",
									[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
									[tbl5.E501] = "this game is currently under maintenance. please try again later.",
									[tbl5.E003] = "invalid request format.",
								}

								if error_ ~= "KEY_NOT_REDEEMED" then
									if v26 ~= tbl5.E205 then
										if v26 ~= tbl5.E207 and error_ ~= "GAME_LOCKED" then
											if v26 ~= tbl5.E208 and error_ ~= "RESELLER_SUSPENDED" then
												if v26 ~= tbl5.E204 then
													fn40({
														Title = "Error " .. v26,
														Description = tbl20[v26] or "validation failed. check your key.",
														Time = 5,
													})

													if tbl4.DEBUG then
														warn("[sixsense] Server error: " .. error_ .. " (status: " .. statusCode .. ")")
														return
													end
													return
												end

												fn40({
													Title = "Error " .. tbl5.E204,
													Description = result.message or "this key is bound to another device.",
													Time = 10,
												})

												return
											end

											fn40({
												Title = "Error " .. tbl5.E208,
												Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
												Time = 15,
											})

											return
										end

										fn40({
											Title = "Error " .. tbl5.E207,
											Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
											Time = 10,
										})

										return
									end

									fn40(fn10(result))
									return
								end

								fn40({
									Title = "Error " .. tbl5.E203,
									Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
									Time = 15,
								})

								pcall(function()
									if setclipboard then
										setclipboard("https://" .. tbl4.DISCORD)
									end
								end)

								return
							end

							e002 = tbl5.E002

							if statusCode ~= 400 then
								if statusCode ~= 401 then
									if statusCode ~= 403 then
										if statusCode ~= 404 then
											if statusCode ~= 409 then
												if statusCode ~= 410 then
													if statusCode ~= 429 then
														str9 = "server error. try again later."

														if statusCode >= 500 and statusCode < 600 then
															e002 = tbl5.E002
															str9 = "server unavailable. try again later."
														end
													else
														e002 = tbl5.E004
														str9 = "rate limited. wait a moment and retry."
													end
												else
													e002 = tbl5.E202
													str9 = "key has expired. get a new key."
												end
											else
												e002 = tbl5.E204
												str9 = "hwid conflict. key used on another device."
											end
										else
											e002 = tbl5.E201
											str9 = "key not found in database."
										end
									else
										e002 = tbl5.E201
										str9 = "key rejected by server."
									end
								else
									e002 = tbl5.E201
									str9 = "key authentication failed."
								end
							else
								e002 = tbl5.E003
								str9 = "bad request. check your input."
							end

							fn40({ Title = "Error " .. e002, Description = str9, Time = 5 })
							if tbl4.DEBUG then
								warn("[sixsense] Server returned status: " .. statusCode)
								return
							end
							return
						end

						v27, v28 = v13(post, v25)

						if v27 then
							if ok and result then
								if result.success and not result.error then
									if result.success then
										v29, v30 = fn23(result)

										if v29 then
											name = tbl9.Name
											v31 = nil

											if result.game then
												v31 = nil

												if result.game.script_url then
													v32 = fn14(result.game.script_url)
													v31 = nil

													if v32 then
														v31 = nil

														if #v32 > 0 then
															v31 = fn20(v32, result.script_token)
														end
													end

													name = result.game.name or name

													if v31 then
														fn40({
															Title = "Success!",
															Description = "key validated for " .. name .. "! loading script...",
															Time = 3,
														})

														fn35(key4, v23, executor, result, v31)
														return
													end

													fn40({
														Title = "Error " .. tbl5.E301,
														Description = "script not available for this game.",
														Time = 5,
													})

													return
												end

												if v31 then
													fn40({
														Title = "Success!",
														Description = "key validated for " .. name .. "! loading script...",
														Time = 3,
													})

													fn35(key4, v23, executor, result, v31)
													return
												end

												fn40({
													Title = "Error " .. tbl5.E301,
													Description = "script not available for this game.",
													Time = 5,
												})

												return
											end

											if v31 then
												fn40({
													Title = "Success!",
													Description = "key validated for " .. name .. "! loading script...",
													Time = 3,
												})

												fn35(key4, v23, executor, result, v31)
												return
											end

											fn40({
												Title = "Error " .. tbl5.E301,
												Description = "script not available for this game.",
												Time = 5,
											})

											return
										end

										if v30 ~= tbl5.E104 then
											if v30 ~= tbl5.E105 then
												str10 = "response structure invalid."

												if v30 == tbl5.E201 then
													str10 = "key validation failed."
												end
											else
												str10 = "missing security fields in response."
											end
										else
											str10 = "response expired or replayed. try again."
										end

										fn40({ Title = "Error " .. (v30 or tbl5.E105), Description = str10, Time = 5 })
										return
									end

									return
								end

								error_2 = result.error or "unknown"
								v33 = fn9(result)

								tbl21 = {
									[tbl5.E201] = "key not found or invalid.",
									[tbl5.E202] = "key has expired. get a new key from discord.",
									[tbl5.E203] = "key not redeemed yet. use /redeem in discord.",
									[tbl5.E204] = "hwid mismatch. this key is bound to another device.",
									[tbl5.E205] = "key has been banned by admin.",
									[tbl5.E206] = "this game is not supported by your key.",
									[tbl5.E207] = "this key is locked to another game. each key can only be used in one game.",
									[tbl5.E208] = "your key's reseller has been suspended. contact the reseller or sixsense support.",
									[tbl5.E209] = "this key has been deactivated.",
									[tbl5.E210] = "your key is not eligible for this script. get the right key from discord.",
									[tbl5.E501] = "this game is currently under maintenance. please try again later.",
									[tbl5.E003] = "invalid request format.",
								}

								if error_2 ~= "KEY_NOT_REDEEMED" then
									if v33 ~= tbl5.E205 then
										if v33 ~= tbl5.E207 and error_2 ~= "GAME_LOCKED" then
											if v33 == tbl5.E208 or error_2 == "RESELLER_SUSPENDED" then
												fn40({
													Title = "Error " .. tbl5.E208,
													Description = "the reseller who sold this key has been suspended.\ncontact the reseller or sixsense support.",
													Time = 15,
												})

												return
											end

											if v33 ~= tbl5.E204 then
												fn40({
													Title = "Error " .. v33,
													Description = tbl21[v33] or "validation failed. check your key.",
													Time = 5,
												})

												if tbl4.DEBUG then
													warn("[sixsense] Server error: " .. error_2)
													return
												end
												return
											end

											fn40({
												Title = "Error " .. tbl5.E204,
												Description = result.message or "this key is bound to another device.",
												Time = 10,
											})

											return
										end

										fn40({
											Title = "Error " .. tbl5.E207,
											Description = (result.message or "this key is locked to another game.") .. "\n\neach key can only be used in one game.",
											Time = 10,
										})

										return
									end

									fn40(fn10(result))
									return
								end

								fn40({
									Title = "Error " .. tbl5.E203,
									Description = "key not activated yet!\n" .. "1. join: " .. tbl4.DISCORD .. "\n2. use: /redeem\n3. try again!",
									Time = 15,
								})

								pcall(function()
									if setclipboard then
										setclipboard("https://" .. tbl4.DISCORD)
									end
								end)

								return
							end

							fn40({
								Title = "Error " .. tbl5.E003,
								Description = "invalid response format from server.",
								Time = 5,
							})

							return
						end

						if v28 == tbl5.E003 then
							str11 = "invalid response format from server"
						elseif v28 ~= tbl5.E101 then
							if v28 ~= tbl5.E102 then
								str11 = "security verification failed."

								if v28 == tbl5.E403 then
									str11 = "executor incompatible with security features."
								end
							else
								str11 = "response tampered. avoid public wifi."
							end
						else
							str11 = "response signature mismatch. use trusted network."
						end

						fn40({ Title = "Error " .. (v28 or tbl5.E101), Description = str11, Time = 7 })
						return
					end

					fn40({
						Title = "Error " .. tbl5.E001,
						Description = "connection failed. check your internet connection.",
						Time = 5,
					})

					return
				end

				fn40({ Title = "Error", Description = "please enter a key!", Time = 3 })
			end

			enterButton = keyTab:AddButton({
				Text = "Enter",
				Func = function()
					if flag11 then
						return
					end

					if sixsenseValidationLease then
						return
					end

					if flag9 then
						return
					end

					if lua.Unloaded then
						return
					end

					if fn38() then
						flag11 = true
						enterButton:SetDisabled(true)
						local v22 = fn25(str7)
						local ok, result = pcall(fn41, v22)
						flag11 = false

						if ok or flag9 or lua.Unloaded then
							if lua.Unloaded then
								fn39(sixsenseValidationLease)
								return
							end
							return
						end

						warn("[sixsense] Validation failed: " .. tostring(result))
						fn40({ Title = "Error", Description = "validation failed. try again.", Time = 5 })
					end
				end,
				DoubleClick = false,
			})

			hovering = false
			dragging = false
			imageLabel = nil

			fn42 = function()
				local disabled = enterButton.Disabled
				local flag12 = not disabled

				if not disabled then
					flag12 = hovering
					if not hovering then
						return dragging
					end
				end

				return flag12
			end

			backgroundColor3 = function()
				local backgroundColor

				if enterButton.Disabled then
					backgroundColor = lua.Scheme.BackgroundColor

					if not backgroundColor then
						if fn42() then
							backgroundColor = lua.Scheme.AccentColor
							if backgroundColor then
								return backgroundColor
							end
						end

						return lua.Scheme.MainColor
					end
				else
					if fn42() then
						backgroundColor = lua.Scheme.AccentColor
						if backgroundColor then
							return backgroundColor
						end
					end

					return lua.Scheme.MainColor
				end

				return backgroundColor
			end

			textColor3 = function()
				local fontColor

				if enterButton.Disabled then
					fontColor = lua.Scheme.FontColor

					if not fontColor then
						if fn42() then
							fontColor = fn37()
							if fontColor then
								return fontColor
							end
						end

						return lua.Scheme.AccentColor
					end
				else
					if fn42() then
						fontColor = fn37()
						if fontColor then
							return fontColor
						end
					end

					return lua.Scheme.AccentColor
				end

				return fontColor
			end

			updateColors = enterButton.UpdateColors

			enterButton.UpdateColors = function(arg2)
				updateColors(arg2)

				if arg2.Disabled then
					hovering = false
					dragging = false
				end

				arg2.Base.BackgroundColor3 = backgroundColor3()
				arg2.Base.TextColor3 = textColor3()
				local base = arg2.Base
				local textTransparency

				if arg2.Disabled then
					textTransparency = 0.8
				else
					textTransparency = 0
				end

				base.TextTransparency = textTransparency
				local stroke = arg2.Stroke
				local outlineColor

				if arg2.Disabled then
					outlineColor = lua.Scheme.OutlineColor or lua.Scheme.AccentColor
				else
					outlineColor = lua.Scheme.AccentColor
				end

				stroke.Color = outlineColor
				lua.Registry[arg2.Base].BackgroundColor3 = backgroundColor3
				lua.Registry[arg2.Base].TextColor3 = textColor3

				lua.Registry[arg2.Stroke].Color = function()
					if arg2.Disabled then
						local outlineColor2 = lua.Scheme.OutlineColor
						if outlineColor2 then
							return outlineColor2
						end
					end

					return lua.Scheme.AccentColor
				end

				if imageLabel then
					imageLabel.ImageColor3 = textColor3()
					local v22 = imageLabel
					local imageTransparency

					if arg2.Disabled then
						imageTransparency = 0.6
					else
						imageTransparency = 0
					end

					v22.ImageTransparency = imageTransparency
				end
			end

			enterButton.Base.AutoButtonColor = false
			enterButton:UpdateColors()

			lua:GiveSignal(enterButton.Base.MouseEnter:Connect(function()
				hovering = true
				enterButton:UpdateColors()
			end))

			lua:GiveSignal(enterButton.Base.MouseLeave:Connect(function()
				hovering = false
				enterButton:UpdateColors()
			end))

			lua:GiveSignal(enterButton.Base.InputBegan:Connect(function(input2)
				if input2.UserInputType ~= Enum.UserInputType.MouseButton1 and input2.UserInputType ~= Enum.UserInputType.Touch then
					return
				end
				dragging = true
				enterButton:UpdateColors()
			end))

			lua:GiveSignal(game:GetService("UserInputService").InputEnded:Connect(function(input2)
				if input2.UserInputType ~= Enum.UserInputType.MouseButton1 and input2.UserInputType ~= Enum.UserInputType.Touch then
					return
				end
				dragging = false
				enterButton:UpdateColors()
			end))

			addTooltip = lua.AddTooltip
			addTooltip(lua, "Enter", "Enter", enterButton.Base)
			v18 = assert(lua:GetCustomIcon("log-in"), "Lucide log-in icon unavailable")
			n6 = (n4 + 3359479154) % 4294967296 + 361326192

			imageLabel = fn36(427189588, "ImageLabel", {
				Name = "LoginIcon",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 14, 0.5, 0),
				Size = UDim2.new(0, 12, 0, 12),
				Image = v18.Url,
				ImageRectOffset = v18.ImageRectOffset,
				ImageRectSize = v18.ImageRectSize,
				ImageColor3 = textColor3,
				Parent = enterButton.Base,
			})

			tbl12 = { Parent = enterButton.Base }
			fn36(bit32.bxor(n6, 739644884), "UIPadding", tbl12)
			addButton = keyTab.AddButton

			tbl13 = {
				Text = "Get key",
				Func = function()
					lua:CopyLink(str6 .. "/get-key")
				end,
			}

			tbl14 = {
				Text = "Discord",
				Func = function()
					lua:CopyLink(tbl4.DISCORD)
				end,
			}

			addButton(keyTab, tbl13):AddButton(tbl14)
			input.Holder:FindFirstChildWhichIsA("TextBox")
			holder = input.Holder

			if n6 ~= 42350250 then
				holder:FindFirstChildWhichIsA("TextLabel").Visible = false
				error("devirt: corrupt/encrypted register index 14604 (at 98:1812)")
			end

			lucideChevronUnavailable = tbl14(nil, "Lucide chevron unavailable")
			fn43 = nil

			for s4_17_in, s5_10_in in ipairs(holder) do
				v19 = s4_17_in
				v20 = s5_10_in

				frame = fn36(-468323116, "Frame", {
					Name = "FAQ" .. v19,
					BackgroundColor3 = "MainColor",
					BackgroundTransparency = 0,
					Size = UDim2.new(1, 0, 0, 28),
					Parent = str3,
				})

				fn36(v17 + 400631349, "UICorner", { CornerRadius = UDim.new(0, 4), Parent = frame })
				fn36(1899016958, "UIStroke", { Color = "OutlineColor", Parent = frame })
				textButton = fn36(739644884, "TextButton", { Text = "", Size = UDim2.new(1, 0, 0, 28), Parent = frame })
				v21 = assert(lua:GetCustomIcon(v20.Icon), "Lucide FAQ icon unavailable: " .. v20.Icon)

				fn36(417552971, "ImageLabel", {
					Image = v21.Url,
					ImageRectOffset = v21.ImageRectOffset,
					ImageRectSize = v21.ImageRectSize,
					ImageColor3 = "AccentColor",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 10, 0.5, 0),
					Size = UDim2.new(0, 14, 0, 14),
					Parent = textButton,
				})

				fn36(1899016958, "TextLabel", {
					Text = v20.Title,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.new(0, 32, 0, 0),
					Size = UDim2.new(1, -60, 1, 0),
					Parent = textButton,
				})

				tbl15 = {
					Card = frame,
					Header = textButton,
					Chevron = fn36(739644884, "ImageLabel", {
						Image = lucideChevronUnavailable.Url,
						ImageRectOffset = lucideChevronUnavailable.ImageRectOffset,
						ImageRectSize = lucideChevronUnavailable.ImageRectSize,
						ImageColor3 = "FontColor",
						ImageTransparency = 0.35,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -10, 0.5, 0),
						Size = UDim2.new(0, 12, 0, 12),
						Parent = textButton,
					}),
					Answer = fn36((v17 - 3894335947) % 4294967296, "TextLabel", {
						Text = v20.Answer,
						TextWrapped = true,
						TextTransparency = 0.15,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						Position = UDim2.new(0, 12, 0, 36),
						Size = UDim2.new(1, -24, 0, 18),
						Visible = v19 == 1,
						Parent = frame,
					}),
					Open = v19 == 1,
				}

				table.insert(sixsenseWindow, tbl15)

				lua:GiveSignal(textButton.MouseButton1Click:Connect(function()
					local open = not tbl15.Open

					for _, item in ipairs(sixsenseWindow) do
						item.Open = false
					end

					tbl15.Open = open
					fn43()
				end))
			end

			n7 = 997340440

			fn43 = function()
				local dpiScale = lua.DPIScale
				local n8 = 0

				for _, item in ipairs(sixsenseWindow) do
					item.Answer.Visible = item.Open
					local chevron = item.Chevron
					local rotation

					if item.Open then
						rotation = 90
					else
						rotation = 0
					end

					chevron.Rotation = rotation
					local n9 = 28

					if item.Open then
						local textBounds, v22 = lua:GetTextBounds(item.Answer.Text, item.Answer.FontFace, item.Answer.TextSize, math.max(1, str3.AbsoluteSize.X - 24 * dpiScale))
						item.Answer.Position = UDim2.fromOffset(12 * dpiScale, 36 * dpiScale)
						lua:UpdateDPI(item.Answer, { Position = UDim2.new(0, 12, 0, 36) })
						addTooltip(item.Answer, UDim2.new(1, -24, 0, v22 / dpiScale))
						n9 = 28 + (v22 / dpiScale + 18)
					end

					item.Card.Position = UDim2.fromOffset(0, n8 * dpiScale)
					lua:UpdateDPI(item.Card, { Position = UDim2.fromOffset(0, n8) })
					addTooltip(item.Card, UDim2.new(1, 0, 0, n9))
					n8 += n9 + 6
				end

				local guiObject = str3

				if bit32.bxor(n7, 173322255) ~= 71759255 then
					n7 = bit32.bxor(n7, 4059622183)
				end

				guiObject.CanvasSize = UDim2.fromOffset(0, n8 * dpiScale)
			end

			lua:GiveSignal(str3:GetPropertyChangedSignal("AbsoluteSize"):Connect(fn43))
			lua:GiveSignal(sixsenseWindow[1].Answer:GetPropertyChangedSignal("TextSize"):Connect(fn43))
			giveSignal = lua.GiveSignal
			signal = sixsenseWindow[1].Answer:GetPropertyChangedSignal("FontFace")
			giveSignal(lua, signal:Connect(fn43))
			fn43()

			tbl16 = {
				Name = "Free",
				Price = "$0",
				Period = "",
				Action = "Get key",
				URL = "https://sixsense.lol/get-key",
				Features = {
					"Daily/weekly keys via ads",
					"Free script access",
					"Community support",
					"No HWID reset",
				},
			}

			tbl17 = {
				Name = "Premium",
				Price = "$1.99",
				Period = "/ month",
				Popular = true,
				Action = "Buy now",
			}
			;("No HWID reset")(scriptToken, nil)
			tbl17.Features = {}

			tbl18 = {
				Name = "Premium",
				Price = "$8.49",
				Period = "/ 6 months",
				Action = "Buy now",
				URL = str6,
				Features = {
					"6 months key",
					"Selected game scripts",
					"Priority support",
					"Unlimited HWID resets",
					"Unlock all features",
					"Exclusive Discord role",
				},
			}

			if not (fn20 > 31) then
				error("devirt: symbolic next pc/mode: (r0 Add 1) / 98 (at 98:56)")
			end

			signal[1] = tbl16
			signal[2] = tbl17
			signal[3] = tbl18
			error("devirt: corrupt/encrypted register index 1411 (at 98:750)")
		end
	end

	object:done("key validated, script loaded successfully")
end

deepCopy(tbl)
