extends BaseTest
## Run 131: day-1 goal lines fit one wrapped line (playtest 130: goal and hint stacked on the first frame).

func test_day_one_goals_do_not_wrap() -> void:
	for a in [[0, 0, true], [3, 0, true], [3, 3, false], [3, 3, true]]:
		var t: String = GoalText.current(a[0], a[1], 1, 0, false, 0, "", a[2])
		check(not HudText.wrap(t, 60).contains("\n"), t)
