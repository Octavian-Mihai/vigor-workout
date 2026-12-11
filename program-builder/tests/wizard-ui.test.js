// @vitest-environment jsdom
import { describe, it, expect, vi } from "vitest";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const html = readFileSync(path.join(here, "../index.html"), "utf8");
const catalog = readFileSync(path.join(here, "../data/exercises.json"), "utf8");

describe("Smart Generation wizard (jsdom smoke test)", () => {
  it("opens, generates, previews and applies a program with a training block", async () => {
    document.body.innerHTML = html.match(/<body>([\s\S]*)<\/body>/)[1].replace(/<script[\s\S]*?<\/script>/g, "");
    globalThis.fetch = vi.fn(async () => ({ ok: true, json: async () => JSON.parse(catalog) }));
    await import("../app.js");
    await new Promise((resolve) => setTimeout(resolve, 50));

    document.getElementById("generate-btn").click();
    const body = document.getElementById("generator-body");
    expect(document.getElementById("generator").classList.contains("hidden")).toBe(false);
    expect(body.textContent).toContain("Compound vs. isolation");

    // Home gym reveals the equipment checklist with the newer items.
    body.querySelector('input[name="gymType"][value="home"]').click();
    body.querySelector('input[name="gymType"][value="home"]').dispatchEvent(new Event("change", { bubbles: true }));
    expect(body.textContent).toContain("Landmine attachment");
    expect(body.textContent).toContain("Abductor / adductor machine");

    body.querySelector("form").dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }));
    expect(body.textContent).toContain("sets of");
    expect(body.textContent).toContain("Deload");

    body.querySelector("[data-gen-apply]").click();
    expect(document.getElementById("generator").classList.contains("hidden")).toBe(true);
    expect(document.querySelectorAll("#day-list .day-row").length).toBe(3);
    expect(document.getElementById("overview").textContent).toContain("Training block");
    expect(document.querySelector(".plan-line").textContent).toMatch(/Week 1: \d+ × \d+ · RIR \d/);
  });
});
