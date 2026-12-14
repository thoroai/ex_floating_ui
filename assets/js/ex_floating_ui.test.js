import { afterEach, beforeEach, describe, test, expect, vi } from "vitest";

import { FloatingUIHook, strandedByHover } from "./ex_floating_ui";

// A trigger element, as far as the predicate is concerned. There is no jsdom in this project, and
// `matches(":hover")` is the only thing asked of a real element.
const trigger = (hovered) => ({ matches: () => hovered });

describe("strandedByHover", () => {
  test("a hover trigger the pointer has left strands the tooltip", () => {
    expect(strandedByHover(true, [trigger(false)])).toBe(true);
  });

  test("a hover trigger still under the pointer does not", () => {
    expect(strandedByHover(true, [trigger(true)])).toBe(false);
  });

  // The guarantee that keeps this off dropdowns, date pickers and the selects: they never set the
  // attribute, so nothing about their hover state can dismiss them.
  test("an element that did not opt in is never stranded", () => {
    expect(strandedByHover(false, [trigger(false)])).toBe(false);
    expect(strandedByHover(undefined, [trigger(false)])).toBe(false);
  });

  test("any one hovered trigger keeps it up — each legitimately shows it", () => {
    expect(strandedByHover(true, [trigger(false), trigger(true)])).toBe(false);
    expect(strandedByHover(true, [trigger(true), trigger(false)])).toBe(false);
  });

  // The list handed over holds only `enter`/`leave` triggers. Passing none means there is nothing to
  // base the decision on, so leave it alone — which is also what a programmatically shown element
  // gets.
  test("no hover triggers means no decision to make", () => {
    expect(strandedByHover(true, [])).toBe(false);
  });

  test("answers a plain boolean, whatever the opt-in was", () => {
    expect(strandedByHover("true", [trigger(false)])).toBe(true);
  });
});

describe("hoverTriggers", () => {
  // Called against a bare object rather than a mounted hook: this only reads `this.triggers`.
  const of = (triggers) => FloatingUIHook.hoverTriggers.call({ triggers });

  const el = (name) => ({ name, matches: () => true });

  test("collects the triggers that show this on hover", () => {
    const button = el("button");

    expect(
      of({ "#button": { triggerEl: button, events: { enter: {}, leave: {} } } })
    ).toEqual([button]);
  });

  // The property that stops target/trigger conflation creeping back in: a click-opened thing must
  // not be dismissed because the pointer wandered off its button.
  test("ignores click, focus, blur and clickaway triggers", () => {
    expect(
      of({
        "#button": {
          triggerEl: el("button"),
          events: { click: {}, focus: {}, blur: {} },
        },
        document: { triggerEl: el("doc"), events: { clickaway: {} } },
      })
    ).toEqual([]);
  });

  test("picks the hover trigger out of a mixed set", () => {
    const hovered = el("hover-trigger");

    expect(
      of({
        "#button": { triggerEl: el("button"), events: { click: {} } },
        "#label": { triggerEl: hovered, events: { enter: {} } },
      })
    ).toEqual([hovered]);
  });

  // Defensive rather than reachable — `attachTriggers` throws on a selector that matched nothing, so
  // no entry gets in without an element. Pinned so the filter is not dropped as pointless.
  test("drops a trigger with no element", () => {
    expect(
      of({ "#missing": { triggerEl: null, events: { enter: {} } } })
    ).toEqual([]);
  });

  test("no triggers attached yet", () => {
    expect(of({})).toEqual([]);
  });
});

// An element that records the listeners put on it and taken off it. Enough of the DOM for the
// attach/detach paths, which only ever add, remove, contain and match.
const recorder = () => {
  const el = {
    added: [],
    removed: [],
    matches: () => false,
    contains: () => false,
    focus: () => {},
    addEventListener: (event, handler) => el.added.push([event, handler]),
    removeEventListener: (event, handler) => el.removed.push([event, handler]),
  };

  return el;
};

describe("releasing listeners", () => {
  let triggerEl;
  let doc;

  beforeEach(() => {
    triggerEl = recorder();
    doc = recorder();
    doc.querySelector = () => triggerEl;

    vi.stubGlobal("document", doc);
    vi.stubGlobal("cancelAnimationFrame", () => {});
  });

  afterEach(() => vi.unstubAllGlobals());

  // A hook far enough along to attach triggers: `registerEventHandlers` only reaches back into the
  // hook when a listener actually fires.
  const hook = (overrides = {}) => ({
    triggers: {},
    target: triggerEl,
    cleanupFloatingUI: null,
    currentFrameId: null,
    displayTimeout: null,
    ...overrides,
  });

  const attach = (self, events) =>
    FloatingUIHook.attachTriggers.call(self, {
      triggers: [{ trigger: "#trigger", events }],
    });

  const everyEvent = [
    { event: "click", action: "toggle" },
    { event: "clickaway", action: "hide" },
    { event: "enter", action: "show" },
    { event: "leave", action: "hide" },
    { event: "focus", action: "show" },
    { event: "blur", action: "hide" },
  ];

  // The property that matters, and the one that was broken: whatever name a listener went on under,
  // it comes off under the same one. Asserting against the recorded adds rather than a hardcoded
  // list of DOM event names is what keeps the two paths from drifting apart again.
  test("destroyed takes off every listener it put on", () => {
    const self = hook();
    attach(self, everyEvent);

    expect(triggerEl.added.length).toBe(5);
    expect(doc.added.length).toBe(1);

    FloatingUIHook.destroyed.call(self);

    expect(triggerEl.removed).toEqual(triggerEl.added);
    expect(doc.removed).toEqual(doc.added);
  });

  test("detachTriggers takes off every listener it put on", () => {
    const self = hook();
    attach(self, everyEvent);

    FloatingUIHook.detachTriggers.call(self, {
      triggers: [{ trigger: "#trigger" }],
    });

    expect(triggerEl.removed).toEqual(triggerEl.added);
    expect(doc.removed).toEqual(doc.added);
  });

  // `clickaway` is the leak that motivated this: it is the one listener not on an element LiveView
  // is about to remove, so nothing else would ever take it off.
  test("destroyed releases the document clickaway listener", () => {
    const self = hook();
    attach(self, [{ event: "clickaway", action: "hide" }]);

    FloatingUIHook.destroyed.call(self);

    expect(doc.removed).toEqual([["click", doc.added[0][1]]]);
  });

  test("destroyed stops autoUpdate, which holds observers on the target", () => {
    const stop = vi.fn();
    const self = hook({ cleanupFloatingUI: stop });

    FloatingUIHook.destroyed.call(self);

    expect(stop).toHaveBeenCalledOnce();
  });

  test("destroyed forgets the triggers it released", () => {
    const self = hook();
    attach(self, [{ event: "enter", action: "show" }]);

    FloatingUIHook.destroyed.call(self);

    expect(self.triggers).toEqual({});
  });

  test("destroyed is safe on a hook that never showed anything", () => {
    expect(() => FloatingUIHook.destroyed.call(hook())).not.toThrow();
  });

  // Detaching one event leaves the rest attached, and only the fully-emptied trigger is forgotten.
  test("detaching one event keeps the trigger and its other listeners", () => {
    const self = hook();
    attach(self, [
      { event: "enter", action: "show" },
      { event: "leave", action: "hide" },
    ]);

    FloatingUIHook.detachTriggers.call(self, {
      triggers: [{ trigger: "#trigger", events: ["leave"] }],
    });

    expect(triggerEl.removed).toEqual([["mouseleave", triggerEl.added[1][1]]]);
    expect(Object.keys(self.triggers)).toEqual(["#trigger"]);
    expect(Object.keys(self.triggers["#trigger"].events)).toEqual(["enter"]);
  });

  test("detaching the last event forgets the trigger", () => {
    const self = hook();
    attach(self, [{ event: "enter", action: "show" }]);

    FloatingUIHook.detachTriggers.call(self, {
      triggers: [{ trigger: "#trigger", events: ["enter"] }],
    });

    expect(self.triggers).toEqual({});
  });
});
