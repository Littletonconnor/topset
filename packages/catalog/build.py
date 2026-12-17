"""Builds the seed exercise catalog. Edit the rows below, then re-run."""
import csv, json, re, sys
from collections import Counter

OUT = sys.argv[1]

MUSCLES = {
    "chest", "upper_chest", "front_delts", "side_delts", "rear_delts", "lats", "upper_back",
    "traps", "lower_back", "biceps", "brachialis", "forearms", "triceps", "abs", "obliques",
    "glutes", "quads", "hamstrings", "adductors", "abductors", "calves", "tibialis",
    "hip_flexors", "neck", "cardio",
}

# movement pattern -> icon category (ids agreed with the design thread)
PATTERNS = {
    "horizontal_push": "horizontal-press", "incline_push": "incline-press",
    "decline_push": "horizontal-press", "vertical_push": "vertical-press", "dip": "dip",
    "chest_fly": "fly", "pullover": "vertical-pull", "lateral_raise": "raise",
    "front_raise": "raise", "rear_delt_fly": "raise", "upright_row": "raise",
    "horizontal_pull": "horizontal-pull", "vertical_pull": "vertical-pull", "shrug": "shrug",
    "squat": "squat", "hinge": "hinge", "lunge": "lunge", "knee_extension": "leg-extension",
    "knee_flexion": "leg-curl", "hip_extension": "hip-thrust", "hip_abduction": "abduction",
    "hip_adduction": "abduction", "calf_raise": "calf-raise", "ankle_dorsiflexion": "calf-raise",
    "elbow_flexion": "curl", "elbow_extension": "triceps-extension", "wrist": "curl",
    "grip": "carry", "core_flexion": "core", "core_anti_extension": "core",
    "core_rotation": "core", "core_anti_rotation": "core", "core_lateral": "core",
    "carry": "carry", "neck": "core", "olympic": "hinge", "cardio": "cardio",
    "shoulder_rotation": "raise", "jump": "squat", "throw": "core",
}

# equipment -> (loading_type, icon equipment badge)
EQUIPMENT = {
    "barbell": ("barbell", "barbell"), "ez_bar": ("barbell", "barbell"),
    "trap_bar": ("barbell", "specialty-bar"), "safety_squat_bar": ("barbell", "specialty-bar"),
    "cambered_bar": ("barbell", "specialty-bar"), "swiss_bar": ("barbell", "specialty-bar"),
    "landmine": ("barbell", "barbell"), "smith_machine": ("machine", "smith"),
    "dumbbell": ("dumbbell", "dumbbell"), "kettlebell": ("dumbbell", "kettlebell"),
    "plate": ("dumbbell", "plate"), "cable": ("cable", "cable"),
    "machine": ("machine", "machine"), "plate_loaded_machine": ("machine", "machine"),
    "sled": ("machine", "other"), "bodyweight": ("bodyweight", "bodyweight"),
    "pullup_bar": ("bodyweight", "bodyweight"), "dip_bars": ("bodyweight", "bodyweight"),
    "rings": ("bodyweight", "bodyweight"), "band": ("bodyweight", "band"),
    "ab_wheel": ("bodyweight", "bodyweight"), "stability_ball": ("bodyweight", "bodyweight"),
    "ghd": ("bodyweight", "bodyweight"), "cardio_machine": ("time", "cardio"),
    "suspension_trainer": ("bodyweight", "bodyweight"), "climbing_rope": ("bodyweight", "bodyweight"),
    "medicine_ball": ("dumbbell", "other"), "sandbag": ("dumbbell", "other"),
    "atlas_stone": ("dumbbell", "other"), "tire": ("dumbbell", "other"),
    "farmers_handles": ("dumbbell", "other"), "battle_rope": ("time", "cardio"),
    "log_bar": ("barbell", "specialty-bar"), "axle_bar": ("barbell", "specialty-bar"),
    "yoke": ("barbell", "other"),
    # support equipment (never first in the list)
    "bench": None, "incline_bench": None, "decline_bench": None, "preacher_bench": None,
    "squat_rack": None, "box": None, "rope_attachment": None, "dip_belt": None,
    "roman_chair": ("bodyweight", "bodyweight"), "neck_harness": None,
}

TRACKING = {"weight_reps", "reps", "assisted_reps", "time", "weight_time", "distance_time", "weight_distance"}

rows = []

# Which scale a distance shows on (in the lifter's system): carries and sleds
# in yd or m, rowers, ski ergs and swims in m always, runs, walks and bikes in
# mi or km. A weighted walk measured in miles (a ruck) is long, and a sprint,
# measured in yards or metres, is short.
METRE_WORDS = ("rowing", "rower", "ski erg", "swim")
LONG_CARRIES = ("Ruck",)
SHORT_CARDIO = ("Sprint",)


def distance_unit(name, track):
    if track == "weight_distance":
        return "long" if name in LONG_CARRIES else "short"
    if track == "distance_time" and name in SHORT_CARDIO:
        return "short"
    if track == "distance_time":
        return "metres" if any(w in name.lower() for w in METRE_WORDS) else "long"
    return None


def X(name, pattern, prim, sec="", equip="barbell", aliases="", uni=False, iso=False,
      track=None, loading=None, ex_id=None):
    split = lambda s: [p.strip() for p in s.split(",") if p.strip()]
    eq = split(equip)
    lt, badge = EQUIPMENT[eq[0]]
    if loading:
        lt = loading
    if track is None:
        track = {"bodyweight": "reps", "time": "time"}.get(lt, "weight_reps")
    rows.append({
        "id": ex_id or re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-"),
        "name": name,
        "aliases": split(aliases),
        "movement_pattern": pattern,
        "primary_muscles": split(prim),
        "secondary_muscles": split(sec),
        "equipment": eq,
        "loading_type": lt,
        "mechanic": "isolation" if iso else "compound",
        "laterality": "unilateral" if uni else "bilateral",
        "tracking": track,
        "distance_unit": distance_unit(name, track),
        "icon": PATTERNS[pattern],
        "equipment_badge": badge,
    })

P = "chest"; FD = "front_delts"; T = "triceps"
# ---------------------------------------------------------------- CHEST
X("Barbell Bench Press", "horizontal_push", P, "front_delts,triceps", "barbell,bench", "bench press,flat bench,bench,bp,flat barbell press")
X("Paused Bench Press", "horizontal_push", P, "front_delts,triceps", "barbell,bench", "pause bench,competition bench,comp bench")
X("Wide-Grip Bench Press", "horizontal_push", P, "front_delts,triceps", "barbell,bench", "wide bench")
X("Spoto Press", "horizontal_push", P, "front_delts,triceps", "barbell,bench", "hover bench press")
X("Larsen Press", "horizontal_push", P, "front_delts,triceps", "barbell,bench", "feet-up bench press,legs-up bench")
X("Barbell Floor Press", "horizontal_push", P, "triceps,front_delts", "barbell", "floor press")
X("Pin Press", "horizontal_push", P, "triceps,front_delts", "barbell,squat_rack,bench", "bench pin press,dead bench")
X("Incline Barbell Bench Press", "incline_push", "upper_chest", "front_delts,triceps", "barbell,incline_bench", "incline bench,incline press,incline bb press")
X("Low-Incline Barbell Bench Press", "incline_push", "upper_chest,chest", "front_delts,triceps", "barbell,incline_bench", "low incline bench,low incline press,15 degree incline bench,slight incline bench")
X("Decline Barbell Bench Press", "decline_push", P, "triceps,front_delts", "barbell,decline_bench", "decline bench,decline press")
X("Reverse-Grip Bench Press", "horizontal_push", "upper_chest", "triceps,front_delts", "barbell,bench", "underhand bench press,supinated bench")
X("Swiss Bar Bench Press", "horizontal_push", P, "triceps,front_delts", "swiss_bar,bench", "football bar bench,multi-grip bar bench,neutral grip barbell bench")
X("Cambered Bar Bench Press", "horizontal_push", P, "front_delts,triceps", "cambered_bar,bench", "bow bar bench")
X("Smith Machine Bench Press", "horizontal_push", P, "front_delts,triceps", "smith_machine,bench", "smith bench")
X("Smith Machine Incline Bench Press", "incline_push", "upper_chest", "front_delts,triceps", "smith_machine,incline_bench", "smith incline,smith incline press")
X("Smith Machine Decline Bench Press", "decline_push", P, "triceps,front_delts", "smith_machine,decline_bench", "smith decline")
X("Dumbbell Bench Press", "horizontal_push", P, "front_delts,triceps", "dumbbell,bench", "db bench,flat dumbbell press,db press")
X("Incline Dumbbell Bench Press", "incline_push", "upper_chest", "front_delts,triceps", "dumbbell,incline_bench", "incline db press,incline dumbbell press")
X("Low-Incline Dumbbell Press", "incline_push", "upper_chest,chest", "front_delts,triceps", "dumbbell,incline_bench", "15 degree incline press,slight incline db press")
X("Decline Dumbbell Bench Press", "decline_push", P, "triceps,front_delts", "dumbbell,decline_bench", "decline db press")
X("Neutral-Grip Dumbbell Bench Press", "horizontal_push", P, "triceps,front_delts", "dumbbell,bench", "hammer grip db press")
X("Dumbbell Squeeze Press", "horizontal_push", P, "triceps,front_delts", "dumbbell,bench", "hex press,crush press")
X("Single-Arm Dumbbell Bench Press", "horizontal_push", P, "front_delts,triceps,obliques", "dumbbell,bench", "one arm db bench", uni=True)
X("Dumbbell Floor Press", "horizontal_push", P, "triceps,front_delts", "dumbbell", "db floor press")
X("Machine Chest Press", "horizontal_push", P, "front_delts,triceps", "machine", "chest press,seated chest press,selectorized chest press,machine bench press,leverage chest press")
X("Incline Machine Chest Press", "incline_push", "upper_chest", "front_delts,triceps", "machine", "incline chest press machine,leverage incline chest press")
X("Decline Machine Chest Press", "decline_push", P, "triceps,front_delts", "machine", "decline chest press machine,leverage decline chest press")
X("Plate-Loaded Chest Press", "horizontal_push", P, "front_delts,triceps", "plate_loaded_machine", "hammer strength chest press,iso-lateral chest press,converging chest press")
X("Plate-Loaded Incline Press", "incline_push", "upper_chest", "front_delts,triceps", "plate_loaded_machine", "hammer strength incline,iso-lateral incline press")
X("Plate-Loaded Decline Press", "decline_push", P, "triceps,front_delts", "plate_loaded_machine", "hammer strength decline")
X("Standing Cable Chest Press", "horizontal_push", P, "front_delts,triceps", "cable", "cable press,cable chest press")
X("Single-Arm Cable Chest Press", "horizontal_push", P, "front_delts,triceps,obliques", "cable", "one arm cable press", uni=True)
X("Push-Up", "horizontal_push", P, "front_delts,triceps,abs", "bodyweight", "pushup,press up,press-up")
X("Wide Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight", "wide grip push up")
X("Incline Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight,bench", "hands-elevated push up")
X("Decline Push-Up", "incline_push", "upper_chest", "front_delts,triceps", "bodyweight,bench", "feet-elevated push up")
X("Deficit Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight", "push up on handles,parallette push up")
X("Weighted Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight,plate", "plate push up,banded push up", track="weight_reps")
X("Archer Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight", "", uni=True)
X("Ring Push-Up", "horizontal_push", P, "front_delts,triceps,abs", "rings", "")
X("Chest Dip", "dip", P, "triceps,front_delts", "dip_bars", "dips,parallel bar dip,forward lean dip")
X("Weighted Chest Dip", "dip", P, "triceps,front_delts", "dip_bars,dip_belt", "weighted dips", track="weight_reps")
X("Assisted Dip", "dip", P, "triceps,front_delts", "machine", "assisted dip machine,gravitron dip", track="assisted_reps")
X("Ring Dip", "dip", P, "triceps,front_delts", "rings", "")
X("Dumbbell Fly", "chest_fly", P, "front_delts", "dumbbell,bench", "db fly,flat fly,dumbbell flye,chest fly", iso=True)
X("Incline Dumbbell Fly", "chest_fly", "upper_chest", "front_delts", "dumbbell,incline_bench", "incline fly,incline flye", iso=True)
X("Decline Dumbbell Fly", "chest_fly", P, "front_delts", "dumbbell,decline_bench", "decline fly", iso=True)
X("Cable Fly", "chest_fly", P, "front_delts", "cable", "cable crossover,standing cable fly,mid cable fly,cable flye,horizontal cable fly", iso=True)
X("High-to-Low Cable Fly", "chest_fly", P, "front_delts", "cable", "high cable crossover,lower chest fly,decline cable fly", iso=True)
X("Low-to-High Cable Fly", "chest_fly", "upper_chest", "front_delts", "cable", "low cable crossover,upper chest fly,incline cable fly", iso=True)
X("Seated Cable Fly", "chest_fly", P, "front_delts", "cable,bench", "bench cable fly,lying cable fly", iso=True)
X("Single-Arm Cable Fly", "chest_fly", P, "front_delts", "cable", "one arm cable crossover", uni=True, iso=True)
X("Pec Deck", "chest_fly", P, "front_delts", "machine", "machine fly,pec dec,butterfly,chest fly machine,pec fly", iso=True)
X("Dumbbell Pullover", "pullover", "chest,lats", "triceps", "dumbbell,bench", "db pullover,straight-arm pullover", iso=True)
X("Plate Svend Press", "horizontal_push", P, "front_delts", "plate", "svend press,plate squeeze press", iso=True)

# expansion 0.2: grips, unilateral, bands, suspension, calisthenics
X("Paused Incline Bench Press", "incline_push", "upper_chest", "front_delts,triceps", "barbell,incline_bench", "pause incline bench")
X("Close-Grip Incline Bench Press", "incline_push", "upper_chest,triceps", "front_delts", "barbell,incline_bench", "close grip incline press,narrow incline bench")
X("Board Press", "horizontal_push", P, "triceps,front_delts", "barbell,bench", "2 board press,3 board press,board bench press")
X("Guillotine Press", "horizontal_push", "chest,upper_chest", "front_delts,triceps", "barbell,bench", "neck press,guillotine bench press")
X("Smith Machine Low-Incline Press", "incline_push", "upper_chest,chest", "front_delts,triceps", "smith_machine,incline_bench", "smith low incline,smith 15 degree press")
X("Neutral-Grip Incline Dumbbell Press", "incline_push", "upper_chest", "triceps,front_delts", "dumbbell,incline_bench", "hammer grip incline db press,neutral incline press")
X("Single-Arm Incline Dumbbell Press", "incline_push", "upper_chest", "front_delts,triceps,obliques", "dumbbell,incline_bench", "one arm incline db press", uni=True)
X("Alternating Dumbbell Bench Press", "horizontal_push", P, "front_delts,triceps", "dumbbell,bench", "alternating db press")
X("Kettlebell Floor Press", "horizontal_push", P, "triceps,front_delts", "kettlebell", "kb floor press", uni=True)
X("Landmine Chest Press", "incline_push", "upper_chest", "front_delts,triceps", "landmine", "landmine squeeze press,two hand landmine press")
X("Single-Arm Machine Chest Press", "horizontal_push", P, "front_delts,triceps", "plate_loaded_machine", "one arm hammer strength press,iso-lateral press single arm", uni=True)
X("Incline Bench Cable Fly", "chest_fly", "upper_chest", "front_delts", "cable,incline_bench", "cable fly on incline bench", iso=True)
X("Single-Arm Pec Deck", "chest_fly", P, "front_delts", "machine", "one arm pec deck,single arm machine fly", uni=True, iso=True)
X("EZ-Bar Pullover", "pullover", "lats,chest", "triceps", "ez_bar,bench", "barbell pullover,bent-arm pullover", iso=True)
X("Band Chest Press", "horizontal_push", P, "front_delts,triceps", "band", "resistance band chest press,band press")
X("Band Chest Fly", "chest_fly", P, "front_delts", "band", "resistance band fly,band crossover", iso=True)
X("Suspension Push-Up", "horizontal_push", P, "front_delts,triceps,abs", "suspension_trainer", "trx push up,trx chest press")
X("Suspension Chest Fly", "chest_fly", P, "front_delts,abs", "suspension_trainer", "trx fly,trx chest fly", iso=True)
X("Kneeling Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight", "knee push up,modified push up")
X("Clap Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight", "plyo push up,explosive push up,plyometric push up")
X("Pseudo Planche Push-Up", "horizontal_push", "front_delts,chest", "triceps,abs", "bodyweight", "pppu,planche lean push up")
X("Dive Bomber Push-Up", "horizontal_push", P, "front_delts,triceps", "bodyweight", "hindu push up,dive bomber")
X("Single-Arm Push-Up", "horizontal_push", P, "front_delts,triceps,obliques", "bodyweight", "one arm push up", uni=True)
X("Straight Bar Dip", "dip", P, "triceps,front_delts", "pullup_bar", "bar dip,straight-bar dip")

X("Close-Grip Dumbbell Press", "horizontal_push", "triceps,chest", "front_delts", "dumbbell,bench", "close grip db press,neutral close grip press")
X("Plate-Loaded Wide Chest Press", "horizontal_push", P, "front_delts,triceps", "plate_loaded_machine", "hammer strength wide chest,iso-lateral wide chest press")
X("Banded Bench Press", "horizontal_push", P, "front_delts,triceps", "barbell,band,bench", "bench press with bands,band bench,accommodating resistance bench")
X("Spiderman Push-Up", "horizontal_push", P, "front_delts,triceps,obliques", "bodyweight", "spider-man push up")
X("Plank Push-Up", "horizontal_push", "triceps,abs", "chest,front_delts", "bodyweight", "up-down plank,plank up-down,plank walk-up")

# ---------------------------------------------------------------- SHOULDERS
X("Overhead Press", "vertical_push", FD, "side_delts,triceps,upper_back", "barbell", "ohp,military press,strict press,standing barbell press,shoulder press")
X("Seated Barbell Overhead Press", "vertical_push", FD, "side_delts,triceps", "barbell,bench", "seated military press,seated ohp")
X("Push Press", "vertical_push", FD, "triceps,side_delts,quads,glutes", "barbell", "")
X("Behind-the-Neck Press", "vertical_push", FD, "side_delts,triceps", "barbell", "btn press,behind the neck press")
X("Z Press", "vertical_push", FD, "triceps,abs,side_delts", "barbell", "seated floor press overhead")
X("Swiss Bar Overhead Press", "vertical_push", FD, "triceps,side_delts", "swiss_bar", "football bar overhead press,neutral grip ohp")
X("Smith Machine Overhead Press", "vertical_push", FD, "side_delts,triceps", "smith_machine,bench", "smith shoulder press,smith ohp")
X("Seated Dumbbell Shoulder Press", "vertical_push", FD, "side_delts,triceps", "dumbbell,bench", "db shoulder press,seated db press,dumbbell overhead press")
X("Standing Dumbbell Shoulder Press", "vertical_push", FD, "side_delts,triceps,abs", "dumbbell", "standing db press")
X("Arnold Press", "vertical_push", FD, "side_delts,triceps", "dumbbell,bench", "arnold dumbbell press")
X("Single-Arm Dumbbell Shoulder Press", "vertical_push", FD, "side_delts,triceps,obliques", "dumbbell", "one arm db press", uni=True)
X("Kettlebell Overhead Press", "vertical_push", FD, "side_delts,triceps,obliques", "kettlebell", "kb press,single arm kettlebell press", uni=True)
X("Machine Shoulder Press", "vertical_push", FD, "side_delts,triceps", "machine", "shoulder press machine,seated machine press,leverage shoulder press,machine military press")
X("Plate-Loaded Shoulder Press", "vertical_push", FD, "side_delts,triceps", "plate_loaded_machine", "hammer strength shoulder press,iso-lateral shoulder press")
X("Landmine Press", "vertical_push", FD, "upper_chest,triceps,obliques", "landmine", "single arm landmine press,standing landmine press", uni=True)
X("Half-Kneeling Landmine Press", "vertical_push", FD, "upper_chest,triceps,obliques", "landmine", "kneeling landmine press", uni=True)
X("Viking Press", "vertical_push", FD, "triceps,side_delts", "landmine", "landmine viking press,viking press machine")
X("Pike Push-Up", "vertical_push", FD, "triceps,side_delts", "bodyweight", "pike pushup")
X("Handstand Push-Up", "vertical_push", FD, "triceps,side_delts,traps", "bodyweight", "hspu,wall handstand push up")
X("Dumbbell Lateral Raise", "lateral_raise", "side_delts", "traps", "dumbbell", "lateral raise,side raise,db lateral,side lateral raise,laterals", iso=True)
X("Seated Dumbbell Lateral Raise", "lateral_raise", "side_delts", "traps", "dumbbell,bench", "seated lateral raise", iso=True)
X("Lean-Away Dumbbell Lateral Raise", "lateral_raise", "side_delts", "", "dumbbell", "leaning lateral raise,single arm lean away lateral", uni=True, iso=True)
X("Incline Y-Raise", "lateral_raise", "side_delts", "traps,rear_delts", "dumbbell,incline_bench", "chest-supported y raise,prone y raise", iso=True)
X("Cable Lateral Raise", "lateral_raise", "side_delts", "", "cable", "single arm cable lateral,cable side raise", uni=True, iso=True)
X("Cable Y-Raise", "lateral_raise", "side_delts", "traps,rear_delts", "cable", "cross-body cable y raise", iso=True)
X("Machine Lateral Raise", "lateral_raise", "side_delts", "", "machine", "lateral raise machine,delt machine", iso=True)
X("Barbell Upright Row", "upright_row", "side_delts", "traps,biceps", "barbell", "upright row")
X("EZ-Bar Upright Row", "upright_row", "side_delts", "traps,biceps", "ez_bar", "ez upright row")
X("Dumbbell Upright Row", "upright_row", "side_delts", "traps,biceps", "dumbbell", "db upright row")
X("Cable Upright Row", "upright_row", "side_delts", "traps,biceps", "cable", "rope upright row")
X("Dumbbell Front Raise", "front_raise", FD, "upper_chest", "dumbbell", "front raise,db front raise,front delt raise", iso=True)
X("Barbell Front Raise", "front_raise", FD, "upper_chest", "barbell", "bb front raise", iso=True)
X("Plate Front Raise", "front_raise", FD, "upper_chest", "plate", "plate raise", iso=True)
X("Cable Front Raise", "front_raise", FD, "upper_chest", "cable", "rope front raise", iso=True)
X("Reverse Pec Deck", "rear_delt_fly", "rear_delts", "upper_back", "machine", "rear delt fly machine,reverse fly machine,rear delt machine,reverse pec dec", iso=True)
X("Bent-Over Dumbbell Reverse Fly", "rear_delt_fly", "rear_delts", "upper_back", "dumbbell", "rear delt fly,bent over lateral raise,rear lateral raise,reverse fly,rear delt raise", iso=True)
X("Chest-Supported Reverse Fly", "rear_delt_fly", "rear_delts", "upper_back", "dumbbell,incline_bench", "incline reverse fly,prone rear delt raise", iso=True)
X("Cable Reverse Fly", "rear_delt_fly", "rear_delts", "upper_back", "cable", "rear delt cable fly,reverse cable crossover,cable rear delt fly", iso=True)
X("Single-Arm Cable Rear Delt Fly", "rear_delt_fly", "rear_delts", "upper_back", "cable", "cross-body cable rear delt raise", uni=True, iso=True)
X("Face Pull", "horizontal_pull", "rear_delts", "upper_back,traps", "cable,rope_attachment", "cable face pull,rope face pull")
X("Band Pull-Apart", "rear_delt_fly", "rear_delts", "upper_back", "band", "pull apart", iso=True)
X("Dumbbell Rear Delt Row", "horizontal_pull", "rear_delts", "upper_back,lats", "dumbbell,bench", "rear delt row,wide elbow db row", uni=True)

# expansion 0.2: presses, raises, rotator cuff, handstands
X("Dumbbell Push Press", "vertical_push", FD, "triceps,side_delts,quads", "dumbbell", "db push press")
X("Kettlebell Push Press", "vertical_push", FD, "triceps,side_delts,quads", "kettlebell", "kb push press", uni=True)
X("Double Kettlebell Press", "vertical_push", FD, "side_delts,triceps,abs", "kettlebell", "double kb press,two kettlebell press")
X("Bottoms-Up Kettlebell Press", "vertical_push", FD, "side_delts,triceps,forearms", "kettlebell", "bottoms up kb press,bottoms-up press", uni=True)
X("Bradford Press", "vertical_push", FD, "side_delts,triceps", "barbell", "rotation press,front to back press")
X("Half-Kneeling Dumbbell Press", "vertical_push", FD, "side_delts,triceps,obliques", "dumbbell", "kneeling single arm db press", uni=True)
X("Band Overhead Press", "vertical_push", FD, "side_delts,triceps", "band", "resistance band shoulder press,band shoulder press")
X("Elevated Pike Push-Up", "vertical_push", FD, "triceps,side_delts", "bodyweight,box", "feet elevated pike push up,box pike push up")
X("Deficit Handstand Push-Up", "vertical_push", FD, "triceps,side_delts,traps", "bodyweight", "deficit hspu,parallette handstand push up")
X("Wall Walk", "vertical_push", FD, "triceps,abs,traps", "bodyweight", "wall walks,wall climb")
X("Handstand Hold", "vertical_push", FD, "triceps,traps,abs", "bodyweight", "wall handstand,handstand,freestanding handstand", loading="time", track="time")
X("Single-Arm Dumbbell Lateral Raise", "lateral_raise", "side_delts", "traps", "dumbbell", "one arm lateral raise,single arm db lateral", uni=True, iso=True)
X("Lying Dumbbell Lateral Raise", "lateral_raise", "side_delts", "", "dumbbell,incline_bench", "side-lying lateral raise,incline side lateral raise", uni=True, iso=True)
X("Behind-the-Back Cable Lateral Raise", "lateral_raise", "side_delts", "", "cable", "behind the back cable lateral,cable lateral behind back", uni=True, iso=True)
X("Band Lateral Raise", "lateral_raise", "side_delts", "traps", "band", "resistance band lateral raise", iso=True)
X("Lu Raise", "lateral_raise", "side_delts", "traps,front_delts", "dumbbell", "lu xiaojun raise,lateral raise to overhead", iso=True)
X("Smith Machine Upright Row", "upright_row", "side_delts", "traps,biceps", "smith_machine", "smith upright row")
X("Incline Dumbbell Front Raise", "front_raise", FD, "upper_chest", "dumbbell,incline_bench", "incline front raise,prone incline front raise", iso=True)
X("Seated Bent-Over Reverse Fly", "rear_delt_fly", "rear_delts", "upper_back", "dumbbell,bench", "seated rear delt fly,seated rear lateral raise", iso=True)
X("Single-Arm Reverse Pec Deck", "rear_delt_fly", "rear_delts", "upper_back", "machine", "one arm reverse pec deck,single arm rear delt machine", uni=True, iso=True)
X("Suspension Y-Raise", "rear_delt_fly", "rear_delts,upper_back", "side_delts", "suspension_trainer", "trx y raise,trx y fly", iso=True)
X("Band Face Pull", "horizontal_pull", "rear_delts", "upper_back,traps", "band", "banded face pull,resistance band face pull")
X("Cable Rear Delt Row", "horizontal_pull", "rear_delts", "upper_back,biceps", "cable,rope_attachment", "rope rear delt row,high cable row to face")
X("Barbell Rear Delt Row", "horizontal_pull", "rear_delts,upper_back", "biceps,lats", "barbell", "wide grip high elbow row,rear delt barbell row")
X("Cable External Rotation", "shoulder_rotation", "rear_delts", "", "cable", "cable er,standing external rotation,rotator cuff external rotation", uni=True, iso=True)
X("Dumbbell External Rotation", "shoulder_rotation", "rear_delts", "", "dumbbell", "side-lying external rotation,side lying er,db external rotation", uni=True, iso=True)
X("Band External Rotation", "shoulder_rotation", "rear_delts", "", "band", "banded external rotation,band er,rotator cuff band", uni=True, iso=True)
X("Cable Internal Rotation", "shoulder_rotation", "front_delts", "chest", "cable", "cable ir,standing internal rotation", uni=True, iso=True)
X("Cuban Press", "shoulder_rotation", "rear_delts,side_delts", "traps", "dumbbell", "cuban rotation", iso=True)
X("Kettlebell Halo", "shoulder_rotation", "front_delts,side_delts", "abs,traps", "kettlebell", "kb halo,halos", iso=True)

X("Standing Arnold Press", "vertical_push", FD, "side_delts,triceps,abs", "dumbbell", "standing arnold")
X("Cable Overhead Press", "vertical_push", FD, "side_delts,triceps", "cable", "cable shoulder press")
X("Smith Machine Behind-the-Neck Press", "vertical_push", FD, "side_delts,triceps", "smith_machine,bench", "smith btn press")
X("Dumbbell Y-Raise", "lateral_raise", "side_delts", "traps,rear_delts", "dumbbell", "standing y raise,y raise")
X("Dumbbell Scaption", "lateral_raise", "side_delts,front_delts", "traps", "dumbbell", "scaption raise,scaption", iso=True)
X("Landmine Lateral Raise", "lateral_raise", "side_delts", "traps", "landmine", "landmine side raise", uni=True, iso=True)

# ---------------------------------------------------------------- BACK: VERTICAL PULL
L = "lats"
X("Pull-Up", "vertical_pull", L, "biceps,upper_back,rear_delts", "pullup_bar", "pullup,pull up,overhand pull-up")
X("Wide-Grip Pull-Up", "vertical_pull", L, "upper_back,biceps", "pullup_bar", "wide pull up")
X("Neutral-Grip Pull-Up", "vertical_pull", L, "biceps,brachialis,upper_back", "pullup_bar", "hammer grip pull up,parallel grip pull up")
X("Chin-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar", "chinup,chin up,underhand pull up,supinated pull up")
X("Weighted Pull-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar,dip_belt", "weighted pullup", track="weight_reps")
X("Weighted Chin-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar,dip_belt", "weighted chinup", track="weight_reps")
X("Assisted Pull-Up", "vertical_pull", L, "biceps,upper_back", "machine", "assisted pull up machine,gravitron,assisted chin up", track="assisted_reps")
X("Band-Assisted Pull-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar,band", "banded pull up")
X("Negative Pull-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar", "eccentric pull up,pull up negatives")
X("Lat Pulldown", "vertical_pull", L, "biceps,upper_back,rear_delts", "cable", "pulldown,wide grip pulldown,lat pull down,cable pulldown")
X("Close-Grip Lat Pulldown", "vertical_pull", L, "biceps,upper_back", "cable", "v-bar pulldown,close grip pulldown")
X("Neutral-Grip Lat Pulldown", "vertical_pull", L, "biceps,brachialis,upper_back", "cable", "parallel grip pulldown,mag grip pulldown")
X("Reverse-Grip Lat Pulldown", "vertical_pull", L, "biceps,upper_back", "cable", "underhand pulldown,supinated pulldown")
X("Single-Arm Lat Pulldown", "vertical_pull", L, "biceps,upper_back", "cable", "one arm pulldown,kneeling single arm pulldown", uni=True)
X("Machine Lat Pulldown", "vertical_pull", L, "biceps,upper_back", "machine", "selectorized pulldown machine")
X("Plate-Loaded Lat Pulldown", "vertical_pull", L, "biceps,upper_back", "plate_loaded_machine", "hammer strength pulldown,iso-lateral pulldown,front pulldown machine")
X("Straight-Arm Pulldown", "pullover", L, "triceps,rear_delts", "cable", "straight arm lat pulldown,lat prayer,cable lat pushdown", iso=True)
X("Cable Pullover", "pullover", L, "chest,triceps", "cable,rope_attachment", "rope pullover,lying cable pullover", iso=True)
X("Machine Pullover", "pullover", L, "chest", "machine", "nautilus pullover,pullover machine", iso=True)

# expansion 0.2: calisthenics pulls, bands, grips
X("Muscle-Up", "vertical_pull", L, "chest,triceps,biceps", "pullup_bar", "bar muscle up,muscle up")
X("Ring Muscle-Up", "vertical_pull", L, "chest,triceps,biceps", "rings", "ring mu")
X("Chest-to-Bar Pull-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar", "c2b,chest to bar")
X("Kipping Pull-Up", "vertical_pull", L, "biceps,abs", "pullup_bar", "kip pull up,crossfit pull up")
X("Archer Pull-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar", "archer chin up", uni=True)
X("L-Sit Pull-Up", "vertical_pull", L, "abs,hip_flexors,biceps", "pullup_bar", "l pull up")
X("Towel Pull-Up", "vertical_pull", L, "forearms,biceps", "pullup_bar", "towel grip pull up")
X("Scapular Pull-Up", "vertical_pull", "upper_back,lats", "traps", "pullup_bar", "scap pull up,scap pulls")
X("Rope Climb", "vertical_pull", "lats,biceps", "forearms,abs", "climbing_rope", "rope climbs,legless rope climb")
X("Behind-the-Neck Lat Pulldown", "vertical_pull", L, "upper_back,biceps", "cable", "btn pulldown,behind the neck pulldown")
X("Band Lat Pulldown", "vertical_pull", L, "biceps,upper_back", "band", "resistance band pulldown,band pulldown")
X("Band Straight-Arm Pulldown", "pullover", L, "triceps", "band", "band lat pushdown,banded straight arm pulldown", iso=True)
X("Single-Arm Straight-Arm Pulldown", "pullover", L, "triceps", "cable", "one arm straight arm pulldown,single arm cable pullover", uni=True, iso=True)

X("Commando Pull-Up", "vertical_pull", L, "biceps,brachialis,obliques", "pullup_bar", "mixed grip pull up,commando chin up")
X("Typewriter Pull-Up", "vertical_pull", L, "biceps,upper_back", "pullup_bar", "typewriters")
X("Ring Pull-Up", "vertical_pull", L, "biceps,upper_back", "rings", "rings pull up")

# ---------------------------------------------------------------- BACK: HORIZONTAL PULL
UB = "upper_back"
X("Barbell Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts,lower_back", "barbell", "bent-over row,bent over barbell row,bb row,bor,row")
X("Pendlay Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts,lower_back", "barbell", "dead stop row")
X("Underhand Barbell Row", "horizontal_pull", "lats,upper_back", "biceps,lower_back", "barbell", "yates row,reverse grip barbell row")
X("Seal Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "barbell,bench", "prone barbell row")
X("Smith Machine Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "smith_machine", "smith bent over row")
X("T-Bar Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts,lower_back", "landmine", "landmine row,t bar row,v-handle t-bar row")
X("Chest-Supported T-Bar Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "plate_loaded_machine", "t-bar row machine,incline lever row")
X("Meadows Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "landmine", "single arm landmine row", uni=True)
X("Single-Arm Dumbbell Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "dumbbell,bench", "dumbbell row,db row,one arm row,bench row", uni=True)
X("Kroc Row", "horizontal_pull", "lats,upper_back", "biceps,forearms,traps", "dumbbell", "heavy db row", uni=True)
X("Chest-Supported Dumbbell Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "dumbbell,incline_bench", "incline db row,helms row,prone dumbbell row")
X("Bent-Over Dumbbell Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts,lower_back", "dumbbell", "two arm db row")
X("Seated Cable Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "cable", "cable row,low row,v-bar row,close grip cable row")
X("Wide-Grip Seated Cable Row", "horizontal_pull", "upper_back", "rear_delts,lats,biceps", "cable", "wide cable row,lat bar row")
X("Single-Arm Cable Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "cable", "one arm cable row,standing single arm row", uni=True)
X("Machine Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "machine", "seated row machine,chest supported machine row,selectorized row")
X("Plate-Loaded Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "plate_loaded_machine", "hammer strength row,iso-lateral row,iso-lateral row machine,leverage iso row")
X("Inverted Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "bodyweight,smith_machine", "bodyweight row,australian pull up")
X("Ring Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "rings", "trx row,suspension row")

# expansion 0.2: machine, kettlebell, band and bodyweight rows
X("Dumbbell Seal Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "dumbbell,bench", "db seal row,prone db row on bench")
X("Single-Arm Machine Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "machine", "one arm machine row", uni=True)
X("Single-Arm Plate-Loaded Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "plate_loaded_machine", "one arm hammer strength row,iso-lateral row single arm", uni=True)
X("Plate-Loaded High Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "plate_loaded_machine", "hammer strength high row,iso-lateral high row,leverage high row")
X("Plate-Loaded Low Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "plate_loaded_machine", "hammer strength low row,iso-lateral low row")
X("Cable High Row", "horizontal_pull", "upper_back,lats", "rear_delts,biceps", "cable", "kneeling high row,high cable row")
X("Kettlebell Row", "horizontal_pull", "lats,upper_back", "biceps,rear_delts", "kettlebell", "kb row,single arm kettlebell row", uni=True)
X("Gorilla Row", "horizontal_pull", "lats,upper_back", "biceps,abs", "kettlebell", "alternating kettlebell row,kb gorilla row")
X("Renegade Row", "horizontal_pull", "upper_back,lats", "abs,obliques,triceps", "dumbbell", "plank row,db renegade row")
X("Band Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "band", "resistance band row,seated band row")
X("Feet-Elevated Inverted Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "bodyweight,box", "elevated inverted row,feet up bodyweight row")

X("Wide-Grip Barbell Row", "horizontal_pull", "upper_back,rear_delts", "lats,biceps,lower_back", "barbell", "wide barbell row")
X("Underhand Seated Cable Row", "horizontal_pull", "lats,upper_back", "biceps", "cable", "reverse grip cable row,supinated cable row")

# ---------------------------------------------------------------- TRAPS
X("Barbell Shrug", "shrug", "traps", "forearms", "barbell", "shrug,bb shrug", iso=True)
X("Dumbbell Shrug", "shrug", "traps", "forearms", "dumbbell", "db shrug", iso=True)
X("Trap Bar Shrug", "shrug", "traps", "forearms", "trap_bar", "hex bar shrug", iso=True)
X("Smith Machine Shrug", "shrug", "traps", "", "smith_machine", "smith shrug", iso=True)
X("Cable Shrug", "shrug", "traps", "", "cable", "", iso=True)
X("Machine Shrug", "shrug", "traps", "", "machine", "plate loaded shrug,shrug machine,leverage shrug", iso=True)

# expansion 0.2
X("Behind-the-Back Barbell Shrug", "shrug", "traps", "forearms", "barbell", "behind the back shrug", iso=True)
X("Single-Arm Dumbbell Shrug", "shrug", "traps", "forearms", "dumbbell", "one arm shrug", uni=True, iso=True)
X("Kelso Shrug", "shrug", "traps,upper_back", "", "dumbbell,incline_bench", "chest-supported shrug,incline shrug", iso=True)
X("Overhead Shrug", "shrug", "traps", "side_delts,triceps", "barbell", "overhead barbell shrug", iso=True)

# ---------------------------------------------------------------- HINGE / LOWER BACK
H = "hamstrings,glutes"
X("Deadlift", "hinge", "glutes,hamstrings,lower_back", "upper_back,traps,forearms,quads", "barbell", "conventional deadlift,dl,deads,barbell deadlift")
X("Sumo Deadlift", "hinge", "glutes,quads,adductors", "hamstrings,lower_back,upper_back,forearms", "barbell", "sumo,sumo dl")
X("Trap Bar Deadlift", "hinge", "quads,glutes,hamstrings", "lower_back,traps,forearms", "trap_bar", "hex bar deadlift,trap bar dl")
X("Deficit Deadlift", "hinge", "glutes,hamstrings,lower_back", "quads,upper_back,forearms", "barbell", "deficit pull")
X("Paused Deadlift", "hinge", "glutes,hamstrings,lower_back", "upper_back,forearms", "barbell", "pause deadlift")
X("Snatch-Grip Deadlift", "hinge", "glutes,hamstrings,upper_back", "traps,lower_back,forearms", "barbell", "wide grip deadlift")
X("Rack Pull", "hinge", "lower_back,glutes,traps", "hamstrings,upper_back,forearms", "barbell,squat_rack", "block pull,partial deadlift,pin pull")
X("Romanian Deadlift", "hinge", H, "lower_back,forearms", "barbell", "rdl,romanian,barbell rdl")
X("Stiff-Leg Deadlift", "hinge", H, "lower_back", "barbell", "sldl,stiff legged deadlift,straight leg deadlift")
X("Dumbbell Romanian Deadlift", "hinge", H, "lower_back,forearms", "dumbbell", "db rdl,dumbbell rdl")
X("Dumbbell Stiff-Leg Deadlift", "hinge", H, "lower_back,forearms", "dumbbell", "dumbbell straight leg deadlift,db stiff leg deadlift")
X("Single-Leg Romanian Deadlift", "hinge", H, "lower_back,abductors", "dumbbell", "single leg rdl,sl rdl,one leg deadlift,kettlebell single-leg deadlift", uni=True)
X("Smith Machine Romanian Deadlift", "hinge", H, "lower_back", "smith_machine", "smith rdl")
X("Trap Bar Romanian Deadlift", "hinge", H, "lower_back", "trap_bar", "hex bar rdl")
X("Good Morning", "hinge", "hamstrings,lower_back", "glutes", "barbell", "barbell good morning,gm")
X("Safety Squat Bar Good Morning", "hinge", "hamstrings,lower_back", "glutes,upper_back", "safety_squat_bar", "ssb good morning")
X("Cable Pull-Through", "hinge", "glutes,hamstrings", "lower_back", "cable,rope_attachment", "pull through,rope pull through")
X("Kettlebell Swing", "hinge", "glutes,hamstrings", "lower_back,abs,forearms", "kettlebell", "kb swing,russian swing,two hand swing")
X("Back Extension", "hinge", "lower_back,glutes,hamstrings", "", "roman_chair", "hyperextension,45 degree back extension,hyper,roman chair extension", loading="bodyweight", track="reps")
X("Weighted Back Extension", "hinge", "lower_back,glutes,hamstrings", "upper_back", "plate,roman_chair", "weighted hyperextension", track="weight_reps")
X("Glute-Focused Back Extension", "hinge", "glutes", "hamstrings", "roman_chair", "rounded back extension,glute hyper", loading="bodyweight", track="reps")
X("Reverse Hyperextension", "hinge", "glutes,lower_back", "hamstrings", "machine", "reverse hyper")
X("Superman Hold", "hinge", "lower_back", "glutes,upper_back", "bodyweight", "superman", loading="time", track="time")
X("Power Clean", "olympic", "glutes,hamstrings,traps", "quads,upper_back,lower_back,calves", "barbell", "clean")
X("Hang Power Clean", "olympic", "traps,glutes,hamstrings", "quads,upper_back", "barbell", "hang clean")

# expansion 0.2: hinge variants, kettlebells, bands, lower back
X("Dumbbell Deadlift", "hinge", "glutes,hamstrings,quads", "lower_back,forearms", "dumbbell", "db deadlift")
X("Kettlebell Deadlift", "hinge", "glutes,hamstrings", "quads,lower_back,forearms", "kettlebell", "kb deadlift")
X("High-Handle Trap Bar Deadlift", "hinge", "quads,glutes,hamstrings", "lower_back,traps,forearms", "trap_bar", "high handle hex bar deadlift")
X("Snatch-Grip Romanian Deadlift", "hinge", "hamstrings,glutes,upper_back", "lower_back,traps,forearms", "barbell", "snatch grip rdl,wide grip rdl")
X("Deficit Romanian Deadlift", "hinge", H, "lower_back,forearms", "barbell", "deficit rdl")
X("B-Stance Romanian Deadlift", "hinge", H, "lower_back", "dumbbell", "kickstand rdl,staggered stance rdl,b stance rdl", uni=True)
X("Cable Romanian Deadlift", "hinge", H, "lower_back", "cable", "cable rdl")
X("Landmine Romanian Deadlift", "hinge", H, "lower_back", "landmine", "landmine rdl")
X("Seated Good Morning", "hinge", "lower_back", "glutes,hamstrings", "barbell,bench", "seated gm")
X("Banded Good Morning", "hinge", "hamstrings,lower_back", "glutes", "band", "band good morning")
X("Banded Pull-Through", "hinge", "glutes,hamstrings", "lower_back", "band", "band pull through,band hip hinge")
X("Jefferson Curl", "hinge", "lower_back,hamstrings", "glutes", "barbell", "jefferson curls,loaded spinal flexion")
X("Single-Arm Kettlebell Swing", "hinge", "glutes,hamstrings", "lower_back,obliques,forearms", "kettlebell", "one arm kb swing,single arm swing", uni=True)
X("American Kettlebell Swing", "hinge", "glutes,hamstrings", "front_delts,lower_back,abs", "kettlebell", "overhead kettlebell swing,american swing")
X("Kettlebell Sumo High Pull", "upright_row", "traps,side_delts", "glutes,hamstrings,upper_back", "kettlebell", "sumo deadlift high pull,sdhp,kb high pull")
X("Machine Back Extension", "hinge", "lower_back", "glutes,hamstrings", "machine", "lower back machine,lumbar extension machine,back extension machine")
X("GHD Back Extension", "hinge", "lower_back,glutes,hamstrings", "", "ghd", "ghd hip extension,ghd back raise", loading="bodyweight", track="reps")
X("Single-Leg Back Extension", "hinge", "glutes,hamstrings", "lower_back", "roman_chair", "single leg hyperextension", uni=True, loading="bodyweight", track="reps")
X("Bench Reverse Hyperextension", "hinge", "glutes,lower_back", "hamstrings", "bodyweight,bench", "bench reverse hyper,prone hip extension")
X("Bird Dog", "core_anti_rotation", "abs,lower_back", "glutes", "bodyweight", "bird dogs,quadruped opposite arm leg", uni=True)

X("Kettlebell Romanian Deadlift", "hinge", H, "lower_back,forearms", "kettlebell", "kb rdl")
X("Banded Deadlift", "hinge", "glutes,hamstrings,lower_back", "upper_back,forearms,quads", "barbell,band", "deadlift with bands,deadlift against bands")
X("Suitcase Deadlift", "core_lateral", "obliques,glutes", "hamstrings,forearms,quads", "dumbbell", "single arm deadlift,kettlebell suitcase deadlift", uni=True)

# ---------------------------------------------------------------- SQUAT PATTERN
Q = "quads,glutes"
X("Back Squat", "squat", Q, "adductors,lower_back,hamstrings", "barbell,squat_rack", "squat,high bar squat,barbell squat,bb squat")
X("Low-Bar Back Squat", "squat", "glutes,quads", "adductors,hamstrings,lower_back", "barbell,squat_rack", "low bar squat")
X("Paused Back Squat", "squat", Q, "adductors,lower_back", "barbell,squat_rack", "pause squat")
X("Box Squat", "squat", "glutes,quads", "hamstrings,adductors,lower_back", "barbell,squat_rack,box", "")
X("Pin Squat", "squat", Q, "lower_back", "barbell,squat_rack", "dead stop squat,anderson squat")
X("Front Squat", "squat", "quads", "glutes,upper_back,abs", "barbell,squat_rack", "barbell front squat,fs")
X("Zercher Squat", "squat", "quads,glutes", "upper_back,abs,biceps", "barbell", "")
X("Overhead Squat", "squat", "quads,glutes", "upper_back,side_delts,abs", "barbell", "ohs")
X("Safety Squat Bar Squat", "squat", Q, "upper_back,adductors", "safety_squat_bar,squat_rack", "ssb squat,yoke bar squat,hatfield squat")
X("Cambered Bar Squat", "squat", Q, "upper_back,lower_back", "cambered_bar,squat_rack", "cambered squat")
X("Smith Machine Squat", "squat", Q, "adductors", "smith_machine", "smith squat")
X("Goblet Squat", "squat", Q, "adductors,abs", "dumbbell", "db goblet squat,kettlebell goblet squat")
X("Heel-Elevated Goblet Squat", "squat", "quads", "glutes", "dumbbell", "cyclist squat,heels elevated squat")
X("Landmine Squat", "squat", Q, "abs", "landmine", "")
X("Hack Squat", "squat", "quads", "glutes,adductors", "plate_loaded_machine", "machine hack squat,hack")
X("Reverse Hack Squat", "squat", "glutes,quads", "hamstrings", "plate_loaded_machine", "reverse hack")
X("Pendulum Squat", "squat", "quads", "glutes", "plate_loaded_machine", "pendulum")
X("Belt Squat", "squat", Q, "adductors", "machine", "belt squat machine")
X("V-Squat", "squat", "quads,glutes", "adductors", "plate_loaded_machine", "v squat machine,power squat machine")
X("Leg Press", "squat", Q, "adductors,hamstrings", "plate_loaded_machine", "45 degree leg press,sled leg press,incline leg press")
X("Single-Leg Leg Press", "squat", Q, "adductors", "plate_loaded_machine", "one leg leg press", uni=True)
X("Seated Leg Press", "squat", Q, "adductors", "machine", "horizontal leg press")
X("Bodyweight Squat", "squat", Q, "", "bodyweight", "air squat,squat bodyweight")
X("Pistol Squat", "squat", Q, "abs,adductors", "bodyweight", "single leg squat", uni=True)
X("Sissy Squat", "knee_extension", "quads", "", "bodyweight", "sissy squat bench", iso=True)

# expansion 0.2
X("Paused Front Squat", "squat", "quads", "glutes,upper_back,abs", "barbell,squat_rack", "pause front squat")
X("Half Squat", "squat", Q, "lower_back", "barbell,squat_rack", "quarter squat,partial squat,half rep squat")
X("Smith Machine Front Squat", "squat", "quads", "glutes", "smith_machine", "smith front squat")
X("Dumbbell Squat", "squat", Q, "adductors,forearms", "dumbbell", "db squat,dumbbells at sides squat")
X("Dumbbell Front Squat", "squat", "quads", "glutes,abs", "dumbbell", "db front squat")
X("Kettlebell Front Squat", "squat", "quads", "glutes,abs,upper_back", "kettlebell", "double kettlebell front squat,kb front squat")
X("Dumbbell Sumo Squat", "squat", "quads,glutes,adductors", "", "dumbbell", "plie squat,sumo goblet squat,kettlebell sumo squat")
X("Barbell Hack Squat", "squat", "quads", "glutes,forearms", "barbell", "behind the back deadlift,rear hack squat")
X("Vertical Leg Press", "squat", Q, "hamstrings", "plate_loaded_machine", "vertical sled press")
X("Wall Sit", "squat", "quads", "glutes", "bodyweight", "wall squat hold,wall sits", loading="time", track="time")
X("Spanish Squat", "squat", "quads", "glutes", "band", "band spanish squat")
X("Shrimp Squat", "squat", "quads,glutes", "hamstrings", "bodyweight", "shrimp squats", uni=True)
X("Skater Squat", "squat", "quads,glutes", "hamstrings", "bodyweight", "skater squats", uni=True)
X("Cossack Squat", "lunge", "adductors,quads,glutes", "hamstrings", "bodyweight", "cossack,side to side squat")

X("Banded Back Squat", "squat", Q, "adductors,lower_back", "barbell,band,squat_rack", "squat with bands,band squat,accommodating resistance squat")
X("Assisted Pistol Squat", "squat", "quads,glutes", "adductors", "suspension_trainer", "trx pistol squat,supported pistol squat", uni=True)

# ---------------------------------------------------------------- LUNGE / SINGLE LEG
X("Bulgarian Split Squat", "lunge", "quads,glutes", "adductors,hamstrings", "dumbbell,bench", "bss,rear foot elevated split squat,rfess,db bulgarian split squat", uni=True)
X("Barbell Bulgarian Split Squat", "lunge", "quads,glutes", "adductors,hamstrings", "barbell,bench", "bb bulgarian", uni=True)
X("Smith Machine Bulgarian Split Squat", "lunge", "quads,glutes", "adductors", "smith_machine,bench", "smith bulgarian,smith rear foot elevated split squat", uni=True)
X("Dumbbell Split Squat", "lunge", "quads,glutes", "adductors", "dumbbell", "split squat,static lunge", uni=True)
X("Dumbbell Walking Lunge", "lunge", "quads,glutes", "adductors,hamstrings", "dumbbell", "walking lunge,db lunge", uni=True)
X("Barbell Walking Lunge", "lunge", "quads,glutes", "adductors,hamstrings", "barbell", "bb walking lunge", uni=True)
X("Dumbbell Reverse Lunge", "lunge", "glutes,quads", "adductors,hamstrings", "dumbbell", "reverse lunge,back lunge,dumbbell rear lunge,rear lunge", uni=True)
X("Barbell Reverse Lunge", "lunge", "glutes,quads", "adductors,hamstrings", "barbell", "bb reverse lunge", uni=True)
X("Deficit Reverse Lunge", "lunge", "glutes,quads", "adductors", "dumbbell", "", uni=True)
X("Dumbbell Forward Lunge", "lunge", "quads,glutes", "adductors", "dumbbell", "forward lunge,front lunge", uni=True)
X("Lateral Lunge", "lunge", "adductors,glutes,quads", "", "dumbbell", "side lunge", uni=True)
X("Curtsy Lunge", "lunge", "glutes,quads", "abductors,adductors", "dumbbell", "", uni=True)
X("Dumbbell Step-Up", "lunge", "quads,glutes", "hamstrings", "dumbbell,box", "step up,box step up", uni=True)
X("Barbell Step-Up", "lunge", "quads,glutes", "hamstrings", "barbell,box", "", uni=True)
X("Bodyweight Lunge", "lunge", "quads,glutes", "", "bodyweight", "lunges", uni=True)

# expansion 0.2
X("Barbell Split Squat", "lunge", "quads,glutes", "adductors", "barbell", "bb split squat", uni=True)
X("Smith Machine Split Squat", "lunge", "quads,glutes", "adductors", "smith_machine", "smith split squat,smith static lunge", uni=True)
X("Smith Machine Reverse Lunge", "lunge", "glutes,quads", "adductors,hamstrings", "smith_machine", "smith lunge,smith machine lunge", uni=True)
X("Front-Foot-Elevated Split Squat", "lunge", "quads,glutes", "adductors", "dumbbell,box", "ffe split squat,front foot elevated split squat", uni=True)
X("Goblet Reverse Lunge", "lunge", "glutes,quads", "adductors,abs", "dumbbell", "kettlebell reverse lunge,goblet lunge", uni=True)
X("Lateral Step-Up", "lunge", "quads,glutes", "abductors", "dumbbell,box", "side step up", uni=True)
X("Step-Down", "lunge", "quads,glutes", "", "bodyweight,box", "forward step down,eccentric step down", uni=True)
X("Bodyweight Step-Up", "lunge", "quads,glutes", "hamstrings", "bodyweight,box", "step ups", uni=True)
X("Bodyweight Split Squat", "lunge", "quads,glutes", "adductors", "bodyweight", "split squats", uni=True)
X("Bodyweight Bulgarian Split Squat", "lunge", "quads,glutes", "adductors,hamstrings", "bodyweight,bench", "bodyweight bss,bodyweight rear foot elevated", uni=True)

X("Overhead Walking Lunge", "lunge", "quads,glutes", "front_delts,abs,adductors", "plate", "overhead plate lunge,overhead lunge", uni=True)
X("Landmine Reverse Lunge", "lunge", "glutes,quads", "adductors,abs", "landmine", "landmine lunge", uni=True)

# ---------------------------------------------------------------- KNEE EXTENSION / FLEXION
X("Leg Extension", "knee_extension", "quads", "", "machine", "quad extension,knee extension,leg ext,plate-loaded leg extension", iso=True)
X("Single-Leg Leg Extension", "knee_extension", "quads", "", "machine", "one leg extension", uni=True, iso=True)
X("Reverse Nordic", "knee_extension", "quads", "hip_flexors", "bodyweight", "reverse nordic curl", iso=True)
X("Lying Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "prone leg curl,hamstring curl,lying hamstring curl", iso=True)
X("Seated Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "seated hamstring curl,plate-loaded leg curl", iso=True)
X("Standing Single-Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "standing leg curl,single leg hamstring curl", uni=True, iso=True)
X("Dumbbell Leg Curl", "knee_flexion", "hamstrings", "", "dumbbell,bench", "lying db leg curl", iso=True)
X("Cable Leg Curl", "knee_flexion", "hamstrings", "", "cable", "standing cable hamstring curl", uni=True, iso=True)
X("Nordic Hamstring Curl", "knee_flexion", "hamstrings", "glutes,calves", "bodyweight", "nordic curl,nordics,natural leg curl", iso=True)
X("Glute-Ham Raise", "knee_flexion", "hamstrings,glutes", "lower_back,calves", "ghd", "ghr,glute ham raise")
X("Stability Ball Leg Curl", "knee_flexion", "hamstrings", "glutes", "stability_ball", "swiss ball leg curl,ball hamstring curl", iso=True)

# expansion 0.2
X("Single-Leg Lying Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "one leg lying leg curl", uni=True, iso=True)
X("Single-Leg Seated Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "one leg seated leg curl", uni=True, iso=True)
X("Kneeling Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "kneeling hamstring curl", uni=True, iso=True)
X("Slider Leg Curl", "knee_flexion", "hamstrings", "glutes", "bodyweight", "sliding leg curl,towel leg curl", iso=True)
X("Suspension Leg Curl", "knee_flexion", "hamstrings", "glutes", "suspension_trainer", "trx hamstring curl,trx leg curl", iso=True)
X("Terminal Knee Extension", "knee_extension", "quads", "", "band", "tke,banded knee extension", uni=True, iso=True)

X("Band-Assisted Nordic Curl", "knee_flexion", "hamstrings", "glutes,calves", "band", "assisted nordic,banded nordic", iso=True)

# ---------------------------------------------------------------- GLUTES / HIP
G = "glutes"
X("Barbell Hip Thrust", "hip_extension", G, "hamstrings,quads", "barbell,bench", "hip thrust,bb hip thrust,glute thrust")
X("Smith Machine Hip Thrust", "hip_extension", G, "hamstrings", "smith_machine,bench", "smith hip thrust")
X("Machine Hip Thrust", "hip_extension", G, "hamstrings", "machine", "hip thrust machine,glute drive")
X("Dumbbell Hip Thrust", "hip_extension", G, "hamstrings", "dumbbell,bench", "db hip thrust")
X("Single-Leg Hip Thrust", "hip_extension", G, "hamstrings", "bodyweight,bench", "one leg hip thrust", uni=True)
X("Barbell Glute Bridge", "hip_extension", G, "hamstrings", "barbell", "glute bridge,weighted glute bridge")
X("Dumbbell Glute Bridge", "hip_extension", G, "hamstrings", "dumbbell", "db glute bridge")
X("Bodyweight Glute Bridge", "hip_extension", G, "hamstrings", "bodyweight", "bridge,floor bridge")
X("Single-Leg Glute Bridge", "hip_extension", G, "hamstrings", "bodyweight", "one leg bridge", uni=True)
X("Cable Glute Kickback", "hip_extension", G, "hamstrings", "cable", "cable kickback,glute kickback,cable hip extension", uni=True, iso=True)
X("Machine Glute Kickback", "hip_extension", G, "hamstrings", "machine", "glute kickback machine,rear kick machine", uni=True, iso=True)
X("Hip Abduction Machine", "hip_abduction", "abductors,glutes", "", "machine", "abductor machine,outer thigh machine,hip abduction,seated abduction", iso=True)
X("Cable Hip Abduction", "hip_abduction", "abductors,glutes", "", "cable", "standing cable abduction", uni=True, iso=True)
X("Banded Lateral Walk", "hip_abduction", "abductors,glutes", "", "band", "monster walk,band walk,crab walk", iso=True)
X("Hip Adduction Machine", "hip_adduction", "adductors", "", "machine", "adductor machine,inner thigh machine,hip adduction", iso=True)
X("Cable Hip Adduction", "hip_adduction", "adductors", "", "cable", "standing cable adduction", uni=True, iso=True)
X("Copenhagen Plank", "hip_adduction", "adductors", "obliques", "bodyweight,bench", "copenhagen adduction,copenhagen side plank", uni=True, iso=True, loading="time", track="time")

# expansion 0.2
X("B-Stance Hip Thrust", "hip_extension", G, "hamstrings", "barbell,bench", "kickstand hip thrust,staggered hip thrust", uni=True)
X("Banded Hip Thrust", "hip_extension", G, "hamstrings", "band,bench", "band hip thrust")
X("Frog Pump", "hip_extension", G, "adductors", "bodyweight", "frog pumps,frog bridge", iso=True)
X("Donkey Kick", "hip_extension", G, "hamstrings", "bodyweight", "quadruped hip extension,donkey kicks", uni=True, iso=True)
X("Band Glute Kickback", "hip_extension", G, "hamstrings", "band", "banded kickback,band kickback", uni=True, iso=True)
X("Multi-Hip Kickback", "hip_extension", G, "hamstrings", "machine", "multi hip machine extension,standing hip extension machine", uni=True, iso=True)
X("Fire Hydrant", "hip_abduction", "glutes,abductors", "", "bodyweight", "fire hydrants,banded fire hydrant", uni=True, iso=True)
X("Clamshell", "hip_abduction", "glutes,abductors", "", "band", "clam shell,banded clamshell,clams", uni=True, iso=True)
X("Side-Lying Hip Abduction", "hip_abduction", "abductors,glutes", "", "bodyweight", "side leg raise,lying abduction", uni=True, iso=True)
X("Seated Banded Hip Abduction", "hip_abduction", "abductors,glutes", "", "band", "banded abduction,seated band abduction", iso=True)
X("Side-Lying Hip Adduction", "hip_adduction", "adductors", "", "bodyweight", "lying adduction,inner thigh raise", uni=True, iso=True)
X("Standing Cable Hip Flexion", "core_flexion", "hip_flexors", "abs", "cable", "cable knee drive,cable hip flexor raise", uni=True, iso=True)

X("Banded Glute Bridge", "hip_extension", G, "hamstrings,abductors", "band", "band glute bridge")
X("Kas Glute Bridge", "hip_extension", G, "hamstrings", "barbell,bench", "kas bridge,short range hip thrust")
X("Multi-Hip Abduction", "hip_abduction", "abductors,glutes", "", "machine", "multi hip machine abduction,standing machine abduction", uni=True, iso=True)
X("Multi-Hip Adduction", "hip_adduction", "adductors", "", "machine", "multi hip machine adduction,standing machine adduction", uni=True, iso=True)

# ---------------------------------------------------------------- CALVES
X("Standing Calf Raise", "calf_raise", "calves", "", "machine", "standing calf machine,calf raise", iso=True)
X("Dumbbell Calf Raise", "calf_raise", "calves", "", "dumbbell", "standing dumbbell calf raise,db calf raise", iso=True)
X("Seated Calf Raise", "calf_raise", "calves", "", "plate_loaded_machine", "seated calf machine,soleus raise", iso=True)
X("Leg Press Calf Raise", "calf_raise", "calves", "", "plate_loaded_machine", "calf press,leg press calf press", iso=True)
X("Smith Machine Calf Raise", "calf_raise", "calves", "", "smith_machine", "smith calf raise", iso=True)
X("Donkey Calf Raise", "calf_raise", "calves", "", "machine", "donkey calf machine", iso=True)
X("Single-Leg Dumbbell Calf Raise", "calf_raise", "calves", "", "dumbbell", "one leg calf raise", uni=True, iso=True)
X("Bodyweight Calf Raise", "calf_raise", "calves", "", "bodyweight", "standing calf raise bodyweight", iso=True)
X("Tibialis Raise", "ankle_dorsiflexion", "tibialis", "", "bodyweight", "tib raise,tibia raise", iso=True)

# expansion 0.2
X("Barbell Calf Raise", "calf_raise", "calves", "", "barbell", "standing barbell calf raise", iso=True)
X("Seated Dumbbell Calf Raise", "calf_raise", "calves", "", "dumbbell,bench", "seated db calf raise", iso=True)
X("Hack Squat Calf Raise", "calf_raise", "calves", "", "plate_loaded_machine", "hack calf raise", iso=True)
X("Single-Leg Calf Raise", "calf_raise", "calves", "", "bodyweight", "single leg bodyweight calf raise,one leg calf raise bodyweight", uni=True, iso=True)
X("Weighted Tibialis Raise", "ankle_dorsiflexion", "tibialis", "", "plate", "tib bar raise,tib bar", iso=True)

# ---------------------------------------------------------------- BICEPS
B = "biceps"
X("Barbell Curl", "elbow_flexion", B, "brachialis,forearms", "barbell", "bb curl,standing barbell curl,straight bar curl", iso=True)
X("EZ-Bar Curl", "elbow_flexion", B, "brachialis,forearms", "ez_bar", "ez curl,cambered bar curl", iso=True)
X("Dumbbell Curl", "elbow_flexion", B, "brachialis,forearms", "dumbbell", "db curl,alternating dumbbell curl,bicep curl,standing dumbbell curl,curl", iso=True)
X("Seated Dumbbell Curl", "elbow_flexion", B, "brachialis", "dumbbell,bench", "seated db curl", iso=True)
X("Incline Dumbbell Curl", "elbow_flexion", B, "brachialis", "dumbbell,incline_bench", "incline curl", iso=True)
X("Hammer Curl", "elbow_flexion", "brachialis,forearms", "biceps", "dumbbell", "db hammer curl,neutral grip curl,alternate hammer curl,alternating hammer curl", iso=True)
X("Cross-Body Hammer Curl", "elbow_flexion", "brachialis,forearms", "biceps", "dumbbell", "pinwheel curl", iso=True)
X("EZ-Bar Preacher Curl", "elbow_flexion", B, "brachialis", "ez_bar,preacher_bench", "preacher curl,scott curl", iso=True)
X("Dumbbell Preacher Curl", "elbow_flexion", B, "brachialis", "dumbbell,preacher_bench", "single arm preacher curl", uni=True, iso=True)
X("Machine Preacher Curl", "elbow_flexion", B, "brachialis", "machine", "preacher curl machine", iso=True)
X("Cable Curl", "elbow_flexion", B, "brachialis,forearms", "cable", "straight bar cable curl,standing cable curl", iso=True)
X("Cable Rope Hammer Curl", "elbow_flexion", "brachialis,forearms", "biceps", "cable,rope_attachment", "rope curl,rope hammer curl", iso=True)
X("Bayesian Cable Curl", "elbow_flexion", B, "", "cable", "bayesian curl,behind the body cable curl", uni=True, iso=True)
X("High Cable Curl", "elbow_flexion", B, "", "cable", "overhead cable curl,double biceps cable curl", iso=True)
X("Cable Preacher Curl", "elbow_flexion", B, "brachialis", "cable,preacher_bench", "", iso=True)
X("Concentration Curl", "elbow_flexion", B, "brachialis", "dumbbell,bench", "seated concentration curl", uni=True, iso=True)
X("Spider Curl", "elbow_flexion", B, "brachialis", "ez_bar,incline_bench", "prone incline curl,dumbbell spider curl", iso=True)
X("Drag Curl", "elbow_flexion", B, "", "barbell", "barbell drag curl", iso=True)
X("Reverse Curl", "elbow_flexion", "brachialis,forearms", "biceps", "ez_bar", "reverse grip curl,overhand curl,barbell reverse curl,reverse barbell curl,ez bar reverse curl", iso=True)
X("Dumbbell Reverse Curl", "elbow_flexion", "brachialis,forearms", "biceps", "dumbbell", "reverse dumbbell curl,db reverse curl", iso=True)
X("Zottman Curl", "elbow_flexion", "biceps,forearms", "brachialis", "dumbbell", "", iso=True)
X("Machine Bicep Curl", "elbow_flexion", B, "brachialis", "machine", "bicep curl machine,arm curl machine", iso=True)

# expansion 0.2
X("Barbell Preacher Curl", "elbow_flexion", B, "brachialis", "barbell,preacher_bench", "straight bar preacher curl", iso=True)
X("Incline Hammer Curl", "elbow_flexion", "brachialis,forearms", "biceps", "dumbbell,incline_bench", "incline db hammer curl", iso=True)
X("Single-Arm Cable Curl", "elbow_flexion", B, "brachialis", "cable", "one arm cable curl", uni=True, iso=True)
X("Lying Cable Curl", "elbow_flexion", B, "brachialis", "cable,bench", "supine cable curl", iso=True)
X("Cable Reverse Curl", "elbow_flexion", "brachialis,forearms", "biceps", "cable", "reverse grip cable curl", iso=True)
X("Band Curl", "elbow_flexion", B, "brachialis,forearms", "band", "resistance band curl,band bicep curl", iso=True)
X("Waiter Curl", "elbow_flexion", B, "brachialis", "dumbbell", "goblet curl", iso=True)
X("Barbell 21s", "elbow_flexion", B, "brachialis,forearms", "barbell", "21s,twenty ones,21 curls", iso=True)
X("Suspension Biceps Curl", "elbow_flexion", B, "brachialis", "suspension_trainer", "trx bicep curl,trx curl", iso=True)
X("Kettlebell Curl", "elbow_flexion", B, "brachialis,forearms", "kettlebell", "kb curl", iso=True)

# ---------------------------------------------------------------- TRICEPS
X("Close-Grip Bench Press", "horizontal_push", T, "chest,front_delts", "barbell,bench", "cgbp,close grip bench,narrow grip bench")
X("Smith Machine Close-Grip Bench Press", "horizontal_push", T, "chest,front_delts", "smith_machine,bench", "smith close grip")
X("JM Press", "elbow_extension", T, "chest", "barbell,bench", "")
X("EZ-Bar Skull Crusher", "elbow_extension", T, "", "ez_bar,bench", "skull crusher,skullcrusher,lying triceps extension,french press,ltc,lying triceps press", iso=True)
X("Dumbbell Skull Crusher", "elbow_extension", T, "", "dumbbell,bench", "db skull crusher,db lying triceps extension", iso=True)
X("Triceps Rope Pushdown", "elbow_extension", T, "", "cable,rope_attachment", "rope pushdown,tricep pushdown,rope pressdown,triceps pushdown", iso=True)
X("Triceps Bar Pushdown", "elbow_extension", T, "", "cable", "straight bar pushdown,v-bar pushdown,cable pressdown", iso=True)
X("Reverse-Grip Triceps Pushdown", "elbow_extension", T, "forearms", "cable", "underhand pushdown", iso=True)
X("Single-Arm Cable Pushdown", "elbow_extension", T, "", "cable", "one arm pushdown", uni=True, iso=True)
X("Overhead Cable Triceps Extension", "elbow_extension", T, "", "cable,rope_attachment", "overhead rope extension,cable overhead extension,french press cable,kneeling cable triceps extension", iso=True)
X("Single-Arm Overhead Cable Extension", "elbow_extension", T, "", "cable", "one arm overhead cable extension", uni=True, iso=True)
X("Cross-Body Cable Triceps Extension", "elbow_extension", T, "", "cable", "katana extension,cross cable extension", uni=True, iso=True)
X("Overhead Dumbbell Triceps Extension", "elbow_extension", T, "", "dumbbell", "seated db overhead extension,two hand overhead extension,seated triceps press", iso=True)
X("Single-Arm Overhead Dumbbell Extension", "elbow_extension", T, "", "dumbbell", "one arm db overhead extension", uni=True, iso=True)
X("EZ-Bar Overhead Triceps Extension", "elbow_extension", T, "", "ez_bar", "seated ez overhead extension", iso=True)
X("Dumbbell Triceps Kickback", "elbow_extension", T, "", "dumbbell", "kickback,triceps kickback,db kickback", uni=True, iso=True)
X("Cable Triceps Kickback", "elbow_extension", T, "", "cable", "cable kickback triceps", uni=True, iso=True)
X("Machine Triceps Extension", "elbow_extension", T, "", "machine", "triceps extension machine", iso=True)
X("Seated Dip Machine", "dip", T, "chest,front_delts", "machine", "machine dip,dip machine,seated dip")
X("Triceps Dip", "dip", T, "chest,front_delts", "dip_bars", "upright dip,parallel bar triceps dip")
X("Bench Dip", "dip", T, "front_delts", "bodyweight,bench", "chair dip")
X("Diamond Push-Up", "horizontal_push", T, "chest,front_delts", "bodyweight", "close grip push up,triangle push up")
X("Tate Press", "elbow_extension", T, "", "dumbbell,bench", "", iso=True)

# expansion 0.2
X("Barbell Skull Crusher", "elbow_extension", T, "", "barbell,bench", "straight bar skull crusher,barbell lying triceps extension", iso=True)
X("Lying Cable Triceps Extension", "elbow_extension", T, "", "cable,bench", "cable skull crusher,lying cable extension", iso=True)
X("Band Triceps Pushdown", "elbow_extension", T, "", "band", "band pushdown,resistance band pressdown", iso=True)
X("Bodyweight Skull Crusher", "elbow_extension", T, "abs", "bodyweight", "bar triceps extension,bodyweight triceps extension", iso=True)
X("Suspension Triceps Extension", "elbow_extension", T, "abs", "suspension_trainer", "trx triceps extension,trx tricep press", iso=True)
X("Dumbbell JM Press", "elbow_extension", T, "chest", "dumbbell,bench", "db jm press")
X("Weighted Triceps Dip", "dip", T, "chest,front_delts", "dip_bars,dip_belt", "weighted upright dip", track="weight_reps")

X("Overhead Band Triceps Extension", "elbow_extension", T, "", "band", "band overhead extension", iso=True)
X("Incline Skull Crusher", "elbow_extension", T, "", "ez_bar,incline_bench", "incline lying triceps extension,incline ez skull crusher", iso=True)
X("Smith Machine JM Press", "elbow_extension", T, "chest", "smith_machine,bench", "smith jm press")
X("Weighted Bench Dip", "dip", T, "front_delts", "plate,bench", "plate bench dip")

# ---------------------------------------------------------------- FOREARMS / GRIP
X("Barbell Wrist Curl", "wrist", "forearms", "", "barbell,bench", "wrist curl", iso=True)
X("Dumbbell Wrist Curl", "wrist", "forearms", "", "dumbbell,bench", "db wrist curl", iso=True)
X("Reverse Wrist Curl", "wrist", "forearms", "", "dumbbell,bench", "wrist extension,reverse db wrist curl", iso=True)
X("Wrist Roller", "wrist", "forearms", "", "plate", "forearm roller", iso=True)
X("Dead Hang", "grip", "forearms", "lats", "pullup_bar", "bar hang,hang", loading="time", track="time")
X("Plate Pinch", "grip", "forearms", "", "plate", "pinch grip hold", track="weight_time")

# expansion 0.2
X("Behind-the-Back Wrist Curl", "wrist", "forearms", "", "barbell", "behind back wrist curl,standing wrist curl", iso=True)
X("Reverse Barbell Wrist Curl", "wrist", "forearms", "", "barbell,bench", "barbell wrist extension", iso=True)
X("Barbell Hold", "grip", "forearms", "traps", "barbell", "static hold,barbell static hold,double overhand hold", track="weight_time")
X("Farmer's Hold", "grip", "forearms,traps", "", "dumbbell", "farmers hold,static farmers carry", track="weight_time")
X("Single-Arm Dead Hang", "grip", "forearms", "lats", "pullup_bar", "one arm hang,single arm hang", uni=True, loading="time", track="time")
X("Towel Hang", "grip", "forearms", "lats", "pullup_bar", "towel dead hang", loading="time", track="time")

# ---------------------------------------------------------------- CORE
X("Plank", "core_anti_extension", "abs", "obliques", "bodyweight", "front plank,forearm plank", loading="time", track="time")
X("Weighted Plank", "core_anti_extension", "abs", "obliques", "plate", "plate plank", track="weight_time")
X("Side Plank", "core_lateral", "obliques", "abs,abductors", "bodyweight", "", uni=True, loading="time", track="time")
X("Hollow Body Hold", "core_anti_extension", "abs", "hip_flexors", "bodyweight", "hollow hold", loading="time", track="time")
X("L-Sit", "core_flexion", "abs,hip_flexors", "triceps", "dip_bars", "l sit hold", loading="time", track="time")
X("Ab Wheel Rollout", "core_anti_extension", "abs", "lats,obliques", "ab_wheel", "ab wheel,rollout,ab roller")
X("Dead Bug", "core_anti_extension", "abs", "hip_flexors", "bodyweight", "deadbug")
X("Hanging Leg Raise", "core_flexion", "abs,hip_flexors", "obliques,forearms", "pullup_bar", "hanging straight leg raise,hlr")
X("Hanging Knee Raise", "core_flexion", "abs,hip_flexors", "forearms", "pullup_bar", "hanging knee tuck")
X("Captain's Chair Knee Raise", "core_flexion", "abs,hip_flexors", "", "machine", "captains chair,vertical knee raise,roman chair leg raise,parallel bar knee raise", loading="bodyweight", track="reps")
X("Toes-to-Bar", "core_flexion", "abs,hip_flexors", "lats,forearms", "pullup_bar", "t2b,toes to bar")
X("Lying Leg Raise", "core_flexion", "abs,hip_flexors", "", "bodyweight", "leg raise,floor leg raise")
X("Reverse Crunch", "core_flexion", "abs", "hip_flexors", "bodyweight", "")
X("Crunch", "core_flexion", "abs", "", "bodyweight", "floor crunch,ab crunch", iso=True)
X("Bicycle Crunch", "core_rotation", "abs,obliques", "hip_flexors", "bodyweight", "bicycles")
X("Decline Sit-Up", "core_flexion", "abs,hip_flexors", "", "bodyweight,decline_bench", "decline situp,weighted decline sit up")
X("Sit-Up", "core_flexion", "abs,hip_flexors", "", "bodyweight", "situp")
X("Cable Crunch", "core_flexion", "abs", "obliques", "cable,rope_attachment", "kneeling cable crunch,rope crunch", iso=True)
X("Machine Crunch", "core_flexion", "abs", "", "machine", "ab crunch machine,ab machine", iso=True)
X("Dragon Flag", "core_anti_extension", "abs", "hip_flexors,lats", "bodyweight,bench", "")
X("Pallof Press", "core_anti_rotation", "obliques,abs", "", "cable", "anti-rotation press,cable pallof press", uni=True)
X("Cable Woodchopper", "core_rotation", "obliques", "abs", "cable", "woodchop,cable woodchop,high to low chop", uni=True)
X("Russian Twist", "core_rotation", "obliques", "abs", "plate", "weighted russian twist")
X("Landmine Rotation", "core_rotation", "obliques", "abs,front_delts", "landmine", "landmine 180,landmine twist")
X("Dumbbell Side Bend", "core_lateral", "obliques", "", "dumbbell", "side bend,oblique bend", uni=True, iso=True)
X("Stability Ball Crunch", "core_flexion", "abs", "", "stability_ball", "swiss ball crunch", iso=True)

# expansion 0.2
X("RKC Plank", "core_anti_extension", "abs", "obliques,glutes", "bodyweight", "hardstyle plank", loading="time", track="time")
X("Plank Shoulder Tap", "core_anti_rotation", "abs,obliques", "front_delts", "bodyweight", "shoulder taps,plank taps")
X("Hollow Rock", "core_flexion", "abs", "hip_flexors", "bodyweight", "hollow rocks")
X("V-Up", "core_flexion", "abs,hip_flexors", "", "bodyweight", "v ups,v sit up,jackknife")
X("Flutter Kick", "core_flexion", "abs,hip_flexors", "", "bodyweight", "flutter kicks,scissor kicks", loading="time", track="time")
X("Weighted Crunch", "core_flexion", "abs", "", "plate", "plate crunch,weighted floor crunch", iso=True)
X("Decline Crunch", "core_flexion", "abs", "", "bodyweight,decline_bench", "decline bench crunch", iso=True)
X("Cable Oblique Crunch", "core_lateral", "obliques", "abs", "cable", "standing cable oblique crunch,cable side crunch", uni=True, iso=True)
X("Cable Side Bend", "core_lateral", "obliques", "", "cable", "cable oblique bend", uni=True, iso=True)
X("Oblique Crunch", "core_lateral", "obliques", "abs", "bodyweight", "side crunch,lying oblique crunch", uni=True, iso=True)
X("Hanging Oblique Knee Raise", "core_rotation", "obliques,abs", "hip_flexors,forearms", "pullup_bar", "hanging oblique raise,twisting knee raise")
X("Hanging Windshield Wiper", "core_rotation", "obliques,abs", "hip_flexors,lats,forearms", "pullup_bar", "windshield wipers,windshield wiper")
X("Knees-to-Elbows", "core_flexion", "abs,hip_flexors", "lats,forearms", "pullup_bar", "k2e,knees to elbows")
X("GHD Sit-Up", "core_flexion", "abs,hip_flexors", "", "ghd", "ghd situp")
X("Kneeling Ab Wheel Rollout", "core_anti_extension", "abs", "lats", "ab_wheel", "kneeling rollout")
X("Standing Ab Wheel Rollout", "core_anti_extension", "abs", "lats,obliques", "ab_wheel", "standing rollout")
X("Barbell Rollout", "core_anti_extension", "abs", "lats,obliques", "barbell", "barbell ab rollout")
X("Stability Ball Rollout", "core_anti_extension", "abs", "lats", "stability_ball", "swiss ball rollout,ball rollout")
X("Stir the Pot", "core_anti_extension", "abs,obliques", "", "stability_ball", "stir the pot plank,ball stir the pot")
X("Stability Ball Pike", "core_flexion", "abs,hip_flexors", "front_delts", "stability_ball", "swiss ball pike,ball pike")
X("Suspension Pike", "core_flexion", "abs,hip_flexors", "front_delts", "suspension_trainer", "trx pike")
X("Suspension Knee Tuck", "core_flexion", "abs,hip_flexors", "", "suspension_trainer", "trx knee tuck,trx crunch")
X("Suspension Fallout", "core_anti_extension", "abs", "lats", "suspension_trainer", "trx fallout,trx rollout")
X("Body Saw", "core_anti_extension", "abs", "front_delts", "bodyweight", "plank body saw")
X("Half-Kneeling Pallof Press", "core_anti_rotation", "obliques,abs", "", "cable", "kneeling pallof press", uni=True)
X("Band Pallof Press", "core_anti_rotation", "obliques,abs", "", "band", "banded pallof press,band anti-rotation press", uni=True)
X("Low-to-High Cable Chop", "core_rotation", "obliques", "abs", "cable", "cable lift,low to high woodchop,reverse woodchop", uni=True)
X("Landmine Anti-Rotation", "core_anti_rotation", "obliques,abs", "front_delts", "landmine", "landmine rainbow,landmine arc")
X("Medicine Ball Russian Twist", "core_rotation", "obliques", "abs", "medicine_ball", "med ball russian twist,med ball twist")
X("Rotary Torso Machine", "core_rotation", "obliques", "abs", "machine", "torso rotation machine,seated twist machine", iso=True)
X("Ab Coaster", "core_flexion", "abs", "hip_flexors", "machine", "ab coaster machine,kneeling ab machine")
X("Kettlebell Windmill", "core_lateral", "obliques", "front_delts,hamstrings,glutes", "kettlebell", "kb windmill,windmill", uni=True)
X("Turkish Get-Up", "core_anti_rotation", "front_delts,abs", "obliques,glutes,triceps", "kettlebell", "tgu,get up,kettlebell get up", uni=True)
X("Bear Plank", "core_anti_extension", "abs", "front_delts,quads", "bodyweight", "bear hold,hovering bear", loading="time", track="time")
X("Front Lever", "core_anti_extension", "lats,abs", "upper_back,rear_delts", "pullup_bar", "front lever hold", loading="time", track="time")
X("Tuck Front Lever", "core_anti_extension", "lats,abs", "upper_back", "pullup_bar", "tuck lever,advanced tuck front lever", loading="time", track="time")
X("Front Lever Raise", "core_anti_extension", "lats,abs", "hip_flexors", "pullup_bar", "front lever raises,lever raise")
X("Back Lever", "core_anti_extension", "lats,front_delts", "chest,abs,biceps", "rings", "back lever hold", loading="time", track="time")
X("Planche", "core_anti_extension", "front_delts", "chest,triceps,abs", "bodyweight", "straddle planche,full planche", loading="time", track="time")
X("Tuck Planche", "core_anti_extension", "front_delts", "chest,triceps,abs", "bodyweight", "tuck planche hold", loading="time", track="time")
X("Planche Lean", "core_anti_extension", "front_delts", "chest,abs", "bodyweight", "planche leans", loading="time", track="time")
X("Skin the Cat", "core_flexion", "lats,abs", "biceps,front_delts", "rings", "german hang")
X("Ring Support Hold", "dip", "triceps", "chest,front_delts,abs", "rings", "ring support,top of dip hold", loading="time", track="time")

X("Side Plank Hip Dip", "core_lateral", "obliques", "abs", "bodyweight", "side plank dips,hip dips", uni=True)
X("Heel Touch", "core_lateral", "obliques", "abs", "bodyweight", "heel taps,alternating heel touches", iso=True)
X("Toe Touch Crunch", "core_flexion", "abs", "", "bodyweight", "toe touches,toe reach crunch", iso=True)
X("Standing Cable Crunch", "core_flexion", "abs", "obliques", "cable", "standing rope crunch", iso=True)
X("Weighted Sit-Up", "core_flexion", "abs,hip_flexors", "", "plate", "plate sit up", track="weight_reps")
X("Seated Knee Tuck", "core_flexion", "abs,hip_flexors", "", "bodyweight,bench", "bench knee tuck,seated knee tucks")
X("Hanging L-Sit", "core_flexion", "abs,hip_flexors", "lats,forearms", "pullup_bar", "hanging l sit hold", loading="time", track="time")
X("Cable Rotation", "core_rotation", "obliques", "abs", "cable", "horizontal woodchop,cable twist,standing cable rotation", uni=True)

# ---------------------------------------------------------------- CARRIES
X("Farmer's Carry", "carry", "forearms,traps", "abs,glutes,upper_back", "dumbbell", "farmers walk,farmer walk,farmers carry", track="weight_distance")
X("Suitcase Carry", "carry", "obliques,forearms", "traps,abs", "dumbbell", "single arm farmers carry", uni=True, track="weight_distance")
X("Overhead Carry", "carry", "front_delts,abs", "traps,triceps", "dumbbell", "waiter walk,overhead walk", track="weight_distance")

# expansion 0.2: carries
X("Trap Bar Carry", "carry", "forearms,traps", "abs,glutes,upper_back", "trap_bar", "trap bar farmers walk,hex bar carry", track="weight_distance")
X("Front Rack Carry", "carry", "abs,upper_back", "front_delts,forearms", "kettlebell", "kettlebell front rack carry,rack walk", track="weight_distance")
X("Bottoms-Up Kettlebell Carry", "carry", "forearms,front_delts", "abs,obliques", "kettlebell", "bottoms up carry,bottoms-up walk", uni=True, track="weight_distance")
X("Zercher Carry", "carry", "abs,upper_back", "biceps,quads", "barbell", "zercher walk", track="weight_distance")

# ---------------------------------------------------------------- NECK
X("Plate Neck Curl", "neck", "neck", "", "plate,bench", "neck flexion,lying neck curl", iso=True)
X("Plate Neck Extension", "neck", "neck", "traps", "plate,bench", "lying neck extension", iso=True)
X("Neck Harness Extension", "neck", "neck", "traps", "plate,neck_harness", "neck harness", iso=True)

# expansion 0.2
X("Neck Side Flexion", "neck", "neck", "traps", "plate,bench", "lateral neck flexion,side neck raise", uni=True, iso=True)
X("4-Way Neck Machine", "neck", "neck", "traps", "machine", "neck machine,four way neck", iso=True)

# ---------------------------------------------------------------- OLYMPIC LIFTS AND THEIR PARTS
OL = "glutes,hamstrings,quads"
X("Snatch", "olympic", OL, "traps,upper_back,front_delts,lower_back,calves", "barbell", "full snatch,squat snatch")
X("Power Snatch", "olympic", OL, "traps,upper_back,front_delts,lower_back", "barbell", "")
X("Hang Snatch", "olympic", OL, "traps,upper_back,front_delts", "barbell", "hang squat snatch")
X("Hang Power Snatch", "olympic", "glutes,hamstrings,traps", "quads,upper_back,front_delts", "barbell", "")
X("Muscle Snatch", "olympic", "traps,front_delts,upper_back", "glutes,hamstrings", "barbell", "")
X("Snatch Balance", "olympic", "quads,front_delts", "glutes,triceps,upper_back", "barbell", "drop snatch")
X("Snatch Pull", "olympic", "glutes,hamstrings,traps", "quads,lower_back,upper_back", "barbell", "snatch pulls")
X("Snatch High Pull", "olympic", "traps,glutes,hamstrings", "side_delts,upper_back,quads", "barbell", "")
X("Squat Clean", "olympic", OL, "traps,upper_back,lower_back,calves", "barbell", "full clean,clean (squat)")
X("Hang Squat Clean", "olympic", OL, "traps,upper_back", "barbell", "hang clean (squat),hang full clean")
X("Muscle Clean", "olympic", "traps,upper_back,glutes", "hamstrings,biceps", "barbell", "")
X("Clean Pull", "olympic", "glutes,hamstrings,traps", "quads,lower_back,upper_back", "barbell", "clean pulls")
X("Clean High Pull", "olympic", "traps,glutes,hamstrings", "side_delts,upper_back,quads", "barbell", "high pull,barbell high pull")
X("Clean Deadlift", "hinge", "glutes,quads,hamstrings", "lower_back,upper_back,forearms", "barbell", "clean dl")
X("Clean and Jerk", "olympic", OL, "front_delts,triceps,traps,upper_back", "barbell", "c&j,clean & jerk")
X("Power Clean and Jerk", "olympic", OL, "front_delts,triceps,traps", "barbell", "power clean & jerk")
X("Clean and Press", "olympic", "front_delts,glutes,hamstrings", "triceps,traps,quads", "barbell", "clean & press,barbell clean and press")
X("Push Jerk", "vertical_push", "front_delts,quads", "triceps,glutes,side_delts", "barbell", "")
X("Split Jerk", "vertical_push", "front_delts,quads", "triceps,glutes,side_delts", "barbell", "jerk")
X("Power Jerk", "vertical_push", "front_delts,quads", "triceps,glutes,side_delts", "barbell", "")
X("Thruster", "olympic", "quads,front_delts", "glutes,triceps,abs", "barbell", "barbell thruster")
X("Dumbbell Thruster", "olympic", "quads,front_delts", "glutes,triceps,abs", "dumbbell", "db thruster")
X("Dumbbell Snatch", "olympic", "glutes,hamstrings,front_delts", "traps,quads,obliques", "dumbbell", "single arm dumbbell snatch,db snatch", uni=True)
X("Dumbbell Clean and Press", "olympic", "front_delts,glutes", "triceps,quads,hamstrings", "dumbbell", "db clean and press")
X("Kettlebell Clean", "olympic", "glutes,hamstrings", "forearms,front_delts,abs", "kettlebell", "kb clean", uni=True)
X("Kettlebell Snatch", "olympic", "glutes,hamstrings,front_delts", "traps,obliques,forearms", "kettlebell", "kb snatch", uni=True)
X("Kettlebell Clean and Press", "olympic", "front_delts,glutes", "triceps,hamstrings,abs", "kettlebell", "kb clean and press", uni=True)

# ---------------------------------------------------------------- STRONGMAN
X("Log Press", "vertical_push", "front_delts,triceps", "side_delts,upper_back,abs", "log_bar", "log clean and press,log")
X("Log Clean", "olympic", "glutes,hamstrings,upper_back", "biceps,lower_back,quads", "log_bar", "")
X("Axle Press", "vertical_push", FD, "triceps,side_delts,forearms", "axle_bar", "fat bar press,axle clean and press")
X("Axle Deadlift", "hinge", "glutes,hamstrings,lower_back", "forearms,traps,upper_back", "axle_bar", "fat bar deadlift,axle dl")
X("Axle Clean", "olympic", "glutes,hamstrings,upper_back", "biceps,forearms,lower_back", "axle_bar", "continental clean")
X("Circus Dumbbell Press", "vertical_push", FD, "triceps,side_delts,obliques", "dumbbell", "circus db,strongman dumbbell", uni=True)
X("Atlas Stone Load", "hinge", "glutes,hamstrings,upper_back", "lower_back,biceps,quads", "atlas_stone", "stones,stone to platform,atlas stones")
X("Stone Over Shoulder", "hinge", "glutes,hamstrings,upper_back", "lower_back,biceps,traps", "atlas_stone", "stone to shoulder,atlas stone over shoulder")
X("Sandbag Over Shoulder", "hinge", "glutes,hamstrings,upper_back", "lower_back,biceps,traps", "sandbag", "sandbag to shoulder")
X("Sandbag Carry", "carry", "upper_back,abs", "biceps,quads,glutes", "sandbag", "bear hug carry,sandbag bear hug carry", track="weight_distance")
X("Sandbag Squat", "squat", Q, "upper_back,abs,biceps", "sandbag", "zercher sandbag squat,bear hug squat")
X("Tire Flip", "hinge", "glutes,hamstrings,quads", "lower_back,front_delts,triceps", "tire", "tire flips")
X("Yoke Carry", "carry", "quads,glutes,upper_back", "abs,traps,lower_back", "yoke", "yoke,super yoke,yoke walk", track="weight_distance")
X("Farmer's Handle Carry", "carry", "forearms,traps", "abs,glutes,upper_back", "farmers_handles", "farmers handles,strongman farmers walk", track="weight_distance")
X("Hand-Over-Hand Sled Pull", "horizontal_pull", "lats,biceps", "forearms,upper_back", "sled", "rope sled pull,arm over arm pull", track="weight_distance")

# ---------------------------------------------------------------- JUMPS AND THROWS
X("Box Jump", "jump", "quads,glutes", "calves,hamstrings", "bodyweight,box", "box jumps")
X("Broad Jump", "jump", "glutes,quads", "hamstrings,calves", "bodyweight", "standing long jump,broad jumps")
X("Jump Squat", "jump", "quads,glutes", "calves", "bodyweight", "squat jump,jumping squat")
X("Barbell Jump Squat", "jump", "quads,glutes", "calves", "barbell", "loaded jump squat", track="weight_reps")
X("Trap Bar Jump", "jump", "quads,glutes", "hamstrings,calves,traps", "trap_bar", "hex bar jump,trap bar jump squat", track="weight_reps")
X("Depth Jump", "jump", "quads,glutes", "calves", "bodyweight,box", "drop jump,depth jumps")
X("Tuck Jump", "jump", "quads,glutes", "hip_flexors,calves", "bodyweight", "tuck jumps")
X("Jumping Lunge", "jump", "quads,glutes", "calves,adductors", "bodyweight", "split jump,jump lunge")
X("Skater Jump", "jump", "glutes,quads", "abductors,calves", "bodyweight", "skaters,lateral bound", uni=True)
X("Pogo Hop", "jump", "calves", "quads", "bodyweight", "pogo jumps,pogos,ankle hops")
X("Medicine Ball Slam", "throw", "abs,lats", "front_delts,glutes", "medicine_ball", "ball slam,slam ball,med ball slam")
X("Medicine Ball Chest Pass", "throw", P, "triceps,front_delts", "medicine_ball", "med ball chest pass,chest pass")
X("Rotational Medicine Ball Throw", "throw", "obliques", "abs,glutes", "medicine_ball", "med ball side toss,rotational throw,scoop toss", uni=True)
X("Overhead Medicine Ball Throw", "throw", "abs,lats", "triceps,front_delts", "medicine_ball", "overhead med ball throw,soccer throw")
X("Wall Ball", "squat", "quads,glutes", "front_delts,triceps", "medicine_ball", "wall balls,wall ball shot")

X("Jump Shrug", "olympic", "traps", "glutes,hamstrings,calves", "barbell", "barbell jump shrug")
X("Snatch-Grip Push Press", "vertical_push", FD, "triceps,side_delts,traps,quads", "barbell", "snatch grip push press")

# ---------------------------------------------------------------- CARDIO / CONDITIONING
X("Sled Push", "cardio", "quads,glutes", "calves,front_delts", "sled", "prowler push", track="weight_distance")
X("Sled Drag", "cardio", "quads,glutes,hamstrings", "upper_back", "sled", "backward sled drag,sled pull", track="weight_distance")
X("Incline Treadmill Walk", "cardio", "cardio", "glutes,calves", "cardio_machine", "incline walk,12-3-30,treadmill", track="distance_time")
X("Treadmill Run", "cardio", "cardio", "quads,calves", "cardio_machine", "run,running,jog", track="distance_time")
X("Stair Climber", "cardio", "cardio", "glutes,quads", "cardio_machine", "stairmaster,stair stepper,stepmill,step mill", track="time")
X("Stationary Bike", "cardio", "cardio", "quads", "cardio_machine", "bike,exercise bike,spin bike,cycling,bikeerg,bike erg,upright bike", track="distance_time")
X("Assault Bike", "cardio", "cardio", "quads,front_delts", "cardio_machine", "air bike,fan bike,echo bike", track="distance_time")
X("Rowing Machine", "cardio", "cardio", "upper_back,quads", "cardio_machine", "rower,erg,concept2", track="distance_time")
X("Elliptical", "cardio", "cardio", "quads,glutes", "cardio_machine", "cross trainer", track="distance_time")
X("Jump Rope", "cardio", "cardio", "calves", "bodyweight", "skipping,skip rope", loading="time", track="time")

# expansion 0.2: conditioning
X("Outdoor Run", "cardio", "cardio", "quads,calves", "bodyweight", "running outside,road run,trail run", loading="time", track="distance_time")
X("Sprint", "cardio", "cardio", "hamstrings,glutes,quads", "bodyweight", "sprints,hill sprint,100m", loading="time", track="distance_time")
X("Walk", "cardio", "cardio", "calves", "bodyweight", "walking,outdoor walk,steps", loading="time", track="distance_time")
X("Hike", "cardio", "cardio", "quads,glutes", "bodyweight", "hiking,trail hike", loading="time", track="distance_time")
X("Ruck", "cardio", "cardio", "upper_back,quads", "plate", "rucking,weighted walk,ruck march,weight vest walk", track="weight_distance")
X("Outdoor Cycling", "cardio", "cardio", "quads", "bodyweight", "road bike,bike ride,cycling outdoors", loading="time", track="distance_time")
X("Swimming", "cardio", "cardio", "lats,front_delts", "bodyweight", "swim,laps,pool", loading="time", track="distance_time")
X("Ski Erg", "cardio", "cardio", "lats,triceps,abs", "cardio_machine", "skierg,ski machine,ski ergometer", track="distance_time")
X("Recumbent Bike", "cardio", "cardio", "quads", "cardio_machine", "recumbent cycle,seated bike", track="distance_time")
X("Burpee", "cardio", "cardio", "chest,quads,front_delts", "bodyweight", "burpees")
X("Mountain Climber", "cardio", "cardio", "abs,hip_flexors", "bodyweight", "mountain climbers", loading="time", track="time")
X("Jumping Jack", "cardio", "cardio", "calves", "bodyweight", "jumping jacks,star jumps", loading="time", track="time")
X("High Knees", "cardio", "cardio", "hip_flexors,calves", "bodyweight", "high knee run", loading="time", track="time")
X("Bear Crawl", "cardio", "cardio", "front_delts,quads,abs", "bodyweight", "bear crawls", loading="time", track="time")
X("Double-Under", "cardio", "cardio", "calves", "bodyweight", "double unders,dus", loading="bodyweight", track="reps")
X("Battle Ropes", "cardio", "cardio", "front_delts,abs", "battle_rope", "battle rope,rope waves,heavy ropes", track="time")
X("Heavy Bag", "cardio", "cardio", "front_delts,obliques", "bodyweight", "boxing,punching bag,bag work,kickboxing", loading="time", track="time")
X("Shadowboxing", "cardio", "cardio", "front_delts", "bodyweight", "shadow boxing", loading="time", track="time")

X("Treadmill Walk", "cardio", "cardio", "calves", "cardio_machine", "flat treadmill walk", track="distance_time")
X("Arc Trainer", "cardio", "cardio", "quads,glutes", "cardio_machine", "arc", track="distance_time")
X("Vertical Climber", "cardio", "cardio", "lats,quads", "cardio_machine", "versaclimber,climber machine", track="time")

# expansion 0.5: commercial gym gaps (17 Dec audit)
X("Upper Body Ergometer", "cardio", "cardio", "front_delts,upper_back", "cardio_machine", "ube,arm bike,arm ergometer,arm cycle,hand bike", track="time")
X("Jacob's Ladder", "cardio", "cardio", "quads,glutes,front_delts", "cardio_machine", "jacobs ladder,ladder climber", track="time")
X("Curved Treadmill Run", "cardio", "cardio", "hamstrings,glutes,calves", "cardio_machine", "curved treadmill,airrunner,assault runner,woodway curve,non-motorized treadmill,manual treadmill", track="distance_time")
X("Machine Deadlift", "hinge", "glutes,hamstrings", "quads,lower_back,traps", "plate_loaded_machine", "lever deadlift,leverage deadlift,hammer strength deadlift,ground base deadlift,deadlift machine")
X("Jammer Press", "vertical_push", FD, "triceps,upper_chest,quads", "plate_loaded_machine", "jammer,ground base jammer,hammer strength jammer,linear jammer,landmine jammer")
X("Lying Machine Squat", "squat", "quads", "glutes", "plate_loaded_machine", "super squat,lying lever squat,lying squat machine,leverage lying squat")
X("Smith Machine Deadlift", "hinge", "glutes,hamstrings", "lower_back,quads,traps,forearms", "smith_machine", "smith deadlift")
X("Smith Machine Good Morning", "hinge", "hamstrings,lower_back", "glutes", "smith_machine", "smith good morning")
X("Smith Machine Step-Up", "lunge", "quads,glutes", "hamstrings", "smith_machine,box", "smith step up", uni=True)
X("Cable Wrist Curl", "wrist", "forearms", "", "cable", "low pulley wrist curl,cable forearm curl", iso=True)
X("Dumbbell Clean", "olympic", "glutes,hamstrings,traps", "quads,front_delts,forearms", "dumbbell", "db clean,dumbbell power clean,dumbbell hang clean")
X("Kettlebell Thruster", "olympic", "quads,front_delts", "glutes,triceps,abs", "kettlebell", "kb thruster,double kettlebell thruster")
X("Kettlebell Jerk", "olympic", FD, "triceps,quads,side_delts", "kettlebell", "kb jerk,double kettlebell jerk,single arm kettlebell jerk")
X("Kettlebell Clean and Jerk", "olympic", "front_delts,glutes", "triceps,quads,hamstrings", "kettlebell", "kb clean and jerk,long cycle,kettlebell long cycle")
X("Barbell Lunge", "lunge", "quads,glutes", "adductors,hamstrings", "barbell", "barbell forward lunge,bb lunge,stationary barbell lunge", uni=True)
X("Decline Leg Raise", "core_flexion", "abs,hip_flexors", "", "bodyweight,decline_bench", "decline bench leg raise,decline reverse crunch")
X("Sledgehammer Swing", "core_rotation", "obliques,abs", "lats,front_delts,forearms", "tire", "sledgehammer slam,sledgehammer,tire strike,tire slam")

# ---------------------------------------------------------------- FORM CUES
# Two or three short cues for the lifts most people log, shown in the lift's
# ⋯ menu under "How to do it". Each says what to do, in a few words.
CUES = {
    "barbell-bench-press": ["Eyes under the bar, feet flat", "Squeeze your shoulder blades together and down", "Touch low on the chest, press up and back"],
    "incline-barbell-bench-press": ["Bench at 30 to 45 degrees", "Lower to the top of the chest", "Keep your shoulder blades pinned"],
    "close-grip-bench-press": ["Hands just inside shoulder width", "Elbows close to your sides", "Touch the lower chest, press straight up"],
    "dumbbell-bench-press": ["Dumbbells over your shoulders, palms forward", "Lower until they're beside your chest", "Press up and slightly in"],
    "incline-dumbbell-bench-press": ["Bench at 30 to 45 degrees", "Lower to the sides of your upper chest", "Press up without clanking the bells"],
    "machine-chest-press": ["Handles level with mid-chest", "Shoulders back against the pad", "Press out, then return slowly"],
    "push-up": ["Hands under your shoulders", "Body straight from head to heels", "Chest to a fist's height off the floor"],
    "chest-dip": ["Lean forward a little", "Lower until your shoulders are just below your elbows", "Press up to straight arms"],
    "cable-fly": ["Soft bend in the elbows, fixed", "Hug a big tree in front of you", "Stop when your hands meet"],
    "pec-deck": ["Seat so the handles are at chest height", "Elbows slightly bent", "Squeeze the handles together, open slowly"],
    "back-squat": ["Bar on your upper back, grip tight", "Brace, then sit down between your heels", "Knees track over your toes, stand up through mid-foot"],
    "front-squat": ["Bar on the front of your shoulders, elbows high", "Sit straight down, chest up", "Drive up keeping the elbows high"],
    "goblet-squat": ["Hold the weight at your chest", "Elbows inside your knees at the bottom", "Stand up through your whole foot"],
    "hack-squat": ["Feet mid-platform, shoulder width", "Lower until thighs are at least parallel", "Push through your whole foot"],
    "smith-machine-squat": ["Feet slightly in front of the bar", "Sit down and back under control", "Drive up through mid-foot"],
    "leg-press": ["Feet shoulder width, mid-platform", "Lower until your hips start to curl", "Press through your whole foot, knees soft at the top"],
    "bulgarian-split-squat": ["Back foot laces-down on the bench", "Front foot far enough that the knee stays over the foot", "Drop the back knee straight down"],
    "dumbbell-walking-lunge": ["Long step, torso tall", "Back knee to just above the floor", "Push through the front heel into the next step"],
    "dumbbell-reverse-lunge": ["Step back, not out", "Lower the back knee straight down", "Drive up through the front foot"],
    "dumbbell-step-up": ["Whole foot on the box", "Push through the top leg, not the bottom one", "Lower under control"],
    "deadlift": ["Bar over mid-foot, shins close", "Brace and pull the slack out of the bar", "Push the floor away, bar stays against your legs"],
    "sumo-deadlift": ["Wide stance, toes out, hands inside the knees", "Knees pushed out over the toes", "Chest up, push the floor apart"],
    "trap-bar-deadlift": ["Stand in the centre of the bar", "Hips a little higher than a squat", "Stand up tall, push the floor away"],
    "romanian-deadlift": ["Start standing, soft knees", "Push your hips back, bar slides down your thighs", "Stop when your hamstrings stretch, then stand"],
    "dumbbell-romanian-deadlift": ["Dumbbells close to your legs", "Hips back, back flat", "Stand up by driving the hips forward"],
    "good-morning": ["Bar on your upper back, soft knees", "Hips back until your torso nears level", "Back stays flat the whole way"],
    "barbell-hip-thrust": ["Shoulder blades on the bench edge, bar over the hips", "Chin tucked, ribs down", "Drive up until hips are level, squeeze your glutes"],
    "barbell-glute-bridge": ["Back on the floor, bar over the hips", "Heels close to your glutes", "Squeeze up until hips are level"],
    "back-extension": ["Pad just below the hip crease", "Lower with a flat back", "Rise until your body is straight, no higher"],
    "kettlebell-swing": ["Hike the bell back between your legs", "Snap the hips forward to float it", "Arms are ropes, the hips do the work"],
    "leg-extension": ["Knee in line with the machine's pivot", "Pad just above the ankles", "Straighten fully, lower slowly"],
    "lying-leg-curl": ["Knees just off the bench edge", "Hips stay down on the pad", "Curl all the way, lower slowly"],
    "seated-leg-curl": ["Knee in line with the pivot, thigh pad snug", "Curl until your heels pass under the seat", "Let it back up slowly"],
    "standing-calf-raise": ["Balls of the feet on the edge", "Full stretch at the bottom, pause", "Rise as high as you can"],
    "seated-calf-raise": ["Pad snug on the lower thighs", "Let the heels drop all the way", "Push up to the top and hold a beat"],
    "hip-abduction-machine": ["Sit tall, back on the pad", "Push the knees out under control", "Return slowly, don't let the plates touch"],
    "overhead-press": ["Bar on the front of your shoulders, grip just outside", "Squeeze your glutes, ribs down", "Press up and move your head through"],
    "push-press": ["Dip a few inches straight down", "Drive up hard with the legs", "Finish the press with the arms"],
    "seated-dumbbell-shoulder-press": ["Back against the pad", "Dumbbells at ear height, palms forward", "Press up, stop short of clanking"],
    "arnold-press": ["Start palms facing you at chin height", "Rotate the palms forward as you press", "Reverse it on the way down"],
    "landmine-press": ["Bar end at the shoulder", "Press up and forward along the bar's path", "Keep your ribs down"],
    "dumbbell-lateral-raise": ["Slight bend in the elbows", "Lead with the elbows, up to shoulder height", "Lower slowly, no swinging"],
    "cable-lateral-raise": ["Cable set low, behind you", "Raise out to the side to shoulder height", "Lower slowly against the pull"],
    "bent-over-dumbbell-reverse-fly": ["Hinge forward, back flat", "Raise out to the sides, elbows soft", "Squeeze the backs of your shoulders"],
    "face-pull": ["Rope at face height", "Pull to your forehead, hands apart", "Finish with the knuckles pointing back"],
    "barbell-row": ["Hinge to about 45 degrees, back flat", "Pull to your lower ribs", "Lower under control, torso stays put"],
    "pendlay-row": ["Torso near level, bar on the floor", "Pull fast to the lower chest", "Return the bar to the floor each rep"],
    "t-bar-row": ["Chest up, back flat", "Pull the handle to your chest", "Lower until your arms are straight"],
    "single-arm-dumbbell-row": ["Hand and knee on the bench, back flat", "Pull the dumbbell to your hip", "Let it hang to a full stretch"],
    "seated-cable-row": ["Sit tall, knees soft", "Pull to your belly, shoulders back", "Reach forward without rounding"],
    "inverted-row": ["Body straight, heels down", "Pull your chest to the bar", "Lower to straight arms"],
    "lat-pulldown": ["Thighs locked under the pad", "Pull the bar to your upper chest", "Elbows down and back, return slowly"],
    "pull-up": ["Hands just outside your shoulders", "Pull until your chin clears the bar", "Lower to straight arms each rep"],
    "chin-up": ["Palms facing you, shoulder width", "Pull your chest toward the bar", "Lower all the way"],
    "barbell-shrug": ["Arms straight, bar at your thighs", "Shoulders straight up to your ears", "Hold a beat, lower slowly"],
    "dumbbell-shrug": ["Dumbbells at your sides", "Shoulders straight up, no rolling", "Pause at the top"],
    "barbell-curl": ["Elbows pinned at your sides", "Curl without swinging your body", "Lower all the way down"],
    "dumbbell-curl": ["Palms forward, elbows still", "Curl up, turning the pinkie up", "Lower slowly to straight arms"],
    "hammer-curl": ["Palms facing each other", "Elbows still at your sides", "Lower under control"],
    "incline-dumbbell-curl": ["Bench at about 60 degrees, arms hanging", "Curl without moving the elbows forward", "Lower to a full stretch"],
    "ez-bar-preacher-curl": ["Armpits snug on the pad", "Curl up, don't lift off the pad", "Lower almost straight, slowly"],
    "triceps-rope-pushdown": ["Elbows pinned at your sides", "Push down and pull the rope apart", "Let it rise to about 90 degrees"],
    "ez-bar-skull-crusher": ["Upper arms angled slightly back", "Lower the bar behind your forehead", "Only the elbows bend"],
    "overhead-cable-triceps-extension": ["Face away from the cable, elbows by your ears", "Straighten your arms forward and up", "Let the elbows bend to a full stretch"],
    "overhead-dumbbell-triceps-extension": ["Hold one dumbbell overhead with both hands", "Lower behind your head, elbows in", "Straighten fully"],
    "plank": ["Elbows under your shoulders", "Squeeze glutes, ribs down", "Body straight, breathe"],
    "hanging-leg-raise": ["Hang still, no swinging", "Curl your pelvis up as the legs rise", "Lower slowly"],
    "cable-crunch": ["Kneel, rope beside your head", "Curl your ribs toward your hips", "Hips stay still"],
    "ab-wheel-rollout": ["Start on your knees, ribs down", "Roll out as far as you can keep your back flat", "Pull back with your abs"],
    "pallof-press": ["Stand side-on to the cable", "Press straight out from your chest", "Don't let it turn you"],
    "farmer-s-carry": ["Stand tall, shoulders back", "Short, quick steps", "Grip hard, don't let the weights swing"],
}

# ---------------------------------------------------------------- VALIDATE + WRITE
errs = []
ids = Counter(r["id"] for r in rows)
errs += [f"cues for unknown id {i}" for i in CUES if i not in ids]
for r in rows:
    r["cues"] = CUES.get(r["id"], [])
errs += [f"duplicate id {i}" for i, n in ids.items() if n > 1]
alias_owner = {}
for r in rows:
    for m in r["primary_muscles"] + r["secondary_muscles"]:
        if m not in MUSCLES: errs.append(f"{r['id']}: bad muscle {m}")
    for e in r["equipment"]:
        if e not in EQUIPMENT: errs.append(f"{r['id']}: bad equipment {e}")
    if r["tracking"] not in TRACKING: errs.append(f"{r['id']}: bad tracking")
    if set(r["primary_muscles"]) & set(r["secondary_muscles"]): errs.append(f"{r['id']}: muscle in both lists")
    for a in [r["name"].lower()] + r["aliases"]:
        alias_owner.setdefault(a.lower(), []).append(r["id"])
dupe_alias = {a: o for a, o in alias_owner.items() if len(o) > 1}
if errs:
    sys.exit("\n".join(errs))

meta = {
    "version": "0.5.0",
    "generated": "2026-12-17",
    "count": len(rows),
    "vocab": {
        "movement_pattern": sorted(PATTERNS), "muscles": sorted(MUSCLES),
        "equipment": sorted(EQUIPMENT), "loading_type": sorted({v[0] for v in EQUIPMENT.values() if v}),
        "tracking": sorted(TRACKING), "icon": sorted(set(PATTERNS.values())),
        "equipment_badge": sorted({v[1] for v in EQUIPMENT.values() if v}),
    },
    "pattern_to_icon": PATTERNS,
}
with open(f"{OUT}/exercises.json", "w") as f:
    json.dump({"meta": meta, "exercises": rows}, f, indent=2)
with open(f"{OUT}/exercises.csv", "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0]))
    w.writeheader()
    for r in rows:
        w.writerow({k: "; ".join(v) if isinstance(v, list) else v for k, v in r.items()})

print("count", len(rows))
print("shared aliases (ok if intentional):", dupe_alias)
for k in ["movement_pattern", "icon", "loading_type", "tracking"]:
    print(k, dict(Counter(r[k] for r in rows)))
prim = Counter(m for r in rows for m in r["primary_muscles"])
print("primary muscle coverage", dict(prim))
