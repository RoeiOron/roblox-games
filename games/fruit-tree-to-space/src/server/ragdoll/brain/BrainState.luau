--!strict
-- Names, moods, lines and how much each dummy trusts a player.

local AnalyticsService = game:GetService("AnalyticsService")

local BrainState: any = {}

-- RagdollService

BrainState.NAMES = {
	"Dan",
	"Asha",
	"Keiko",
	"Silvia",
	"Milo",
	"Bob",
	"Nina",
	"Theo",
	"Rosa",
	"Kai",
	"Lulu",
	"Omar",
	"Pip",
	"Greta",
	"Hugo",
	"Zara",
	"Benny",
	"Mira",
	"Otto",
	"Juno",
}
-- (a weighted bag: per 8 dummies about 3 Fighters, 2 Cowards, 1 Medic, 1 Joker, 1 Pacifist)
BrainState.KINDS = { "Fighter", "Coward", "Medic", "Fighter", "Joker", "Coward", "Pacifist", "Fighter" }
BrainState.ICON = { Fighter = "🥊", Coward = "😨", Medic = "🩺", Joker = "🤡", Pacifist = "🕊️" }
BrainState.LIMB_NAME =
	{ Head = "face", Torso = "belly", LArm = "left arm", RArm = "right arm", LLeg = "left leg", RLeg = "right leg" }

BrainState.LINES = {
	Hit = {
		Head = { "My nose! 😣", "Right in the face! 😖", "Not the face! 😫" },
		Torso = { "Oof! 😫", "My belly! 😣", "That hurt! 😖" },
		LArm = { "Ow, my arm! 😖", "Right in the arm! 😣", "I can't feel my fingers! 😫" },
		RArm = { "Ow, my arm! 😖", "Right in the arm! 😣", "I can't feel my fingers! 😫" },
		LLeg = { "My leg! 😣", "Ow ow ow! 🦵", "Not my knee! 😖" },
		RLeg = { "My leg! 😣", "Ow ow ow! 🦵", "Not my knee! 😖" },
	},
	Fighter = { "Oh, you wanna go? 😠", "I've been waiting for this! 😤", "You're gonna regret that! 😡" },
	Coward = { "AAAH! Help! 😱", "Don't hurt me! 😨", "Mommy! 😭" },
	Pacifist = { "I don't fight... 🙏", "Why would you do that? 😢", "Violence is not the answer 🕊️" },
	Joker = { "Hah! Is that all? 😜", "That tickles! 😂", "Do it again! 🤪" },
	Medic = { "Hey! I'm a doctor! 😠", "I'm just here to help! 😣" },
	Down = { "Ouch... 😵", "Everything is spinning 💫", "Five more minutes... 😴" },
	Laugh = { "HAHAHA! 🤣", "Down they go! 😂", "Timber! 🤣" },
	Friend = { "Hey! Leave %s alone! 😡", "Hands off %s! 😠", "Leave my friend %s alone! 😤" },
	Grabbed = { "Put me down! 😨", "Whoa whoa whoa! 😱", "Stop swinging me! 😵" },
	Thrown = { "AAAAAAH! 😱", "Wheeeee! 🤪", "I can fly! 😵" },
	Up = { "I'm okay... 🥴", "That was not nice 😒", "Ow... 😣" },
	Medicing = { "Hang on %s, I got you! 🩺", "Don't worry %s, I'm a doctor! 🩺" },
	Thanks = { "Thanks, doc! ❤️", "I feel better! 😊" },
	Greet = { "Hi %s! 👋", "Hey %s! 😊", "Oh, a visitor! 👋", "Welcome, %s! 😄" },
	Idle = {
		"Nice weather today ☀️",
		"Have you seen how tall that tree is? 🌳",
		"I heard there are bugs around here 🐛",
		"Someone threw me SO far yesterday 😵",
		"Don't tell anyone... I'm scared of heights 😬",
		"I wonder what's up in space 🚀",
		"Who keeps punching us? 🤔",
		"I could really go for an apple 🍎",
	},
	Win = { "Take that! 👊", "And stay down! 😤" },
	Chopped = { "MY ARM!! 😱", "Where's my arm?! 😱", "MY LEG!! 😱", "I needed that! 😭" },
	DeadReact = {
		Coward = { "AAAH! They got %s! 😱", "%s?! RUN! 😱" },
		Fighter = { "You'll pay for %s! 😡", "Nobody does that to %s! 😤" },
		Medic = { "Oh no... %s! I can't fix that 😢" },
		Joker = { "...okay that's not funny 😨" },
		Pacifist = { "Why?! Poor %s 😭" },
	},
	NoLeg = { "I can only hop! 🦵", "Hop... hop... 😣" },
	NoLegs = { "I can't walk!! 😭", "Help me, I'm crawling! 😭" },
	HowAreYou = {
		Fighter = "Ready to fight! 😤",
		Coward = "Scared, as always 😨",
		Medic = "Healthy! Need a check-up? 🩺",
		Joker = "Never better! 🤪",
		Pacifist = "At peace 🕊️",
	},
	Intro = {
		Fighter = "I love a good fight 🥊",
		Coward = "Please be nice to me 😨",
		Medic = "I'm the doctor here 🩺",
		Joker = "The funniest dummy around 🤡",
		Pacifist = "I don't fight 🕊️",
	},
	GiveUp = { "Hmph. 😤", "Next time... 😠", "Yeah, run away! 😤" },
}

function BrainState.pick(list: { string }): string
	return list[math.random(1, #list)]
end

BrainState.st = {} -- [dummy] = { name, kind, friend, lastSay, busy, fight, healedBy }
BrainState.trust = {} -- [dummy] = { [Player] = number }: nice words +, hits
function BrainState.trustOf(d: Model, p: Player): number
	local t = BrainState.trust[d]
	return t and t[p] or 0
end
function BrainState.addTrust(d: Model, p: Player, n: number)
	BrainState.trust[d] = BrainState.trust[d] or {}
	BrainState.trust[d][p] = math.clamp(BrainState.trustOf(d, p) + n, -6, 6)
end
BrainState.greeted = {} -- [Player] = { [dummy] = os.clock() }
BrainState.lastGreet = {} -- [Player] = os.clock()

function BrainState.rootOf(m: Model): BasePart?
	return m:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function BrainState.down(d: Model): boolean
	return d:GetAttribute("Ragdolled") == true or d:GetAttribute("GettingUp") == true
end

function BrainState.say(d: Model, text: string, force: boolean?)
	local s = BrainState.st[d]
	if not s or not d.Parent then
		return
	end
	if not force and os.clock() - (s.lastSay or 0) < 1.3 then
		return
	end
	s.lastSay = os.clock()
	d:SetAttribute("Say", text .. "\t" .. string.format("%.3f", os.clock()))
end

function BrainState.logEvent(player: Player, name: string)
	local fields = {
		[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "Tree "
			.. tostring(player:GetAttribute("TreeTier") or "?"),
	}
	pcall(AnalyticsService.LogCustomEvent, AnalyticsService, player, name, 1, fields)
end

-- (each dummy reset brings the same names in a new mix)
BrainState.nameShift = math.random(0, #BrainState.NAMES - 1)

return BrainState
