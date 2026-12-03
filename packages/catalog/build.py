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
    # support equipment (never first in the list)
    "bench": None, "incline_bench": None, "decline_bench": None, "preacher_bench": None,
    "squat_rack": None, "box": None, "rope_attachment": None, "dip_belt": None,
    "roman_chair": ("bodyweight", "bodyweight"), "neck_harness": None,
}

TRACKING = {"weight_reps", "reps", "assisted_reps", "time", "weight_time", "distance_time", "weight_distance"}

rows = []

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
X("Machine Chest Press", "horizontal_push", P, "front_delts,triceps", "machine", "chest press,seated chest press,selectorized chest press")
X("Incline Machine Chest Press", "incline_push", "upper_chest", "front_delts,triceps", "machine", "incline chest press machine")
X("Decline Machine Chest Press", "decline_push", P, "triceps,front_delts", "machine", "decline chest press machine")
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
X("Cable Fly", "chest_fly", P, "front_delts", "cable", "cable crossover,standing cable fly,mid cable fly,cable flye", iso=True)
X("High-to-Low Cable Fly", "chest_fly", P, "front_delts", "cable", "high cable crossover,lower chest fly,decline cable fly", iso=True)
X("Low-to-High Cable Fly", "chest_fly", "upper_chest", "front_delts", "cable", "low cable crossover,upper chest fly,incline cable fly", iso=True)
X("Seated Cable Fly", "chest_fly", P, "front_delts", "cable,bench", "bench cable fly,lying cable fly", iso=True)
X("Single-Arm Cable Fly", "chest_fly", P, "front_delts", "cable", "one arm cable crossover", uni=True, iso=True)
X("Pec Deck", "chest_fly", P, "front_delts", "machine", "machine fly,pec dec,butterfly,chest fly machine,pec fly", iso=True)
X("Dumbbell Pullover", "pullover", "chest,lats", "triceps", "dumbbell,bench", "db pullover,straight-arm pullover", iso=True)
X("Plate Svend Press", "horizontal_push", P, "front_delts", "plate", "svend press,plate squeeze press", iso=True)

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
X("Machine Shoulder Press", "vertical_push", FD, "side_delts,triceps", "machine", "shoulder press machine,seated machine press")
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
X("Bent-Over Dumbbell Reverse Fly", "rear_delt_fly", "rear_delts", "upper_back", "dumbbell", "rear delt fly,bent over lateral raise,rear lateral raise,reverse fly", iso=True)
X("Chest-Supported Reverse Fly", "rear_delt_fly", "rear_delts", "upper_back", "dumbbell,incline_bench", "incline reverse fly,prone rear delt raise", iso=True)
X("Cable Reverse Fly", "rear_delt_fly", "rear_delts", "upper_back", "cable", "rear delt cable fly,reverse cable crossover,cable rear delt fly", iso=True)
X("Single-Arm Cable Rear Delt Fly", "rear_delt_fly", "rear_delts", "upper_back", "cable", "cross-body cable rear delt raise", uni=True, iso=True)
X("Face Pull", "horizontal_pull", "rear_delts", "upper_back,traps", "cable,rope_attachment", "cable face pull,rope face pull")
X("Band Pull-Apart", "rear_delt_fly", "rear_delts", "upper_back", "band", "pull apart", iso=True)
X("Dumbbell Rear Delt Row", "horizontal_pull", "rear_delts", "upper_back,lats", "dumbbell,bench", "rear delt row,wide elbow db row", uni=True)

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

# ---------------------------------------------------------------- BACK: HORIZONTAL PULL
UB = "upper_back"
X("Barbell Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts,lower_back", "barbell", "bent-over row,bent over barbell row,bb row,bor")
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
X("Plate-Loaded Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "plate_loaded_machine", "hammer strength row,iso-lateral row,low row machine,high row machine")
X("Inverted Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "bodyweight,smith_machine", "bodyweight row,australian pull up")
X("Ring Row", "horizontal_pull", "upper_back,lats", "biceps,rear_delts", "rings", "trx row,suspension row")

# ---------------------------------------------------------------- TRAPS
X("Barbell Shrug", "shrug", "traps", "forearms", "barbell", "shrug,bb shrug", iso=True)
X("Dumbbell Shrug", "shrug", "traps", "forearms", "dumbbell", "db shrug", iso=True)
X("Trap Bar Shrug", "shrug", "traps", "forearms", "trap_bar", "hex bar shrug", iso=True)
X("Smith Machine Shrug", "shrug", "traps", "", "smith_machine", "smith shrug", iso=True)
X("Cable Shrug", "shrug", "traps", "", "cable", "", iso=True)
X("Machine Shrug", "shrug", "traps", "", "machine", "plate loaded shrug,shrug machine", iso=True)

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
X("Single-Leg Romanian Deadlift", "hinge", H, "lower_back,abductors", "dumbbell", "single leg rdl,sl rdl,one leg deadlift", uni=True)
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
X("Seated Leg Press", "squat", Q, "adductors", "machine", "horizontal leg press,selectorized leg press")
X("Bodyweight Squat", "squat", Q, "", "bodyweight", "air squat,squat bodyweight")
X("Pistol Squat", "squat", Q, "abs,adductors", "bodyweight", "single leg squat", uni=True)
X("Sissy Squat", "knee_extension", "quads", "", "bodyweight", "sissy squat bench", iso=True)

# ---------------------------------------------------------------- LUNGE / SINGLE LEG
X("Bulgarian Split Squat", "lunge", "quads,glutes", "adductors,hamstrings", "dumbbell,bench", "bss,rear foot elevated split squat,rfess,db bulgarian split squat", uni=True)
X("Barbell Bulgarian Split Squat", "lunge", "quads,glutes", "adductors,hamstrings", "barbell,bench", "bb bulgarian", uni=True)
X("Smith Machine Bulgarian Split Squat", "lunge", "quads,glutes", "adductors", "smith_machine,bench", "smith bulgarian,smith split squat", uni=True)
X("Dumbbell Split Squat", "lunge", "quads,glutes", "adductors", "dumbbell", "split squat,static lunge", uni=True)
X("Dumbbell Walking Lunge", "lunge", "quads,glutes", "adductors,hamstrings", "dumbbell", "walking lunge,db lunge", uni=True)
X("Barbell Walking Lunge", "lunge", "quads,glutes", "adductors,hamstrings", "barbell", "bb walking lunge", uni=True)
X("Dumbbell Reverse Lunge", "lunge", "glutes,quads", "adductors,hamstrings", "dumbbell", "reverse lunge,back lunge", uni=True)
X("Barbell Reverse Lunge", "lunge", "glutes,quads", "adductors,hamstrings", "barbell", "bb reverse lunge", uni=True)
X("Deficit Reverse Lunge", "lunge", "glutes,quads", "adductors", "dumbbell", "", uni=True)
X("Dumbbell Forward Lunge", "lunge", "quads,glutes", "adductors", "dumbbell", "forward lunge,front lunge", uni=True)
X("Lateral Lunge", "lunge", "adductors,glutes,quads", "", "dumbbell", "side lunge,cossack squat", uni=True)
X("Curtsy Lunge", "lunge", "glutes,quads", "abductors,adductors", "dumbbell", "", uni=True)
X("Dumbbell Step-Up", "lunge", "quads,glutes", "hamstrings", "dumbbell,box", "step up,box step up", uni=True)
X("Barbell Step-Up", "lunge", "quads,glutes", "hamstrings", "barbell,box", "", uni=True)
X("Bodyweight Lunge", "lunge", "quads,glutes", "", "bodyweight", "lunges", uni=True)

# ---------------------------------------------------------------- KNEE EXTENSION / FLEXION
X("Leg Extension", "knee_extension", "quads", "", "machine", "quad extension,knee extension,leg ext", iso=True)
X("Single-Leg Leg Extension", "knee_extension", "quads", "", "machine", "one leg extension", uni=True, iso=True)
X("Reverse Nordic", "knee_extension", "quads", "hip_flexors", "bodyweight", "reverse nordic curl", iso=True)
X("Lying Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "prone leg curl,hamstring curl,lying hamstring curl", iso=True)
X("Seated Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "seated hamstring curl", iso=True)
X("Standing Single-Leg Curl", "knee_flexion", "hamstrings", "calves", "machine", "standing leg curl,single leg hamstring curl", uni=True, iso=True)
X("Dumbbell Leg Curl", "knee_flexion", "hamstrings", "", "dumbbell,bench", "lying db leg curl", iso=True)
X("Cable Leg Curl", "knee_flexion", "hamstrings", "", "cable", "standing cable hamstring curl", uni=True, iso=True)
X("Nordic Hamstring Curl", "knee_flexion", "hamstrings", "glutes,calves", "bodyweight", "nordic curl,nordics,natural leg curl", iso=True)
X("Glute-Ham Raise", "knee_flexion", "hamstrings,glutes", "lower_back,calves", "ghd", "ghr,glute ham raise")
X("Stability Ball Leg Curl", "knee_flexion", "hamstrings", "glutes", "stability_ball", "swiss ball leg curl,ball hamstring curl", iso=True)

# ---------------------------------------------------------------- GLUTES / HIP
G = "glutes"
X("Barbell Hip Thrust", "hip_extension", G, "hamstrings,quads", "barbell,bench", "hip thrust,bb hip thrust,glute thrust")
X("Smith Machine Hip Thrust", "hip_extension", G, "hamstrings", "smith_machine,bench", "smith hip thrust")
X("Machine Hip Thrust", "hip_extension", G, "hamstrings", "machine", "hip thrust machine,glute drive")
X("Dumbbell Hip Thrust", "hip_extension", G, "hamstrings", "dumbbell,bench", "db hip thrust")
X("Single-Leg Hip Thrust", "hip_extension", G, "hamstrings", "bodyweight,bench", "one leg hip thrust", uni=True)
X("Barbell Glute Bridge", "hip_extension", G, "hamstrings", "barbell", "glute bridge,weighted glute bridge")
X("Bodyweight Glute Bridge", "hip_extension", G, "hamstrings", "bodyweight", "bridge,floor bridge")
X("Single-Leg Glute Bridge", "hip_extension", G, "hamstrings", "bodyweight", "one leg bridge", uni=True)
X("Cable Glute Kickback", "hip_extension", G, "hamstrings", "cable", "cable kickback,glute kickback", uni=True, iso=True)
X("Machine Glute Kickback", "hip_extension", G, "hamstrings", "machine", "glute kickback machine,rear kick machine", uni=True, iso=True)
X("Hip Abduction Machine", "hip_abduction", "abductors,glutes", "", "machine", "abductor machine,outer thigh machine,hip abduction,seated abduction", iso=True)
X("Cable Hip Abduction", "hip_abduction", "abductors,glutes", "", "cable", "standing cable abduction", uni=True, iso=True)
X("Banded Lateral Walk", "hip_abduction", "abductors,glutes", "", "band", "monster walk,band walk,crab walk", iso=True)
X("Hip Adduction Machine", "hip_adduction", "adductors", "", "machine", "adductor machine,inner thigh machine,hip adduction", iso=True)
X("Cable Hip Adduction", "hip_adduction", "adductors", "", "cable", "standing cable adduction", uni=True, iso=True)
X("Copenhagen Plank", "hip_adduction", "adductors", "obliques", "bodyweight,bench", "copenhagen adduction,copenhagen side plank", uni=True, iso=True, loading="time", track="time")

# ---------------------------------------------------------------- CALVES
X("Standing Calf Raise", "calf_raise", "calves", "", "machine", "standing calf machine,calf raise", iso=True)
X("Seated Calf Raise", "calf_raise", "calves", "", "plate_loaded_machine", "seated calf machine,soleus raise", iso=True)
X("Leg Press Calf Raise", "calf_raise", "calves", "", "plate_loaded_machine", "calf press,leg press calf press", iso=True)
X("Smith Machine Calf Raise", "calf_raise", "calves", "", "smith_machine", "smith calf raise", iso=True)
X("Donkey Calf Raise", "calf_raise", "calves", "", "machine", "donkey calf machine", iso=True)
X("Single-Leg Dumbbell Calf Raise", "calf_raise", "calves", "", "dumbbell", "one leg calf raise", uni=True, iso=True)
X("Bodyweight Calf Raise", "calf_raise", "calves", "", "bodyweight", "standing calf raise bodyweight", iso=True)
X("Tibialis Raise", "ankle_dorsiflexion", "tibialis", "", "bodyweight", "tib raise,tibia raise", iso=True)

# ---------------------------------------------------------------- BICEPS
B = "biceps"
X("Barbell Curl", "elbow_flexion", B, "brachialis,forearms", "barbell", "bb curl,standing barbell curl,straight bar curl", iso=True)
X("EZ-Bar Curl", "elbow_flexion", B, "brachialis,forearms", "ez_bar", "ez curl,cambered bar curl", iso=True)
X("Dumbbell Curl", "elbow_flexion", B, "brachialis,forearms", "dumbbell", "db curl,alternating dumbbell curl,bicep curl,standing dumbbell curl", iso=True)
X("Seated Dumbbell Curl", "elbow_flexion", B, "brachialis", "dumbbell,bench", "seated db curl", iso=True)
X("Incline Dumbbell Curl", "elbow_flexion", B, "brachialis", "dumbbell,incline_bench", "incline curl", iso=True)
X("Hammer Curl", "elbow_flexion", "brachialis,forearms", "biceps", "dumbbell", "db hammer curl,neutral grip curl", iso=True)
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
X("Reverse Curl", "elbow_flexion", "brachialis,forearms", "biceps", "ez_bar", "reverse grip curl,overhand curl", iso=True)
X("Zottman Curl", "elbow_flexion", "biceps,forearms", "brachialis", "dumbbell", "", iso=True)
X("Machine Bicep Curl", "elbow_flexion", B, "brachialis", "machine", "bicep curl machine,arm curl machine", iso=True)

# ---------------------------------------------------------------- TRICEPS
X("Close-Grip Bench Press", "horizontal_push", T, "chest,front_delts", "barbell,bench", "cgbp,close grip bench,narrow grip bench")
X("Smith Machine Close-Grip Bench Press", "horizontal_push", T, "chest,front_delts", "smith_machine,bench", "smith close grip")
X("JM Press", "elbow_extension", T, "chest", "barbell,bench", "")
X("EZ-Bar Skull Crusher", "elbow_extension", T, "", "ez_bar,bench", "skull crusher,skullcrusher,lying triceps extension,french press,ltc", iso=True)
X("Dumbbell Skull Crusher", "elbow_extension", T, "", "dumbbell,bench", "db skull crusher,db lying triceps extension", iso=True)
X("Triceps Rope Pushdown", "elbow_extension", T, "", "cable,rope_attachment", "rope pushdown,tricep pushdown,rope pressdown,triceps pushdown", iso=True)
X("Triceps Bar Pushdown", "elbow_extension", T, "", "cable", "straight bar pushdown,v-bar pushdown,cable pressdown", iso=True)
X("Reverse-Grip Triceps Pushdown", "elbow_extension", T, "forearms", "cable", "underhand pushdown", iso=True)
X("Single-Arm Cable Pushdown", "elbow_extension", T, "", "cable", "one arm pushdown", uni=True, iso=True)
X("Overhead Cable Triceps Extension", "elbow_extension", T, "", "cable,rope_attachment", "overhead rope extension,cable overhead extension,french press cable", iso=True)
X("Single-Arm Overhead Cable Extension", "elbow_extension", T, "", "cable", "one arm overhead cable extension", uni=True, iso=True)
X("Cross-Body Cable Triceps Extension", "elbow_extension", T, "", "cable", "katana extension,cross cable extension", uni=True, iso=True)
X("Overhead Dumbbell Triceps Extension", "elbow_extension", T, "", "dumbbell", "seated db overhead extension,two hand overhead extension", iso=True)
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

# ---------------------------------------------------------------- FOREARMS / GRIP
X("Barbell Wrist Curl", "wrist", "forearms", "", "barbell,bench", "wrist curl", iso=True)
X("Dumbbell Wrist Curl", "wrist", "forearms", "", "dumbbell,bench", "db wrist curl", iso=True)
X("Reverse Wrist Curl", "wrist", "forearms", "", "dumbbell,bench", "wrist extension,reverse db wrist curl", iso=True)
X("Wrist Roller", "wrist", "forearms", "", "plate", "forearm roller", iso=True)
X("Dead Hang", "grip", "forearms", "lats", "pullup_bar", "bar hang,hang", loading="time", track="time")
X("Plate Pinch", "grip", "forearms", "", "plate", "pinch grip hold", track="weight_time")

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
X("Captain's Chair Knee Raise", "core_flexion", "abs,hip_flexors", "", "machine", "captains chair,vertical knee raise,roman chair leg raise", loading="bodyweight", track="reps")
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

# ---------------------------------------------------------------- CARRIES
X("Farmer's Carry", "carry", "forearms,traps", "abs,glutes,upper_back", "dumbbell", "farmers walk,farmer walk,farmers carry,trap bar carry", track="weight_distance")
X("Suitcase Carry", "carry", "obliques,forearms", "traps,abs", "dumbbell", "single arm farmers carry", uni=True, track="weight_distance")
X("Overhead Carry", "carry", "front_delts,abs", "traps,triceps", "dumbbell", "waiter walk,overhead walk", track="weight_distance")

# ---------------------------------------------------------------- NECK
X("Plate Neck Curl", "neck", "neck", "", "plate,bench", "neck flexion,lying neck curl", iso=True)
X("Plate Neck Extension", "neck", "neck", "traps", "plate,bench", "lying neck extension", iso=True)
X("Neck Harness Extension", "neck", "neck", "traps", "plate,neck_harness", "neck harness", iso=True)

# ---------------------------------------------------------------- CARDIO / CONDITIONING
X("Sled Push", "cardio", "quads,glutes", "calves,front_delts", "sled", "prowler push", track="weight_distance")
X("Sled Drag", "cardio", "quads,glutes,hamstrings", "upper_back", "sled", "backward sled drag,sled pull", track="weight_distance")
X("Incline Treadmill Walk", "cardio", "cardio", "glutes,calves", "cardio_machine", "incline walk,12-3-30,treadmill", track="distance_time")
X("Treadmill Run", "cardio", "cardio", "quads,calves", "cardio_machine", "run,running,jog", track="distance_time")
X("Stair Climber", "cardio", "cardio", "glutes,quads", "cardio_machine", "stairmaster,stair stepper,stepmill", track="time")
X("Stationary Bike", "cardio", "cardio", "quads", "cardio_machine", "bike,exercise bike,spin bike,cycling", track="distance_time")
X("Assault Bike", "cardio", "cardio", "quads,front_delts", "cardio_machine", "air bike,fan bike,echo bike", track="distance_time")
X("Rowing Machine", "cardio", "cardio", "upper_back,quads", "cardio_machine", "rower,erg,concept2", track="distance_time")
X("Elliptical", "cardio", "cardio", "quads,glutes", "cardio_machine", "cross trainer", track="distance_time")
X("Jump Rope", "cardio", "cardio", "calves", "bodyweight", "skipping,skip rope", loading="time", track="time")

# ---------------------------------------------------------------- VALIDATE + WRITE
errs = []
ids = Counter(r["id"] for r in rows)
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
    "version": "0.1.0",
    "generated": "2026-12-02",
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
