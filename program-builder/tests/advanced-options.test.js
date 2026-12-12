// @vitest-environment jsdom
import { describe, it, expect, vi } from "vitest";
import { readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const html = readFileSync(path.join(here, "../index.html"), "utf8");
const catalog = readFileSync(path.join(here, "../data/exercises.json"), "utf8");

describe("Smart Generation advanced options", () => {
  it("keeps the compound slider alive while dragging and applies every advanced setting", async () => {
    document.body.innerHTML = html.match(/<body>([\s\S]*)<\/body>/)[1].replace(/<script[\s\S]*?<\/script>/g, "");
    globalThis.fetch = vi.fn(async () => ({ ok: true, json: async () => JSON.parse(catalog) }));
    await import("../app.js");
    await new Promise((resolve) => setTimeout(resolve, 50));
    document.getElementById("generate-btn").click();
    const body = document.getElementById("generator-body");
    const fire = (el, type) => el.dispatchEvent(new Event(type, { bubbles: true }));

    body.querySelector("[data-adv-toggle]").click();
    expect(body.querySelector("#adv-body").hidden).toBe(false);
    const slider = body.querySelector("#gen-share");
    slider.value = "70";
    fire(slider, "input");
    // Same element, so an in-progress drag keeps going; the label follows the value.
    expect(body.querySelector("#gen-share")).toBe(slider);
    expect(body.querySelector("#gen-share-label").textContent).toBe("70% compound | 30% isolation");
    slider.value = "80";
    fire(slider, "input");
    expect(body.querySelector("#gen-share")).toBe(slider);

    // Toggling closes and reopens it.
    body.querySelector("[data-adv-toggle]").click();
    expect(body.querySelector("#adv-body").hidden).toBe(true);
    expect(body.querySelector("[data-adv-toggle]").getAttribute("aria-expanded")).toBe("false");
    body.querySelector("[data-adv-toggle]").click();
    expect(body.querySelector("#adv-body").hidden).toBe(false);

    // Releasing redraws: the reset button appears and the section stays open.
    fire(slider, "change");
    expect(body.querySelector("[data-share-reset]")).not.toBeNull();
    expect(body.querySelector("#adv-body").hidden).toBe(false);

    for (const [id, value] of [["gen-sets", "4"], ["gen-rep", "reverseLinear"], ["gen-weeks", "6"]]) {
      const el = body.querySelector("#" + id);
      el.value = value;
      fire(el, "change");
      expect(body.querySelector("#" + id).value).toBe(value);
      expect(body.querySelector("#adv-body").hidden).toBe(false);
    }

    body.querySelector('input[name="experience"][value="advanced"]').click();
    fire(body.querySelector('input[name="experience"][value="advanced"]'), "change");
    body.querySelector("form").dispatchEvent(new Event("submit", { bubbles: true, cancelable: true }));
    expect(body.textContent).toContain("sets of");
  });
});
