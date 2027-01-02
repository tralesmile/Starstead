class_name GoalText
extends RefCounted
## One-line "what should I do now" hint under the HUD (playtest 2026-11-18: no goal was visible in the first 30 seconds).

static func shown(toast: String, banner_t: float, racing: bool) -> bool:
	## The goal line shares its spot with messages and story banners, and is only noise behind a race.
	return toast == "" and banner_t <= 0.0 and not racing

static func current(tilled: int, planted: int, day: int, money: int, city_seen: bool, bank: int = 0, story: String = "", can_owned: bool = true, due_day: int = 0, debt_left: int = 0) -> String:
	if tilled == 0 and planted == 0 and day <= 1:
		return "Goal: press 1 for the hoe and click grass to till a field"
	if planted == 0 and day <= 1:
		return "Goal: press 3 (seeds) and click the tilled soil to plant"
	if day <= 1 and not can_owned:
		return KeyBinds.fill("Goal: chop a tree (5), then press {craft} to craft a can")
	if day <= 1:
		return KeyBinds.fill("Goal: water (2), fish at the dock (7), sleep in bed ({interact})")
	var pressing := debt_line(day, due_day, debt_left)
	if pressing != "":
		return pressing
	if story != "":
		return story
	if not city_seen and (money >= 600 or day >= 4):
		return "Goal: follow the road east to Port Halden (bank, hospital, shops)"
	if money < 1500:
		return "Goal: harvest crops and sell at the stall; the Vance debt waits"
	if bank == 0 and city_seen:
		return "Goal: save money at Halden Bank for interest"
	return ""

static func debt_line(day: int, due: int, left: int) -> String:
	## Vance deadline pressure: within 7 days of the due day (or past it) the goal line names the sum and the days left.
	if left <= 0 or due <= 0 or due - day > 7:
		return ""
	if day > due:
		return "Goal: pay Vance $%d at the Town Hall, late fees are growing" % left
	if day == due:
		return "Goal: pay Vance $%d at the Town Hall TODAY" % left
	return "Goal: pay Vance $%d at the Town Hall, %d day%s left" % [left, due - day, "" if due - day == 1 else "s"]
