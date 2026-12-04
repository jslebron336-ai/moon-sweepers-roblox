local Stations = {}

Stations.byId = {
	depot = { title = "01  DEPOT", action = "Sell lunar dust", detail = "Convert cargo to credits", icon = "↓", color = { 92, 238, 227 } },
	tools = { title = "02  TOOLS", action = "Upgrade sweeper", detail = "UPGRADE SWEEPER", icon = "✦", color = { 255, 187, 91 } },
	storage = { title = "03  BACKPACK", action = "Upgrade backpack", detail = "UPGRADE CARGO", icon = "▣", color = { 195, 172, 255 } },
	rebirth = { title = "04  REBIRTH", action = "Reset credits, gear & cargo", icon = "↻", color = { 204, 239, 128 } },
	drone = { title = "05  DRONES", action = "Open drone bay", detail = "Kestrel Mk I", icon = "◇", color = { 130, 227, 255 } },
	outfits = { title = "06  OUTFITS", action = "OUTFITS", detail = "Lunar Outfitters", icon = "★", color = { 255, 171, 145 } },
	dispatch = { title = "07  DISPATCH", action = "DISPATCH", detail = "DAILY REWARDS / GLOBAL RANKS", icon = "≡", color = { 146, 208, 255 } },
}

return Stations
