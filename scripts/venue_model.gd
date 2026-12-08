class_name VenueModel
extends RefCounted
## Pure rules for the sports venues you build (data/venues.json). A venue is a station (hoop, goal or punch bag) with
## enough of its own playing surface joined to it. Bleachers nearby are seats you can sell on a weekly match day.

const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const LIMIT := 96

static var _cache: Dictionary = {}

static func data() -> Dictionary:
	if _cache.is_empty():
		_cache = DataDB.load_json("venues")
	return _cache

static func rules() -> Dictionary:
	return data()["rules"]

static func type_of_station(piece: String) -> String:
	for id in data()["types"]:
		if data()["types"][id]["station"] == piece:
			return id
	return ""

static func _is_surface(placed: Dictionary, under: Dictionary, c: Vector2i, surface: String) -> bool:
	return String(placed.get(c, "")) == surface or String(under.get(c, "")) == surface

## The playing surface joined to a station (furniture standing on the surface still counts as surface).
static func surface_cells(placed: Dictionary, under: Dictionary, station: Vector2i, surface: String) -> Dictionary:
	var seen := {}
	var q: Array = [station]
	while not q.is_empty() and seen.size() < LIMIT:
		var c: Vector2i = q.pop_back()
		for d in DIRS:
			var n: Vector2i = c + d
			if not seen.has(n) and _is_surface(placed, under, n, surface):
				seen[n] = true
				q.append(n)
	if _is_surface(placed, under, station, surface):
		seen[station] = true
	return seen

## The pixel rectangle covering a set of surface cells.
static func bounds_px(cells: Dictionary) -> Rect2:
	var r := Rect2()
	var first := true
	for c: Vector2i in cells:
		var t := Rect2(Vector2(c) * 32.0, Vector2(32, 32))
		r = t if first else r.merge(t)
		first = false
	return r

## Pieces of one kind within `reach` tiles (square distance) of any venue cell.
static func nearby(placed: Dictionary, cells: Dictionary, piece: String, reach: int) -> Array:
	var out := []
	for p in placed:
		if placed[p] != piece:
			continue
		for c in cells:
			if absi(p.x - c.x) <= reach and absi(p.y - c.y) <= reach:
				out.append(p)
				break
	return out

## Everything about the venue whose station stands on `station`; {} when that is not a venue station.
static func judge(placed: Dictionary, under: Dictionary, station: Vector2i) -> Dictionary:
	var type := type_of_station(String(placed.get(station, "")))
	if type == "":
		return {}
	var def: Dictionary = data()["types"][type]
	var cells := surface_cells(placed, under, station, def["surface"])
	var near := cells.duplicate()
	near[station] = true
	var reach := int(rules()["stand_range"])
	return {"type": type, "station": station, "cells": cells, "valid": cells.size() >= int(def["min_tiles"]),
		"missing": maxi(0, int(def["min_tiles"]) - cells.size()),
		"stands": nearby(placed, near, "bleacher", reach), "lamps": nearby(placed, near, "lamp", reach).size()}

static func find_venues(placed: Dictionary, under: Dictionary) -> Array:
	var out := []
	for c in placed:
		if type_of_station(String(placed[c])) != "":
			out.append(judge(placed, under, c))
	return out

## "" when a match day can start, else "week" (already held), "early", "dark" or "tired".
static func why_not_match(day: int, hour: float, last_day: int, lamps: int, energy: float) -> String:
	var r := rules()
	if last_day > 0 and day - last_day < int(r["cooldown_days"]):
		return "week"
	if hour < float(r["open_hour"]):
		return "early"
	var shut := float(r["late_hour"]) if lamps >= int(r["lamps_for_night"]) else float(r["dusk_hour"])
	if hour >= shut:
		return "dark"
	return "tired" if energy <= float(r["energy"]) else ""

static func why_text(why: String, day: int, last_day: int) -> String:
	match why:
		"week":
			return "The village comes once a week: next match day in %d days." % (int(rules()["cooldown_days"]) - (day - last_day))
		"early":
			return "Nobody turns out before %d:00." % int(rules()["open_hour"])
		"dark":
			return "Too dark for a crowd. %d lamp posts by the venue keep it open late." % int(rules()["lamps_for_night"])
		"tired":
			return "Too tired to put on a show."
	return ""

## Ticket money. `score` is 0..1, how well you played in front of them.
static func takings(type: String, stands: int, score: float) -> int:
	var def: Dictionary = data()["types"][type]
	var seats := mini(stands, int(rules()["max_seats"]))
	var gate := float(def["base"]) + float(def["per_seat"]) * seats
	return roundi(gate * (1.0 + float(rules()["show_bonus"]) * clampf(score, 0.0, 1.0)))
