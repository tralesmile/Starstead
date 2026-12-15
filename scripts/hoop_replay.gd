class_name HoopReplay
extends GoalReplay
## Slow-motion replay of a streetball bucket: the same recorder and playback as the football GoalReplay
## (match-tick time stamps, so the display's frame rate does not matter), capturing the HoopMatch poses.

## A copy of everything the court view draws: players (with their jump height, throw and stun) and the ball.
static func capture_hoop(m: HoopMatch) -> Dictionary:
	var players: Array = []
	for i in m.players.size():
		var p: Dictionary = m.players[i]
		players.append({"has": m.owner == i, "team": p["team"], "role": p["role"], "pos": p["pos"], "vel": p["vel"], "face": p["face"],
			"run": p["run"], "z": p["z"], "throw": p["throw"], "stun": p["stun"], "meter": -1.0})
	return {"t": m.ticks * HoopMatch.TICK, "players": players,
		"ball": {"pos": m.ball.pos, "vel": m.ball.vel, "z": m.ball.z, "roll": m.ball.spin}}

## Call after every HoopMatch.update(). The bucket itself comes from the frame the match set aside.
func record_hoop(m: HoopMatch) -> void:
	if not m.score_frame.is_empty():
		push(m.score_frame)
		m.score_frame = {}
	elif m.pause <= 0.0 and not m.finished:
		push(capture_hoop(m))
