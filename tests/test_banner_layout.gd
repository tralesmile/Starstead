extends BaseTest

func test_banner_never_covers_the_hud_panel() -> void:
	for lines in [1, 2, 3, 4]:
		var r := BannerLayout.rect(640.0, lines, false)
		check(r.position.x >= BannerLayout.HUD_RIGHT + 4.0, "starts right of the HUD")
		check(r.end.x <= 640.0 - 2.0, "stays on screen")

func test_banner_drops_under_a_busy_top_right() -> void:
	check(BannerLayout.rect(640.0, 2, true).position.y > BannerLayout.rect(640.0, 2, false).position.y, "moves down")

func test_every_story_line_fits_in_four_lines() -> void:
	var d: Dictionary = DataDB.load_json("story")
	var longest := 0
	for q in d.get("quests", []):
		for s in q.get("steps", []):
			for k in ["say", "say_street"]:
				if s.has(k):
					longest = maxi(longest, Dialogue.wrap(String(s[k]) + "  (+$5000)", BannerLayout.chars(640.0)).size())
	check(longest >= 1 and longest <= 4, "longest story banner is %d lines" % longest)
