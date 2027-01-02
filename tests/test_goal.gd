extends BaseTest

func test_goal_progression() -> void:
	check(GoalText.current(0, 0, 1, 500, false).contains("hoe"), "start: till")
	check(GoalText.current(3, 0, 1, 500, false).contains("plant"), "tilled: plant")
	check(GoalText.current(3, 2, 1, 500, false).contains("sleep"), "planted: water + sleep")
	check(GoalText.current(3, 2, 2, 300, false).contains("stall"), "day 2: earn")
	check(GoalText.current(3, 2, 5, 300, false).contains("Port Halden"), "day 4+: go to the city")
	check(GoalText.current(3, 2, 5, 300, true).contains("stall"), "after the city: earn")
	check_eq(GoalText.current(3, 2, 9, 5000, true, 100), "", "late game: no nag")

func test_crops_planted() -> void:
	var f := FarmModel.new({})
	f.till(Vector2i(1, 1)); f.till(Vector2i(2, 1))
	check_eq(f.crops_planted(), 0)
	f.soil[Vector2i(1, 1)]["crop"] = "turnip"
	check_eq(f.crops_planted(), 1)

func test_needs_can() -> void:
	check(GoalText.current(3, 2, 1, 500, false, 0, "", false).contains("craft"), "no can: craft one")
	check(GoalText.current(3, 2, 1, 500, false, 0, "", true).contains("sleep"), "can: normal goal")

func test_goal_line_hides_behind_messages_and_races() -> void:
	check(GoalText.shown("", 0.0, false))
	check(not GoalText.shown("Crash!", 0.0, false))
	check(not GoalText.shown("", 1.0, false))
	check(not GoalText.shown("", 0.0, true), "racing")

func test_debt_pressure_line() -> void:
	check_eq(GoalText.debt_line(10, 28, 2000), "", "far from the deadline: no nag")
	check(GoalText.debt_line(21, 28, 2000).contains("7 days left"), "week out")
	check(GoalText.debt_line(27, 28, 500).contains("1 day left"), "singular")
	check(GoalText.debt_line(28, 28, 500).contains("TODAY"), "due day")
	check(GoalText.debt_line(30, 28, 500).contains("late fees"), "overdue")
	check_eq(GoalText.debt_line(27, 28, 0), "", "cleared: silent")
	check(GoalText.current(3, 2, 25, 300, true, 0, "story line", true, 28, 900).contains("Vance"), "pressure beats the story line")
