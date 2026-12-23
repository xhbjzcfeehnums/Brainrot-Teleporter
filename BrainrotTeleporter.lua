-- Brainrot Teleporter V5.3 - Auto Grab patch launcher
-- Keep your existing GitHub BrainrotTeleporter.lua unchanged.
-- Run this file in Delta. It downloads your current script, applies the
-- Auto Hop -> teleport beside found Brainrot change, then runs it.

local SCRIPT_URL = "https://raw.githubusercontent.com/xhbjzcfeehnums/Brainrot-Teleporter/main/BrainrotTeleporter.lua"

local ok, source = pcall(function()
    return game:HttpGet(SCRIPT_URL)
end)

if not ok or type(source) ~= "string" or #source < 1000 then
    warn("[Brainrot Teleporter] Could not download the GitHub script.")
    return
end

-- Change the teleport position from above the model to beside it.
local oldTeleport = 'root.CFrame = model:GetPivot()*CFrame.new(0,5,0)'
local newTeleport = 'root.CFrame = model:GetPivot()*CFrame.new(3,2,0)'

local teleportStart, teleportEnd = string.find(source, oldTeleport, 1, true)
if not teleportStart then
    warn("[Brainrot Teleporter] Could not find the original teleport function. GitHub script may have changed.")
    return
end

source = source:sub(1, teleportStart - 1)
    .. newTeleport
    .. source:sub(teleportEnd + 1)

-- When Auto Hop detects the selected Brainrot, teleport beside that exact
-- model. The original Auto Hop loops then disable hopping as before.
local oldTargetFunction = [[local function targetIsHere()
    if not selectedCatalog or not brainrots then return false end
    for _,model in ipairs(brainrots:GetChildren()) do
        if model:IsA("Model") and model.Name == selectedCatalog then
            return true
        end
    end
    return false
end]]

local newTargetFunction = [[local function targetIsHere()
    if not selectedCatalog or not brainrots then return false end
    for _,model in ipairs(brainrots:GetChildren()) do
        if model:IsA("Model") and model.Name == selectedCatalog then
            teleportTo(model)
            return true
        end
    end
    return false
end]]

local targetStart, targetEnd = string.find(source, oldTargetFunction, 1, true)
if not targetStart then
    warn("[Brainrot Teleporter] Could not find the Auto Hop target detector. GitHub script may have changed.")
    return
end

source = source:sub(1, targetStart - 1)
    .. newTargetFunction
    .. source:sub(targetEnd + 1)

local compile, compileError = loadstring(source)
if not compile then
    warn("[Brainrot Teleporter] Script compile error: " .. tostring(compileError))
    return
end

local runOk, runError = pcall(compile)
if not runOk then
    warn("[Brainrot Teleporter] Script error: " .. tostring(runError))
end
