// @vitest-environment jsdom
import { describe, it, expect, vi } from "vitest";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const html = readFileSync(path.join(here, "../index.html"), "utf8");
const catalog = readFileSync(path.join(here, "../data/exercises.json"), "utf8");

const plan = {
  version: 1,
  exportedAt: "2026-01-01T00:00:00Z",
  program: {
    uuid: "11111111-1111-4111-8111-111111111111",
    name: "My old plan",
    isActive: false,
    createdAt: "2026-01-01T00:00:00Z",
    days: [
      {
        uuid: "22222222-2222-4222-8222-222222222222",
        name: "Upper",
        sortIndex: 0,
        exercises: [
          { name: "Barbell Bench Press", primaryMuscles: ["Chest"], secondaryMuscles: ["Triceps"], targetSets: 4, targetReps: 6, sortIndex: 0, equipment: "barbell" },
          { name: "Dumbbell Curl", primaryMuscles: ["Biceps"], secondaryMuscles: [], targetSets: 3, targetReps: 12, sortIndex: 1, equipment: "dumbbell" },
        ],
      },
    ],
  },
};

describe("Import a plan and add an RIR plan", () => {
  it("imports a plan file, asks the questions and adds RIR without changing sets or reps", async () => {
    document.body.innerHTML = html.match(/<body>([\s\S]*)<\/body>/)[1].replace(/<script[\s\S]*?<\/script>/g, "");
    globalThis.fetch = vi.fn(async () => ({ ok: true, json: async () => JSON.parse(catalog) }));
    await import("../app.js");
    await new Promise((resolve) => setTimeout(resolve, 50));

    // Nothing to add a plan to yet.
    expect(document.getElementById("rir-btn").disabled).toBe(true);

    // "Import plan + RIR" opens the file picker, then the questions.
    const input = document.getElementById("import-file");
    document.getElementById("import-rir-btn").click();
    Object.defineProperty(input, "files", { value: [{ text: async () => JSON.stringify(plan) }], configurable: true });
    input.dispatchEvent(new Event("change", { bubbles: true }));
    await new Promise((resolve) => setTimeout(resolve, 20));

    const dialog = document.getElementById("rirplan");
    expect(dialog.classList.contains("hidden")).toBe(false);
    const body = document.getElementById("rirplan-body");
    expect(body.textContent).toContain("Barbell Bench Press");
    expect(body.textContent).toMatch(/Week 1/);
    expect(document.getElementById("rir-btn").disabled).toBe(false);

    // Answer: advanced, 4 weeks, no deload.
    const advanced = body.querySelector('input[name="rirExperience"][value="advanced"]');
    advanced.click();
    advanced.dispatchEvent(new Event("change", { bubbles: true }));
    const weeks = body.querySelector("#rir-weeks");
    weeks.value = "4";
    weeks.dispatchEvent(new Event("change", { bubbles: true }));
    const deload = body.querySelector("#rir-deload");
    deload.checked = false;
    deload.dispatchEvent(new Event("change", { bubbles: true }));
    const summary = body.querySelector(".rir-preview .muted").textContent;
    expect(summary).toContain("4-week block");
    expect(summary).not.toContain("with a deload");

    body.querySelector("form").dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }));
    expect(dialog.classList.contains("hidden")).toBe(true);

    const saved = JSON.parse(localStorage.getItem("program-builder:draft"));
    expect(saved.periodization.weeks).toBe(4);
    expect(saved.periodization.deloadWeek).toBeNull();
    const [bench, curl] = saved.days[0].exercises;
    expect(bench.slotID).toBeTruthy();
    expect(saved.periodization.targets[bench.slotID]).toHaveLength(4);
    expect(bench.targetSets).toBe(4);
    expect(bench.targetReps).toBe(6);
    expect(curl.targetSets).toBe(3);
    expect(curl.targetReps).toBe(12);
    expect(saved.periodization.targets[bench.slotID][0].rir).toBeGreaterThan(saved.periodization.targets[bench.slotID][3].rir);
    expect(document.getElementById("overview").textContent).toContain("Training block");
  });
});
