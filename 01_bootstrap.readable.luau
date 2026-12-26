-- Deobfuscated by anonymous :v | discord.gg/aisense

local cacheFolder, cacheVersion, initChunk = 'static_content_elf5', '050826-sixsense-sixbyte-1-9-1-compat2'
pcall(function()
    initChunk = readfile(cacheFolder .. '/init-' .. cacheVersion .. '.lua')
end)
if initChunk and #initChunk > 2000 then
    initChunk = loadstring(initChunk)
else
    initChunk = nil
end
if initChunk then
    return initChunk()
else
    pcall(makefolder, cacheFolder)
    initChunk = game:HttpGet('https://api.sixsense.lol/v1/init/camelungu?v=sixbyte-1-9-1-compat2')
    local compiledChunk, compileError = loadstring(initChunk)
    if not compiledChunk then
        error(compileError or '[sixsense] init unavailable', 0)
    end
    pcall(writefile, cacheFolder .. '/init-' .. cacheVersion .. '.lua', initChunk)
    pcall(function()
        for _, path in pairs(listfiles('./' .. cacheFolder)) do
            local cachedName = path:match('(init[%w%-]*).lua$')
            if cachedName and cachedName ~= ('init-' .. cacheVersion) then
                pcall(delfile, cacheFolder .. '/' .. cachedName .. '.lua')
            end
        end
    end)
    return compiledChunk()
end
