import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const source = readFileSync(new URL("../../app/javascript/controllers/auto_slider_controller.js", import.meta.url), "utf8")
  .replace('import { Controller } from "@hotwired/stimulus";', "class Controller {}")
  .replace("export default class extends Controller", "class AutoSlider extends Controller");

function slider() {
  let intervalCount = 0;
  const timers = new Set();
  const window = {
    setInterval(callback) { timers.add(callback); return ++intervalCount; },
    clearInterval() { timers.clear(); },
    matchMedia() { return { matches: false }; },
    getComputedStyle() { return { gap: "10px" }; }
  };
  const Slider = vm.runInNewContext(`${source}\nAutoSlider`, { window });
  const controller = new Slider();
  controller.hasViewportTarget = true;
  controller.viewportTarget = {
    scrollWidth: 510,
    clientWidth: 200,
    scrollLeft: 0,
    scrollTo({ left }) { this.scrollLeft = left; }
  };
  controller.trackTarget = {};
  controller.slideTargets = [{ getBoundingClientRect: () => ({ width: 95 }) }];
  controller.intervalValue = 3500;
  return { controller, timers };
}

test("hover and multi-touch pause independently and disconnect clears the timer", () => {
  const { controller, timers } = slider();
  controller.connect();
  assert.equal(timers.size, 1);
  controller.pointerEnter({ pointerType: "mouse" });
  controller.touchStart();
  controller.pointerLeave({ pointerType: "mouse" });
  assert.equal(timers.size, 0);
  controller.touchEnd({ touches: [{}] });
  assert.equal(timers.size, 0);
  controller.touchEnd({ touches: [] });
  assert.equal(timers.size, 1);
  controller.disconnect();
  assert.equal(timers.size, 0);
});

test("scrolls one card, wraps at the end, and does not run without overflow", () => {
  const { controller, timers } = slider();
  controller.connect();
  controller.next();
  assert.equal(controller.viewportTarget.scrollLeft, 105);
  controller.viewportTarget.scrollLeft = 310;
  controller.next();
  assert.equal(controller.viewportTarget.scrollLeft, 0);
  controller.viewportTarget.scrollWidth = 200;
  controller.handleResize();
  assert.equal(timers.size, 0);
});
