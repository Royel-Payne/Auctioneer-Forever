local wow, addon = require("support.wow"), require("support.addon")

-- Each auction house keeps its own prices (house_key_spec). The tooltip shows the current
-- house's price, then the same item at this server's other houses that have scans.
describe("tooltip price at the other auction houses", function()
	local env, A, tooltip, lines
	local STATS = {files = {"Auctioneer_Stats_OverTime/Main.lua"}}

	local function hover(itemID)
		lines = {}
		local tt = wow.null()
		rawset(tt, "AddLine", function(_, text, money) table.insert(lines, {text = text, money = money}) end)
		tooltip:DisplayTooltip("item", tt, wow.null(), nil, 1, "Item", wow.link(itemID), 1)
	end

	local function line(prefix)
		for _, l in ipairs(lines) do
			if l.text:find(prefix, 1, true) then return l end
		end
	end

	-- Scans the goblin house, then the player's (Horde) house, and leaves the auction house.
	before_each(function()
		env = wow.install()
		env.npcFaction = nil                      -- boots with a goblin auction house open
		A = addon.boot(env, STATS)
		tooltip = A.module("Tooltip")
		A.scan({{itemID = 2589, minPrice = 900, totalQuantity = 20}})
		env.dispatch("AUCTION_HOUSE_CLOSED")
		env.npcFaction = "Horde"
		env.dispatch("AUCTION_HOUSE_SHOW")
		A.scan({{itemID = 2589, minPrice = 500, totalQuantity = 40},
		        {itemID = 4306, minPrice = 300, totalQuantity = 5}})
		env.dispatch("AUCTION_HOUSE_CLOSED")
	end)

	it("adds the neutral house's price under your own house's", function()
		hover(2589)
		assert.are.equal("Statistics:", lines[1].text)
		assert.are.equal(500, lines[2].money)
		local n = line("Neutral AH")
		assert.is_truthy(n)
		assert.are.equal(900, n.money)
	end)

	it("adds nothing for a house that never saw the item", function()
		hover(4306)
		assert.is_nil(line("Neutral AH"))
		assert.is_nil(line("Alliance AH"))
	end)

	it("shows your faction's house at a goblin auction house", function()
		env.npcFaction = nil
		env.dispatch("AUCTION_HOUSE_SHOW")
		hover(2589)
		assert.are.equal(900, lines[2].money)
		local h = line("Horde AH")
		assert.is_truthy(h)
		assert.are.equal(500, h.money)
		assert.is_nil(line("Neutral AH"))
	end)
end)
