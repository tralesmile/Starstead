extends BaseTest

const ADDED := ["dog_bark", "build_thud", "thief_sting", "freight_spool", "freight_liftoff",
	"stalker_growl", "stalker_thump", "gust_warn", "gust_blow"]

func test_new_sounds_have_sane_audio() -> void:
	for n in ADDED:
		var b := SfxSynth.samples(n)
		var seconds := b.size() / 2.0 / SfxSynth.RATE
		check(seconds > 0.1 and seconds <= 2.0, "%s duration %.2f" % [n, seconds])
		var top := 0
		for i in b.size() / 2:
			top = maxi(top, absi(b.decode_s16(i * 2)))
		check(top > 6000 and top <= 22000, "%s soft but audible peak %d" % [n, top])
		check(Sfx.MIN_INTERVAL.has(n), n + " rate limited")

func test_distance_gain() -> void:
	check_eq(SfxSynth.distance_gain(0.0, 60.0, 360.0), 1.0)
	check_eq(SfxSynth.distance_gain(60.0, 60.0, 360.0), 1.0)
	check_eq(SfxSynth.distance_gain(210.0, 60.0, 360.0), 0.25)
	check_eq(SfxSynth.distance_gain(360.0, 60.0, 360.0), 0.0)
	check_eq(SfxSynth.distance_gain(900.0, 60.0, 360.0), 0.0)

func test_thud_pitch_by_material() -> void:
	check_eq(BuildFeel.thud_pitch({"wood": 4}), BuildFeel.THUD_WOOD)
	check_eq(BuildFeel.thud_pitch({"stone": 20, "wood": 6}), BuildFeel.THUD_STONE)
	check_eq(BuildFeel.thud_pitch({"wood": 6, "iron_bar": 2}), BuildFeel.THUD_STONE)
	check_eq(BuildFeel.thud_pitch({"wood": 12, "stone": 8}), BuildFeel.THUD_WOOD)
	check_eq(BuildFeel.thud_pitch({"fibre": 1}), BuildFeel.THUD_WOOD)
