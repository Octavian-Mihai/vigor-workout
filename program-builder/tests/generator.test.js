import { describe, it, expect, beforeAll } from "vitest";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import path from "node:path";
import Ajv from "ajv";
import addFormats from "ajv-formats";
import {
  GEAR, defaultInputs, generate, dayKinds, recommendedCompoundShare, requirementsFor, ALL_GEAR,
} from "../generator.js";
import { exportFromState } from "../app.js";

const here = path.dirname(fileURLToPath(import.meta.url));
const catalog = JSON.parse(readFileSync(path.join(here, "../data/exercises.json"), "utf8"));
const schema = JSON.parse(readFileSync(path.join(here, "../../contract/program-template.schema.json"), "utf8"));
let validate;
beforeAll(() => {
  const ajv = new Ajv({ strict: true });
  addFormats(ajv);
  validate = ajv.compile(schema);
});

function toState(result) {
  return {
    uuid: crypto.randomUUID(),
    name: result.name,
    createdAt: new Date().toISOString(),
    periodization: result.plan,
    days: result.days.map((day) => ({
      uuid: crypto.randomUUID(),
      name: day.name,
      exercises: day.exercises.map((ex) => ({
        name: ex.catalog.name,
        primaryMuscles: ex.catalog.primary,
        secondaryMuscles: ex.catalog.secondary,
        targetSets: ex.sets,
        targetReps: result.plan.targets[ex.slotID][0].reps,
        equipment: ex.catalog.equipment,
        slotID: ex.slotID,
      })),
    })),
  };
}

describe("Smart Generation", () => {
  it("every pooled and required exercise id exists in the catalog", () => {
    const ids = new Set(catalog.map((item) => item.id));
    const result = generate(defaultInputs(), catalog);
    expect(result.days.length).toBe(3);
    for (const id of ["dips", "hip-thrust", "machine-hip-abduction", "landmine-row"]) expect(ids.has(id)).toBe(true);
    for (const item of GEAR) expect(typeof item.title).toBe("string");
  });

  it("builds the requested number of days with a week-by-week plan and a deload", () => {
    for (const days of [2, 3, 4, 5, 6]) {
      const result = generate({ ...defaultInputs(), daysPerWeek: days }, catalog);
      expect(result.days.length).toBe(days);
      expect(result.plan.weeks).toBe(5); // beginner: 4 working weeks + deload
      expect(result.plan.deloadWeek).toBe(5);
      for (const day of result.days) {
        expect(day.exercises.length).toBeGreaterThan(2);
        for (const ex of day.exercises) expect(result.plan.targets[ex.slotID]).toHaveLength(5);
      }
    }
  });

  it("respects home gear: no barbell lifts without a barbell", () => {
    const result = generate({ ...defaultInputs(), gymType: "home", homeGear: ["dumbbells", "bench"] }, catalog);
    for (const day of result.days) {
      for (const ex of day.exercises) {
        for (const need of requirementsFor(ex.catalog.id)) expect(["dumbbells", "bench"]).toContain(need);
      }
    }
  });

  it("unlocks landmine and abductor exercises with the matching gear", () => {
    const home = { ...defaultInputs(), gymType: "home", daysPerWeek: 5, split: "bodyPart", experience: "advanced", minutesPerSession: 120 };
    const names = (gear) => generate({ ...home, homeGear: gear }, catalog).days.flatMap((d) => d.exercises.map((e) => e.catalog.id));
    expect(names(["barbell"]).some((id) => id.startsWith("landmine"))).toBe(false);
    expect(names(["barbell", "landmine"]).some((id) => id.startsWith("landmine"))).toBe(true);
    expect(names(["abductorMachine"]).some((id) => id.startsWith("machine-hip-"))).toBe(true);
  });

  it("stays within the time budget", () => {
    const result = generate({ ...defaultInputs(), minutesPerSession: 40 }, catalog);
    for (const minutes of result.minutesPerDay) expect(minutes).toBeLessThanOrEqual(45);
  });

  it("splits: every option produces days", () => {
    for (const split of ["auto", "fullBody", "upperLower", "upperLowerFull", "pushPullLegs", "chestBackArmsLegs", "bodyPart"]) {
      expect(dayKinds(split, 5)).toHaveLength(5);
      expect(generate({ ...defaultInputs(), split, daysPerWeek: 5 }, catalog).days).toHaveLength(5);
    }
  });

  it("recommended compound share follows goal and experience", () => {
    expect(recommendedCompoundShare("hypertrophy", "beginner")).toBe(0.85);
    expect(recommendedCompoundShare("strength", "advanced")).toBe(0.85);
    expect(recommendedCompoundShare("both", "intermediate")).toBe(0.65);
    expect(recommendedCompoundShare("hypertrophy", "intermediate")).toBe(0.55);
  });

  it("matches the iOS rep and RIR shapes: undulating reps, RIR ramps toward failure, deload at RIR 4", () => {
    const result = generate({ ...defaultInputs(), goal: "both" }, catalog);
    const first = result.days[0].exercises[0];
    const weeks = result.plan.targets[first.slotID];
    expect(weeks[4].rir).toBe(4);
    expect(weeks[4].sets).toBeLessThanOrEqual(first.sets);
    expect(weeks[0].rir).toBeGreaterThan(weeks[3].rir);
  });

  it("the exported file (with periodization and slotIDs) validates against the shared schema", () => {
    for (const experience of ["beginner", "advanced"]) {
      const result = generate({ ...defaultInputs(), experience, daysPerWeek: 4 }, catalog);
      const exported = exportFromState(toState(result));
      expect(validate(exported), JSON.stringify(validate.errors)).toBe(true);
      expect(exported.program.periodization.weeks).toBe(result.plan.weeks);
      const exercise = exported.program.days[0].exercises[0];
      expect(exported.program.periodization.targets[exercise.slotID]).toBeTruthy();
    }
  });

  it("export drops plan rows for exercises that were removed", () => {
    const state = toState(generate(defaultInputs(), catalog));
    const removed = state.days[0].exercises.pop();
    const exported = exportFromState(state);
    expect(exported.program.periodization.targets[removed.slotID]).toBeUndefined();
  });
});
