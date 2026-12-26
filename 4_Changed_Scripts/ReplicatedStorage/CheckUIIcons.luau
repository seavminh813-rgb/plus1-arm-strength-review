--!strict
-- Curated subset of stud-ui-clean-roblox/src/CheckUIIcons.luau (100% verified exact rbxassetid entries)
local FLAT: { [string]: string } = {
	["Currency/Cash/Golden Cash 1st Outline"] = "rbxassetid://89267825858001",
	["Currency/Cash/Green Cash 1st Outline"] = "rbxassetid://88694661500877",
	["Currency/Coin/Golden Coin 1st Outline"] = "rbxassetid://81781760189273",
	["Item/Book/Blue Book 1st Outline"] = "rbxassetid://116366045684496",
	["Item/Box/Box 1st Outline"] = "rbxassetid://83533863003498",
	["Item/Box/Golden Box 1st Outline"] = "rbxassetid://139143761498395",
	["Item/Calendar/Calendar 1st Outline"] = "rbxassetid://133003669234880",
	["Item/Calendar/Golden Calendar 1st Outline"] = "rbxassetid://108530512333137",
	["Item/Clock/Clock 1st Outline"] = "rbxassetid://77081812380832",
	["Item/Clock/Golden Clock 1st Outline"] = "rbxassetid://138525712797372",
	["Item/Crown/Crown 1st Outline"] = "rbxassetid://99075977473111",
	["Item/Gift/Purple Gift 1st Outline"] = "rbxassetid://104176064095987",
	["Item/Gift/Red Gift 1st Outline"] = "rbxassetid://117389287600152",
	["Item/Hammer/Hammer 1st Outline"] = "rbxassetid://79800053259788",
	["Item/Lock/Lock 1st Outline"] = "rbxassetid://99673707827333",
	["Item/Lock/Unlock 1st Outline"] = "rbxassetid://71985461015542",
	["Item/Medal/Golden Medal 1st Outline"] = "rbxassetid://101110170593107",
	["Item/Scroll/Diamond Scroll 1st Outline"] = "rbxassetid://103636225347436",
	["Item/Scroll/Golden Scroll 1st Outline"] = "rbxassetid://135470165395528",
	["Item/Shield/Shield 1st Outline"] = "rbxassetid://116965577082727",
	["Item/Sword/Sword 1st Outline"] = "rbxassetid://115124820780410",
	["Item/Trophy/Golden Trophy 1st Outline"] = "rbxassetid://85191169051998",
	["Item/Trophy/Silver Trophy 1st Outline"] = "rbxassetid://76769181539986",
	["Main/Fire/Fire 1st Outline"] = "rbxassetid://132160586991855",
	["Main/Fire/Purple Fire 1st Outline"] = "rbxassetid://121510550912176",
	["Main/Lighting/Blue Lighting 1st Outline"] = "rbxassetid://117522200604233",
	["Main/Lighting/Green Lighting 1st Outline"] = "rbxassetid://98479825251013",
	["Main/Lighting/Lighting 1st Outline"] = "rbxassetid://127328968787687",
	["Main/Lighting/Purple Lighting 1st Outline"] = "rbxassetid://80448833302487",
	["Main/Lighting/Red Lighting 1st Outline"] = "rbxassetid://106964734369739",
	["Main/Rebirth and Auto Open/Auto Open 1st Outline"] = "rbxassetid://100932858775797",
	["Main/Rebirth and Auto Open/Rebirth 1st Outline"] = "rbxassetid://79642633995767",
	["Main/Shopping Cart/Red Shopping Cart 1st Outline"] = "rbxassetid://118530114512540",
	["Main/Star/Blue Star 1st Outline"] = "rbxassetid://82827003527279",
	["Main/Star/Golden Star 1st Outline"] = "rbxassetid://105103627769338",
	["Main/Upgrade/Golden Upgrade 1st Outline"] = "rbxassetid://140548642217127",
	["Main/Upgrade/Green Upgrade 1st Outline"] = "rbxassetid://120868141819368",
	["Nature/Leaf/Golden Leaf 1st Outline"] = "rbxassetid://88748821950417",
	["Nature/Leaf/Leaf 1st Outline"] = "rbxassetid://134887518393689",
	["Nature/Planet/Golden Planet 1st Outline"] = "rbxassetid://73190836728795",
	["Nature/Planet/Green Planet 1st Outline"] = "rbxassetid://72536871963726",
	["Nature/Planet/Hell Planet 1st Outline"] = "rbxassetid://101152988152621",
	["UI/Checkmark/Checkmark 1st Outline"] = "rbxassetid://75340450258025",
	["UI/Plus/Plus Black"] = "rbxassetid://126154074031322",
	["UI/Plus/Plus White"] = "rbxassetid://74804085353767",
	["UI/X/X 1st Outline"] = "rbxassetid://95601809727413",
}

local Icons = {}
Icons.Flat = FLAT

function Icons.Get(path: string): string
	local exact = FLAT[path]
	if exact then return exact end
	warn("[CheckUIIcons] Unknown icon path:", path)
	return ""
end

return Icons
