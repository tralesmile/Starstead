class_name CityActions
extends RefCounted
## Runs a Port Halden counter action (bank, hospital, police desk, shop, cafe, town hall). `m` is Main.

const HOOP_PROMPT := "{interact}: Street hoops 3-on-3 (one money game a day)"

static func prompt(action: String) -> String:
	match action:
		"shop": return KeyBinds.fill("{interact}: Browse the shop")
		"bank": return KeyBinds.fill("{interact}: Deposit cash ($%d in the bank)   Shift+{interact}: withdraw" % GameState.bank_balance)
		"heal": return KeyBinds.fill("{interact}: Treatment ($%d)" % CityServices.heal_cost(GameState.energy.value))
		"fine": return KeyBinds.fill("{interact}: Pay off the police (wanted)")
		"coffee": return KeyBinds.fill("{interact}: Buy a coffee ($%d)" % CityServices.COFFEE_PRICE)
		"business": return CityActions.business_prompt()
		"notice": return KeyBinds.fill("{interact}: Read the notice board")
		"huntlicence": return CityActions.licence_prompt()
		"upgrade": return KeyBinds.fill("{interact}: Farmhouse builder (pack, kitchen, cellar upgrades)")
		"debt": return KeyBinds.fill("{interact}: Pay the Vance debt ($%d left; Shift+{interact} pays all you can)" % GameState.story.debt_left(GameState.debt_paid) if GameState.story.debt_left(GameState.debt_paid) > 0 else "The Vance ledger is closed: debt cleared")
		"hoops": return KeyBinds.fill("{interact}: Free throws (10 shots)")
		"ring": return KeyBinds.fill("{interact}: Box a bout ($%d entry)" % SportsModel.BOUT_FEE)
		"licence": return KeyBinds.fill("{interact}: Circuit licence is owned" if GameState.licence else "{interact}: Buy the circuit licence ($%d)" % CircuitModel.LICENCE_PRICE)
		"pitch": return KeyBinds.fill("{interact}: Penalty shootout (5 kicks)")
		"league": return KeyBinds.fill("{interact}: Sunday League match day (round, table)")
		"streethoop": return KeyBinds.fill(HOOP_PROMPT)
		"derby": return KeyBinds.fill("{interact}: Animal derby ($%d entry, your best mount runs)" % DerbyModel.FEE)
		"bike": return KeyBinds.fill("{interact}: Bicycle criterium (3 laps, one paid race a day)")
	return ""

static func licence_prompt() -> String:
	var r: RangerModel = GameState.ranger
	var day: int = GameState.clock.day
	if r.licensed(day):
		return KeyBinds.fill("{interact}: Hunting licence valid %d more days (renew $%d)" % [r.days_left(day), RangerModel.LICENCE_COST])
	return KeyBinds.fill("{interact}: Buy a hunting licence ($%d, deer + boar, %d a day)" % [RangerModel.LICENCE_COST, RangerModel.BAG_LIMIT])

static func business_prompt() -> String:
	var b: BusinessModel = GameState.business
	if b.till > 0:
		return KeyBinds.fill("{interact}: Manager's desk (till $%d: collect, staff, menu, upgrade)" % b.till)
	if b.level == 0:
		return KeyBinds.fill("{interact}: Buy the cafe franchise ($%d)" % b.next_cost())
	return KeyBinds.fill("{interact}: %s manager's desk (till empty: staff, menu, upgrade)" % b.name_for_level())

static func run(m, action: String) -> void:
	match action:
		"business":
			var b: BusinessModel = GameState.business
			if b.level > 0 and m.cafe_view != null:
				m.player.velocity = Vector2.ZERO
				m.player.move_v = Vector2.ZERO
				m.player.set_physics_process(false)
				m.cafe_view.open()
				return
			if b.till > 0 and not Input.is_key_pressed(KEY_SHIFT):
				var r := b.collect(GameState.money)
				GameState.money = r["cash"]
				GameState.bump("business_collects")
				m._say("Collected $%d from the %s" % [r["got"], b.name_for_level()])
				return
			var r := b.buy(GameState.money, GameState.rep_honest)
			if r["ok"]:
				GameState.money = r["cash"]
				m._say("%s ready! Takings now up to $%d a night" % [b.name_for_level(), BusinessModel.PROFIT[b.level]])
			else:
				match String(r["why"]):
					"rep": m._say("The bank wants honest reputation %d for a franchise loan" % BusinessModel.MIN_HONEST_REP)
					"cash": m._say("That costs $%d" % b.next_cost())
					_: m._say("The cafe is already a grand cafe")
		"shop":
			m.player.velocity = Vector2.ZERO
			m.player.move_v = Vector2.ZERO
			m.player.set_physics_process(false)
			m.shop.open(true)
		"bank":
			var r := CityServices.withdraw(GameState.money, GameState.bank_balance) if Input.is_key_pressed(KEY_SHIFT) else CityServices.deposit(GameState.money, GameState.bank_balance)
			GameState.money = r["cash"]
			GameState.bank_balance = r["bal"]
			if int(r["moved"]) == 0:
				m._say("Nothing to move. Balance $%d" % GameState.bank_balance)
			else:
				m._say("%s $%d. Balance $%d (%s)" % ["Withdrew" if Input.is_key_pressed(KEY_SHIFT) else "Deposited", r["moved"], GameState.bank_balance, CityServices.rate_note(GameState.rep_honest)])
		"heal":
			var r := CityServices.clinic(GameState.money, GameState.energy.value)
			if int(r["paid"]) == 0:
				m._say("You are fine, or too broke for treatment")
			else:
				GameState.money = r["cash"]
				GameState.energy.value = r["energy"]
				m._say("Treated for $%d. Energy %d" % [r["paid"], int(GameState.energy.value)])
		"fine":
			var st: int = m.police.stars()
			var r := CityServices.pay_fine(GameState.money, st, GameState.rep_honest)
			if st == 0:
				m._say("The desk sergeant has nothing on you")
			elif r["cleared"]:
				GameState.money = r["cash"]
				m.police.heat = 0.0
				m._say("Fine of $%d paid. Record cleared" % r["paid"])
			else:
				m._say("The fine is $%d. You cannot cover it" % WantedMath.fine(st))
		"coffee":
			var r := CityServices.coffee(GameState.money, GameState.energy.value)
			if r["ok"]:
				GameState.money = r["cash"]
				GameState.energy.value = r["energy"]
				m._say("Hot coffee. Energy %d" % int(GameState.energy.value))
			else:
				m._say("Not now (full energy or no change)")
		"hoops", "ring", "pitch":
			m.player.velocity = Vector2.ZERO
			m.player.move_v = Vector2.ZERO
			m.player.set_physics_process(false)
			if not m.sports.open({"hoops": "hoops", "ring": "boxing", "pitch": "penalty"}[action]):
				m.player.set_physics_process(true)
		"league":
			m.player.velocity = Vector2.ZERO
			m.player.move_v = Vector2.ZERO
			m.player.set_physics_process(false)
			m.football_view.rain = m.rain_today
			if not m.football_view.open():
				m.player.set_physics_process(true)
		"streethoop":
			m.player.velocity = Vector2.ZERO
			m.player.move_v = Vector2.ZERO
			m.player.set_physics_process(false)
			if not m.hoop_view.open():
				m.player.set_physics_process(true)
		"derby":
			m.player.velocity = Vector2.ZERO
			m.player.move_v = Vector2.ZERO
			m.player.set_physics_process(false)
			if not m.derby.open():
				m.player.set_physics_process(true)
		"bike":
			m.player.velocity = Vector2.ZERO
			m.player.move_v = Vector2.ZERO
			m.player.set_physics_process(false)
			m.bike_view.rain = m.rain_today
			if not m.bike_view.open():
				m.player.set_physics_process(true)
		"licence":
			var r := CircuitModel.licence_ok(GameState.licence, GameState.money)
			if r["ok"]:
				GameState.money = r["cash"]
				GameState.licence = true
				m._say("Circuit licence bought. Circuit races pay x%d" % CircuitModel.PRIZE_MULT)
			else:
				m._say("You already hold the licence" if r["why"] == "owned" else "The licence costs $%d" % CircuitModel.LICENCE_PRICE)
		"debt":
			m.story_view.event("ledger")
			var left := GameState.story.debt_left(GameState.debt_paid)
			if left == 0:
				m._say("Debt cleared. The clerk tips his hat")
			else:
				var r := GameState.story.pay_debt(GameState.money, GameState.debt_paid, Input.is_key_pressed(KEY_SHIFT))
				GameState.money = r["cash"]
				GameState.debt_paid = r["paid"]
				if int(r["moved"]) == 0:
					m._say("No cash for the ledger. $%d still owed" % left)
				else:
					m._say("Paid $%d to Vance. $%d still owed" % [r["moved"], GameState.story.debt_left(GameState.debt_paid)])
					m.story_view.poll(GameState.farm.crops_planted())
		"huntlicence":
			var r := GameState.ranger.buy(GameState.clock.day, GameState.money)
			if r["ok"]:
				GameState.money = r["cash"]
				m._say("Hunting licence stamped: valid %d days, %d big game a day" % [GameState.ranger.days_left(GameState.clock.day), RangerModel.BAG_LIMIT])
			else:
				m._say(String(r["why"]))
		"upgrade":
			m.player.velocity = Vector2.ZERO
			m.player.move_v = Vector2.ZERO
			m.player.set_physics_process(false)
			m.upgrade_view.open()
		"notice":
			m.story_view.event("notice")
			m._say("Notice board: Vance Aerospace is hiring. Halden Bank pays %d%% a day." % ReputationModel.bank_pct(GameState.rep_honest))
