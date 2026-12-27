--!strict
-- Chat commands for Config.AdminIds. Built in: /fizz N, /wins N, /rebirth, /reset, /pet ID N accepts
-- 1500, 1.5K, 2M, 3B, 1e9. /fizz and /wins SET the value. /rebirth runs RebirthService.Rebirth(player,
-- true): the same function as the Rebirth button, without the Fizz requirement. Later steps add
-- /launch, /dailyskip, /clipmode with
--   AdminService.RegisterCommand(name, fn)   fn(player, args: {string}) -> string?  (reply text)
-- Other API: AdminService.IsAdmin(player), AdminService.ParseNumber(text), AdminService.Run(player, text)
-- Commands are TextChatCommands (hidden from autocomplete, never shown in chat).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local PetService = require(script.Parent.Parent.pets.PetService)
local RebirthService = require(script.Parent.Parent.rebirth.RebirthService)

type Command = (Player, { string }) -> string?

local AdminService = { Priority = 20 }

local commands: { [string]: Command } = {}
local commandFolder: Folder? = nil

local SUFFIXES = { k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18 }

function AdminService.IsAdmin(player: Player): boolean
	if table.find(Config.AdminIds, player.UserId) then
		return true
	end
	return RunService:IsStudio() and player.UserId <= 0 -- Studio local test players
end

function AdminService.ParseNumber(text: string?): number?
	if type(text) ~= "string" then
		return nil
	end
	local n = tonumber(text)
	if not n then
		local base, suffix = string.match(string.lower(text), "^(%-?[%d%.]+)(%a+)$")
		local mult = suffix and SUFFIXES[suffix]
		local value = base and tonumber(base)
		if value and mult then
			n = value * mult
		end
	end
	if n and n == n and math.abs(n) < math.huge then
		return n
	end
	return nil
end

local function reply(player: Player, text: string)
	print(`[Admin] {player.Name}: {text}`)
	RemoteService.Fire("Notify", player, text, "Admin")
end

function AdminService.Run(player: Player, text: string)
	if type(text) ~= "string" or not AdminService.IsAdmin(player) then
		return
	end
	local args = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(args, word)
	end
	local head = table.remove(args, 1)
	if not head or string.sub(head, 1, 1) ~= "/" then
		return
	end
	local name = string.lower(string.sub(head, 2))
	local fn = commands[name]
	if not fn then
		return
	end
	if not DataService.Get(player) then
		reply(player, "Data not loaded yet")
		return
	end
	local ok, result = pcall(fn, player, args)
	if not ok then
		reply(player, `/{name} failed: {result}`)
	elseif type(result) == "string" then
		reply(player, result)
	end
end

local function createTextCommand(name: string)
	local folder = commandFolder
	if not folder or folder:FindFirstChild(name) then
		return
	end
	local command = Instance.new("TextChatCommand")
	command.Name = name
	command.PrimaryAlias = "/" .. name
	pcall(function()
		(command :: any).AutocompleteVisible = false
	end)
	command.Triggered:Connect(function(source: TextSource, text: string)
		local player = Players:GetPlayerByUserId(source.UserId)
		if player then
			AdminService.Run(player, text)
		end
	end)
	command.Parent = folder
end

function AdminService.RegisterCommand(name: string, fn: Command)
	name = string.lower(name)
	commands[name] = fn
	createTextCommand(name)
end

-- Built-in commands
local function setStat(field: string, label: string): Command
	return function(player, args)
		local n = AdminService.ParseNumber(args[1])
		if not n or n < 0 then
			return `Usage: /{string.lower(label)} N`
		end
		DataService.Update(player, function(profile)
			profile[field] = n
		end)
		return `{label} set to {Format.Number(n)}`
	end
end

local function registerBuiltIns()
	AdminService.RegisterCommand("fizz", setStat("fizz", "Fizz"))
	AdminService.RegisterCommand("wins", setStat("wins", "Wins"))

	-- Same function as the Rebirth button, without the Fizz requirement.
	AdminService.RegisterCommand("rebirth", function(player)
		local ok, info = RebirthService.Rebirth(player, true)
		if not ok then
			return `Rebirth failed ({info})`
		end
		return `Rebirths: {info} (Fizz reset)`
	end)

	AdminService.RegisterCommand("reset", function(player)
		DataService.Reset(player)
		return "Your data was wiped"
	end)

	AdminService.RegisterCommand("pet", function(player, args)
		local wanted = string.lower(args[1] or "")
		local petId: string? = nil
		for id in pairs(Config.Pets) do
			if string.lower(id) == wanted then
				petId = id
			end
		end
		if not petId then
			return "Usage: /pet PetId (see Config.Pets)"
		end
		if not PetService.GivePet(player, petId :: string) then
			return "Pet inventory is full"
		end
		return `Gave {Config.Pets[petId :: string].Name}`
	end)
end

function AdminService:Init()
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local folder = TextChatService:FindFirstChild("AdminCommands")
		if not folder then
			folder = Instance.new("Folder");
			(folder :: Folder).Name = "AdminCommands"
			(folder :: Folder).Parent = TextChatService
		end
		commandFolder = folder :: Folder
	end
	registerBuiltIns()
end

function AdminService:Start()
	if commandFolder then
		return
	end
	-- Legacy chat fallback
	local function hook(player: Player)
		player.Chatted:Connect(function(message)
			AdminService.Run(player, message)
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in ipairs(Players:GetPlayers()) do
		hook(player)
	end
end

return AdminService
