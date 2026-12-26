-- Deobfuscated by anonymous :v | discord.gg/aisense

local ENV = (getfenv and getfenv(1)) or _ENV or _G
local functions = {}
local unpackValues = table.unpack or unpack
local function pack(...)
    return { [0] = select('#', ...), ... }
end
local function pickResult(tail, first, position)
    if tail and position <= tail[0] then
        return tail[position]
    end
    if position == 1 then
        return first
    end
end
local function expand(prefix, tail, first)
    local count = prefix[0]
    if tail then
        for i = 1, tail[0] do
            prefix[count + i] = tail[i]
        end
        count += tail[0]
    else
        count += 1
        prefix[count] = first
    end
    return unpackValues(prefix, 1, count)
end
local function bind(fn, up)
    return function(...)
        return fn(up, ...)
    end
end
local function iterate(value, state, control)
    if type(value) == 'table' and state == nil and control == nil then
        return next, value
    end
    return value, state, control
end
functions.isLuaClosure = function(up, r)
    local s = function()
        return true
    end
    if (ENV['type'](ENV['debug']) == 'table') and (ENV['type'](ENV['debug']['info']) == 'function') then
        local y, h, e, k = ENV['pcall'](function()
            return ENV['debug']['info'](s, 's'),
                ENV['debug']['info'](ENV['pcall'], 's'),
                ENV['debug']['info'](r, 's')
        end)
        if
            (
                (
                    ((((y and (ENV['type'](h) == 'string')) and (h ~= '')) and (h ~= '[C]')) and (e == '[C]'))
                    and (ENV['type'](k) == 'string')
                ) and (k ~= '')
            ) and (k ~= '[C]')
        then
            return true
        end
    end
    if (ENV['type'](ENV['debug']) == 'table') and (ENV['type'](ENV['debug']['getinfo']) == 'function') then
        local W, R, j, Z = ENV['pcall'](function()
            return ENV['debug']['getinfo'](s, 'S'),
                ENV['debug']['getinfo'](ENV['pcall'], 'S'),
                ENV['debug']['getinfo'](r, 'S')
        end)
        if
            (
                (
                    (
                        ((W and (ENV['type'](R) == 'table')) and (R['what'] == 'Lua'))
                        and (ENV['type'](j) == 'table')
                    ) and (j['what'] == 'C')
                ) and (ENV['type'](Z) == 'table')
            ) and (Z['what'] == 'Lua')
        then
            return true
        end
    end
    for v, A in iterate(ENV['ipairs']({ 'iscfunction', 'islclosure' })) do
        local B = (up[0x1][2][A] or ENV['_G'][A])
        if ENV['type'](B) == 'function' then
            local N, V, O, n = ENV['pcall'](function()
                return B(s), B(ENV['pcall']), B(r)
            end)
            if
                (
                    (
                        ((N and (ENV['type'](V) == 'boolean')) and (ENV['type'](O) == 'boolean'))
                        and (ENV['type'](n) == 'boolean')
                    ) and (V ~= O)
                ) and (n == V)
            then
                return true
            end
        end
    end
    return false
end

functions.loader = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24, v25, v26
    local v27, v29, v30, v31, v33, v34, v35, v36, v37, v38, v40, v41, v42, v43, v44, v45, v46, v47, v51, v52, v53, v54, v55, v56
    local v57, v58, v59, v60, v61, v62, v63, v65, v67, v68, v69, v70, v71, v72, v73, v74, v75, v76, v77, v78, v79, v80, v81, v82
    local cell11 = {}
    local cell12 = {}
    local cell28 = {}
    local cell32 = {}
    local cell39 = {}
    local cell48 = {}
    local cell49 = {}
    local cell50 = {}
    local cell64 = {}
    local cell66 = {}
    local m41, m56, m72
    local callResults
    local varargs = pack(select(1, ...))
    v56 = ENV['_bsdata0']
    m56 = nil
    v2 = pickResult(m56, v56, 1)
    v26 = ENV['type']
    v57 = v2
    v80 = (v26(v57))
    v7 = 'table'
    v56 = (v80 ~= v7)
    m56 = nil
    if not v56 then
        v4 = v2
        v68 = 5
        v41 = v4[v68]
        m41 = nil
        v47 = 2
        v56 = (v41 ~= v47)
        m56 = nil
    end
    if not v56 then
        v17 = ENV['type']
        v10 = v2
        v33 = 2
        v61 = v10[v33]
        v15 = (v17(v61))
        v53 = 'string'
        v56 = (v15 ~= v53)
        m56 = nil
    end
    if not v56 then
        v9 = ENV['type']
        v46 = v2
        v1 = 3
        v20 = v46[v1]
        v19 = (v9(v20))
        v18 = 'number'
        v56 = (v19 ~= v18)
        m56 = nil
    end
    if not v56 then
        v56 = {}
        m56 = nil
        v6 = pickResult(m56, v56, 1)
        v57 = 1
        v4 = v2
        v68 = 2
        v41 = v4[v68]
        m41 = nil
        v7 = #v41
        v47 = 1
        v56 = v57
        m56 = nil
        v80 = v7
        v26 = v47
        v36 = v56
        if not ((v26 >= 0 and v56 > v80) or (v26 < 0 and v56 < v80)) then
            while true do
                v15 = v6
                v17 = v36
                v33 = ENV['string']
                v53 = 'char'
                v10 = v33[v53]
                v18 = ENV['string']
                v72 = 'byte'
                m72 = nil
                v1 = v18[v72]
                v55 = v2
                v44 = 2
                v23 = v55[v44]
                v70 = v36
                v46 = (v1(v23, v70))
                v75 = v2
                v3 = 3
                v58 = v75[v3]
                v20 = (v46 - v58)
                v59 = v36
                v9 = (v20 - v59)
                v62 = 256
                v19 = (v9 % v62)
                v61 = (v10(v19))
                v15[v17] = v61
                v56 = v56 + v26
                m56 = nil
                v36 = v56
                if not ((v26 >= 0 and v56 <= v80) or (v26 < 0 and v56 >= v80)) then
                    break
                end
            end
        end
        v26 = ENV['table']
        v57 = 'concat'
        v80 = v26[v57]
        v7 = v6
        v56 = (v80(v7))
        m56 = nil
        cell11 = {}
        cell11[2] = pickResult(m56, v56, 1)
        v56 = ENV['getgenv']
        m56 = nil
        if not not v56 then
            v80 = ENV['getgenv']
            v56 = (v80())
            m56 = nil
        end
        if not v56 then
            v56 = ENV['_G']
            m56 = nil
        end
        cell39 = {}
        cell39[2] = pickResult(m56, v56, 1)
        v56 = {}
        m56 = nil
        v80 = {}
        cell28 = {}
        cell28[2] = v56
        cell49 = {}
        cell49[2] = v80
        v56 = ENV['loadstring']
        m56 = nil
        cell64 = {}
        cell64[2] = pickResult(m56, v56, 1)
        v51 = nil
        v51 = bind(functions.identity, {})
        v56 = bind(functions.isLuaClosure, { cell39 })
        m56 = nil
        v45 = pickResult(m56, v56, 1)
        v74 = nil
        v74 = bind(functions.readEnvironmentFlag, { cell39 })
        v80 = ENV['ipairs']
        v26 = {}
        v57 = 1
        v7 = '_DUMP_ACTIVE'
        v26[v57] = v7
        v41 = 2
        m41 = nil
        v4 = '_DUMPER'
        v26[v41] = v4
        v68 = 3
        v47 = '_DUMP_LOGS'
        v26[v68] = v47
        v15 = 4
        v17 = 'SCRIPT_DUMPER'
        v26[v15] = v17
        v61 = 5
        v10 = '_SIXSENSE_DUMP'
        v26[v61] = v10
        v33 = 6
        v53 = '_DUMPER_RUNNING'
        v26[v33] = v53
        v19 = 7
        v9 = 'DUMPER_ENABLED'
        v26[v19] = v9
        v20 = 8
        v46 = '__saveinstance_loaded'
        if m46 then
            for index = 1, m46[0] do
                v26[8 + index - 1] = m46[index]
            end
        else
            v26[v20] = v46
        end
        callResults = pack(v80(v26))
        v56 = callResults[1]
        m56 = nil
        m56 = callResults
        callResults = pack(expand({ [0] = 0 }, m56, v56))
        if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
            callResults = { next, callResults[1] }
        end
        v1 = callResults[1]
        v18 = callResults[2]
        v72 = callResults[3]
        m72 = nil
        callResults = pack(v1(v18, v72))
        if callResults[1] ~= nil then
            v72 = callResults[1]
            m72 = nil
            v13 = callResults[1]
            v22 = callResults[2]
        end
        if callResults[1] ~= nil then
            while true do
                v55 = v74
                v44 = v22
                v23 = (v55(v44))
                if not not v23 then
                    v70 = cell28[2]
                    v3 = cell28[2]
                    v75 = #v3
                    v59 = 1
                    v58 = (v75 + v59)
                    v62 = v22
                    v70[v58] = v62
                end
                callResults = pack(v1(v18, v72))
                if callResults[1] ~= nil then
                    v72 = callResults[1]
                    m72 = nil
                    v13 = callResults[1]
                    v22 = callResults[2]
                end
                if callResults[1] ~= nil then
                    continue
                end
                break
            end
        end
        v56 = 0
        m56 = nil
        v30 = pickResult(m56, v56, 1)
        v80 = ENV['ipairs']
        v26 = {}
        v57 = 1
        v7 = 'viewCat'
        v26[v57] = v7
        v41 = 2
        m41 = nil
        v4 = 'viewSource'
        v26[v41] = v4
        v68 = 3
        v47 = 'viewHttp'
        v26[v68] = v47
        v15 = 4
        v17 = 'viewBlocked'
        v26[v15] = v17
        v61 = 5
        v10 = 'viewSpoofed'
        v26[v61] = v10
        v33 = 6
        v53 = 'saveAll'
        if m53 then
            for index = 1, m53[0] do
                v26[6 + index - 1] = m53[index]
            end
        else
            v26[v33] = v53
        end
        callResults = pack(v80(v26))
        v56 = callResults[1]
        m56 = nil
        m56 = callResults
        callResults = pack(expand({ [0] = 0 }, m56, v56))
        if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
            callResults = { next, callResults[1] }
        end
        v19 = callResults[1]
        v9 = callResults[2]
        v20 = callResults[3]
        callResults = pack(v19(v9, v20))
        if callResults[1] ~= nil then
            v20 = callResults[1]
            v16 = callResults[1]
            v63 = callResults[2]
        end
        if callResults[1] ~= nil then
            while true do
                v18 = ENV['type']
                v23 = ENV['rawget']
                v55 = cell39[2]
                v44 = v63
                callResults = pack(v23(v55, v44))
                v72 = callResults[1]
                m72 = nil
                m72 = callResults
                v1 = (v18(expand({ [0] = 0 }, m72, v72)))
                v70 = 'function'
                v46 = (v1 == v70)
                if not not v46 then
                    v75 = v30
                    v3 = 1
                    v58 = (v75 + v3)
                    v30 = v58
                    v58 = cell28[2]
                    v59 = cell28[2]
                    v3 = #v59
                    v62 = 1
                    v75 = (v3 + v62)
                    v78 = v63
                    v58[v75] = v78
                end
                callResults = pack(v19(v9, v20))
                if callResults[1] ~= nil then
                    v20 = callResults[1]
                    v16 = callResults[1]
                    v63 = callResults[2]
                end
                if callResults[1] ~= nil then
                    continue
                end
                break
            end
        end
        v80 = cell28[2]
        v56 = #v80
        m56 = nil
        v38 = pickResult(m56, v56, 1)
        v56 = false
        m56 = nil
        cell48 = {}
        cell48[2] = pickResult(m56, v56, 1)
        v80 = ENV['ipairs']
        v26 = {}
        v57 = 1
        v7 = 'HttpSpy'
        v26[v57] = v7
        v41 = 2
        m41 = nil
        v4 = 'httpSpy'
        v26[v41] = v4
        v68 = 3
        v47 = 'HTTPSPY'
        v26[v68] = v47
        v15 = 4
        v17 = 'SimpleSpy'
        v26[v15] = v17
        v61 = 5
        v10 = 'SIMPLESPY'
        v26[v61] = v10
        v33 = 6
        v53 = 'RemoteSpy'
        v26[v33] = v53
        v19 = 7
        v9 = 'REMOTESPY'
        v26[v19] = v9
        v20 = 8
        v46 = 'HttpLogger'
        v26[v20] = v46
        v1 = 9
        v18 = 'httplogger'
        v26[v1] = v18
        v72 = 10
        m72 = nil
        v23 = 'NetworkLogger'
        v26[v72] = v23
        v55 = 11
        v44 = '_httpspy'
        v26[v55] = v44
        v70 = 12
        v58 = '_simplespy'
        v26[v70] = v58
        v75 = 13
        v3 = '_SPY_ACTIVE'
        if m3 then
            for index = 1, m3[0] do
                v26[13 + index - 1] = m3[index]
            end
        else
            v26[v75] = v3
        end
        callResults = pack(v80(v26))
        v56 = callResults[1]
        m56 = nil
        m56 = callResults
        callResults = pack(expand({ [0] = 0 }, m56, v56))
        if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
            callResults = { next, callResults[1] }
        end
        v59 = callResults[1]
        v62 = callResults[2]
        v78 = callResults[3]
        callResults = pack(v59(v62, v78))
        if callResults[1] ~= nil then
            v78 = callResults[1]
            v69 = callResults[1]
            v79 = callResults[2]
        end
        if callResults[1] ~= nil then
            while true do
                v34 = v74
                v73 = v79
                v81 = (v34(v73))
                if not not v81 then
                    v54 = true
                    cell48[2] = v54
                    v54 = cell28[2]
                    v27 = cell28[2]
                    v31 = #v27
                    v43 = 1
                    v14 = (v31 + v43)
                    v8 = 'spy:'
                    v25 = v79
                    v52 = (v8 .. v25)
                    v54[v14] = v52
                end
                callResults = pack(v59(v62, v78))
                if callResults[1] ~= nil then
                    v78 = callResults[1]
                    v69 = callResults[1]
                    v79 = callResults[2]
                end
                if callResults[1] ~= nil then
                    continue
                end
                break
            end
        end
        v56 = 0
        m56 = nil
        v80 = {}
        cell50 = {}
        cell50[2] = v56
        cell32 = {}
        cell32[2] = v80
        v80 = ENV['ipairs']
        v26 = {}
        v57 = 1
        v7 = 'Cobalt'
        v26[v57] = v7
        v41 = 2
        m41 = nil
        v4 = 'CobaltInitialized'
        v26[v41] = v4
        v68 = 3
        v47 = 'CobaltAutoExecuted'
        v26[v68] = v47
        v15 = 4
        v17 = 'CobaltAPI'
        v26[v15] = v17
        v61 = 5
        v10 = 'CobaltPlugins'
        if m10 then
            for index = 1, m10[0] do
                v26[5 + index - 1] = m10[index]
            end
        else
            v26[v61] = v10
        end
        callResults = pack(v80(v26))
        v56 = callResults[1]
        m56 = nil
        m56 = callResults
        callResults = pack(expand({ [0] = 0 }, m56, v56))
        if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
            callResults = { next, callResults[1] }
        end
        v33 = callResults[1]
        v53 = callResults[2]
        v19 = callResults[3]
        callResults = pack(v33(v53, v19))
        if callResults[1] ~= nil then
            v19 = callResults[1]
            v60 = callResults[1]
            v35 = callResults[2]
        end
        if callResults[1] ~= nil then
            while true do
                v20 = v74
                v46 = v35
                v9 = (v20(v46))
                if not not v9 then
                    v18 = cell50[2]
                    v72 = 1
                    m72 = nil
                    v1 = (v18 + v72)
                    cell50[2] = v1
                    v1 = cell32[2]
                    v18 = v35
                    v72 = true
                    m72 = nil
                    v1[v18] = pickResult(m72, v72, 1)
                    v1 = cell28[2]
                    v23 = cell28[2]
                    v72 = #v23
                    m72 = nil
                    v55 = 1
                    v18 = (v72 + v55)
                    v70 = 'genv_spy:'
                    v58 = v35
                    v44 = (v70 .. v58)
                    v1[v18] = v44
                end
                callResults = pack(v33(v53, v19))
                if callResults[1] ~= nil then
                    v19 = callResults[1]
                    v60 = callResults[1]
                    v35 = callResults[2]
                end
                if callResults[1] ~= nil then
                    continue
                end
                break
            end
        end
        v26 = ENV['game']
        v7 = 'GetService'
        v57 = v26[v7]
        v41 = 'Players'
        m41 = nil
        v80 = (v57(v26, expand({ [0] = 0 }, m41, v41)))
        v4 = 'LocalPlayer'
        v56 = v80[v4]
        m56 = nil
        cell12 = {}
        cell12[2] = pickResult(m56, v56, 1)
        v80 = ENV['pcall']
        v26 = bind(functions.scanSpyInterfaces, { cell12, cell32, cell50, cell28, cell48 })
        v80(v26)
        v56 = nil
        m56 = nil
        v80 = v30
        v26 = 3
        v56 = (v80 >= v26)
        m56 = nil
        if not v56 then
            v7 = cell50[2]
            v41 = 0
            m41 = nil
            v57 = (v7 > v41)
            if not v57 then
                v68 = v38
                v47 = 0
                v4 = (v68 > v47)
                if not v4 then
                    v15 = cell48[2]
                    if not not v15 then
                        v17 = cell49[2]
                        v61 = 1
                        v10 = 'elf5_preflight_spy'
                        v17[v61] = v10
                    end
                else
                    v15 = cell49[2]
                    v17 = 1
                    v61 = 'elf5_preflight_dump_flag'
                    v15[v17] = v61
                end
            else
                v4 = cell49[2]
                v68 = 1
                v47 = 'elf5_preflight_cobalt'
                v4[v68] = v47
            end
        else
            v57 = cell49[2]
            v7 = 1
            v41 = 'elf5_preflight_attack15'
            m41 = nil
            v57[v7] = pickResult(m41, v41, 1)
        end
        v40 = nil
        v40 = bind(functions.collectFailure, { cell49, cell28 })
        v56 = 'unknown'
        m56 = nil
        cell66 = {}
        cell66[2] = pickResult(m56, v56, 1)
        v80 = ENV['pcall']
        v26 = bind(functions.readExecutorPreflight, { cell66 })
        v80(v26)
        v56 = nil
        m56 = nil
        v56 = false
        m56 = nil
        v82 = pickResult(m56, v56, 1)
        v26 = ENV['type']
        v57 = cell66[2]
        v80 = (v26(v57))
        v7 = 'string'
        v56 = (v80 == v7)
        m56 = nil
        if not not v56 then
            v68 = cell66[2]
            v15 = 'lower'
            v47 = v68[v15]
            v4 = (v47(v68))
            v61 = 'match'
            v17 = v4[v61]
            v10 = '^%s*(.-)%s*$'
            v41 = (v17(v4, v10))
            m41 = nil
            v65 = pickResult(m41, v41, 1)
            v4 = ENV['ipairs']
            v68 = {}
            v47 = 1
            v15 = 'xeno'
            v68[v47] = v15
            v17 = 2
            v61 = 'solara'
            v68[v17] = v61
            v10 = 3
            v33 = 'wrd'
            if m33 then
                for index = 1, m33[0] do
                    v68[3 + index - 1] = m33[index]
                end
            else
                v68[v10] = v33
            end
            callResults = pack(v4(v68))
            v41 = callResults[1]
            m41 = nil
            m41 = callResults
            callResults = pack(expand({ [0] = 0 }, m41, v41))
            if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
                callResults = { next, callResults[1] }
            end
            v53 = callResults[1]
            v19 = callResults[2]
            v9 = callResults[3]
            callResults = pack(v53(v19, v9))
            if callResults[1] ~= nil then
                v9 = callResults[1]
                v42 = callResults[1]
                v21 = callResults[2]
            end
            if callResults[1] ~= nil then
                while true do
                    v1 = ENV['tostring']
                    v18 = ENV['tostring']
                    v46 = (v1(v18))
                    v20 = #v46
                    v71 = v20
                    v18 = v71
                    v23 = v71
                    v55 = 1
                    v72 = (v23 + v55)
                    m72 = nil
                    v1 = (v18 * v72)
                    v44 = 2
                    v46 = (v1 % v44)
                    v70 = 1
                    v20 = (v46 == v70)
                    if not not v20 then
                        v3 = v71
                        v59 = 4
                        v75 = (v3 * v59)
                        v62 = 44
                        v58 = (v75 - v62)
                        v37 = v58
                    end
                    v46 = v65
                    v1 = v21
                    v20 = (v46 == v1)
                    if not v20 then
                        callResults = pack(v53(v19, v9))
                        if callResults[1] ~= nil then
                            v9 = callResults[1]
                            v42 = callResults[1]
                            v21 = callResults[2]
                        end
                        if callResults[1] ~= nil then
                            continue
                        end
                    else
                        v18 = true
                        v82 = v18
                        break
                    end
                    break
                end
            end
        end
        v80 = v45
        v26 = cell64[2]
        v56 = (v80(v26))
        m56 = nil
        v24 = pickResult(m56, v56, 1)
        v56 = v24
        m56 = nil
        if not not v56 then
            v80 = v82
            v56 = not v80
            m56 = nil
        end
        if not not v56 then
            v26 = cell49[2]
            v41 = cell49[2]
            m41 = nil
            v7 = #v41
            v4 = 1
            v57 = (v7 + v4)
            v68 = 'compiler_wrapper'
            v26[v57] = v68
        end
        v80 = v40
        v26 = 'hook_loadstring_return'
        v57 = bind(functions.checkCompiler, { cell64 })
        v80(v26, v57)
        v56 = nil
        m56 = nil
        v80 = v40
        v26 = 'string_char_hooked'
        v57 = bind(functions.checkStringChar, {})
        v80(v26, v57)
        v56 = nil
        m56 = nil
        v80 = v40
        v26 = 'string_byte_hooked'
        v57 = bind(functions.checkStringByte, {})
        v80(v26, v57)
        v56 = nil
        m56 = nil
        v80 = v40
        v26 = 'table_concat_hooked'
        v57 = bind(functions.checkTableConcat, {})
        v80(v26, v57)
        v56 = nil
        m56 = nil
        v26 = ENV['type']
        v57 = ENV['bit32']
        v80 = (v26(v57))
        v7 = 'table'
        v56 = (v80 == v7)
        m56 = nil
        if not not v56 then
            v4 = ENV['type']
            v47 = ENV['bit32']
            v15 = 'bxor'
            v68 = v47[v15]
            v41 = (v4(v68))
            m41 = nil
            v17 = 'function'
            v56 = (v41 == v17)
            m56 = nil
        end
        if not not v56 then
            v10 = v40
            v33 = 'hook_bit32_xor'
            v53 = bind(functions.checkBitXor, {})
            v10(v33, v53)
            v61 = nil
        end
        v67 = nil
        v67 = bind(functions.reportAndEnforce, { cell49, cell12, cell28, cell11, cell39 })
        v80 = v67
        v56 = (v80())
        m56 = nil
        if not v56 then
            v80 = ENV['game']
            v57 = 'HttpGet'
            v26 = v80[v57]
            v41 = cell11[2]
            m41 = nil
            v68 = ENV['game']
            v47 = 'PlaceId'
            v4 = v68[v47]
            v7 = (v41 .. v4)
            v56 = (v26(v80, v7))
            m56 = nil
            v29 = pickResult(m56, v56, 1)
            v56 = ENV['getfenv']
            m56 = nil
            if not not v56 then
                v80 = ENV['getfenv']
                v56 = (v80())
                m56 = nil
            end
            if not v56 then
                v56 = ENV['_G']
                m56 = nil
            end
            v76 = pickResult(m56, v56, 1)
            v26 = v76
            v57 = 'loadstring'
            v80 = v26[v57]
            v7 = cell64[2]
            v56 = (v80 ~= v7)
            m56 = nil
            if not not v56 then
                v41 = cell49[2]
                m41 = nil
                v47 = cell49[2]
                v68 = #v47
                v15 = 1
                v4 = (v68 + v15)
                v17 = 'loadstring_replaced'
                v41[v4] = v17
                v41 = cell28[2]
                m41 = nil
                v47 = cell28[2]
                v68 = #v47
                v15 = 1
                v4 = (v68 + v15)
                v17 = 'compiler:changed'
                v41[v4] = v17
            end
            v80 = v67
            v56 = (v80())
            m56 = nil
            if not v56 then
                v26 = cell64[2]
                v57 = v29
                v80 = (v26(v57))
                callResults = pack(v80())
                v56 = callResults[1]
                m56 = nil
                m56 = callResults
                return expand({ [0] = 0 }, m56, v56)
            end
            v7 = ENV['tostring']
            v41 = ENV['tostring']
            m41 = nil
            v57 = (v7(expand({ [0] = 0 }, m41, v41)))
            v26 = #v57
            v77 = v26
            v41 = v77
            m41 = nil
            v68 = v77
            v47 = 1
            v4 = (v68 + v47)
            v7 = (v41 * v4)
            v15 = 2
            v57 = (v7 % v15)
            v17 = 1
            v26 = (v57 == v17)
            if not not v26 then
                v33 = v77
                v53 = 17
                v10 = (v33 * v53)
                v19 = 41
                v61 = (v10 - v19)
                v5 = v61
            end
            v26 = nil
            return v26
        end
        v26 = nil
        return v26
    end
    v72 = nil
    m72 = nil
    return expand({ [0] = 0 }, m72, v72)
end

functions.identity = function(up, ...)
    local v1, v2
    v1 = select(1, ...)
    v2 = v1
    return v2
end

functions.readEnvironmentFlag = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15
    v5 = select(1, ...)
    v14 = ENV['rawget']
    v15 = up[1][2]
    v1 = v5
    v6 = (v14(v15, v1))
    if not v6 then
        v10 = ENV['rawget']
        v8 = ENV['_G']
        v2 = v5
        v6 = (v10(v8, v2))
    end
    if not v6 then
        v12 = ENV['type']
        v9 = ENV['shared']
        v13 = (v12(v9))
        v7 = 'table'
        v6 = (v13 == v7)
        if not not v6 then
            v4 = ENV['rawget']
            v11 = ENV['shared']
            v3 = v5
            v6 = (v4(v11, v3))
        end
    end
    return v6
end

functions.scanSpyInterfaces = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24
    local v25, v26, v27, v28, v29, v30, v31, v32, v33, v34, v35, v36, v37, v38, v39, v40, v41, v42, v43, v44, v45, v46, v47, v48
    local v49, v50, v51, v52, v53, v54, v56, v57, v58, v59, v60, v61, v62, v63, v64, v65, v66, v67, v68, v69, v70, v71, v72, v73
    local v74, v75, v76
    local cell55 = {}
    local m4, m14, m48, m52, m66
    local callResults
    v48 = {}
    m48 = nil
    v4 = 1
    m4 = nil
    v68 = ENV['game']
    v63 = 'GetService'
    v24 = v68[v63]
    v14 = 'CoreGui'
    m14 = nil
    callResults = pack(v24(v68, expand({ [0] = 0 }, m14, v14)))
    v66 = callResults[1]
    m66 = nil
    m66 = callResults
    if m66 then
        for index = 1, m66[0] do
            v48[1 + index - 1] = m66[index]
        end
    else
        v48[v4] = v66
    end
    v32 = pickResult(m48, v48, 1)
    v48 = ENV['gethui']
    m48 = nil
    if not not v48 then
        v66 = ENV['pcall']
        m66 = nil
        v68 = ENV['gethui']
        callResults = pack(v66(v68))
        v4 = callResults[1]
        m4 = nil
        m4 = callResults
        v71 = pickResult(m4, v4, 1)
        v10 = pickResult(m4, v4, 2)
        v4 = v71
        m4 = nil
        if not not v4 then
            v4 = v10
            m4 = nil
        end
        if not not v4 then
            v24 = ENV['tostring']
            v63 = ENV['tostring']
            v68 = (v24(v63))
            v66 = #v68
            m66 = nil
            v16 = pickResult(m66, v66, 1)
            v63 = v16
            v60 = v16
            v52 = 1
            m52 = nil
            v14 = (v60 + v52)
            m14 = nil
            v24 = (v63 * v14)
            v65 = 2
            v68 = (v24 % v65)
            v44 = 1
            v66 = (v68 == v44)
            m66 = nil
            if not not v66 then
                v8 = v16
                v43 = 18
                v57 = (v8 * v43)
                v1 = 46
                v7 = (v57 - v1)
                v18 = v7
            end
            v66 = v32
            m66 = nil
            v63 = v32
            v24 = #v63
            v14 = 1
            m14 = nil
            v68 = (v24 + v14)
            v60 = v10
            v66[v68] = v60
        end
    end
    v48 = up[1][2]
    m48 = nil
    if not not v48 then
        v66 = up[1][2]
        m66 = nil
        v24 = 'FindFirstChild'
        v68 = v66[v24]
        v63 = 'PlayerGui'
        v4 = (v68(v66, v63))
        m4 = nil
        v29 = pickResult(m4, v4, 1)
        v68 = ENV['tostring']
        v24 = ENV['tostring']
        v66 = (v68(v24))
        m66 = nil
        v4 = #v66
        m4 = nil
        v76 = pickResult(m4, v4, 1)
        v24 = v76
        v14 = v76
        m14 = nil
        v60 = 1
        v63 = (v14 + v60)
        v68 = (v24 * v63)
        v52 = 2
        m52 = nil
        v66 = (v68 % v52)
        m66 = nil
        v65 = 1
        v4 = (v66 == v65)
        m4 = nil
        if not not v4 then
            v57 = v76
            v8 = 73
            v7 = (v57 * v8)
            v43 = 36
            v44 = (v7 - v43)
            v36 = v44
        end
        v4 = v29
        m4 = nil
        if not not v4 then
            v66 = v32
            m66 = nil
            v63 = v32
            v24 = #v63
            v14 = 1
            m14 = nil
            v68 = (v24 + v14)
            v60 = v29
            v66[v68] = v60
        end
    end
    v4 = ENV['ipairs']
    m4 = nil
    v66 = v32
    m66 = nil
    callResults = pack(v4(expand({ [0] = 0 }, m66, v66)))
    v48 = callResults[1]
    m48 = nil
    m48 = callResults
    callResults = pack(expand({ [0] = 0 }, m48, v48))
    if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
        callResults = { next, callResults[1] }
    end
    v68 = callResults[1]
    v24 = callResults[2]
    v63 = callResults[3]
    callResults = pack(v68(v24, v63))
    if callResults[1] ~= nil then
        v63 = callResults[1]
        v56 = callResults[1]
        v21 = callResults[2]
    end
    if callResults[1] ~= nil then
        while true do
            v60 = ENV['ipairs']
            v65 = v21
            v7 = 'GetChildren'
            v44 = v65[v7]
            callResults = pack(v44(v65))
            v52 = callResults[1]
            m52 = nil
            m52 = callResults
            callResults = pack(v60(expand({ [0] = 0 }, m52, v52)))
            v14 = callResults[1]
            m14 = nil
            m14 = callResults
            callResults = pack(expand({ [0] = 0 }, m14, v14))
            if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
                callResults = { next, callResults[1] }
            end
            v57 = callResults[1]
            v8 = callResults[2]
            v43 = callResults[3]
            callResults = pack(v57(v8, v43))
            if callResults[1] ~= nil then
                v43 = callResults[1]
                v23 = callResults[1]
                cell55 = {}
                cell55[2] = callResults[2]
            end
            if callResults[1] ~= nil then
                while true do
                    v46 = cell55[2]
                    v62 = 'Name'
                    v51 = v46[v62]
                    v11 = 'lower'
                    v5 = v51[v11]
                    v1 = (v5(v51))
                    v61 = v1
                    v51 = v61
                    v62 = 'find'
                    v46 = v51[v62]
                    v5 = 'cobalt'
                    v11 = 1
                    v49 = true
                    v1 = (v46(v51, v5, v11, v49))
                    if not v1 then
                        v69 = v61
                        v15 = 'find'
                        v22 = v69[v15]
                        v33 = 'httpspy'
                        v54 = 1
                        v40 = true
                        v53 = (v22(v69, v33, v54, v40))
                        if not v53 then
                            v3 = v61
                            v37 = 'find'
                            v34 = v3[v37]
                            v73 = 'http spy'
                            v42 = 1
                            v64 = true
                            v53 = (v34(v3, v73, v42, v64))
                        end
                        if not v53 then
                            v72 = v61
                            v28 = 'find'
                            v19 = v72[v28]
                            v67 = 'simplespy'
                            v6 = 1
                            v2 = true
                            v53 = (v19(v72, v67, v6, v2))
                        end
                        if not v53 then
                            v75 = v61
                            v45 = 'find'
                            v27 = v75[v45]
                            v30 = 'remotespy'
                            v25 = 1
                            v38 = true
                            v53 = (v27(v75, v30, v25, v38))
                        end
                        if not v53 then
                            v26 = v61
                            v74 = 'find'
                            v47 = v26[v74]
                            v9 = 'remote spy'
                            v59 = 1
                            v31 = true
                            v53 = (v47(v26, v9, v59, v31))
                        end
                        if not not v53 then
                            v20 = true
                            up[5][2] = v20
                            v20 = up[4][2]
                            v70 = up[4][2]
                            v35 = #v70
                            v12 = 1
                            v13 = (v35 + v12)
                            v39 = 'gui:'
                            v58 = cell55[2]
                            v41 = 'Name'
                            v50 = v58[v41]
                            v17 = (v39 .. v50)
                            v20[v13] = v17
                            v13 = ENV['pcall']
                            v35 = bind(functions.destroySecondGui, { cell55 })
                            v13(v35)
                            v20 = nil
                        end
                    else
                        v22 = up[2][2]
                        v15 = 'gui'
                        v69 = v22[v15]
                        v53 = not v69
                        if not not v53 then
                            v54 = up[3][2]
                            v40 = 1
                            v33 = (v54 + v40)
                            up[3][2] = v33
                            v33 = up[2][2]
                            v54 = 'gui'
                            v40 = true
                            v33[v54] = v40
                            v33 = up[4][2]
                            v3 = up[4][2]
                            v40 = #v3
                            v34 = 1
                            v54 = (v40 + v34)
                            v37 = 'gui:Cobalt'
                            v33[v54] = v37
                        end
                        v69 = ENV['pcall']
                        v22 = bind(functions.destroyFirstGui, { cell55 })
                        v69(v22)
                        v53 = nil
                    end
                    callResults = pack(v57(v8, v43))
                    if callResults[1] ~= nil then
                        v43 = callResults[1]
                        v23 = callResults[1]
                        cell55 = {}
                        cell55[2] = callResults[2]
                    end
                    if callResults[1] ~= nil then
                        continue
                    end
                    break
                end
            end
            callResults = pack(v68(v24, v63))
            if callResults[1] ~= nil then
                v63 = callResults[1]
                v56 = callResults[1]
                v21 = callResults[2]
            end
            if callResults[1] ~= nil then
                continue
            end
            break
        end
    end
    return
end

functions.destroyFirstGui = function(up, ...)
    local v1, v2, v3, v4
    v3 = up[1][2]
    v1 = 'Destroy'
    v4 = v3[v1]
    v4(v3)
    v2 = nil
    return
end

functions.destroySecondGui = function(up, ...)
    local v1, v2, v3, v4
    v2 = up[1][2]
    v1 = 'Destroy'
    v3 = v2[v1]
    v3(v2)
    v4 = nil
    return
end

functions.collectFailure = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13
    local m7
    local callResults
    v4 = select(1, ...)
    v6 = select(2, ...)
    v12 = ENV['pcall']
    v5 = v6
    callResults = pack(v12(v5))
    v7 = callResults[1]
    m7 = nil
    m7 = callResults
    v3 = pickResult(m7, v7, 1)
    v13 = pickResult(m7, v7, 2)
    v12 = v3
    v7 = not v12
    m7 = nil
    if not v7 then
        v5 = v13
        v7 = not v5
        m7 = nil
    end
    if not not v7 then
        v10 = up[1][2]
        v9 = up[1][2]
        v1 = #v9
        v2 = 1
        v8 = (v1 + v2)
        v11 = v4
        v10[v8] = v11
        v10 = up[2][2]
        v9 = up[2][2]
        v1 = #v9
        v2 = 1
        v8 = (v1 + v2)
        v11 = v4
        v10[v8] = v11
    end
    return
end

functions.readExecutorPreflight = function(up, ...)
    local v1, v2, v3
    v2 = ENV['identifyexecutor']
    if not not v2 then
        v1 = ENV['identifyexecutor']
        v2 = (v1())
    end
    if not v2 then
        v2 = ENV['getexecutorname']
        if not not v2 then
            v3 = ENV['getexecutorname']
            v2 = (v3())
        end
    end
    if not v2 then
        v2 = up[1][2]
    end
    up[1][2] = v2
    return
end

functions.checkCompiler = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9
    v9 = up[1][2]
    v5 = 'return 379+463'
    v2 = (v9(v5))
    v7 = v2
    v5 = ENV['type']
    v6 = v7
    v9 = (v5(v6))
    v1 = 'function'
    v2 = (v9 == v1)
    if not not v2 then
        v8 = v7
        v3 = (v8())
        v4 = 842
        v2 = (v3 == v4)
    end
    return v2
end

functions.checkStringChar = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9
    v3 = ENV['string']
    v2 = 'char'
    v4 = v3[v2]
    v7 = 65
    v8 = 66
    v1 = 67
    v9 = (v4(v7, v8, v1))
    v5 = 'ABC'
    v6 = (v9 == v5)
    return v6
end

functions.checkStringByte = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15
    v2 = ENV['string']
    v8 = 'byte'
    v12 = v2[v8]
    v10 = 'AZ'
    v15 = 1
    v6 = (v12(v10, v15))
    v11 = 65
    v14 = (v6 == v11)
    if not not v14 then
        v1 = ENV['string']
        v7 = 'byte'
        v4 = v1[v7]
        v9 = 'AZ'
        v13 = 2
        v5 = (v4(v9, v13))
        v3 = 90
        v14 = (v5 == v3)
    end
    return v14
end

functions.checkTableConcat = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14
    v9 = ENV['table']
    v1 = 'concat'
    v14 = v9[v1]
    v11 = {}
    v3 = 1
    v10 = 'a'
    v11[v3] = v10
    v2 = 2
    v12 = 'b'
    v11[v2] = v12
    v7 = 3
    v13 = 'c'
    if m13 then
        for index = 1, m13[0] do
            v11[3 + index - 1] = m13[index]
        end
    else
        v11[v7] = v13
    end
    v8 = ':'
    v5 = (v14(v11, v8))
    v4 = 'a:b:c'
    v6 = (v5 == v4)
    return v6
end

functions.checkBitXor = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15
    v4 = ENV['bit32']
    v2 = 'bxor'
    v15 = v4[v2]
    v10 = 255
    v11 = 85
    v1 = (v15(v10, v11))
    v6 = 170
    v14 = (v1 == v6)
    if not not v14 then
        v5 = ENV['bit32']
        v7 = 'bxor'
        v9 = v5[v7]
        v8 = 167
        v13 = 167
        v3 = (v9(v8, v13))
        v12 = 0
        v14 = (v3 == v12)
    end
    return v14
end

functions.reportAndEnforce = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v25
    local v26, v27, v28, v29, v30, v32, v33, v34, v35, v37, v38, v39, v40, v41, v42
    local cell24 = {}
    local cell31 = {}
    local cell36 = {}
    local m35
    local callResults
    v41 = up[1][2]
    v32 = #v41
    v34 = 0
    v35 = (v32 == v34)
    m35 = nil
    if not v35 then
        v35 = false
        m35 = nil
        v32 = false
        cell24 = {}
        cell24[2] = v35
        cell36 = {}
        cell36[2] = v32
        v41 = ENV['task']
        v34 = 'spawn'
        v32 = v41[v34]
        v11 = bind(functions.startReport, { cell36, up[2], up[1], up[3], up[4], up[5], cell24 })
        v32(v11)
        v35 = nil
        m35 = nil
        v32 = ENV['task']
        v41 = 'wait'
        v35 = v32[v41]
        m35 = nil
        if not not v35 then
            v34 = ENV['os']
            v11 = 'clock'
            v35 = v34[v11]
            m35 = nil
        end
        if not not v35 then
            v27 = ENV['os']
            v29 = 'clock'
            v22 = v27[v29]
            v7 = (v22())
            v25 = 2
            v15 = (v7 + v25)
            v13 = v15
            while true do
                v15 = cell24[2]
                if not v15 then
                    v22 = ENV['task']
                    v27 = 'wait'
                    v7 = v22[v27]
                    v7()
                    v15 = nil
                    v27 = ENV['os']
                    v29 = 'clock'
                    v22 = v27[v29]
                    v7 = (v22())
                    v25 = v13
                    v15 = (v7 >= v25)
                    if not v15 then
                        continue
                    end
                    break
                else
                    v27 = ENV['tostring']
                    v29 = ENV['tostring']
                    v22 = (v27(v29))
                    v7 = #v22
                    v17 = v7
                    v29 = v17
                    v39 = v17
                    v4 = 1
                    v25 = (v39 + v4)
                    v27 = (v29 * v25)
                    v9 = 2
                    v22 = (v27 % v9)
                    v38 = 1
                    v7 = (v22 == v38)
                    if not not v7 then
                        v20 = v17
                        v19 = 37
                        v8 = (v20 * v19)
                        v28 = 79
                        v10 = (v8 - v28)
                        v16 = v10
                    end
                    break
                end
            end
        end
        v41 = ENV['tostring']
        v34 = ENV['tostring']
        v32 = (v41(v34))
        v35 = #v32
        m35 = nil
        v37 = pickResult(m35, v35, 1)
        v34 = v37
        v15 = v37
        v7 = 1
        v11 = (v15 + v7)
        v41 = (v34 * v11)
        v22 = 2
        v32 = (v41 % v22)
        v27 = 1
        v35 = (v32 == v27)
        m35 = nil
        if not not v35 then
            v39 = v37
            v4 = 63
            v25 = (v39 * v4)
            v9 = 48
            v29 = (v25 - v9)
            v14 = v29
        end
        v35 = {}
        m35 = nil
        v32 = 'elf5_preflight_attack15'
        v41 = '0xFA0F6076'
        v35[v32] = v41
        v34 = 'elf5_preflight_cobalt'
        v11 = '0x9C892ECB'
        v35[v34] = v11
        v15 = 'elf5_preflight_dump_flag'
        v7 = '0x321212B2'
        v35[v15] = v7
        v22 = 'elf5_preflight_spy'
        v27 = '0xA8B7E3AB'
        v35[v22] = v27
        v29 = 'hook_loadstring_return'
        v25 = '0x8056A800'
        v35[v29] = v25
        v39 = 'string_char_hooked'
        v4 = '0x5ECB3237'
        v35[v39] = v4
        v9 = 'string_byte_hooked'
        v38 = '0x97913D9C'
        v35[v9] = v38
        v10 = 'table_concat_hooked'
        v8 = '0x0B8F38E0'
        v35[v10] = v8
        v20 = 'hook_bit32_xor'
        v19 = '0xB67864AD'
        v35[v20] = v19
        v28 = 'loadstring_replaced'
        v42 = '0x005E498E'
        v35[v28] = v42
        v23 = 'compiler_wrapper'
        v33 = '0x207C904D'
        v35[v23] = v33
        v30 = pickResult(m35, v35, 1)
        v35 = false
        m35 = nil
        v5 = pickResult(m35, v35, 1)
        v32 = ENV['ipairs']
        v41 = up[1][2]
        callResults = pack(v32(v41))
        v35 = callResults[1]
        m35 = nil
        m35 = callResults
        callResults = pack(expand({ [0] = 0 }, m35, v35))
        if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
            callResults = { next, callResults[1] }
        end
        v34 = callResults[1]
        v11 = callResults[2]
        v15 = callResults[3]
        callResults = pack(v34(v11, v15))
        if callResults[1] ~= nil then
            v15 = callResults[1]
            v3 = callResults[1]
            v12 = callResults[2]
        end
        if callResults[1] ~= nil then
            while true do
                v22 = v12
                v27 = 'compiler_wrapper'
                v7 = (v22 == v27)
                if not not v7 then
                    v29 = true
                    v5 = v29
                end
                callResults = pack(v34(v11, v15))
                if callResults[1] ~= nil then
                    v15 = callResults[1]
                    v3 = callResults[1]
                    v12 = callResults[2]
                end
                if callResults[1] ~= nil then
                    continue
                end
                break
            end
        end
        v32 = ENV['ipairs']
        v41 = up[1][2]
        callResults = pack(v32(v41))
        v35 = callResults[1]
        m35 = nil
        m35 = callResults
        callResults = pack(expand({ [0] = 0 }, m35, v35))
        if type(callResults[1]) == 'table' and callResults[2] == nil and callResults[3] == nil then
            callResults = { next, callResults[1] }
        end
        v34 = callResults[1]
        v11 = callResults[2]
        v15 = callResults[3]
        callResults = pack(v34(v11, v15))
        if callResults[1] ~= nil then
            v15 = callResults[1]
            v26 = callResults[1]
            v2 = callResults[2]
        end
        if callResults[1] ~= nil then
            while true do
                v22 = v2
                v27 = 'compiler_wrapper'
                v7 = (v22 ~= v27)
                if not not v7 then
                    v29 = v2
                    v25 = 'ls_lua_source'
                    v7 = (v29 ~= v25)
                end
                if not not v7 then
                    v9 = ENV['tostring']
                    v38 = ENV['tostring']
                    v4 = (v9(v38))
                    v39 = #v4
                    v40 = v39
                    v38 = v40
                    v8 = v40
                    v20 = 1
                    v10 = (v8 + v20)
                    v9 = (v38 * v10)
                    v19 = 2
                    v4 = (v9 % v19)
                    v28 = 1
                    v39 = (v4 == v28)
                    if not not v39 then
                        v33 = v40
                        v18 = 52
                        v23 = (v33 * v18)
                        v1 = 57
                        v42 = (v23 - v1)
                        v6 = v42
                    end
                    v39 = false
                    v5 = v39
                end
                callResults = pack(v34(v11, v15))
                if callResults[1] ~= nil then
                    v15 = callResults[1]
                    v26 = callResults[1]
                    v2 = callResults[2]
                end
                if callResults[1] ~= nil then
                    continue
                end
                break
            end
        end
        v35 = v5
        m35 = nil
        if not not v35 then
            v32 = cell36[2]
            v35 = not v32
            m35 = nil
        end
        if not not v35 then
            v35 = 'auto-kick'
            m35 = nil
        end
        if not v35 then
            v35 = 'auto-banned'
            m35 = nil
        end
        v21 = pickResult(m35, v35, 1)
        v32 = '['
        v34 = v21
        v15 = '] code '
        v22 = v30
        v29 = up[1][2]
        v25 = 1
        v27 = v29[v25]
        v7 = v22[v27]
        if not v7 then
            v7 = '0xA9BCA3E8'
        end
        v11 = (v15 .. v7)
        v41 = (v34 .. v11)
        v35 = (v32 .. v41)
        m35 = nil
        cell31 = {}
        cell31[2] = pickResult(m35, v35, 1)
        v32 = ENV['pcall']
        v41 = bind(functions.kickPlayer, { up[2], cell31 })
        v32(v41)
        v35 = nil
        m35 = nil
        v35 = true
        m35 = nil
        return expand({ [0] = 0 }, m35, v35)
    end
    v11 = false
    return v11
end

functions.startReport = function(up, ...)
    local v1, v2, v3
    v1 = ENV['pcall']
    v2 = bind(functions.sendReport, { up[1], up[2], up[3], up[4], up[5], up[6] })
    v1(v2)
    v3 = nil
    v3 = true
    up[7][2] = v3
    return
end

functions.sendReport = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v11, v12, v14, v15, v16, v17, v18, v19, v22, v23, v25, v26, v29
    local cell10 = {}
    local cell13 = {}
    local cell20 = {}
    local cell21 = {}
    local cell24 = {}
    local cell27 = {}
    local cell28 = {}
    local m2
    local callResults
    v6 = ENV['game']
    v8 = 'GetService'
    v5 = v6[v8]
    v11 = 'HttpService'
    v16 = (v5(v6, v11))
    cell13 = {}
    cell13[2] = v16
    cell10 = {}
    cell10[2] = nil
    cell10[2] = bind(functions.processResponse, { cell13, up[1] })
    v16 = 'unknown'
    cell24 = {}
    cell24[2] = v16
    v6 = ENV['pcall']
    v5 = bind(functions.readExecutorReport, { cell24 })
    v6(v5)
    v16 = nil
    v16 = nil
    cell20 = {}
    cell20[2] = v16
    v6 = ENV['pcall']
    v5 = bind(functions.readAnalyticsId, { cell20 })
    v6(v5)
    v16 = nil
    v5 = ENV['type']
    v8 = cell20[2]
    v6 = (v5(v8))
    v11 = 'string'
    v16 = (v6 ~= v11)
    if not v16 then
        v1 = cell20[2]
        v14 = #v1
        v17 = 8
        v16 = (v14 < v17)
    end
    if not not v16 then
        v2 = nil
        m2 = nil
        cell20[2] = pickResult(m2, v2, 1)
        v3 = ENV['pcall']
        v26 = bind(functions.readDeviceId, { cell20 })
        v3(v26)
        v2 = nil
        m2 = nil
    end
    v16 = {}
    v6 = 'hwid'
    v5 = cell20[2]
    v16[v6] = v5
    v8 = 'pid'
    v11 = up[2][2]
    if not not v11 then
        v14 = up[2][2]
        v1 = 'UserId'
        v11 = v14[v1]
    end
    v16[v8] = v11
    v17 = 'pn'
    v2 = up[2][2]
    m2 = nil
    if not not v2 then
        v3 = up[2][2]
        v26 = 'Name'
        v2 = v3[v26]
        m2 = nil
    end
    v16[v17] = v2
    v12 = 'game_id'
    v22 = ENV['game']
    v7 = 'PlaceId'
    v25 = v22[v7]
    v16[v12] = v25
    v4 = 'exec'
    v29 = cell24[2]
    v16[v4] = v29
    v19 = 'dm'
    v9 = up[3][2]
    v16[v19] = v9
    v23 = 'fl'
    v18 = up[4][2]
    v16[v23] = v18
    v15 = v16
    v6 = up[5][2]
    v8 = '0?d='
    v14 = cell13[2]
    v17 = 'UrlEncode'
    v1 = v14[v17]
    v3 = cell13[2]
    v12 = 'JSONEncode'
    v26 = v3[v12]
    v25 = v15
    callResults = pack(v26(v3, v25))
    v2 = callResults[1]
    m2 = nil
    m2 = callResults
    v11 = (v1(v14, expand({ [0] = 0 }, m2, v2)))
    v5 = (v8 .. v11)
    v16 = (v6 .. v5)
    cell27 = {}
    cell27[2] = v16
    v6 = ENV['rawget']
    v5 = up[6][2]
    v8 = 'SIXSENSE_KEY'
    v16 = (v6(v5, v8))
    if not v16 then
        v11 = ENV['rawget']
        v14 = ENV['_G']
        v1 = 'SIXSENSE_KEY'
        v16 = (v11(v14, v1))
    end
    cell21 = {}
    cell21[2] = v16
    v5 = ENV['type']
    v8 = cell21[2]
    v6 = (v5(v8))
    v11 = 'string'
    v16 = (v6 ~= v11)
    if not v16 then
        v14 = cell21[2]
        v1 = ''
        v16 = (v14 == v1)
    end
    if not not v16 then
        v2 = ENV['pcall']
        m2 = nil
        v3 = bind(functions.readSavedKey, { cell13, cell21 })
        v2(v3)
        v17 = nil
    end
    v5 = ENV['type']
    v8 = cell21[2]
    v6 = (v5(v8))
    v11 = 'string'
    v16 = (v6 == v11)
    if not not v16 then
        v1 = cell21[2]
        v14 = #v1
        v17 = 256
        v16 = (v14 <= v17)
    end
    if not not v16 then
        v2 = v15
        m2 = nil
        v3 = 'key'
        v26 = cell21[2]
        v2[v3] = v26
    end
    v6 = cell13[2]
    v8 = 'JSONEncode'
    v5 = v6[v8]
    v11 = v15
    v16 = (v5(v6, v11))
    cell28 = {}
    cell28[2] = v16
    v6 = ENV['pcall']
    v5 = bind(functions.postReport, { up[5], cell28, cell10 })
    v6(v5)
    v16 = nil
    v6 = up[1][2]
    v16 = not v6
    if not not v16 then
        v8 = ENV['pcall']
        v11 = bind(functions.getReportFallback, { cell10, cell27 })
        v8(v11)
        v5 = nil
    end
    return
end

functions.processResponse = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v23, v24, v25
    local v26, v27, v28, v29, v30, v31, v32, v33, v34, v35, v36, v37, v38, v39
    local cell22 = {}
    local m31
    local callResults
    cell22[2] = select(1, ...)
    v9 = ENV['type']
    v10 = cell22[2]
    v33 = (v9(v10))
    v16 = 'string'
    v31 = (v33 ~= v16)
    m31 = nil
    if not v31 then
        v33 = ENV['pcall']
        v9 = bind(functions.decodeResponse, { up[1], cell22 })
        callResults = pack(v33(v9))
        v31 = callResults[1]
        m31 = nil
        m31 = callResults
        v17 = pickResult(m31, v31, 1)
        v35 = pickResult(m31, v31, 2)
        v31 = v17
        m31 = nil
        if not not v31 then
            v9 = ENV['type']
            v10 = v35
            v33 = (v9(v10))
            v16 = 'table'
            v31 = (v33 == v16)
            m31 = nil
        end
        if not not v31 then
            v13 = v35
            v20 = 'success'
            v26 = v13[v20]
            v3 = true
            v31 = (v26 == v3)
            m31 = nil
        end
        if not not v31 then
            v19 = v35
            v15 = 'action'
            v21 = v19[v15]
            v18 = 'restricted'
            v31 = (v21 == v18)
            m31 = nil
        end
        if not not v31 then
            v8 = ENV['type']
            v27 = v35
            v36 = 'ban_id'
            v32 = v27[v36]
            v4 = (v8(v32))
            v14 = 'string'
            v31 = (v4 == v14)
            m31 = nil
        end
        if not not v31 then
            v30 = v35
            v12 = 'ban_id'
            v29 = v30[v12]
            v23 = #v29
            v11 = 0
            v31 = (v23 > v11)
            m31 = nil
        end
        if not not v31 then
            v5 = ENV['type']
            v37 = v35
            v2 = 'expires_at'
            v25 = v37[v2]
            v24 = (v5(v25))
            v38 = 'string'
            v31 = (v24 == v38)
            m31 = nil
        end
        if not not v31 then
            v7 = v35
            v34 = 'expires_at'
            v1 = v7[v34]
            v39 = #v1
            v6 = 0
            v31 = (v39 > v6)
            m31 = nil
        end
        if not not v31 then
            v28 = true
            up[2][2] = v28
        end
        return
    end
    return
end

functions.decodeResponse = function(up, ...)
    local v1, v2, v3, v4, v5
    local m1
    local callResults
    v5 = up[1][2]
    v3 = 'JSONDecode'
    v4 = v5[v3]
    v2 = up[2][2]
    callResults = pack(v4(v5, v2))
    v1 = callResults[1]
    m1 = nil
    m1 = callResults
    return expand({ [0] = 0 }, m1, v1)
end

functions.readExecutorReport = function(up, ...)
    local v1, v2, v3
    v3 = ENV['identifyexecutor']
    if not not v3 then
        v2 = ENV['identifyexecutor']
        v3 = (v2())
    end
    if not v3 then
        v3 = ENV['getexecutorname']
        if not not v3 then
            v1 = ENV['getexecutorname']
            v3 = (v1())
        end
    end
    if not v3 then
        v3 = up[1][2]
    end
    up[1][2] = v3
    return
end

functions.readAnalyticsId = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16
    v2 = ENV['tostring']
    v8 = ENV['tostring']
    v7 = (v2(v8))
    v10 = #v7
    v5 = v10
    v8 = v5
    v13 = v5
    v16 = 1
    v4 = (v13 + v16)
    v2 = (v8 * v4)
    v12 = 2
    v7 = (v2 % v12)
    v9 = 1
    v10 = (v7 == v9)
    if not not v10 then
        v1 = v5
        v11 = 88
        v15 = (v1 * v11)
        v3 = 45
        v14 = (v15 - v3)
        v6 = v14
    end
    v2 = ENV['game']
    v4 = 'GetService'
    v8 = v2[v4]
    v13 = 'RbxAnalyticsService'
    v7 = (v8(v2, v13))
    v12 = 'GetClientId'
    v16 = v7[v12]
    v10 = (v16(v7))
    up[1][2] = v10
    return
end

functions.readDeviceId = function(up, ...)
    local v1, v2, v3
    v1 = ENV['gethwid']
    if not not v1 then
        v2 = ENV['gethwid']
        v1 = (v2())
    end
    if not v1 then
        v1 = ENV['getdeviceid']
        if not not v1 then
            v3 = ENV['getdeviceid']
            v1 = (v3())
        end
    end
    up[1][2] = v1
    return
end

functions.readSavedKey = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24
    local v25, v26, v27, v28, v29
    local m9
    local callResults
    v5 = ENV['isfile']
    if not not v5 then
        v5 = ENV['readfile']
    end
    if not not v5 then
        v12 = ENV['isfile']
        v28 = 'sixsense/config.json'
        v5 = (v12(v28))
    end
    if not not v5 then
        v24 = up[1][2]
        v10 = 'JSONDecode'
        v16 = v24[v10]
        v17 = ENV['readfile']
        v20 = 'sixsense/config.json'
        callResults = pack(v17(v20))
        v9 = callResults[1]
        m9 = nil
        m9 = callResults
        v27 = (v16(v24, expand({ [0] = 0 }, m9, v9)))
        v14 = v27
        v16 = ENV['type']
        v10 = v14
        v24 = (v16(v10))
        v9 = 'table'
        m9 = nil
        v27 = (v24 == v9)
        if not not v27 then
            v20 = v14
            v21 = 'cleared'
            v17 = v20[v21]
            v27 = not v17
        end
        if not not v27 then
            v7 = v14
            v29 = 'lastUpdated'
            v13 = v7[v29]
            v27 = not v13
            if not v27 then
                v23 = ENV['os']
                v11 = 'time'
                v1 = v23[v11]
                v8 = (v1())
                v18 = v14
                v15 = 'lastUpdated'
                v6 = v18[v15]
                v4 = (v8 - v6)
                v19 = 90
                v2 = 86400
                v3 = (v19 * v2)
                v27 = (v4 <= v3)
            end
        end
        if not not v27 then
            v22 = v14
            v25 = 'key'
            v26 = v22[v25]
            up[2][2] = v26
        end
    end
    return
end

functions.postReport = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8, v9, v10, v11, v12, v13, v14, v15, v16, v17, v18, v19, v20, v21, v22, v23, v24
    local v25, v26, v27
    v4 = ENV['syn']
    if not not v4 then
        v20 = ENV['syn']
        v10 = 'request'
        v4 = v20[v10]
    end
    if not v4 then
        v4 = ENV['http']
        if not not v4 then
            v23 = ENV['http']
            v16 = 'request'
            v4 = v23[v16]
        end
    end
    if not v4 then
        v4 = ENV['http_request']
    end
    if not v4 then
        v4 = ENV['request']
    end
    if not v4 then
        v4 = ENV['fluxus']
        if not not v4 then
            v24 = ENV['fluxus']
            v1 = 'request'
            v4 = v24[v1]
        end
    end
    v9 = v4
    v4 = v9
    if not not v4 then
        v10 = v9
        v23 = {}
        v16 = 'Url'
        v1 = up[1][2]
        v18 = '0'
        v24 = (v1 .. v18)
        v23[v16] = v24
        v14 = 'Method'
        v25 = 'POST'
        v23[v14] = v25
        v26 = 'Headers'
        v22 = {}
        v8 = 'Content-Type'
        v13 = 'application/json'
        v22[v8] = v13
        v19 = 'User-Agent'
        v6 = 'sixsense-resource'
        v22[v19] = v6
        v23[v26] = v22
        v27 = 'Body'
        v17 = up[2][2]
        v23[v27] = v17
        v20 = (v10(v23))
        v15 = v20
        v23 = ENV['type']
        v16 = v15
        v10 = (v23(v16))
        v24 = 'table'
        v20 = (v10 == v24)
        if not not v20 then
            v18 = ENV['type']
            v25 = v15
            v26 = 'StatusCode'
            v14 = v25[v26]
            v1 = (v18(v14))
            v22 = 'number'
            v20 = (v1 == v22)
        end
        if not not v20 then
            v13 = v15
            v19 = 'StatusCode'
            v8 = v13[v19]
            v6 = 200
            v20 = (v8 >= v6)
        end
        if not not v20 then
            v17 = v15
            v12 = 'StatusCode'
            v27 = v17[v12]
            v3 = 300
            v20 = (v27 < v3)
        end
        if not not v20 then
            v2 = up[3][2]
            v5 = v15
            v11 = 'Body'
            v21 = v5[v11]
            v2(v21)
            v7 = nil
        end
    end
    return
end

functions.getReportFallback = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7
    local m4
    local callResults
    v3 = up[1][2]
    v7 = ENV['game']
    v6 = 'HttpGet'
    v5 = v7[v6]
    v2 = up[2][2]
    callResults = pack(v5(v7, v2))
    v4 = callResults[1]
    m4 = nil
    m4 = callResults
    v3(expand({ [0] = 0 }, m4, v4))
    v1 = nil
    return
end

functions.kickPlayer = function(up, ...)
    local v1, v2, v3, v4, v5, v6, v7, v8
    v7 = up[1][2]
    if not not v7 then
        v4 = up[1][2]
        v6 = 'Kick'
        v2 = v4[v6]
        v1 = up[2][2]
        v5 = '\010If you think this was a mistake, open a ticket on Discord.'
        v8 = (v1 .. v5)
        v2(v4, v8)
        v3 = nil
    end
    return
end

return bind(functions.loader, {})(...)
