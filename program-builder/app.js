import {
  GEAR,
  HOME_DEFAULT_GEAR,
  GOALS,
  SPLITS,
  EXPERIENCE,
  REP_STYLES,
  RIR_STYLES,
  MUSCLES_FOR_FOCUS,
  defaultInputs,
  generate,
  recommendedCompoundShare,
  resolvedCompoundShare,
  workingWeeks,
  weekLabel,
  planForExisting,
  inferRole,
  defaultRirPlanInputs,
  rirForWeek,
} from "./generator.js";

const STORAGE_KEY = "program-builder:draft";
const MUSCLE_VIEW_KEY = "program-builder:muscle-view";
const DEFAULT_SETS = 3;
const DEFAULT_REPS = 8;
const DEFAULT_REST_SECONDS = 90;
const WORK_SECONDS_PER_SET = 45;
const MINUTES_PER_SET = (DEFAULT_REST_SECONDS + WORK_SECONDS_PER_SET) / 60;
const SETUP_MINUTES_PER_EXERCISE = 1;
const CATEGORIES = ["Push", "Pull", "Legs", "Explosive", "Core"];
const EQUIPMENT = [
  { id: "barbell", title: "Barbell" },
  { id: "machine", title: "Machine" },
  { id: "functionalTrainer", title: "Functional Trainer" },
  { id: "kettlebell", title: "Kettlebell" },
  { id: "dumbbell", title: "Dumbbell" },
  { id: "bodyweight", title: "Bodyweight" },
];
const ANALYSIS_MUSCLES = [
  "Chest",
  "Anterior Delts",
  "Lateral Delts",
  "Triceps",
  "Core & Abs",
  "Lats",
  "Rhomboids",
  "Traps",
  "Erectors",
  "Posterior Delts",
  "Biceps",
  "Forearms & Grip",
  "Quadriceps",
  "Hamstrings",
  "Glutes",
  "Calves",
  "Tibialis",
  "Adductors",
  "Abductors",
  "Hip Flexors",
];
const LEGACY_MUSCLE_NAMES = {
  "Front Delts": "Anterior Delts",
  "Side Delts": "Lateral Delts",
  "Rear Delts": "Posterior Delts",
  Core: "Core & Abs",
  "Upper Back": "Rhomboids",
  "Lower Back": "Erectors",
  Forearms: "Forearms & Grip",
  Quads: "Quadriceps",
};
const CATALOG_TO_ANALYSIS = Object.fromEntries([
  ...ANALYSIS_MUSCLES.map((muscle) => [muscle, muscle]),
  ...Object.entries(LEGACY_MUSCLE_NAMES),
]);
const MUSCLE_REGIONS = {
  Chest: "Upper body",
  "Anterior Delts": "Upper body",
  "Lateral Delts": "Upper body",
  Lats: "Upper body",
  Rhomboids: "Upper body",
  Traps: "Upper body",
  "Posterior Delts": "Upper body",
  Triceps: "Arms",
  Biceps: "Arms",
  "Forearms & Grip": "Arms",
  Quadriceps: "Lower body",
  Hamstrings: "Lower body",
  Glutes: "Lower body",
  Calves: "Lower body",
  Tibialis: "Lower body",
  Adductors: "Lower body",
  Abductors: "Lower body",
  "Hip Flexors": "Lower body",
  "Core & Abs": "Trunk",
  Erectors: "Trunk",
};
const MUSCLE_VIEW_OPTIONS = [
  { id: "upper-lower", label: "Upper / lower" },
  { id: "push-pull-legs", label: "Push / pull / legs" },
  { id: "antagonists", label: "Antagonists" },
];
const DEFAULT_MUSCLE_VIEW = "push-pull-legs";
const UPPER_MUSCLES = [
  "Chest",
  "Anterior Delts",
  "Lateral Delts",
  "Triceps",
  "Core & Abs",
  "Lats",
  "Rhomboids",
  "Traps",
  "Erectors",
  "Posterior Delts",
  "Biceps",
  "Forearms & Grip",
];
const LOWER_MUSCLES = [
  "Quadriceps",
  "Hamstrings",
  "Glutes",
  "Calves",
  "Tibialis",
  "Adductors",
  "Abductors",
  "Hip Flexors",
];
const PUSH_MUSCLES = ["Chest", "Anterior Delts", "Lateral Delts", "Triceps"];
const PULL_MUSCLES = ["Lats", "Rhomboids", "Traps", "Erectors", "Posterior Delts", "Biceps", "Forearms & Grip"];
const LEG_MUSCLES = [
  "Quadriceps",
  "Hamstrings",
  "Glutes",
  "Calves",
  "Tibialis",
  "Adductors",
  "Abductors",
  "Hip Flexors",
];
const CORE_MUSCLES = ["Core & Abs"];
const PULL_INSIGHT_MUSCLES = ["Lats", "Rhomboids", "Traps", "Posterior Delts", "Biceps", "Forearms & Grip"];
const ANTAGONIST_GROUPS = [
  {
    title: "Chest vs Back",
    sides: [
      { label: "Chest", muscles: ["Chest"] },
      { label: "Back", muscles: ["Lats", "Rhomboids", "Traps"] },
    ],
  },
  {
    title: "Delts",
    sides: [
      { label: "Anterior Delts", muscles: ["Anterior Delts"] },
      { label: "Lateral Delts", muscles: ["Lateral Delts"] },
      { label: "Posterior Delts", muscles: ["Posterior Delts"] },
    ],
  },
  {
    title: "Biceps vs Triceps",
    sides: [
      { label: "Biceps", muscles: ["Biceps"] },
      { label: "Triceps", muscles: ["Triceps"] },
    ],
  },
  {
    title: "Quadriceps vs Hamstrings",
    note: "Glutes are compared with Hip Flexors.",
    sides: [
      { label: "Quadriceps", muscles: ["Quadriceps"] },
      { label: "Hamstrings", muscles: ["Hamstrings"] },
    ],
  },
  {
    title: "Glutes vs Hip Flexors",
    sides: [
      { label: "Glutes", muscles: ["Glutes"] },
      { label: "Hip Flexors", muscles: ["Hip Flexors"] },
    ],
  },
  {
    title: "Calves vs Tibialis",
    sides: [
      { label: "Calves", muscles: ["Calves"] },
      { label: "Tibialis", muscles: ["Tibialis"] },
    ],
  },
  {
    title: "Adductors vs Abductors",
    sides: [
      { label: "Adductors", muscles: ["Adductors"] },
      { label: "Abductors", muscles: ["Abductors"] },
    ],
  },
  {
    title: "Core & Abs vs Erectors",
    sides: [
      { label: "Core & Abs", muscles: ["Core & Abs"] },
      { label: "Erectors", muscles: ["Erectors"] },
    ],
  },
  {
    title: "Other",
    sides: [{ label: "Forearms & Grip", muscles: ["Forearms & Grip"] }],
  },
];
const PATTERN_RANK = [
  "Vertical Pull",
  "Horizontal Pull",
  "Squat",
  "Lunge / Split",
  "Hinge",
  "Biceps",
  "Accessory",
  "Horizontal Push",
  "Chest Isolation",
  "Vertical Push",
  "Delt Isolation",
  "Triceps",
  "Knee Flexion",
  "Knee Extension",
  "Glute Isolation",
  "Other Isolation",
  "Snatch",
  "Clean",
  "Plyometric",
  "Anti-Extension",
  "Flexion",
  "Rotation",
  "Carry",
];

const els = {
  programName: document.getElementById("program-name"),
  dayList: document.getElementById("day-list"),
  dayCount: document.getElementById("day-count"),
  addDayBtn: document.getElementById("add-day-btn"),
  dayEmpty: document.getElementById("day-empty"),
  dayEditor: document.getElementById("day-editor"),
  dayName: document.getElementById("day-name"),
  dayDuration: document.getElementById("day-duration"),
  addExerciseBtn: document.getElementById("add-exercise-btn"),
  exerciseList: document.getElementById("exercise-list"),
  exerciseEmpty: document.getElementById("exercise-empty"),
  exportBtn: document.getElementById("export-btn"),
  importBtn: document.getElementById("import-btn"),
  importFile: document.getElementById("import-file"),
  picker: document.getElementById("picker"),
  pickerClose: document.getElementById("picker-close"),
  pickerSearch: document.getElementById("picker-search"),
  pickerBody: document.getElementById("picker-body"),
  filterCategory: document.getElementById("filter-category"),
  filterEquipment: document.getElementById("filter-equipment"),
  filterMuscle: document.getElementById("filter-muscle"),
  importRirBtn: document.getElementById("import-rir-btn"),
  rirBtn: document.getElementById("rir-btn"),
  rirPlan: document.getElementById("rirplan"),
  rirPlanClose: document.getElementById("rirplan-close"),
  rirPlanBody: document.getElementById("rirplan-body"),
  generateBtn: document.getElementById("generate-btn"),
  generator: document.getElementById("generator"),
  generatorClose: document.getElementById("generator-close"),
  generatorBody: document.getElementById("generator-body"),
  toast: document.getElementById("toast"),
  overview: document.getElementById("overview"),
};

let catalog = [];
let byName = new Map();
let state = emptyState();
let selectedDayId = null;
let toastTimer = 0;
let muscleView = loadMuscleView();

function emptyState() {
  return {
    uuid: crypto.randomUUID(),
    name: "",
    createdAt: iso8601(),
    days: [],
    // Optional week-by-week plan from Smart Generation; targets keyed by exercise slotID.
    periodization: null,
  };
}

function iso8601(date = new Date()) {
  return date.toISOString().replace(/\.\d{3}Z$/, "Z");
}

function sortValue(value) {
  if (Array.isArray(value)) return value.map(sortValue);
  if (value && typeof value === "object") {
    const out = {};
    for (const key of Object.keys(value).sort()) {
      out[key] = sortValue(value[key]);
    }
    return out;
  }
  return value;
}

function prettyJSON(value) {
  return `${JSON.stringify(sortValue(value), null, 2)}\n`;
}

function sanitizeFilename(name) {
  const sanitized = name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
  return sanitized ? `program-${sanitized}.json` : "program.json";
}

function canExport() {
  return Boolean(state.name.trim()) && state.days.length > 0;
}

function inferEquipment(name) {
  const n = name.toLowerCase();
  if (n.includes("kettlebell") || n.includes("goblet")) return "kettlebell";
  if (n.includes("dumbbell")) return "dumbbell";
  if (
    n.includes("push-up") ||
    n.includes("push up") ||
    n.includes("pull-up") ||
    n.includes("pull up") ||
    n.includes("chin-up") ||
    n.includes("chin up") ||
    (n.includes("dip") && !n.includes("machine")) ||
    n.includes("plank") ||
    n.includes("bodyweight") ||
    n.includes("pistol") ||
    n.includes("ab wheel")
  ) {
    return "bodyweight";
  }
  if (
    n.includes("machine") ||
    n.includes("leg press") ||
    n.includes("leg extension") ||
    n.includes("leg curl") ||
    n.includes("calf raise") ||
    n.includes("functional trainer") ||
    n.includes("cable") ||
    n.includes("lat pulldown") ||
    n.includes("pulldown") ||
    n.includes("face pull") ||
    n.includes("pushdown") ||
    n.includes("smith")
  ) {
    return "machine";
  }
  if (
    n.includes("barbell") ||
    n.includes("deadlift") ||
    n.includes("ohp") ||
    n.includes("overhead press") ||
    n.includes("hip thrust") ||
    n.includes("bench") ||
    n.includes("skull crusher")
  ) {
    return "barbell";
  }
  if (
    n.includes("squat") &&
    !n.includes("split") &&
    !n.includes("hack") &&
    !n.includes("goblet") &&
    !n.includes("pistol")
  ) {
    return "barbell";
  }
  if (
    n.includes("lunge") ||
    n.includes("split squat") ||
    n.includes("curl") ||
    n.includes("raise") ||
    n.includes("fly")
  ) {
    return "dumbbell";
  }
  return "bodyweight";
}

function containsAny(n, needles) {
  return needles.some((needle) => n.includes(needle));
}

function inferPattern(name, category, explicit) {
  if (explicit) return explicit;
  const n = name.toLowerCase();
  if (category === "Pull") {
    if (containsAny(n, ["wrist", "shrug", "face pull", "rear delt", "reverse pec", "upright"])) {
      return "Accessory";
    }
    if (containsAny(n, ["pulldown", "pull-up", "pull up", "chin-up", "chin up"])) return "Vertical Pull";
    if (n.includes("row")) return "Horizontal Pull";
    if (n.includes("deadlift")) return "Hinge";
    if (n.includes("curl")) return "Biceps";
    return "Accessory";
  }
  if (category === "Push") {
    if (containsAny(n, ["pushdown", "skull", "triceps"]) || (n.includes("close-grip") && n.includes("bench"))) {
      return "Triceps";
    }
    if (containsAny(n, ["fly", "pec deck"])) return "Chest Isolation";
    if (containsAny(n, ["lateral raise", "front raise"])) return "Delt Isolation";
    if (containsAny(n, ["overhead press", "shoulder press", "landmine press"])) return "Vertical Push";
    if (containsAny(n, ["bench", "dip", "push-up", "chest press"])) return "Horizontal Push";
    return "Horizontal Push";
  }
  if (category === "Legs") {
    if (containsAny(n, ["lunge", "split squat", "step-up", "bulgarian"])) return "Lunge / Split";
    if (
      containsAny(n, [
        "deadlift",
        "romanian",
        "good morning",
        "jefferson",
        "back extension",
        "reverse hyper",
        "hip thrust",
        "glute-ham",
      ])
    ) {
      return "Hinge";
    }
    if (containsAny(n, ["nordic", "leg curl"])) return "Knee Flexion";
    if (n.includes("leg extension")) return "Knee Extension";
    if (containsAny(n, ["kickback", "abduction"])) return "Glute Isolation";
    if (containsAny(n, ["adduction", "calf", "tibialis"])) return "Other Isolation";
    if (containsAny(n, ["squat", "leg press"])) return "Squat";
    return "Other Isolation";
  }
  if (category === "Explosive") {
    if (n.includes("snatch")) return "Snatch";
    if (n.includes("clean")) return "Clean";
    return "Plyometric";
  }
  if (containsAny(n, ["plank", "ab wheel"])) return "Anti-Extension";
  if (containsAny(n, ["woodchop", "rotation"])) return "Rotation";
  if (containsAny(n, ["walk", "carry"])) return "Carry";
  return "Flexion";
}

function displaySorted(items) {
  return [...items].sort((a, b) => {
    const ra = PATTERN_RANK.indexOf(inferPattern(a.name, a.category, a.pattern));
    const rb = PATTERN_RANK.indexOf(inferPattern(b.name, b.category, b.pattern));
    if (ra !== rb) return ra - rb;
    return a.name.localeCompare(b.name);
  });
}

function equipmentTitle(id) {
  return EQUIPMENT.find((item) => item.id === id)?.title ?? id;
}

function selectedDay() {
  return state.days.find((day) => day.uuid === selectedDayId) ?? null;
}

function plannedSetCount(exercises) {
  return (exercises || []).reduce((sum, item) => sum + Math.max(Number(item.targetSets) || 0, 0), 0);
}

function estimatedWorkoutMinutes(exercises) {
  const list = Array.isArray(exercises) ? exercises : [];
  const exerciseCount = list.length;
  const totalSets = plannedSetCount(list);
  if (exerciseCount <= 0 && totalSets <= 0) return null;
  return Math.round(totalSets * MINUTES_PER_SET + exerciseCount * SETUP_MINUTES_PER_EXERCISE);
}

function estimatedWorkoutLabel(exercises) {
  const minutes = estimatedWorkoutMinutes(exercises);
  return minutes == null ? "" : `~${minutes} min`;
}

function dayMetaLabel(day) {
  const count = day.exercises.length;
  const word = count === 1 ? "exercise" : "exercises";
  const estimate = estimatedWorkoutLabel(day.exercises);
  return estimate ? `${count} ${word} · ${estimate}` : `${count} ${word}`;
}

function persist() {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
}

function loadMuscleView() {
  try {
    const stored = localStorage.getItem(MUSCLE_VIEW_KEY);
    if (MUSCLE_VIEW_OPTIONS.some((option) => option.id === stored)) return stored;
  } catch {
    /* ignore quota / private-mode failures */
  }
  return DEFAULT_MUSCLE_VIEW;
}

function setMuscleView(view) {
  if (!MUSCLE_VIEW_OPTIONS.some((option) => option.id === view) || view === muscleView) return;
  muscleView = view;
  try {
    localStorage.setItem(MUSCLE_VIEW_KEY, view);
  } catch {
    /* ignore quota / private-mode failures */
  }
  renderOverview();
}

function restore() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return;
    const parsed = JSON.parse(raw);
    if (!parsed || !Array.isArray(parsed.days)) return;
    state = {
      uuid: parsed.uuid || crypto.randomUUID(),
      name: parsed.name || "",
      createdAt: parsed.createdAt || iso8601(),
      periodization: parsed.periodization && parsed.periodization.targets ? parsed.periodization : null,
      days: parsed.days.map((day, index) => ({
        uuid: day.uuid || crypto.randomUUID(),
        name: day.name || `Day ${index + 1}`,
        exercises: Array.isArray(day.exercises) ? day.exercises : [],
      })),
    };
    selectedDayId = state.days[0]?.uuid ?? null;
  } catch {
    state = emptyState();
  }
}

function catalogMatch(item) {
  if (item?.catalogId) {
    const byId = catalog.find((exercise) => exercise.id === item.catalogId);
    if (byId) return byId;
  }
  return byName.get(String(item?.name || "").toLowerCase()) || null;
}

function applyCatalogToDraft() {
  let changed = false;
  for (const day of state.days) {
    for (const item of day.exercises) {
      const cat = catalogMatch(item);
      if (!cat) continue;
      const same =
        item.catalogId === cat.id &&
        item.name === cat.name &&
        JSON.stringify(item.primaryMuscles) === JSON.stringify(cat.primary) &&
        JSON.stringify(item.secondaryMuscles) === JSON.stringify(cat.secondary) &&
        item.equipment === cat.equipment;
      if (same) continue;
      item.catalogId = cat.id;
      item.name = cat.name;
      item.primaryMuscles = [...cat.primary];
      item.secondaryMuscles = [...cat.secondary];
      item.equipment = cat.equipment;
      changed = true;
    }
  }
  if (changed) persist();
}

function showToast(message) {
  els.toast.textContent = message;
  els.toast.classList.remove("hidden");
  window.clearTimeout(toastTimer);
  toastTimer = window.setTimeout(() => els.toast.classList.add("hidden"), 2400);
}

function photoMarkup(exercise, large = false) {
  const inner = exercise?.image
    ? `<img class="thumb" src="images/exercises/${exercise.image}" alt="" />`
    : `<span class="placeholder">Photo coming soon</span>`;
  return `<div class="photo-box${large ? " large" : ""}">${inner}</div>`;
}

function escapeHTML(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function render() {
  els.programName.value = state.name;
  els.dayCount.textContent = String(state.days.length);
  els.exportBtn.disabled = !canExport();
    els.rirBtn.disabled = state.days.every((day) => day.exercises.length === 0);
  els.exportBtn.title = canExport()
    ? "Download ProgramTemplateFile JSON"
    : "Add a program name and at least one day to export";

  els.dayList.innerHTML = state.days
    .map(
      (day) => `
      <li class="day-row${day.uuid === selectedDayId ? " selected" : ""}" data-day-id="${day.uuid}" draggable="true">
        <span class="drag-handle" title="Drag to reorder" aria-hidden="true">⋮⋮</span>
        <button type="button" class="select-day">
          <strong>${escapeHTML(day.name || "Untitled day")}</strong>
          <div class="day-meta">${dayMetaLabel(day)}</div>
        </button>
        <span class="muted">${day.uuid === selectedDayId ? "Editing" : ""}</span>
        <button type="button" class="btn btn-danger delete-day" aria-label="Delete day">Delete</button>
      </li>`
    )
    .join("");

  const day = selectedDay();
  if (!day) {
    els.dayEmpty.classList.remove("hidden");
    els.dayEditor.classList.add("hidden");
    els.dayDuration.textContent = "";
    els.dayDuration.classList.add("hidden");
    renderOverview();
    return;
  }

  els.dayEmpty.classList.add("hidden");
  els.dayEditor.classList.remove("hidden");
  els.dayName.value = day.name;
  const durationLabel = estimatedWorkoutLabel(day.exercises);
  els.dayDuration.textContent = durationLabel;
  els.dayDuration.classList.toggle("hidden", !durationLabel);
  els.exerciseEmpty.classList.toggle("hidden", day.exercises.length > 0);

  els.exerciseList.innerHTML = day.exercises
    .map((item, index) => {
      const catalogItem = byName.get(item.name.toLowerCase());
      return `
        <li class="exercise-row" data-index="${index}" draggable="true">
          <span class="drag-handle" title="Drag to reorder" aria-hidden="true">⋮⋮</span>
          ${photoMarkup(catalogItem)}
          <div class="exercise-copy">
            <h3>${escapeHTML(item.name)}</h3>
            <p>${escapeHTML(analysisTargets(item).primary.join(" · ") || "—")}</p>
            ${planLine(item)}
          </div>
          <div class="stepper" data-field="targetSets" data-index="${index}">
            <span class="label">Sets</span>
            <button type="button" data-delta="-1" aria-label="Fewer sets">−</button>
            <strong>${item.targetSets}</strong>
            <button type="button" data-delta="1" aria-label="More sets">+</button>
          </div>
          <button type="button" class="btn btn-danger remove-exercise" data-index="${index}">Remove</button>
        </li>`;
    })
    .join("");
  renderOverview();
}

function uniqueMuscles(names) {
  const seen = new Set();
  const result = [];
  for (const raw of names || []) {
    const name = String(raw).trim();
    if (!name || seen.has(name)) continue;
    seen.add(name);
    result.push(name);
  }
  return result;
}

function mapCatalogMuscle(tag) {
  return CATALOG_TO_ANALYSIS[tag] || null;
}

function mapCatalogMuscles(names) {
  return uniqueMuscles((names || []).map(mapCatalogMuscle).filter(Boolean));
}

function analysisTargets(exercise) {
  let primary = mapCatalogMuscles(exercise.primary || exercise.primaryMuscles);
  let secondary = mapCatalogMuscles(exercise.secondary || exercise.secondaryMuscles);
  const primarySet = new Set(primary);
  secondary = secondary.filter((muscle) => !primarySet.has(muscle));
  return { primary, secondary };
}

function regionName(muscle) {
  return MUSCLE_REGIONS[muscle] || "Other";
}

function trimmedNumber(value, decimals = 1) {
  const raw = (Number(value) || 0).toFixed(Math.max(decimals, 0));
  const [integer, fraction = ""] = raw.split(".");
  const trimmed = fraction.replace(/0+$/, "");
  return trimmed ? `${integer}.${trimmed}` : integer;
}

function listPhrase(items) {
  if (!items.length) return "";
  const lower = items.map((item) => item.toLowerCase());
  if (lower.length === 1) return lower[0];
  if (lower.length === 2) return `${lower[0]} and ${lower[1]}`;
  return `${lower.slice(0, -1).join(", ")}, and ${lower[lower.length - 1]}`;
}

function sortCredit(row, usingSets) {
  return usingSets ? row.setCredit : row.exerciseCredit;
}

function overviewInsights(rows, exerciseCount, plannedSets) {
  if (exerciseCount === 0) {
    return ["No exercises in this rotation yet. Add days and lifts to see the split."];
  }

  const notes = [];
  const usingSets = plannedSets > 0;
  const byNameMap = Object.fromEntries(rows.map((row) => [row.name, row]));

  function credit(muscles) {
    return muscles.reduce((sum, name) => {
      const row = byNameMap[name];
      return sum + (usingSets ? row?.setCredit ?? 0 : row?.exerciseCredit ?? 0);
    }, 0);
  }

  function regionCredit(region) {
    return rows
      .filter((row) => row.region === region)
      .reduce((sum, row) => sum + (usingSets ? row.setCredit : row.exerciseCredit), 0);
  }

  if (!usingSets) {
    notes.push("Target sets are still 0. Exercise counts are shown; set planned sets on each lift to see volume.");
  }

  const regionOrder = ["Upper body", "Arms", "Lower body", "Trunk"];
  const missing = regionOrder.filter((region) => regionCredit(region) === 0);
  const trained = regionOrder.filter((region) => regionCredit(region) > 0);

  for (const region of missing) {
    if (region === "Lower body") {
      notes.push("No lower-body credit — quadriceps, glutes, and hamstrings never appear as primary or secondary.");
    } else if (region === "Upper body") {
      notes.push("No upper-body work — chest, back, and delts are absent from the rotation.");
    } else if (region === "Trunk") {
      notes.push("Trunk is neglected. Core & abs and erectors have no credit, even as secondary on compounds.");
    } else if (region === "Arms" && trained.includes("Upper body")) {
      notes.push("No arm credit yet. Biceps, triceps, and forearms & grip aren’t tagged, even as secondary on presses or pulls.");
    }
  }

  const push = credit(PUSH_MUSCLES);
  const pull = credit(PULL_INSIGHT_MUSCLES);
  if (push > 0 || pull > 0) {
    const heavier = Math.max(push, pull);
    const lighter = Math.min(push, pull);
    if (heavier > 0 && lighter < heavier * 0.6) {
      if (push > pull) {
        notes.push("Pressing outweighs pulling. Add rows or pulldowns so lats, rhomboids, and posterior delts keep up with chest and delts.");
      } else {
        notes.push("Pull volume is well ahead of pressing. The split leans toward rows and vertical pulls.");
      }
    }
  }

  const quads = credit(["Quadriceps"]);
  const posterior = credit(["Hamstrings", "Glutes"]);
  if (quads > 0 || posterior > 0) {
    if (quads > posterior * 1.6) {
      notes.push("Quadriceps-dominant lower body. Hinges are light next to squat patterns.");
    } else if (posterior > quads * 1.6) {
      notes.push("Hinge-heavy lower body. Quadriceps are light compared with hamstrings and glutes.");
    }
  }

  const frontPress = credit(["Chest", "Anterior Delts"]);
  const rearSupport = credit(["Posterior Delts", "Traps", "Rhomboids"]);
  if (frontPress > 0 && rearSupport < frontPress * 0.45) {
    notes.push("Pressing is loaded relative to posterior delts, traps, and rhomboids. Rows or face pulls would even the shoulder.");
  }

  const ranked = [...rows]
    .filter((row) => sortCredit(row, usingSets) > 0)
    .sort((lhs, rhs) => {
      const l = sortCredit(lhs, usingSets);
      const r = sortCredit(rhs, usingSets);
      if (l !== r) return r - l;
      return lhs.name.localeCompare(rhs.name);
    });
  if (ranked[0] && ranked.length >= 2) {
    const total = ranked.reduce((sum, row) => sum + sortCredit(row, usingSets), 0);
    const second = sortCredit(ranked[1], usingSets);
    const topValue = sortCredit(ranked[0], usingSets);
    if (total > 0 && topValue >= total * 0.32 && topValue >= second * 1.8) {
      const unit = usingSets ? "set credit" : "exercise credit";
      notes.push(`${ranked[0].name} dominates the split with the largest share of ${unit}.`);
    }
  }

  if (!notes.length) {
    if (trained.length >= 3) {
      notes.push(`Coverage spans ${listPhrase(trained)}. Push/pull and lower-body credit are in the same ballpark.`);
    } else if (trained.length === 2) {
      notes.push(`Work is concentrated in ${listPhrase(trained)}.`);
    } else if (trained[0]) {
      notes.push(`This rotation is all ${trained[0].toLowerCase()} — other regions never appear.`);
    }
  }

  return notes.slice(0, 4);
}

function buildOverviewSnapshot() {
  const exercises = state.days.flatMap((day) => day.exercises);
  const exerciseCredit = {};
  const setCredit = {};

  for (const exercise of exercises) {
    const mapped = analysisTargets(exercise);
    const sets = Math.max(Number(exercise.targetSets) || 0, 0);
    for (const muscle of mapped.primary) {
      exerciseCredit[muscle] = (exerciseCredit[muscle] || 0) + 1;
      setCredit[muscle] = (setCredit[muscle] || 0) + sets;
    }
    for (const muscle of mapped.secondary) {
      exerciseCredit[muscle] = (exerciseCredit[muscle] || 0) + 0.5;
      setCredit[muscle] = (setCredit[muscle] || 0) + sets * 0.5;
    }
  }

  const plannedSets = exercises.reduce((sum, item) => sum + Math.max(Number(item.targetSets) || 0, 0), 0);
  const rows = ANALYSIS_MUSCLES.map((muscle) => ({
    name: muscle,
    region: regionName(muscle),
    exerciseCredit: exerciseCredit[muscle] || 0,
    setCredit: setCredit[muscle] || 0,
  }));

  return {
    programName: state.name.trim() || "Untitled program",
    dayCount: state.days.length,
    exerciseCount: exercises.length,
    plannedSets,
    rows,
    usesSetVolume: plannedSets > 0,
    insights: overviewInsights(rows, exercises.length, plannedSets),
  };
}

function volumeDetail(exerciseCredit, setCredit, usesSetVolume) {
  const exercises = trimmedNumber(exerciseCredit, 1);
  if (usesSetVolume) {
    return `${exercises} ex · ${trimmedNumber(setCredit, 1)} sets`;
  }
  return `${exercises} ex`;
}

function muscleLookup(rows) {
  const map = new Map(rows.map((row) => [row.name, row]));
  return (name) =>
    map.get(name) || {
      name,
      region: regionName(name),
      exerciseCredit: 0,
      setCredit: 0,
    };
}

function makeSide(lookup, label, names, usingSets) {
  const items = names.map(lookup);
  const exerciseCredit = items.reduce((sum, row) => sum + row.exerciseCredit, 0);
  const setCredit = items.reduce((sum, row) => sum + row.setCredit, 0);
  return {
    label,
    names,
    items,
    exerciseCredit,
    setCredit,
    value: usingSets ? setCredit : exerciseCredit,
  };
}

function shareLabel(value, total) {
  if (total <= 0) return "0%";
  return `${Math.round((value / total) * 100)}%`;
}

function renderVolumeBar(value, max, tone = 0, align = "start") {
  const fraction = max > 0 ? Math.min(Math.max(value / max, 0), 1) : 0;
  const width = fraction > 0 ? Math.max(fraction, 0.04) * 100 : 0;
  const alignClass = align === "end" ? " bar-end" : "";
  return `<div class="volume-bar${alignClass}"><span class="volume-bar-fill tone-${tone % 4}" style="width:${width}%"></span></div>`;
}

function renderMuscleLines(items, usesSetVolume, options = {}) {
  const dimZero = options.dimZero !== false;
  if (!items.length) return "";
  const max = Math.max(...items.map((row) => sortCredit(row, usesSetVolume)), 0.01);
  return items
    .map((row, index) => {
      const value = sortCredit(row, usesSetVolume);
      const empty = dimZero && value <= 0;
      const tone = options.toneByIndex ? index : 0;
      return `<div class="muscle-row${empty ? " is-empty" : ""}">
        <div class="muscle-row-head">
          <span>${escapeHTML(row.name)}</span>
          <span class="muted">${escapeHTML(volumeDetail(row.exerciseCredit, row.setCredit, usesSetVolume))}</span>
        </div>
        ${renderVolumeBar(value, max, tone)}
      </div>`;
    })
    .join("");
}

function duelMeta(side, usesSetVolume) {
  const detail = volumeDetail(side.exerciseCredit, side.setCredit, usesSetVolume);
  return side.share ? `${detail} · ${side.share}` : detail;
}

function renderDuel(left, right, usesSetVolume) {
  const max = Math.max(left.value, right.value, 0.01);
  const bothEmpty = left.value <= 0 && right.value <= 0;
  return `<div class="compare-duel">
    <div class="compare-duel-side${left.value <= 0 && !bothEmpty ? " is-empty" : ""}">
      <span class="compare-duel-name">${escapeHTML(left.label)}</span>
      ${renderVolumeBar(left.value, max, 0, "end")}
      <span class="muted">${escapeHTML(duelMeta(left, usesSetVolume))}</span>
    </div>
    <span class="compare-duel-vs">vs</span>
    <div class="compare-duel-side is-right${right.value <= 0 && !bothEmpty ? " is-empty" : ""}">
      <span class="compare-duel-name">${escapeHTML(right.label)}</span>
      ${renderVolumeBar(right.value, max, 1, "start")}
      <span class="muted">${escapeHTML(duelMeta(right, usesSetVolume))}</span>
    </div>
  </div>`;
}

function renderSideStack(sides, usesSetVolume) {
  const max = Math.max(...sides.map((side) => side.value), 0.01);
  const allEmpty = sides.every((side) => side.value <= 0);
  return sides
    .map(
      (side, index) => `
      <div class="muscle-row${side.value <= 0 && !allEmpty ? " is-empty" : ""}">
        <div class="muscle-row-head">
          <span>${escapeHTML(side.label)}</span>
          <span class="muted">${escapeHTML(volumeDetail(side.exerciseCredit, side.setCredit, usesSetVolume))}</span>
        </div>
        ${renderVolumeBar(side.value, max, index)}
      </div>`
    )
    .join("");
}

function renderCategoryCard(bucket, max, tone, usesSetVolume, options = {}) {
  const empty = bucket.value <= 0;
  const compact = Boolean(options.compact);
  const lines = compact ? "" : renderMuscleLines(bucket.items, usesSetVolume, { dimZero: !empty });
  return `<article class="overview-card category-card${empty ? " is-empty" : ""}${compact ? " is-compact" : ""}">
    <div class="compare-bucket-head">
      <span>${escapeHTML(bucket.label)}${bucket.share ? ` <em>${escapeHTML(bucket.share)}</em>` : ""}</span>
      <span class="muted">${escapeHTML(volumeDetail(bucket.exerciseCredit, bucket.setCredit, usesSetVolume))}</span>
    </div>
    ${renderVolumeBar(bucket.value, max, tone)}
    ${lines}
  </article>`;
}

function renderUpperLowerView(rows, usesSetVolume) {
  const lookup = muscleLookup(rows);
  const upper = makeSide(lookup, "Upper", UPPER_MUSCLES, usesSetVolume);
  const lower = makeSide(lookup, "Lower", LOWER_MUSCLES, usesSetVolume);
  const total = upper.value + lower.value;
  upper.share = shareLabel(upper.value, total);
  lower.share = shareLabel(lower.value, total);
  const max = Math.max(upper.value, lower.value, 0.01);
  return `<div class="overview-card-stack">
    ${renderCategoryCard(upper, max, 0, usesSetVolume)}
    ${renderCategoryCard(lower, max, 1, usesSetVolume)}
  </div>`;
}

function renderPushPullLegsView(rows, usesSetVolume) {
  const lookup = muscleLookup(rows);
  const push = makeSide(lookup, "Push", PUSH_MUSCLES, usesSetVolume);
  const pull = makeSide(lookup, "Pull", PULL_MUSCLES, usesSetVolume);
  const legs = makeSide(lookup, "Legs", LEG_MUSCLES, usesSetVolume);
  const core = makeSide(lookup, "Core & Abs", CORE_MUSCLES, usesSetVolume);
  const buckets = [push, pull, legs, core];
  const total = buckets.reduce((sum, bucket) => sum + bucket.value, 0);
  for (const bucket of buckets) bucket.share = shareLabel(bucket.value, total);
  const max = Math.max(...buckets.map((bucket) => bucket.value), 0.01);
  return `<div class="overview-card-stack">
    ${renderCategoryCard(push, max, 0, usesSetVolume)}
    ${renderCategoryCard(pull, max, 1, usesSetVolume)}
    ${renderCategoryCard(legs, max, 2, usesSetVolume)}
    ${renderCategoryCard(core, max, 3, usesSetVolume, { compact: true })}
  </div>`;
}

function renderAntagonistView(rows, usesSetVolume) {
  const lookup = muscleLookup(rows);
  return `<div class="overview-card-stack">${ANTAGONIST_GROUPS.map((group) => {
    const sides = group.sides.map((side) => makeSide(lookup, side.label, side.muscles, usesSetVolume));
    const empty = sides.every((side) => side.value <= 0);
    const pair = sides.length === 2;
    let body = pair ? renderDuel(sides[0], sides[1], usesSetVolume) : renderSideStack(sides, usesSetVolume);
    const breakdown = sides.filter((side) => side.items.length > 1).flatMap((side) => side.items);
    if (breakdown.length) {
      body += `<div class="antagonist-breakdown">${renderMuscleLines(breakdown, usesSetVolume, { dimZero: !empty })}</div>`;
    }
    const note = group.note ? `<p class="antagonist-note">${escapeHTML(group.note)}</p>` : "";
    return `<article class="overview-card category-card${empty ? " is-empty" : ""}">
      <div class="region-head"><span>${escapeHTML(group.title)}</span></div>
      ${body}
      ${note}
    </article>`;
  }).join("")}</div>`;
}

function renderMuscleView(snapshot) {
  const switcher = `<div class="view-switcher" role="tablist" aria-label="Muscle comparison view">${MUSCLE_VIEW_OPTIONS.map((option) => {
    const selected = option.id === muscleView;
    return `<button type="button" role="tab" class="view-chip${selected ? " selected" : ""}" data-muscle-view="${option.id}" aria-selected="${selected}">${escapeHTML(option.label)}</button>`;
  }).join("")}</div>`;

  let body;
  if (!snapshot.exerciseCount) {
    body = `<div class="overview-card"><p class="overview-empty">Add exercises to see how the split loads each muscle.</p></div>`;
  } else if (muscleView === "upper-lower") {
    body = renderUpperLowerView(snapshot.rows, snapshot.usesSetVolume);
  } else if (muscleView === "antagonists") {
    body = renderAntagonistView(snapshot.rows, snapshot.usesSetVolume);
  } else {
    body = renderPushPullLegsView(snapshot.rows, snapshot.usesSetVolume);
  }

  return `${switcher}${body}`;
}

function renderOverview() {
  const pane = els.overview.closest(".pane-overview");
  const scrollTop = pane?.scrollTop ?? 0;
  const snapshot = buildOverviewSnapshot();
  const dayWord = snapshot.dayCount === 1 ? "day" : "days";
  const insightIcon = `<svg class="insight-icon" width="16" height="16" viewBox="0 0 16 16" aria-hidden="true"><path fill="currentColor" d="M3.2 2.5h9.6c.7 0 1.2.5 1.2 1.2v6.2c0 .7-.5 1.2-1.2 1.2H8.4L5 13.8V11.1H3.2c-.7 0-1.2-.5-1.2-1.2V3.7c0-.7.5-1.2 1.2-1.2Z"/></svg>`;
  const insights = snapshot.insights.length
    ? `<div class="overview-block">
        <h3>Insight</h3>
        <div class="overview-card">
          ${snapshot.insights
            .map((note) => `<div class="insight-row">${insightIcon}<p>${escapeHTML(note)}</p></div>`)
            .join("")}
        </div>
      </div>`
    : "";
  const days = state.days.length
    ? `<div class="overview-days">${state.days
        .map((day) => {
          const selected = day.uuid === selectedDayId ? " selected" : "";
          return `<div class="overview-day${selected}">
            <strong>${escapeHTML(day.name || "Untitled day")}</strong>
            <span class="muted">${escapeHTML(dayMetaLabel(day))}</span>
          </div>`;
        })
        .join("")}</div>`
    : "";

  els.overview.innerHTML = `
    <h2 class="overview-kicker">Program overview</h2>
    <p class="overview-title">${escapeHTML(snapshot.programName)}</p>
    <p class="overview-subtitle">${snapshot.dayCount} ${dayWord} in the rotation</p>
    <div class="overview-stats">
      <div class="overview-stat"><strong>${snapshot.dayCount}</strong><span>Days</span></div>
      <div class="overview-stat"><strong>${snapshot.exerciseCount}</strong><span>Exercises</span></div>
      <div class="overview-stat"><strong>${snapshot.plannedSets}</strong><span>Sets</span></div>
    </div>
    ${days}
    ${renderBlockPlan()}
    <p class="overview-caption">Primary muscles get full exercise and set credit. Secondary muscles get half, matching Anatomy 101 volume. Totals count each lift once; per-muscle numbers can add up to more because compounds credit more than one muscle.</p>
    ${insights}
    <div class="overview-block">
      <h3>By muscle</h3>
      ${renderMuscleView(snapshot)}
    </div>`;
  if (pane) pane.scrollTop = scrollTop;
}

function planLine(item) {
  const weeks = item.slotID ? state.periodization?.targets?.[item.slotID] : null;
  if (!weeks || !weeks.length) return "";
  const first = weeks[0];
  return `<p class="plan-line">Week 1: ${first.sets} × ${first.reps} · RIR ${first.rir}</p>`;
}

function renderBlockPlan() {
  const plan = state.periodization;
  const day = selectedDay();
  if (!plan || !day) return "";
  const rows = day.exercises.filter((item) => item.slotID && plan.targets[item.slotID]);
  if (!rows.length) return "";
  const head = Array.from({ length: plan.weeks }, (_, i) => `<th>${weekLabel(plan, i).replace("Week ", "W")}</th>`).join("");
  const body = rows
    .map((item) => {
      const cells = plan.targets[item.slotID]
        .map((week, i) => `<td class="${plan.deloadWeek === i + 1 ? "deload" : ""}">${week.sets}×${week.reps}<small>RIR ${week.rir}</small></td>`)
        .join("");
      return `<tr><th scope="row">${escapeHTML(item.name)}</th>${cells}</tr>`;
    })
    .join("");
  return `<div class="overview-block">
    <h3>Training block · ${escapeHTML(day.name || "Day")}</h3>
    <p class="muted">${plan.weeks} weeks${plan.deloadWeek ? `, week ${plan.deloadWeek} is a deload` : ""}. The app picks this week's target when you start a workout. RIR means reps in reserve.</p>
    <div class="plan-scroll"><table class="plan-table"><thead><tr><th></th>${head}</tr></thead><tbody>${body}</tbody></table></div>
  </div>`;
}

// MARK: Smart Generation wizard

let genInputs = defaultInputs();
let genResult = null;

function optionCards(name, options, selected) {
  return options
    .map(
      (option) => `<label class="option-card${option.id === selected ? " selected" : ""}">
        <input type="radio" name="${name}" value="${option.id}" ${option.id === selected ? "checked" : ""} />
        <strong>${escapeHTML(option.title)}</strong>${option.blurb ? `<span>${escapeHTML(option.blurb)}</span>` : ""}
      </label>`
    )
    .join("");
}

function repExample(style) {
  const style_ = style === "auto" ? null : style;
  const weeks = workingWeeks(genInputs);
  const resolved = style_ || { strength: "linear", hypertrophy: "staticReps", both: "undulating" }[genInputs.goal];
  const values = Array.from({ length: weeks }, (_, week) => repsForWeekPreview(8, week, weeks, resolved));
  return `Reps: ${values.join(" → ")}`;
}

// Same example lift week by week: reps and RIR from the current choices, the weight that keeps effort equal
// at each rep and RIR target (starting from 8 reps at 80 kg), and the volume (sets × reps × weight).
function weightExample(style) {
  const weeks = workingWeeks(genInputs);
  const resolved = style === "auto" ? { strength: "linear", hypertrophy: "staticReps", both: "undulating" }[genInputs.goal] : style;
  const reps = Array.from({ length: weeks }, (_, week) => repsForWeekPreview(8, week, weeks, resolved));
  const rirs = reps.map((_, week) => rirForWeek(2, week, weeks, genInputs.rirProgression));
  const sets = genInputs.setsPerExercise ?? 3;
  const oneRM = 80 * (1 + (reps[0] + rirs[0]) / 30);
  const weights = reps.map((r, i) => Math.max(Math.round(oneRM / (1 + (r + rirs[i]) / 30) / 2.5) * 2.5, 2.5));
  const volumes = reps.map((r, i) => Math.round(sets * r * weights[i]));
  return {
    rir: `RIR: ${rirs.join(" → ")}`,
    weight: `Weight: ${weights.join(" → ")} kg`,
    volume: `Volume: ${volumes.map((v) => v.toLocaleString("en-US")).join(" → ")} kg (${sets} sets)`,
  };
}

function repsForWeekPreview(base, week, weeks, style) {
  const t = weeks > 1 ? week / (weeks - 1) : 0;
  switch (style) {
    case "linear": return Math.max(3, base + 2 - Math.round(2 * t));
    case "reverseLinear": return base + Math.round(3 * t);
    case "undulating": return week % 2 === 0 ? Math.max(3, base - 1) : base + 3;
    default: return base;
  }
}

// Kept in state, not read back from the page, so redraws never close it.
let genAdvancedOpen = false;

function renderGeneratorForm() {
  const g = genInputs;
  const scroll = els.generatorBody.scrollTop;
  const share = resolvedCompoundShare(g);
  const recShare = recommendedCompoundShare(g.goal, g.experience);
  const groups = [...new Set(GEAR.map((item) => item.group))];
  const gear = groups
    .map(
      (group) => `<div class="gear-group"><h4>${escapeHTML(group)}</h4>${GEAR.filter((item) => item.group === group)
        .map(
          (item) => `<label class="check"><input type="checkbox" data-gear="${item.id}" ${g.homeGear.includes(item.id) ? "checked" : ""} /> ${escapeHTML(item.title)}</label>`
        )
        .join("")}</div>`
    )
    .join("");
  const focus = MUSCLES_FOR_FOCUS.map(
    (muscle) => `<label class="focus-row"><span>${escapeHTML(muscle)}</span>
      <select data-focus="${escapeHTML(muscle)}">
        <option value="-1" ${g.priorities[muscle] === -1 ? "selected" : ""}>Less</option>
        <option value="0" ${!g.priorities[muscle] ? "selected" : ""}>Normal</option>
        <option value="1" ${g.priorities[muscle] === 1 ? "selected" : ""}>More</option>
      </select></label>`
  ).join("");
  const sel = (id, list, value) =>
    `<select id="${id}">${list.map((o) => `<option value="${o.id}" ${String(o.id) === String(value) ? "selected" : ""}>${escapeHTML(o.title)}</option>`).join("")}</select>`;
  const times = [20, 40, 60, 90, 120].map((m) => ({ id: m, title: `${m} min` }));
  const setsOptions = [{ id: "", title: "Recommended (about 3)" }, ...[2, 3, 4, 5, 6].map((n) => ({ id: n, title: `${n} sets` }))];
  const weekOptions = [{ id: "", title: `Recommended (${workingWeeks({ ...g, workingWeeks: null })} weeks)` }, ...[3, 4, 5, 6, 8].map((n) => ({ id: n, title: `${n} weeks` }))];
  els.generatorBody.innerHTML = `
    <form id="generator-form" class="generator-form" autocomplete="off">
      <section><h3>Goal</h3><div class="option-grid">${optionCards("goal", GOALS, g.goal)}</div></section>
      <div class="gen-row">
      <section><h3>Training days per week</h3>
        <div class="stepper inline"><button type="button" data-days="-1" aria-label="Fewer days">−</button><strong id="gen-days">${g.daysPerWeek}</strong><button type="button" data-days="1" aria-label="More days">+</button></div></section>
      <section><h3>Time per session</h3>${sel("gen-time", times, g.minutesPerSession)}</section>
      </div>
      <section><h3>Training structure</h3><div class="option-grid">${optionCards("split", SPLITS, g.split)}</div></section>
      <section><h3>Where do you train?</h3>
        <div class="option-grid two">${optionCards("gymType", [
          { id: "commercial", title: "Commercial gym", blurb: "Assume everything is available." },
          { id: "home", title: "Home gym", blurb: "Pick the equipment you have." },
        ], g.gymType)}</div>
        ${g.gymType === "home" ? `<div class="gear"><div class="gear-actions"><button type="button" class="btn btn-ghost" data-gear-all>Select all</button><button type="button" class="btn btn-ghost" data-gear-none>Clear</button></div>${gear}</div>` : ""}
      </section>
      <section><h3>Experience</h3><div class="option-grid">${optionCards("experience", EXPERIENCE, g.experience)}</div></section>
      <section><h3>Focus</h3><p class="muted">Give a muscle more or less volume.</p><div class="focus-grid">${focus}</div></section>
      <div class="advanced">
        <button type="button" class="adv-toggle" data-adv-toggle aria-expanded="${genAdvancedOpen}" aria-controls="adv-body">
          <span aria-hidden="true">${genAdvancedOpen ? "▾" : "▸"}</span> Advanced options
        </button>
        <div id="adv-body" ${genAdvancedOpen ? "" : "hidden"}>
        <div class="adv-block">
          <h4>Sets per exercise</h4><p class="muted">How many hard sets each exercise gets.</p>${sel("gen-sets", setsOptions, g.setsPerExercise ?? "")}
        </div>
        <div class="adv-block">
          <h4>Compound vs. isolation</h4>
          <p class="muted">Compound lifts train several muscles at once (squat, bench, rows). Isolation lifts train one (curls, lateral raises). Measured in working sets.</p>
          <p><strong id="gen-share-label">${Math.round(share * 100)}% compound | ${Math.round((1 - share) * 100)}% isolation</strong> ${g.compoundShare == null ? `<span class="muted">· recommended</span>` : ""}</p>
          <input id="gen-share" type="range" min="50" max="90" step="5" value="${Math.round(share * 100)}" />
          ${g.compoundShare != null ? `<button type="button" class="btn btn-ghost" data-share-reset>Use recommended (${Math.round(recShare * 100)}%)</button>` : ""}
        </div>
        <div class="adv-block">
          <h4>Rep targets across the block</h4><p class="muted">How target reps change week to week. ${escapeHTML(repExample(g.repProgression))}<br>${escapeHTML(weightExample(g.repProgression).rir)}<br>${escapeHTML(weightExample(g.repProgression).weight)}<br>${escapeHTML(weightExample(g.repProgression).volume)}</p>${sel("gen-rep", REP_STYLES, g.repProgression)}
        </div>
        <div class="adv-block">
          <h4>RIR (reps in reserve)</h4><p class="muted">How many reps you should leave in the tank. RIR 3 means you could have done three more.</p>${sel("gen-rir", RIR_STYLES, g.rirProgression)}
        </div>
        <div class="adv-block">
          <h4>Block length</h4>${sel("gen-weeks", weekOptions, g.workingWeeks ?? "")}
          <label class="check"><input type="checkbox" id="gen-deload" ${g.includeDeload ? "checked" : ""} /> Finish with a deload week</label>
        </div>
        </div>
      </div>
      <section><h3>Program name</h3><input id="gen-name" type="text" maxlength="80" value="${escapeHTML(g.name)}" /></section>
      <div class="generator-actions sticky"><span class="muted">You can edit everything after generating.</span><button type="submit" class="btn btn-primary">Generate program</button></div>
    </form>`;
  els.generatorBody.scrollTop = scroll;
}

function renderGeneratorPreview() {
  const result = genResult;
  const plan = result.plan;
  const days = result.days
    .map(
      (day, i) => `<div class="preview-day"><h4>${escapeHTML(day.name)} <span class="muted">~${result.minutesPerDay[i]} min</span></h4>
        <ul>${day.exercises
          .map((ex) => {
            const w1 = plan.targets[ex.slotID][0];
            return `<li><span>${escapeHTML(ex.catalog.name)}</span><span class="muted">${w1.sets} sets of ${w1.reps} · RIR ${w1.rir}</span></li>`;
          })
          .join("")}</ul></div>`
    )
    .join("");
  const sample = result.days[0]?.exercises[0];
  const sampleRows = sample
    ? plan.targets[sample.slotID]
        .map((w, i) => `<tr class="${plan.deloadWeek === i + 1 ? "deload" : ""}"><th scope="row">${weekLabel(plan, i)}</th><td>${w.sets} sets of ${w.reps}</td><td>RIR ${w.rir}</td></tr>`)
        .join("")
    : "";
  els.generatorBody.innerHTML = `
    <div class="generator-preview">
      <h3>${escapeHTML(result.name || "My Program")}</h3>
      <p class="muted">${result.days.length} days per week · ${plan.weeks}-week block${plan.deloadWeek ? " with a deload" : ""}</p>
      ${days}
      ${sample ? `<div class="preview-week"><h4>Block example: ${escapeHTML(sample.catalog.name)}</h4><table class="plan-table simple"><tbody>${sampleRows}</tbody></table></div>` : ""}
      <div class="generator-actions">
        <button type="button" class="btn" data-gen-back>Back</button>
        <button type="button" class="btn btn-primary" data-gen-apply>Use this program</button>
      </div>
    </div>`;
}

function openGenerator() {
  genResult = null;
  genAdvancedOpen = false;
  genInputs = defaultInputs();
  renderGeneratorForm();
  els.generator.classList.remove("hidden");
  document.body.classList.add("modal-open");
}

function closeGenerator() {
  els.generator.classList.add("hidden");
  document.body.classList.remove("modal-open");
}

function applyGenerated(result) {
  state = {
    uuid: crypto.randomUUID(),
    name: result.name.trim() || "My Program",
    createdAt: iso8601(),
    periodization: result.plan,
    days: result.days.map((day) => ({
      uuid: crypto.randomUUID(),
      name: day.name,
      exercises: day.exercises.map((ex) => {
        const week1 = result.plan.targets[ex.slotID][0];
        return {
          catalogId: ex.catalog.id,
          name: ex.catalog.name,
          primaryMuscles: [...ex.catalog.primary],
          secondaryMuscles: [...ex.catalog.secondary],
          targetSets: week1.sets,
          targetReps: week1.reps,
          equipment: ex.catalog.equipment,
          slotID: ex.slotID,
        };
      }),
    })),
  };
  selectedDayId = state.days[0]?.uuid ?? null;
  persist();
  render();
  closeGenerator();
  showToast("Generated program");
}

function bindGenerator() {
  els.generateBtn.addEventListener("click", () => {
    if (state.days.length > 0 && !window.confirm("Generating a new program replaces your current draft. Continue?")) return;
    openGenerator();
  });
  els.generatorClose.addEventListener("click", closeGenerator);
  els.generator.addEventListener("click", (event) => {
    if (event.target === els.generator) closeGenerator();
  });
  const body = els.generatorBody;
  body.addEventListener("change", (event) => {
    const t = event.target;
    if (t.name && t.type === "radio") {
      if (t.name === "daysPerWeek") return;
      genInputs[t.name] = t.value;
      // Choosing a split or goal can change which advanced defaults apply.
      renderGeneratorForm();
      return;
    }
    if (t.dataset.gear) {
      const set = new Set(genInputs.homeGear);
      if (t.checked) set.add(t.dataset.gear);
      else set.delete(t.dataset.gear);
      genInputs.homeGear = [...set];
      return;
    }
    if (t.dataset.focus) {
      const value = Number(t.value);
      if (value === 0) delete genInputs.priorities[t.dataset.focus];
      else genInputs.priorities[t.dataset.focus] = value;
      return;
    }
    switch (t.id) {
      case "gen-time": genInputs.minutesPerSession = Number(t.value); break;
      case "gen-sets": genInputs.setsPerExercise = t.value === "" ? null : Number(t.value); break;
      case "gen-rep": genInputs.repProgression = t.value; renderGeneratorForm(); break;
      case "gen-rir": genInputs.rirProgression = t.value; break;
      case "gen-weeks": genInputs.workingWeeks = t.value === "" ? null : Number(t.value); renderGeneratorForm(); break;
      case "gen-deload": genInputs.includeDeload = t.checked; break;
      case "gen-name": genInputs.name = t.value; break;
      // Slider released: redraw so the "recommended" note and reset button match.
      case "gen-share": renderGeneratorForm(); break;
      default: break;
    }
  });
  body.addEventListener("input", (event) => {
    if (event.target.id === "gen-share") {
      // Update the label in place. Re-rendering here would replace the slider mid-drag and stop it moving.
      genInputs.compoundShare = Number(event.target.value) / 100;
      const percent = Math.round(genInputs.compoundShare * 100);
      const label = body.querySelector("#gen-share-label");
      if (label) label.textContent = `${percent}% compound | ${100 - percent}% isolation`;
    }
    if (event.target.id === "gen-name") genInputs.name = event.target.value;
  });
  body.addEventListener("click", (event) => {
    const target = event.target;
    if (target.closest("[data-adv-toggle]")) {
      genAdvancedOpen = !genAdvancedOpen;
      renderGeneratorForm();
      return;
    }
    const days = target.closest("[data-days]");
    if (days) {
      genInputs.daysPerWeek = Math.min(6, Math.max(2, genInputs.daysPerWeek + Number(days.dataset.days)));
      document.getElementById("gen-days").textContent = String(genInputs.daysPerWeek);
      return;
    }
    if (target.closest("[data-gear-all]")) {
      genInputs.homeGear = GEAR.map((item) => item.id);
      renderGeneratorForm();
    } else if (target.closest("[data-gear-none]")) {
      genInputs.homeGear = [];
      renderGeneratorForm();
    } else if (target.closest("[data-share-reset]")) {
      genInputs.compoundShare = null;
      renderGeneratorForm();
    } else if (target.closest("[data-gen-back]")) {
      renderGeneratorForm();
    } else if (target.closest("[data-gen-apply]")) {
      applyGenerated(genResult);
    }
  });
  body.addEventListener("submit", (event) => {
    event.preventDefault();
    genResult = generate(genInputs, catalog);
    renderGeneratorPreview();
    body.scrollTop = 0;
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && !els.generator.classList.contains("hidden")) closeGenerator();
  });
}

// MARK: add an RIR plan to the current program

let rirInputs = defaultRirPlanInputs();

// The current program's exercises in the shape the plan builder expects.
function rirPlanDays() {
  return state.days.map((day) => ({
    exercises: day.exercises.map((item) => ({
      slotID: item.slotID || (item.slotID = crypto.randomUUID()),
      role: inferRole(item.primaryMuscles, item.equipment),
      sets: Number(item.targetSets) > 0 ? Number(item.targetSets) : DEFAULT_SETS,
      reps: Number(item.targetReps) > 0 ? Number(item.targetReps) : DEFAULT_REPS,
    })),
  }));
}

function rirPlanPreview() {
  const days = rirPlanDays();
  const plan = planForExisting(days, rirInputs);
  const first = state.days.flatMap((day) => day.exercises)[0];
  const rows = first
    ? plan.targets[first.slotID]
        .map((w, i) => `<tr class="${plan.deloadWeek === i + 1 ? "deload" : ""}"><th scope="row">${weekLabel(plan, i)}</th><td>${w.sets} sets of ${w.reps}</td><td>RIR ${w.rir}</td></tr>`)
        .join("")
    : "";
  return { plan, first, rows };
}

function renderRirPlanForm() {
  const g = rirInputs;
  const scroll = els.rirPlanBody.scrollTop;
  const sel = (id, list, value) =>
    `<select id="${id}">${list.map((o) => `<option value="${o.id}" ${String(o.id) === String(value) ? "selected" : ""}>${escapeHTML(o.title)}</option>`).join("")}</select>`;
  const weeksFor = workingWeeks({ experience: g.experience, workingWeeks: null });
  const weekOptions = [{ id: "", title: `Recommended (${weeksFor} weeks)` }, ...[3, 4, 5, 6, 8].map((n) => ({ id: n, title: `${n} weeks` }))];
  const repOptions = [{ id: "keep", title: "Keep my reps the same every week" }, ...REP_STYLES.filter((o) => o.id !== "auto" && o.id !== "staticReps")];
  const { plan, first, rows } = rirPlanPreview();
  const exerciseCount = state.days.reduce((total, day) => total + day.exercises.length, 0);
  els.rirPlanBody.innerHTML = `
    <form id="rirplan-form" class="generator-form" autocomplete="off">
      <section><h3>How long have you been training?</h3><p class="muted">This sets how close to failure the sets start and finish.</p><div class="option-grid">${optionCards("rirExperience", EXPERIENCE, g.experience)}</div></section>
      <section><h3>RIR across the block</h3><p class="muted">RIR is reps in reserve: how many more reps you could have done. RIR 3 means three more.</p>${sel("rir-style", RIR_STYLES, g.rirProgression)}</section>
      <section><h3>Change reps across the block?</h3>${sel("rir-reps", repOptions, g.repProgression)}</section>
      <section><h3>Block length</h3>${sel("rir-weeks", weekOptions, g.workingWeeks ?? "")}
        <label class="check"><input type="checkbox" id="rir-deload" ${g.includeDeload ? "checked" : ""} /> Finish with a deload week</label></section>
      <section class="rir-preview"><h3>Preview</h3>
        <p class="muted">${exerciseCount} exercises · ${plan.weeks}-week block${plan.deloadWeek ? " with a deload" : ""}</p>
        ${first ? `<h4>${escapeHTML(first.name)}</h4><table class="plan-table simple"><tbody>${rows}</tbody></table>` : ""}
      </section>
      <div class="generator-actions sticky"><span class="muted">Replaces any plan this program already has.</span><button type="submit" class="btn btn-primary">Add RIR plan</button></div>
    </form>`;
  els.rirPlanBody.scrollTop = scroll;
}

function openRirPlan() {
  if (state.days.every((day) => day.exercises.length === 0)) {
    showToast("Add exercises first");
    return;
  }
  rirInputs = defaultRirPlanInputs();
  renderRirPlanForm();
  els.rirPlan.classList.remove("hidden");
  document.body.classList.add("modal-open");
}

function closeRirPlan() {
  els.rirPlan.classList.add("hidden");
  document.body.classList.remove("modal-open");
}

function applyRirPlan() {
  const days = rirPlanDays();
  const plan = planForExisting(days, rirInputs);
  state.periodization = plan;
  for (const day of state.days) {
    for (const item of day.exercises) {
      const week1 = plan.targets[item.slotID]?.[0];
      if (!week1) continue;
      item.targetSets = week1.sets;
      item.targetReps = week1.reps;
    }
  }
  persist();
  render();
  closeRirPlan();
  showToast("Added RIR plan");
}

function bindRirPlan() {
  els.rirBtn.addEventListener("click", openRirPlan);
  els.rirPlanClose.addEventListener("click", closeRirPlan);
  els.rirPlan.addEventListener("click", (event) => {
    if (event.target === els.rirPlan) closeRirPlan();
  });
  const body = els.rirPlanBody;
  body.addEventListener("change", (event) => {
    const t = event.target;
    if (t.name === "rirExperience") rirInputs.experience = t.value;
    else if (t.id === "rir-style") rirInputs.rirProgression = t.value;
    else if (t.id === "rir-reps") rirInputs.repProgression = t.value;
    else if (t.id === "rir-weeks") rirInputs.workingWeeks = t.value === "" ? null : Number(t.value);
    else if (t.id === "rir-deload") rirInputs.includeDeload = t.checked;
    else return;
    renderRirPlanForm();
  });
  body.addEventListener("submit", (event) => {
    event.preventDefault();
    applyRirPlan();
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && !els.rirPlan.classList.contains("hidden")) closeRirPlan();
  });
  // Import a plan file, then go straight to the questions.
  els.importRirBtn.addEventListener("click", () => {
    importThenRir = true;
    els.importFile.click();
  });
}

let importThenRir = false;

function bindListDrag(list, onDrop) {
  let dragEl = null;
  list.addEventListener("mousedown", (event) => {
    const row = event.target.closest("li");
    if (!row || !list.contains(row)) return;
    row.draggable = Boolean(event.target.closest(".drag-handle"));
  });
  list.addEventListener("dragstart", (event) => {
    const row = event.target.closest("li");
    if (!row || !list.contains(row) || !row.draggable) return;
    dragEl = row;
    event.dataTransfer.effectAllowed = "move";
    event.dataTransfer.setData("text/plain", "reorder");
    row.style.opacity = "0.55";
  });
  list.addEventListener("dragend", () => {
    if (dragEl) dragEl.style.opacity = "";
    dragEl = null;
    for (const row of list.children) row.draggable = false;
    onDrop([...list.children]);
  });
  list.addEventListener("dragover", (event) => {
    if (!dragEl) return;
    event.preventDefault();
    const row = event.target.closest("li");
    if (!row || row === dragEl || !list.contains(row)) return;
    const rect = row.getBoundingClientRect();
    const after = event.clientY > rect.top + rect.height / 2;
    list.insertBefore(dragEl, after ? row.nextSibling : row);
  });
}

function addDay() {
  const day = {
    uuid: crypto.randomUUID(),
    name: `Day ${state.days.length + 1}`,
    exercises: [],
  };
  state.days.push(day);
  selectedDayId = day.uuid;
  persist();
  render();
}

function deleteDay(id) {
  const day = state.days.find((item) => item.uuid === id);
  if (!day) return;
  if (day.exercises.length && !window.confirm(`Delete ${day.name || "this day"} and its exercises?`)) return;
  const index = state.days.findIndex((item) => item.uuid === id);
  state.days.splice(index, 1);
  if (selectedDayId === id) {
    selectedDayId = state.days[Math.max(0, index - 1)]?.uuid ?? null;
  }
  persist();
  render();
}

function addCatalogExercise(exercise) {
  const day = selectedDay();
  if (!day) return;
  day.exercises.push({
    catalogId: exercise.id,
    name: exercise.name,
    primaryMuscles: [...exercise.primary],
    secondaryMuscles: [...exercise.secondary],
    targetSets: DEFAULT_SETS,
    targetReps: DEFAULT_REPS,
    equipment: exercise.equipment,
  });
  persist();
  render();
  renderPicker();
  showToast(`Added ${exercise.name}`);
}

function removeCatalogExercise(exercise) {
  const day = selectedDay();
  if (!day) return;
  const index = day.exercises.findLastIndex((item) => item.name === exercise.name);
  if (index < 0) return;
  day.exercises.splice(index, 1);
  persist();
  render();
  renderPicker();
}

function dayHasExercise(name) {
  return Boolean(selectedDay()?.exercises.some((item) => item.name === name));
}

// Pure: turns a builder state into a ProgramTemplateFile. Exported for tests.
function exportFromState(source, exportedAt = iso8601()) {
  const createdSource = source.createdAt ? new Date(source.createdAt) : new Date();
  const createdAt = Number.isNaN(createdSource.getTime()) ? exportedAt : iso8601(createdSource);
  const slots = new Set();
  const days = source.days.map((day, dayIndex) => ({
    uuid: day.uuid,
    name: day.name.trim() || `Day ${dayIndex + 1}`,
    sortIndex: dayIndex,
    exercises: day.exercises.map((item, exerciseIndex) => {
      const mapped = analysisTargets(item);
      const exercise = {
        name: item.name,
        primaryMuscles: mapped.primary,
        secondaryMuscles: mapped.secondary,
        targetSets: item.targetSets,
        targetReps: Number(item.targetReps) > 0 ? Number(item.targetReps) : DEFAULT_REPS,
        sortIndex: exerciseIndex,
        equipment: item.equipment || inferEquipment(item.name),
      };
      if (item.slotID && source.periodization?.targets?.[item.slotID]) {
        exercise.slotID = item.slotID;
        slots.add(item.slotID);
      }
      return exercise;
    }),
  }));
  const program = { uuid: source.uuid, name: source.name.trim(), isActive: false, createdAt, days };
  if (source.periodization && slots.size > 0) {
    // Only keep plan rows for exercises still in the program.
    const targets = {};
    for (const slot of slots) targets[slot] = source.periodization.targets[slot];
    program.periodization = {
      weeks: source.periodization.weeks,
      deloadWeek: source.periodization.deloadWeek ?? null,
      targets,
    };
  }
  return { version: 1, exportedAt, program };
}

function buildExportObject() {
  return exportFromState(state);
}

function downloadExport() {
  if (!canExport()) return;
  const json = prettyJSON(buildExportObject());
  const blob = new Blob([json], { type: "application/json" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = sanitizeFilename(state.name.trim());
  document.body.appendChild(link);
  link.click();
  link.remove();
  URL.revokeObjectURL(url);
  showToast("Exported program JSON");
}

function parseISODate(value) {
  if (typeof value !== "string" || !value) return iso8601();
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return iso8601();
  return iso8601(date);
}

function importTemplate(raw) {
  const file = typeof raw === "string" ? JSON.parse(raw) : raw;
  if (!file || typeof file !== "object") throw new Error("Invalid JSON");
  const program = file.program;
  if (!program || typeof program !== "object") throw new Error("Missing program object");
  if (typeof program.name !== "string") throw new Error("Missing program name");
  if (!Array.isArray(program.days)) throw new Error("Missing days array");

  state = {
    uuid: typeof program.uuid === "string" && program.uuid ? program.uuid : crypto.randomUUID(),
    name: program.name,
    createdAt: parseISODate(program.createdAt),
    periodization:
      program.periodization && program.periodization.targets && Number(program.periodization.weeks) > 0
        ? program.periodization
        : null,
    days: program.days
      .slice()
      .sort((a, b) => (a.sortIndex ?? 0) - (b.sortIndex ?? 0))
      .map((day, index) => ({
        uuid: typeof day.uuid === "string" && day.uuid ? day.uuid : crypto.randomUUID(),
        name: day.name || `Day ${index + 1}`,
        exercises: Array.isArray(day.exercises)
          ? day.exercises
              .slice()
              .sort((a, b) => (a.sortIndex ?? 0) - (b.sortIndex ?? 0))
              .map((item) => {
                const catalogItem = byName.get(String(item.name || "").toLowerCase());
                return {
                  catalogId: catalogItem?.id,
                  name: catalogItem?.name || item.name,
                  primaryMuscles: catalogItem?.primary || item.primaryMuscles || [],
                  secondaryMuscles: catalogItem?.secondary || item.secondaryMuscles || [],
                  targetSets: Number(item.targetSets) > 0 ? Number(item.targetSets) : DEFAULT_SETS,
                  targetReps: Number(item.targetReps) > 0 ? Number(item.targetReps) : DEFAULT_REPS,
                  equipment: item.equipment || catalogItem?.equipment || inferEquipment(item.name || ""),
                  ...(typeof item.slotID === "string" && item.slotID ? { slotID: item.slotID } : {}),
                };
              })
          : [],
      })),
  };
  selectedDayId = state.days[0]?.uuid ?? null;
  persist();
  render();
  showToast("Imported program JSON");
}

function populateFilters() {
  for (const category of CATEGORIES) {
    els.filterCategory.insertAdjacentHTML("beforeend", `<option value="${category}">${category}</option>`);
  }
  for (const item of EQUIPMENT) {
    els.filterEquipment.insertAdjacentHTML("beforeend", `<option value="${item.id}">${item.title}</option>`);
  }
  for (const muscle of ANALYSIS_MUSCLES) {
    els.filterMuscle.insertAdjacentHTML("beforeend", `<option value="${escapeHTML(muscle)}">${escapeHTML(muscle)}</option>`);
  }
}

function filteredCatalog() {
  const query = els.pickerSearch.value.trim().toLowerCase();
  const category = els.filterCategory.value;
  const equipment = els.filterEquipment.value;
  const muscle = els.filterMuscle.value;
  return displaySorted(
    catalog.filter((item) => {
      const mapped = analysisTargets(item);
      const haystack = [item.name, ...(item.primary || []), ...(item.secondary || []), ...mapped.primary, ...mapped.secondary]
        .join(" ")
        .toLowerCase();
      const matchesQuery = !query || haystack.includes(query);
      const matchesCategory = !category || item.category === category;
      const matchesEquipment = !equipment || item.equipment === equipment;
      const matchesMuscle = !muscle || mapped.primary.includes(muscle) || mapped.secondary.includes(muscle);
      return matchesQuery && matchesCategory && matchesEquipment && matchesMuscle;
    })
  );
}

function filtersAreClear() {
  return !els.pickerSearch.value.trim() && !els.filterCategory.value && !els.filterEquipment.value && !els.filterMuscle.value;
}

function renderPicker() {
  document.querySelector("[data-filter-reset]").classList.toggle("selected", filtersAreClear());
  const items = filteredCatalog();
  if (!items.length) {
    els.pickerBody.innerHTML = `<p class="picker-empty">No exercises match your search or filters.</p>`;
    return;
  }
  const groups = CATEGORIES.map((category) => [category, items.filter((item) => item.category === category)]).filter(
    ([, list]) => list.length
  );
  els.pickerBody.innerHTML = groups
    .map(
      ([category, list]) => `
      <section class="picker-group">
        <h3>${category}</h3>
        <div class="card-grid">
          ${list
            .map((item) => {
              const added = dayHasExercise(item.name);
              return `
                <button type="button" class="picker-card${added ? " added" : ""}" data-id="${item.id}">
                  ${photoMarkup(item, true)}
                  <div class="card-body">
                    <h4>${escapeHTML(item.name)}</h4>
                    <p>${escapeHTML(analysisTargets(item).primary.join(" · "))}</p>
                    <span class="badge${added ? " on" : ""}">${added ? "Added" : equipmentTitle(item.equipment)}</span>
                  </div>
                </button>`;
            })
            .join("")}
        </div>
      </section>`
    )
    .join("");
}

function openPicker() {
  if (!selectedDay()) return;
  els.picker.classList.remove("hidden");
  els.pickerSearch.value = "";
  els.filterCategory.value = "";
  els.filterEquipment.value = "";
  els.filterMuscle.value = "";
  renderPicker();
  els.pickerSearch.focus();
}

function closePicker() {
  els.picker.classList.add("hidden");
}

function clamp(value) {
  return Math.max(1, Math.min(99, value));
}

async function init() {
  populateFilters();
  const response = await fetch("data/exercises.json", { cache: "no-store" });
  if (!response.ok) throw new Error("Could not load exercise catalog");
  catalog = await response.json();
  byName = new Map(catalog.map((item) => [item.name.toLowerCase(), item]));
  restore();
  applyCatalogToDraft();
  render();

  els.programName.addEventListener("input", () => {
    state.name = els.programName.value;
    persist();
    els.exportBtn.disabled = !canExport();
    els.rirBtn.disabled = state.days.every((day) => day.exercises.length === 0);
    els.exportBtn.title = canExport()
      ? "Download ProgramTemplateFile JSON"
      : "Add a program name and at least one day to export";
    renderOverview();
  });

  els.addDayBtn.addEventListener("click", addDay);
  els.dayName.addEventListener("input", () => {
    const day = selectedDay();
    if (!day) return;
    day.name = els.dayName.value;
    persist();
    const row = els.dayList.querySelector(`[data-day-id="${day.uuid}"] strong`);
    if (row) row.textContent = day.name || "Untitled day";
    renderOverview();
  });

  els.dayList.addEventListener("click", (event) => {
    const row = event.target.closest("[data-day-id]");
    if (!row) return;
    if (event.target.closest(".delete-day")) {
      deleteDay(row.dataset.dayId);
      return;
    }
    selectedDayId = row.dataset.dayId;
    render();
  });

  bindListDrag(els.dayList, (rows) => {
    const byId = new Map(state.days.map((day) => [day.uuid, day]));
    const next = rows.map((row) => byId.get(row.dataset.dayId)).filter(Boolean);
    if (next.length === state.days.length) state.days = next;
    persist();
    render();
  });

  bindListDrag(els.exerciseList, (rows) => {
    const day = selectedDay();
    if (!day) return;
    const next = rows
      .map((row) => day.exercises[Number(row.dataset.index)])
      .filter(Boolean);
    if (next.length === day.exercises.length) day.exercises = next;
    persist();
    render();
  });

  els.exerciseList.addEventListener("click", (event) => {
    const day = selectedDay();
    if (!day) return;
    const remove = event.target.closest(".remove-exercise");
    if (remove) {
      day.exercises.splice(Number(remove.dataset.index), 1);
      persist();
      render();
      return;
    }
    const deltaBtn = event.target.closest(".stepper button");
    if (!deltaBtn) return;
    const stepper = deltaBtn.closest(".stepper");
    const index = Number(stepper.dataset.index);
    const field = stepper.dataset.field;
    const delta = Number(deltaBtn.dataset.delta);
    const before = day.exercises[index][field];
    day.exercises[index][field] = clamp(before + delta);
    // Keep the week-by-week plan in step with a manual set change.
    const slot = day.exercises[index].slotID;
    if (field === "targetSets" && slot && state.periodization?.targets?.[slot]) {
      const applied = day.exercises[index][field] - before;
      state.periodization.targets[slot] = state.periodization.targets[slot].map((week) => ({
        ...week,
        sets: Math.max(1, week.sets + applied),
      }));
    }
    persist();
    render();
  });

  els.addExerciseBtn.addEventListener("click", openPicker);
  els.pickerClose.addEventListener("click", closePicker);
  els.picker.addEventListener("click", (event) => {
    if (event.target === els.picker) closePicker();
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && !els.picker.classList.contains("hidden")) closePicker();
  });
  els.pickerSearch.addEventListener("input", renderPicker);
  els.filterCategory.addEventListener("change", renderPicker);
  els.filterEquipment.addEventListener("change", renderPicker);
  els.filterMuscle.addEventListener("change", renderPicker);
  document.querySelector("[data-filter-reset]").addEventListener("click", () => {
    els.pickerSearch.value = "";
    els.filterCategory.value = "";
    els.filterEquipment.value = "";
    els.filterMuscle.value = "";
    renderPicker();
  });
  els.pickerBody.addEventListener("click", (event) => {
    const card = event.target.closest(".picker-card");
    if (!card) return;
    const exercise = catalog.find((item) => item.id === card.dataset.id);
    if (!exercise) return;
    if (dayHasExercise(exercise.name)) removeCatalogExercise(exercise);
    else addCatalogExercise(exercise);
  });

  els.overview.addEventListener("click", (event) => {
    const button = event.target.closest("[data-muscle-view]");
    if (!button || !els.overview.contains(button)) return;
    setMuscleView(button.dataset.muscleView);
  });

  bindGenerator();
  els.exportBtn.addEventListener("click", downloadExport);
  bindRirPlan();
  els.importBtn.addEventListener("click", () => {
    importThenRir = false;
    els.importFile.click();
  });
  els.importFile.addEventListener("change", async () => {
    const file = els.importFile.files[0];
    els.importFile.value = "";
    const wantsRir = importThenRir;
    importThenRir = false;
    if (!file) return;
    try {
      importTemplate(await file.text());
      if (wantsRir) openRirPlan();
    } catch (error) {
      showToast(error.message || "Could not import JSON");
    }
  });
}

// The real page always has these elements; this guard only prevents init()
// (fetch + DOM event wiring) from running when app.js is imported as a
// module for unit testing pure functions against a bare document.
if (typeof document !== "undefined" && document.getElementById("program-name")) {
  init().catch((error) => {
    showToast(error.message || "Failed to load catalog");
  });
}

export {
  sortValue,
  prettyJSON,
  sanitizeFilename,
  inferEquipment,
  containsAny,
  inferPattern,
  displaySorted,
  equipmentTitle,
  plannedSetCount,
  estimatedWorkoutMinutes,
  estimatedWorkoutLabel,
  dayMetaLabel,
  uniqueMuscles,
  mapCatalogMuscle,
  mapCatalogMuscles,
  analysisTargets,
  exportFromState,
  regionName,
  trimmedNumber,
  listPhrase,
  sortCredit,
  overviewInsights,
  escapeHTML,
  parseISODate,
  clamp,
  iso8601,
};
