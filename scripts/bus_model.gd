class_name BusModel
extends RefCounted
## Pure bus network rules (Earth fast travel, PLAN E12): stops at the main places, distance fares (a money sink),
## a bus every 30 minutes from 06:00 to 22:30, ride time by distance. From 23:00 a night bus runs hourly at a
## higher fare between a few stops; its last departure (00:00) lands you well before the 02:00 pass-out.

const FIRST_HOUR := 6
const LAST_HOUR := 23          # no departures from 23:00 on
const INTERVAL := 30           # minutes between buses
const CELLS_PER_MIN := 4.5     # bus speed
const MIN_FARE := 5
const NIGHT_INTERVAL := 60     # night bus: on the hour from 23:00
const NIGHT_FIRST_MIN := (LAST_HOUR - FIRST_HOUR) * 60   # 23:00 as minutes since 06:00
const NIGHT_LAST_MIN := (24 - FIRST_HOUR) * 60           # 00:00, the last bus of the night
const NIGHT_STOPS := ["home", "city", "harbour"]
const NIGHT_SURCHARGE := 5     # night fare = day fare x 1.5 + this

static func make_stops(cave_mouth: Vector2i, hubs: Dictionary, workshop: Vector2i) -> Array:
	## {id, name, cell}; every stop stands a couple of cells off the place it serves, beside the road.
	var out: Array = [
		{"id": "home", "name": "Homestead", "cell": workshop + Vector2i(3, 2)},
		{"id": "city", "name": "Port Halden", "cell": Vector2i(195, 5)},       # city centre, east side of the avenue
		{"id": "city_bank", "name": "Halden Bank", "cell": Vector2i(183, 3)},
		{"id": "city_garage", "name": "Hospital & Garage", "cell": Vector2i(203, 3)},
		{"id": "city_hall", "name": "Town Hall", "cell": Vector2i(186, -9)},     # on the verge south of the north street
		{"id": "harbour", "name": "Halden Harbour", "cell": HarbourModel.BOARD + Vector2i(-3, -1)},
		{"id": "circuit", "name": "Race Circuit", "cell": CircuitModel.START_CELL + Vector2i(3, 2)}]
	if cave_mouth.x != RoadNet.NO_CELL:
		out.append({"id": "mine", "name": "Mine", "cell": cave_mouth + Vector2i(-3, 2)})
	for id in ["farmland", "lumber", "vance"]:
		if hubs.has(id):
			var nm: String = {"farmland": "Halden Farmland", "lumber": "Lumber Camp", "vance": "Vance Aerospace"}[id]
			out.append({"id": id, "name": nm, "cell": Vector2i(hubs[id]) + Vector2i(2, 1)})
	return out

static func shelter_cells(cell: Vector2i) -> Array[Vector2i]:
	## The ground a shelter stands on: two cells wide.
	var out: Array[Vector2i] = [cell, cell + Vector2i(1, 0)]
	return out

static func arrive_pos(cell: Vector2i) -> Vector2:
	## Pixel position where you step off, just in front of the shelter.
	return (Vector2(cell) + Vector2(1.0, 1.8)) * 32.0

static func night_fare(a: Vector2i, b: Vector2i) -> int:
	return int(fare(a, b) * 1.5) + NIGHT_SURCHARGE

static func next_departure(minutes_since_6: float) -> Dictionary:
	## The next bus you can catch: {dep (minutes since 06:00), wait, night}, or {} once the last night bus has left.
	var now := minutes_since_6 - 0.001
	var dep := int(ceil(now / INTERVAL)) * INTERVAL
	var night := dep >= NIGHT_FIRST_MIN
	if night:
		dep = maxi(NIGHT_FIRST_MIN, int(ceil(now / NIGHT_INTERVAL)) * NIGHT_INTERVAL)
		if dep > NIGHT_LAST_MIN:
			return {}
	return {"dep": dep, "wait": maxi(0, int(ceil(float(dep) - minutes_since_6 - 0.001))), "night": night}

static func serves(stop_id: String, night: bool) -> bool:
	return not night or stop_id in NIGHT_STOPS

static func prompt(stop_id: String, minutes_since_6: float) -> String:
	## The line shown while you stand at a stop.
	var nx := next_departure(minutes_since_6)
	if nx.is_empty():
		return "Bus stop: no more buses until 06:00"
	if not serves(stop_id, nx["night"]):
		return "Bus stop: no night bus from here"
	return "{interact}: Take the %s (next in %d min)" % ["night bus" if nx["night"] else "bus", nx["wait"]]

static func closed_message(stop_id: String, minutes_since_6: float) -> String:
	## Why the menu will not open here, or "" when a bus is coming.
	var nx := next_departure(minutes_since_6)
	if nx.is_empty():
		return "The last night bus has gone - buses start again at 06:00"
	if not serves(stop_id, nx["night"]):
		return "Night bus calls only at Homestead, Port Halden and Halden Harbour"
	return ""

static func footer(night: bool) -> String:
	if night:
		return "Night bus: 23:00 and 00:00 only. Night fare, 3 stops."
	return "Fares by distance. Every 30 min, 06:00-22:30; night bus later."

static func fare(a: Vector2i, b: Vector2i) -> int:
	return MIN_FARE + int(Vector2(a - b).length() / 9.0)

static func ride_minutes(a: Vector2i, b: Vector2i) -> int:
	return maxi(5, int(Vector2(a - b).length() / CELLS_PER_MIN))

static func in_service(minutes_since_6: float) -> bool:
	## Departures run from 06:00 up to (not including) 23:00.
	var h := FIRST_HOUR + int(minutes_since_6) / 60
	return h >= FIRST_HOUR and h < LAST_HOUR

static func wait_minutes(minutes_since_6: float) -> int:
	## Minutes until the next departure (buses leave on the hour and half hour).
	var m := fposmod(minutes_since_6, float(INTERVAL))
	return 0 if m < 0.001 else int(ceil(float(INTERVAL) - m))

static func options(stops: Array, here: String, money: int, open_cb: Callable, night: bool = false) -> Array:
	## One row per other stop: {id, name, fare, minutes, ok, why}. `open_cb(cell)` is false inside a story-locked region.
	## At night only the night stops are listed, at the night fare (and nothing from any other stop).
	if not serves(here, night):
		return []
	var from := Vector2i.ZERO
	for s in stops:
		if s["id"] == here:
			from = s["cell"]
	var out: Array = []
	for s in stops:
		if s["id"] == here or not serves(s["id"], night):
			continue
		var f := night_fare(from, s["cell"]) if night else fare(from, s["cell"])
		var row := {"id": s["id"], "name": s["name"], "cell": s["cell"], "fare": f, "minutes": ride_minutes(from, s["cell"]), "ok": true, "why": ""}
		if not open_cb.call(s["cell"]):
			row["ok"] = false
			row["why"] = "road closed"
		elif money < f:
			row["ok"] = false
			row["why"] = "need $%d" % f
		out.append(row)
	return out

static func quote(stops: Array, here: String, dest: String, money: int, open_cb: Callable, now: float) -> Dictionary:
	## The ticket as of this moment: the option row plus {arrive, night}, or {} if no bus goes there any more.
	var nx := next_departure(now)
	if nx.is_empty():
		return {}
	var from := Vector2i.ZERO
	for s in stops:
		if s["id"] == here:
			from = s["cell"]
	for row in options(stops, here, money, open_cb, nx["night"]):
		if row["id"] == dest:
			row["night"] = nx["night"]
			row["arrive"] = arrival_minutes(now, from, row["cell"])
			return row
	return {}

static func nearest_stop(stops: Array, cell: Vector2, reach: float) -> Dictionary:
	var best := {}
	var bd := reach
	for s in stops:
		var d := cell.distance_to(Vector2(s["cell"]) + Vector2(0.5, 0.5))
		if d <= bd:
			bd = d
			best = s
	return best

static func arrival_minutes(now: float, from: Vector2i, to: Vector2i) -> float:
	## Clock minutes (since 06:00) when you step off.
	## Callers must check next_departure(now) first: with no bus left this returns `now`.
	var nx := next_departure(now)
	if nx.is_empty():
		return now
	return now + float(int(nx["wait"]) + ride_minutes(from, to))
