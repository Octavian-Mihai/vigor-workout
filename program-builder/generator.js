// Smart Generation: a rule-based program generator, ported from the iOS app's ProgramGenerator.swift.
// Pure functions only (no DOM), so it can be unit-tested and the output exported as a ProgramTemplateFile.

export const GEAR = [
  { id: "barbell", title: "Barbell and plates", group: "Free weights" },
  { id: "dumbbells", title: "Dumbbells", group: "Free weights" },
  { id: "trapBar", title: "Trap (hex) bar", group: "Free weights" },
  { id: "kettlebell", title: "Kettlebell", group: "Free weights" },
  { id: "landmine", title: "Landmine attachment", group: "Free weights" },
  { id: "sled", title: "Weight sled (push / pull)", group: "Free weights" },
  { id: "rack", title: "Squat / power rack", group: "Racks, benches and bars" },
  { id: "bench", title: "Adjustable bench", group: "Racks, benches and bars" },
  { id: "pullUpBar", title: "Pull-up bar", group: "Racks, benches and bars" },
  { id: "backExtension", title: "Back extension bench", group: "Racks, benches and bars" },
  { id: "dipBars", title: "Dip bars / parallel bars", group: "Racks, benches and bars" },
  { id: "abWheel", title: "Ab wheel", group: "Racks, benches and bars" },
  { id: "gluteHam", title: "Glute-ham developer", group: "Racks, benches and bars" },
  { id: "reverseHyper", title: "Reverse hyper", group: "Racks, benches and bars" },
  { id: "cable", title: "Cable tower / functional trainer / digital resistance", group: "Cables" },
  { id: "smith", title: "Smith machine", group: "Machines" },
  { id: "latPulldown", title: "Lat pulldown machine", group: "Machines" },
  { id: "rowMachine", title: "Row machine (seated / T-bar)", group: "Machines" },
  { id: "legPress", title: "Leg press", group: "Machines" },
  { id: "hackSquat", title: "Hack squat / pendulum / belt squat", group: "Machines" },
  { id: "legExtension", title: "Leg extension machine", group: "Machines" },
  { id: "legCurl", title: "Leg curl machine", group: "Machines" },
  { id: "calfMachine", title: "Calf raise machine", group: "Machines" },
  { id: "chestPress", title: "Chest press machine", group: "Machines" },
  { id: "shoulderPress", title: "Shoulder press machine", group: "Machines" },
  { id: "pecDeck", title: "Pec deck / rear delt machine", group: "Machines" },
  { id: "assistedPullUp", title: "Assisted pull-up / dip machine", group: "Machines" },
  { id: "absMachine", title: "Ab crunch machine", group: "Machines" },
  { id: "hipThrustMachine", title: "Hip thrust machine", group: "Machines" },
  { id: "armMachine", title: "Arm machine (preacher curl / triceps)", group: "Machines" },
  { id: "abductorMachine", title: "Abductor / adductor machine", group: "Machines" },
];
export const ALL_GEAR = GEAR.map((item) => item.id);
export const HOME_DEFAULT_GEAR = ["barbell", "dumbbells", "rack", "bench", "pullUpBar"];

// What each catalog exercise needs. Anything not listed needs nothing (bodyweight).
const REQUIREMENTS = {
  "barbell-bench-press": [
    "barbell",
    "rack",
    "bench"
  ],
  "incline-barbell-bench-press": [
    "barbell",
    "rack",
    "bench"
  ],
  "incline-dumbbell-press": [
    "dumbbells",
    "bench"
  ],
  "dumbbell-bench-press": [
    "dumbbells",
    "bench"
  ],
  "machine-chest-press": [
    "chestPress"
  ],
  "machine-press": [
    "chestPress"
  ],
  "smith-machine-bench-press": [
    "smith",
    "bench"
  ],
  "overhead-press": [
    "barbell",
    "rack"
  ],
  "dumbbell-shoulder-press": [
    "dumbbells"
  ],
  "machine-shoulder-press": [
    "shoulderPress"
  ],
  "landmine-press": [
    "barbell",
    "landmine"
  ],
  "lat-pulldown": [
    "latPulldown"
  ],
  "close-grip-lat-pulldown": [
    "latPulldown"
  ],
  "wide-grip-lat-pulldown": [
    "latPulldown"
  ],
  "pull-up": [
    "pullUpBar"
  ],
  "chin-up": [
    "pullUpBar"
  ],
  "assisted-pull-up": [
    "assistedPullUp"
  ],
  "seated-cable-row": [
    "cable"
  ],
  "one-arm-cable-row": [
    "cable"
  ],
  "barbell-row": [
    "barbell"
  ],
  "chest-supported-dumbbell-row": [
    "dumbbells",
    "bench"
  ],
  "one-arm-dumbbell-row": [
    "dumbbells"
  ],
  "machine-row": [
    "rowMachine"
  ],
  "chest-supported-t-bar-row": [
    "rowMachine"
  ],
  "inverted-row": [
    "barbell",
    "rack"
  ],
  "back-squat": [
    "barbell",
    "rack"
  ],
  "front-squat": [
    "barbell",
    "rack"
  ],
  "box-squat": [
    "barbell",
    "rack"
  ],
  "leg-press": [
    "legPress"
  ],
  "hack-squat": [
    "hackSquat"
  ],
  "belt-squat": [
    "hackSquat"
  ],
  "pendulum-squat": [
    "hackSquat"
  ],
  "goblet-squat": [
    "dumbbells"
  ],
  "smith-machine-squat": [
    "smith"
  ],
  "romanian-deadlift": [
    "barbell"
  ],
  "deadlift": [
    "barbell"
  ],
  "sumo-deadlift": [
    "barbell"
  ],
  "trap-bar-deadlift": [
    "trapBar"
  ],
  "good-morning": [
    "barbell",
    "rack"
  ],
  "barbell-hip-thrust": [
    "barbell",
    "bench"
  ],
  "back-extension": [
    "backExtension"
  ],
  "single-leg-romanian-deadlift": [
    "dumbbells"
  ],
  "bulgarian-split-squat": [
    "dumbbells",
    "bench"
  ],
  "step-up": [
    "dumbbells",
    "bench"
  ],
  "walking-lunge": [
    "dumbbells"
  ],
  "reverse-lunge": [
    "dumbbells"
  ],
  "forward-lunge": [
    "dumbbells"
  ],
  "seated-leg-curl": [
    "legCurl"
  ],
  "lying-leg-curl": [
    "legCurl"
  ],
  "leg-extension": [
    "legExtension"
  ],
  "calf-raise": [
    "calfMachine"
  ],
  "lateral-raise": [
    "dumbbells"
  ],
  "cable-lateral-raise": [
    "cable"
  ],
  "reverse-pec-deck": [
    "pecDeck"
  ],
  "rear-delt-fly": [
    "dumbbells"
  ],
  "cable-rear-delt-fly": [
    "cable"
  ],
  "face-pull": [
    "cable"
  ],
  "dumbbell-curl": [
    "dumbbells"
  ],
  "hammer-curl": [
    "dumbbells"
  ],
  "incline-dumbbell-curl": [
    "dumbbells",
    "bench"
  ],
  "cable-curl": [
    "cable"
  ],
  "single-arm-cable-pushdown": [
    "cable"
  ],
  "overhead-dumbbell-triceps-extension": [
    "dumbbells"
  ],
  "incline-dumbbell-fly": [
    "dumbbells",
    "bench"
  ],
  "seated-calf-raise": [
    "calfMachine"
  ],
  "machine-lateral-raise": [
    "shoulderPress"
  ],
  "arnold-press": [
    "dumbbells",
    "bench"
  ],
  "sled-walk": [
    "sled"
  ],
  "reverse-sled-walk": [
    "sled"
  ],
  "barbell-curl": [
    "barbell"
  ],
  "preacher-curl": [
    "barbell",
    "bench"
  ],
  "tricep-pushdown": [
    "cable"
  ],
  "overhead-cable-triceps-extension": [
    "cable"
  ],
  "skull-crusher": [
    "barbell",
    "bench"
  ],
  "cable-fly": [
    "cable"
  ],
  "pec-deck": [
    "pecDeck"
  ],
  "dumbbell-fly": [
    "dumbbells",
    "bench"
  ],
  "cable-crunch": [
    "cable"
  ],
  "hanging-leg-raise": [
    "pullUpBar"
  ],
  "ab-crunch-machine": [
    "absMachine"
  ],
  "dips": [
    "dipBars"
  ],
  "kettlebell-swing": [
    "kettlebell"
  ],
  "landmine-row": [
    "barbell",
    "landmine"
  ],
  "landmine-squat": [
    "barbell",
    "landmine"
  ],
  "hip-thrust": [
    "hipThrustMachine"
  ],
  "machine-hip-abduction": [
    "abductorMachine"
  ],
  "machine-hip-adduction": [
    "abductorMachine"
  ],
  "reverse-hyper": [
    "reverseHyper"
  ],
  "preacher-curl-machine": [
    "armMachine"
  ],
  "ab-wheel": [
    "abWheel"
  ],
  "glute-ham-raise": [
    "gluteHam"
  ],
  "concentration-curl": [
    "dumbbells"
  ],
  "front-raise": [
    "dumbbells"
  ]
};

export function requirementsFor(exerciseId) {
  return REQUIREMENTS[exerciseId] || [];
}

// Curated exercise ids per movement slot, best first.
const POOLS = {
  "horizontalPush": [
    "barbell-bench-press",
    "incline-dumbbell-press",
    "machine-chest-press",
    "dumbbell-bench-press",
    "incline-barbell-bench-press",
    "machine-press",
    "smith-machine-bench-press",
    "dips",
    "push-up"
  ],
  "verticalPush": [
    "overhead-press",
    "dumbbell-shoulder-press",
    "machine-shoulder-press",
    "landmine-press"
  ],
  "verticalPull": [
    "lat-pulldown",
    "pull-up",
    "close-grip-lat-pulldown",
    "wide-grip-lat-pulldown",
    "chin-up",
    "assisted-pull-up"
  ],
  "horizontalPull": [
    "seated-cable-row",
    "barbell-row",
    "chest-supported-dumbbell-row",
    "one-arm-dumbbell-row",
    "machine-row",
    "chest-supported-t-bar-row",
    "one-arm-cable-row",
    "landmine-row",
    "inverted-row"
  ],
  "squat": [
    "back-squat",
    "leg-press",
    "hack-squat",
    "front-squat",
    "goblet-squat",
    "smith-machine-squat",
    "belt-squat",
    "pendulum-squat",
    "box-squat",
    "landmine-squat"
  ],
  "hinge": [
    "romanian-deadlift",
    "barbell-hip-thrust",
    "hip-thrust",
    "deadlift",
    "trap-bar-deadlift",
    "good-morning",
    "back-extension",
    "glute-ham-raise",
    "reverse-hyper",
    "sumo-deadlift",
    "single-leg-romanian-deadlift",
    "kettlebell-swing"
  ],
  "lunge": [
    "bulgarian-split-squat",
    "walking-lunge",
    "reverse-lunge",
    "step-up",
    "forward-lunge"
  ],
  "kneeFlexion": [
    "seated-leg-curl",
    "lying-leg-curl",
    "glute-ham-raise",
    "nordic-curl"
  ],
  "kneeExtension": [
    "leg-extension"
  ],
  "calves": [
    "calf-raise"
  ],
  "lateralDelt": [
    "lateral-raise",
    "cable-lateral-raise",
    "front-raise"
  ],
  "rearDelt": [
    "reverse-pec-deck",
    "rear-delt-fly",
    "cable-rear-delt-fly",
    "face-pull"
  ],
  "biceps": [
    "dumbbell-curl",
    "cable-curl",
    "barbell-curl",
    "hammer-curl",
    "incline-dumbbell-curl",
    "preacher-curl",
    "preacher-curl-machine",
    "concentration-curl"
  ],
  "triceps": [
    "tricep-pushdown",
    "overhead-cable-triceps-extension",
    "skull-crusher"
  ],
  "chestIsolation": [
    "cable-fly",
    "pec-deck",
    "dumbbell-fly"
  ],
  "hips": [
    "machine-hip-abduction",
    "machine-hip-adduction"
  ],
  "core": [
    "cable-crunch",
    "hanging-leg-raise",
    "ab-crunch-machine",
    "ab-wheel",
    "plank"
  ]
};

export const GOALS = [
  { id: "hypertrophy", title: "Build muscle", blurb: "Moderate to high reps, more isolation volume." },
  { id: "strength", title: "Get stronger", blurb: "Heavier compounds, fewer accessories." },
  { id: "both", title: "Muscle and strength", blurb: "A mix of heavy compounds and muscle-building work." },
];
export const SPLITS = [
  { id: "auto", title: "Recommended", blurb: "Picked from your days per week." },
  { id: "fullBody", title: "Full body", blurb: "Everything every session." },
  { id: "upperLower", title: "Upper / lower", blurb: "Alternate upper and lower days." },
  { id: "upperLowerFull", title: "Upper / lower / full body", blurb: "Three-day rotation." },
  { id: "pushPullLegs", title: "Push / pull / legs", blurb: "Pressing, pulling and legs on separate days." },
  { id: "chestBackArmsLegs", title: "Chest & back / shoulders & arms / legs", blurb: "Three-day body-part groups." },
  { id: "bodyPart", title: "Body-part split", blurb: "Chest, back, shoulders, arms, legs: one area per day." },
];
export const EXPERIENCE = [
  { id: "beginner", title: "Beginner", blurb: "Under a year of consistent training." },
  { id: "intermediate", title: "Intermediate", blurb: "1 to 3 years." },
  { id: "advanced", title: "Advanced", blurb: "3+ years." },
];
export const REP_STYLES = [
  { id: "auto", title: "Recommended" },
  { id: "staticReps", title: "Same reps every week" },
  { id: "linear", title: "Reps go down, weight goes up" },
  { id: "reverseLinear", title: "Reps go up each week" },
  { id: "undulating", title: "Heavy and light weeks alternate" },
];
export const RIR_STYLES = [
  { id: "auto", title: "Recommended: start easier, finish closer to failure" },
  { id: "staticRIR", title: "Same RIR every week" },
  { id: "varied", title: "Up and down from week to week" },
];
export const MUSCLES_FOR_FOCUS = [
  "Chest", "Lats", "Lateral Delts", "Biceps", "Triceps", "Quadriceps", "Hamstrings", "Glutes", "Calves", "Core & Abs",
];

export function defaultInputs() {
  return {
    name: "My Program",
    goal: "both",
    daysPerWeek: 3,
    split: "auto",
    minutesPerSession: 60,
    gymType: "commercial",
    homeGear: [...HOME_DEFAULT_GEAR],
    experience: "beginner",
    priorities: {}, // muscle name -> -1 | 0 | 1
    repProgression: "auto",
    rirProgression: "auto",
    includeDeload: true,
    setsPerExercise: null, // null = recommended
    compoundShare: null, // null = recommended
    workingWeeks: null, // null = recommended
  };
}

function availableGear(inputs) {
  return new Set(inputs.gymType === "commercial" ? ALL_GEAR : inputs.homeGear);
}

// MARK: split

export function dayKinds(split, days) {
  const cycle = (list) => Array.from({ length: days }, (_, i) => list[i % list.length]);
  switch (split) {
    case "fullBody": return cycle(["fullBody"]);
    case "upperLower": return cycle(["upper", "lower"]);
    case "upperLowerFull": return cycle(["upper", "lower", "fullBody"]);
    case "chestBackArmsLegs": return cycle(["chestBack", "shouldersArms", "legs"]);
    case "bodyPart": return cycle(["chest", "back", "shoulders", "arms", "legs"]);
    case "pushPullLegs": return cycle(["push", "pull", "legs"]);
    default:
      if (days <= 3) return cycle(["fullBody"]);
      if (days === 4) return ["upper", "lower", "upper", "lower"];
      if (days === 5) return ["upper", "lower", "push", "pull", "legs"];
      return cycle(["push", "pull", "legs"]);
  }
}

const DAY_TITLES = {
  fullBody: "Full Body", upper: "Upper", lower: "Lower", push: "Push", pull: "Pull", legs: "Legs",
  chestBack: "Chest & Back", shouldersArms: "Shoulders & Arms", chest: "Chest", back: "Back", shoulders: "Shoulders", arms: "Arms",
};

// Slot: [pool, role, muscle]
const C = (pool, muscle) => [pool, "compound", muscle];
const I = (pool, muscle) => [pool, "isolation", muscle];

export function template(kind, variant) {
  const odd = variant % 2 === 1;
  switch (kind) {
    case "fullBody":
      return odd
        ? [C("hinge", "Hamstrings"), C("verticalPull", "Lats"), C("horizontalPush", "Chest"), C("lunge", "Quadriceps"),
           I("kneeFlexion", "Hamstrings"), I("lateralDelt", "Lateral Delts"), I("triceps", "Triceps"), I("calves", "Calves"), I("core", "Core & Abs")]
        : [C("squat", "Quadriceps"), C("horizontalPush", "Chest"), C("horizontalPull", "Lats"), C("verticalPush", "Anterior Delts"),
           I("biceps", "Biceps"), I("lateralDelt", "Lateral Delts"), I("calves", "Calves"), I("core", "Core & Abs")];
    case "upper":
      return odd
        ? [C("horizontalPull", "Lats"), C("horizontalPush", "Chest"), C("verticalPull", "Lats"), C("verticalPush", "Anterior Delts"),
           I("chestIsolation", "Chest"), I("rearDelt", "Posterior Delts"), I("biceps", "Biceps"), I("triceps", "Triceps")]
        : [C("horizontalPush", "Chest"), C("horizontalPull", "Lats"), C("verticalPush", "Anterior Delts"), C("verticalPull", "Lats"),
           I("lateralDelt", "Lateral Delts"), I("triceps", "Triceps"), I("biceps", "Biceps"), I("rearDelt", "Posterior Delts")];
    case "lower":
      return odd
        ? [C("hinge", "Hamstrings"), C("squat", "Quadriceps"), I("kneeExtension", "Quadriceps"), I("kneeFlexion", "Hamstrings"),
           I("calves", "Calves"), I("hips", "Abductors"), I("core", "Core & Abs")]
        : [C("squat", "Quadriceps"), C("hinge", "Hamstrings"), C("lunge", "Quadriceps"), I("kneeFlexion", "Hamstrings"),
           I("calves", "Calves"), I("core", "Core & Abs")];
    case "push":
      return [C("horizontalPush", "Chest"), C("verticalPush", "Anterior Delts"), C("horizontalPush", "Chest"),
              I("lateralDelt", "Lateral Delts"), I("chestIsolation", "Chest"), I("triceps", "Triceps")];
    case "pull":
      return [C("verticalPull", "Lats"), C("horizontalPull", "Lats"), C("horizontalPull", "Lats"),
              I("rearDelt", "Posterior Delts"), I("biceps", "Biceps"), I("biceps", "Biceps")];
    case "legs":
      return [C("squat", "Quadriceps"), C("hinge", "Hamstrings"), C("lunge", "Quadriceps"),
              I("kneeFlexion", "Hamstrings"), I("kneeExtension", "Quadriceps"), I("calves", "Calves"), I("hips", "Adductors")];
    case "chestBack":
      return odd
        ? [C("horizontalPull", "Lats"), C("horizontalPush", "Chest"), C("verticalPull", "Lats"), C("horizontalPush", "Chest"),
           I("chestIsolation", "Chest"), I("rearDelt", "Posterior Delts")]
        : [C("horizontalPush", "Chest"), C("horizontalPull", "Lats"), C("horizontalPush", "Chest"), C("verticalPull", "Lats"),
           I("chestIsolation", "Chest"), I("rearDelt", "Posterior Delts")];
    case "shouldersArms":
      return odd
        ? [C("verticalPush", "Anterior Delts"), I("triceps", "Triceps"), I("biceps", "Biceps"), I("lateralDelt", "Lateral Delts"),
           I("triceps", "Triceps"), I("biceps", "Biceps"), I("rearDelt", "Posterior Delts")]
        : [C("verticalPush", "Anterior Delts"), I("lateralDelt", "Lateral Delts"), I("biceps", "Biceps"), I("triceps", "Triceps"),
           I("rearDelt", "Posterior Delts"), I("biceps", "Biceps"), I("triceps", "Triceps")];
    case "chest":
      return [C("horizontalPush", "Chest"), C("horizontalPush", "Chest"), C("horizontalPush", "Chest"),
              I("chestIsolation", "Chest"), I("chestIsolation", "Chest"), I("triceps", "Triceps")];
    case "back":
      return [C("verticalPull", "Lats"), C("horizontalPull", "Lats"), C("horizontalPull", "Lats"), C("verticalPull", "Lats"),
              I("rearDelt", "Posterior Delts"), I("biceps", "Biceps")];
    case "shoulders":
      return [C("verticalPush", "Anterior Delts"), C("verticalPush", "Anterior Delts"),
              I("lateralDelt", "Lateral Delts"), I("lateralDelt", "Lateral Delts"),
              I("rearDelt", "Posterior Delts"), I("rearDelt", "Posterior Delts")];
    case "arms":
      return [I("biceps", "Biceps"), I("triceps", "Triceps"), I("biceps", "Biceps"), I("triceps", "Triceps"),
              I("biceps", "Biceps"), I("triceps", "Triceps")];
    default:
      return [];
  }
}

// MARK: sets, reps, time

export function baseReps(role, compoundRank, goal) {
  if (goal === "strength") return role === "compound" ? (compoundRank === 0 ? 5 : 6) : 10;
  if (goal === "hypertrophy") return role === "compound" ? 8 : 12;
  return role === "compound" ? (compoundRank === 0 ? 5 : 8) : 12;
}

export function baseSets(role, priority, inputs) {
  let sets;
  if (inputs.setsPerExercise != null) {
    sets = inputs.setsPerExercise;
  } else if (role === "compound") {
    sets = inputs.experience === "advanced" ? 4 : 3;
  } else {
    sets = inputs.experience === "beginner" ? 2 : 3;
  }
  return Math.min(Math.max(sets + priority, 1), 6);
}

// Share of working sets that should be compound lifts.
export function recommendedCompoundShare(goal, experience) {
  if (experience === "beginner") return 0.85;
  if (goal === "strength") return 0.85;
  if (goal === "both") return 0.65;
  return 0.55;
}

export function resolvedCompoundShare(inputs) {
  return inputs.compoundShare ?? recommendedCompoundShare(inputs.goal, inputs.experience);
}

function applyCompoundShare(list, inputs) {
  const out = list.map((item) => ({ ...item }));
  const share = resolvedCompoundShare(inputs);
  if (share >= 0.8) {
    for (const item of out) if (item.role === "compound") item.sets = Math.min(item.sets + 1, 6);
    const last = out.map((item) => item.role).lastIndexOf("isolation");
    if (last >= 0) out.splice(last, 1);
  } else if (share <= 0.5) {
    for (const item of out) if (item.role === "isolation") item.sets = Math.min(item.sets + 1, 6);
  }
  return out;
}

export function restSeconds(role, reps) {
  if (role === "compound") return reps <= 6 ? 180 : 120;
  return 75;
}

export function estimatedMinutes(exercises) {
  return exercises.reduce((total, ex) => {
    const perSet = (40 + restSeconds(ex.role, ex.reps)) / 60;
    const warmup = ex.role === "compound" ? 2 : 0;
    return total + ex.sets * perSet + warmup + 0.5;
  }, 0);
}

// Trim the least important work first: isolation sets, isolation exercises, compound sets, compounds.
export function fitTime(list, inputs) {
  const out = list.map((item) => ({ ...item }));
  const budget = inputs.minutesPerSession;
  const rank = (ex) => inputs.priorities[ex.muscle] ?? 0;
  const pick = (match) => {
    let best = -1;
    out.forEach((ex, index) => {
      if (!match(ex)) return;
      if (best < 0 || rank(ex) < rank(out[best]) || (rank(ex) === rank(out[best]) && index > best)) best = index;
    });
    return best;
  };
  while (estimatedMinutes(out) > budget) {
    let i;
    if ((i = pick((ex) => ex.role === "isolation" && ex.sets > 2)) >= 0) out[i].sets -= 1;
    else if (out.length > 3 && (i = pick((ex) => ex.role === "isolation")) >= 0) out.splice(i, 1);
    else if ((i = pick((ex) => ex.role === "compound" && ex.sets > 2)) >= 0) out[i].sets -= 1;
    else if (out.length > 2 && (i = pick(() => true)) >= 0) out.splice(i, 1);
    else break;
  }
  return out;
}

// MARK: periodization

export function workingWeeks(inputs) {
  if (inputs.workingWeeks != null) return Math.min(Math.max(inputs.workingWeeks, 2), 12);
  return { beginner: 4, intermediate: 5, advanced: 6 }[inputs.experience];
}

export function resolvedRepProgression(inputs) {
  if (inputs.repProgression !== "auto") return inputs.repProgression;
  return { strength: "linear", hypertrophy: "staticReps", both: "undulating" }[inputs.goal];
}

export function baseRIR(role, experience) {
  return Math.min((role === "compound" ? 2 : 1) + (experience === "beginner" ? 1 : 0), 4);
}

// Swift's rounded() rounds half away from zero; the values here are never negative.
const round = (value) => Math.round(value);

export function repsForWeek(base, week, weeks, style) {
  const t = weeks > 1 ? week / (weeks - 1) : 0;
  switch (style) {
    case "linear": return Math.max(3, base + 2 - round(2 * t));
    case "reverseLinear": return base + round(3 * t);
    case "undulating": return week % 2 === 0 ? Math.max(3, base - 1) : base + 3;
    default: return base;
  }
}

export function rirForWeek(base, week, weeks, style) {
  let value;
  if (style === "staticRIR") {
    value = base;
  } else if (style === "varied") {
    value = base + [1, 0, 1, -1][week % 4];
  } else {
    const t = weeks > 1 ? week / (weeks - 1) : 1;
    value = base + 1 - round(2 * t);
  }
  return Math.min(Math.max(value, 0), 4);
}

export function makePlan(days, inputs) {
  const working = workingWeeks(inputs);
  const total = working + (inputs.includeDeload ? 1 : 0);
  const repStyle = resolvedRepProgression(inputs);
  const targets = {};
  for (const day of days) {
    for (const ex of day.exercises) {
      const rirBase = baseRIR(ex.role, inputs.experience);
      const weeks = [];
      for (let week = 0; week < working; week += 1) {
        const ramp = !inputs.keepSets && inputs.experience !== "beginner" && working >= 5 && week >= working - 2 && ex.sets < 4;
        weeks.push({
          sets: ex.sets + (ramp ? 1 : 0),
          reps: repsForWeek(ex.reps, week, working, repStyle),
          rir: rirForWeek(rirBase, week, working, inputs.rirProgression),
        });
      }
      if (inputs.includeDeload) weeks.push({ sets: Math.max(1, Math.floor((ex.sets + 1) / 2)), reps: ex.reps, rir: 4 });
      targets[ex.slotID] = weeks;
    }
  }
  return { weeks: total, deloadWeek: inputs.includeDeload ? total : null, targets };
}

// MARK: add an RIR plan to an existing program

export function inferRole(primaryMuscles, equipment) {
  return (primaryMuscles || []).length >= 2 || equipment === "barbell" ? "compound" : "isolation";
}

export function defaultRirPlanInputs() {
  return {
    experience: "intermediate",
    rirProgression: "auto",
    // "keep" leaves the program's own reps alone; otherwise one of the rep styles.
    repProgression: "keep",
    includeDeload: true,
    workingWeeks: null, // null = recommended for experience
  };
}

// days: [{ exercises: [{ slotID, role, sets, reps }] }]. Keeps every exercise's sets (no extra set ramp)
// and, unless asked otherwise, its reps, so the only thing added is the RIR (and optional deload) plan.
export function planForExisting(days, options) {
  const o = { ...defaultRirPlanInputs(), ...options };
  return makePlan(days, {
    experience: o.experience,
    rirProgression: o.rirProgression,
    repProgression: o.repProgression === "keep" ? "staticReps" : o.repProgression,
    includeDeload: o.includeDeload,
    workingWeeks: o.workingWeeks,
    keepSets: true,
  });
}

// MARK: entry point

function choose(poolName, byId, gear, usage, usedToday) {
  let best = null;
  POOLS[poolName].forEach((id, offset) => {
    const ex = byId.get(id);
    if (!ex || usedToday.has(id)) return;
    if (!requirementsFor(id).every((item) => gear.has(item))) return;
    const key = [usage.get(id) || 0, offset];
    if (!best || key[0] < best.key[0] || (key[0] === best.key[0] && key[1] < best.key[1])) best = { key, ex };
  });
  return best?.ex ?? null;
}

function newSlotID() {
  return crypto.randomUUID();
}

// catalog: the array loaded from data/exercises.json.
export function generate(inputs, catalog) {
  const days = Math.min(Math.max(inputs.daysPerWeek, 1), 7);
  const kinds = dayKinds(inputs.split, days);
  const byId = new Map(catalog.map((item) => [item.id, item]));
  const gear = availableGear(inputs);
  const usage = new Map();
  const occurrences = {};
  const built = [];

  for (const kind of kinds) {
    const variant = occurrences[kind] || 0;
    occurrences[kind] = variant + 1;
    const repeats = kinds.filter((k) => k === kind).length;
    const name = repeats > 1 ? `${DAY_TITLES[kind]} ${String.fromCharCode(65 + Math.min(variant, 25))}` : DAY_TITLES[kind];

    let exercises = [];
    const usedToday = new Set();
    let compoundRank = 0;
    for (const [pool, role, muscle] of template(kind, variant)) {
      const priority = inputs.priorities[muscle] ?? 0;
      if (role === "isolation" && priority === -1) continue;
      const pick = choose(pool, byId, gear, usage, usedToday);
      if (!pick) continue;
      usage.set(pick.id, (usage.get(pick.id) || 0) + 1);
      usedToday.add(pick.id);
      const reps = baseReps(role, compoundRank, inputs.goal);
      if (role === "compound") compoundRank += 1;
      exercises.push({ slotID: newSlotID(), catalog: pick, role, muscle, sets: baseSets(role, priority, inputs), reps });
    }
    exercises = applyCompoundShare(exercises, inputs);
    exercises = fitTime(exercises, inputs);
    built.push({ name, exercises });
  }

  const plan = makePlan(built, inputs);
  const weeklySets = {};
  for (const day of built) {
    for (const ex of day.exercises) {
      for (const muscle of ex.catalog.primary) weeklySets[muscle] = (weeklySets[muscle] || 0) + ex.sets;
      for (const muscle of ex.catalog.secondary) weeklySets[muscle] = (weeklySets[muscle] || 0) + ex.sets * 0.5;
    }
  }
  return {
    name: inputs.name,
    days: built,
    plan,
    minutesPerDay: built.map((day) => Math.round(estimatedMinutes(day.exercises))),
    weeklySets,
  };
}

// Week label used in the preview: "Week 3 of 5" / "Deload".
export function weekLabel(plan, index) {
  return plan.deloadWeek === index + 1 ? "Deload" : `Week ${index + 1}`;
}
