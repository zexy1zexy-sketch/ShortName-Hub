-- ShortAdmin loader
local URL = "https://raw.githubusercontent.com/zexy1zexy-sketch/ShortName-Hub/refs/heads/nameless-admin/NamelessAdmin/NamelessAdmin.lua"
local source = game:HttpGet(URL)
assert(type(source) == "string" and #source > 1000, "ShortAdmin: download failed or returned incomplete source")
local chunk, err = loadstring(source)
assert(chunk, "ShortAdmin compile error: " .. tostring(err))
return chunk()
