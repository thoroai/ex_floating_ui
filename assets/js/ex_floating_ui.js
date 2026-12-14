import {
  computePosition,
  autoUpdate,
  offset,
  flip,
  arrow,
  shift,
} from "@floating-ui/dom";

const INITIAL_SCALE = 0.95;
const SCALING_FACTOR = 0.05;
const TRIGGER_EVENTS = [
  "click",
  "clickaway",
  "enter",
  "leave",
  "focus",
  "blur",
];
const TRIGGER_ACTIONS = ["show", "hide", "toggle"];

/**
 * The DOM event each trigger event is listened for as. Mostly the same name, but not always: `click`
 * is bound as `mousedown` so that press and release can be checked against the same element, and
 * `clickaway` is a `click` on the document rather than on the trigger.
 *
 * Registration and removal both read this, so they cannot drift — removing the trigger name instead
 * of the DOM name silently leaves the listener attached.
 */
const DOM_EVENTS = {
  click: "mousedown",
  clickaway: "click",
  enter: "mouseenter",
  leave: "mouseleave",
  focus: "focus",
  blur: "blur",
};

/**
 * Where a trigger event is listened for. `clickaway` has to watch the whole document, since its
 * whole purpose is noticing clicks outside the trigger.
 *
 * @returns {EventTarget | null}
 */
const eventTarget = (triggerConfig, event) =>
  event === "clickaway" ? document : triggerConfig.triggerEl;

/**
 * Whether a floating element is only still up because nothing told it to hide.
 *
 * A `mouseleave` fires when the *pointer* moves. When the layout moves the trigger out from under a
 * still pointer instead, none arrives — so a hover-shown element stays `active`, and `updated` then
 * re-shows it on the very patch that shifted things.
 *
 * `matches(":hover")` answers this because it is the browser's own hit-test state, which is what
 * keeps up when content moves under a still pointer — it is how CSS `:hover` stays correct.
 *
 * Only the *hover* triggers are consulted, and they come from the attached triggers rather than from
 * the element being positioned against: a trigger can be a different element entirely. `Dropdown`
 * is exactly that case — it passes no target, so the floating element anchors to its parent while
 * its trigger is the button inside it.
 *
 * @param {boolean} dismissable Whether this element opted in, with a `data-dismiss-when-unhovered` attribute.
 * @param {{matches: (selector: string) => boolean}[]} hoverTriggers
 * @returns {boolean}
 */
export const strandedByHover = (dismissable, hoverTriggers) =>
  Boolean(dismissable) &&
  hoverTriggers.length > 0 &&
  // Any one of them being hovered legitimately keeps this up.
  !hoverTriggers.some((triggerEl) => triggerEl.matches(":hover"));

/**
 * A hook for interacting with FloatingUI and creating floating elements. To
 * properly place and position floating elements, `data-target` can be added
 * as an html attribute specifying a CSS selector that the floating element
 * will position itself next to. If a target is not given, it is assumed the
 * element's parent element is the target.
 *
 * This hook has a few events LiveView may emit to control floating elements.
 * See each for more details.
 *
 *  * configure      - sets up and defines floating ui behavior.
 *  * attachTriggers - attach elements that shows, hides, or toggles the floating element.
 *  * detachTriggers - remove triggers.
 *  * toggle         - hides and shows the floating element.
 *  * show           - shows the floating element.
 *  * hide           - hides the floating element.
 */
export const FloatingUIHook = {
  mounted() {
    this.el.addEventListener("configure", (event) =>
      this.configure(event.detail)
    );
    this.el.addEventListener("attachTriggers", (event) =>
      this.attachTriggers(event.detail)
    );
    this.el.addEventListener("detachTriggers", (event) =>
      this.detachTriggers(event.detail)
    );
    this.el.addEventListener("toggle", (event) =>
      this.toggle(event.detail.delay || 0)
    );
    this.el.addEventListener("show", (event) =>
      this.show({ delay: event.detail.delay || 0 })
    );
    this.el.addEventListener("hide", () => this.hide());

    // Display setup
    this.cleanupFloatingUI = null;
    this.active = getComputedStyle(this.el).display !== "none";
    this.triggers = {};
    this.dismissWhenUnhovered = "dismissWhenUnhovered" in this.el.dataset;
    this.target = this.el.dataset.target
      ? document.querySelector(this.el.dataset.target)
      : this.el.parentElement;

    // Animation setup
    this.currentFrameId = null;
    this.displayTimeout = null;
    this.animationProgress = 0;
    this.animationDuration = 300;
    this.setAnimatedProperties(0, INITIAL_SCALE);
  },

  /**
   * When the FloatingUI component is updated directly, or has a descendant that updates,
   * ensure the component remains active and in the same position as it was before the update.
   */
  updated() {
    if (this.active) {
      if (this.strandedByHover()) {
        this.hide();
        return;
      }

      this.el.style.position = this.strategy;
      if (this.cleanupFloatingUI) this.cleanupFloatingUI();
      this.show({ animate: false });
    }
  },

  /**
   * Releases everything held outside `this.el`, which LiveView is about to remove.
   *
   * The listeners on `this.el` go with it, but three things outlive it: a trigger can be an element
   * elsewhere in the document, `clickaway` listens on the document itself, and `autoUpdate` holds
   * observers on the *target*. Without this, every mount of a date picker or select leaks a document
   * click listener that goes on firing against a detached element.
   */
  destroyed() {
    for (const triggerConfig of Object.values(this.triggers)) {
      // `Object.keys` snapshots, so removing as we go is safe.
      for (const event of Object.keys(triggerConfig.events)) {
        removeEventHandler(triggerConfig, event);
      }
    }
    this.triggers = {};

    if (this.cleanupFloatingUI !== null) this.cleanupFloatingUI();

    cancelAnimationFrame(this.currentFrameId);
    clearTimeout(this.displayTimeout);
  },

  /**
   * The elements whose hover shows this, taken from the attached triggers — a trigger can be a
   * different element from the one this is positioned against.
   *
   * @returns {Element[]}
   */
  hoverTriggers() {
    return Object.values(this.triggers)
      .filter(({ events }) => "enter" in events || "leave" in events)
      .map(({ triggerEl }) => triggerEl)
      .filter(Boolean);
  },

  /** @returns {boolean} Whether this is up only because nothing told it to hide. */
  strandedByHover() {
    return strandedByHover(this.dismissWhenUnhovered, this.hoverTriggers());
  },

  /**
   * Sets up the floating ui configuration.
   */
  configure(config) {
    this.placement = config.placement;
    this.middleware = constructMiddleware(this, config.middleware);
    this.strategy = config.strategy || "absolute";
    this.el.style.position = this.strategy;

    if (this.active) {
      this.show();
    }
  },

  /**
   * Attaches event listeners to ui elements to show, hide, or toggle the floating ui component.
   * If the trigger element is null, the floating ui target element will be used as the trigger element.
   *
   * @param {{trigger?: String, events: {event: "click" | "clickaway" | "enter" | "leave" | "focus" | "blur", action: "toggle" | "show" | "hide", delay: number}[]}[]} triggers
   */
  attachTriggers(detail) {
    const triggers = detail.triggers || [];
    for (const trigger of triggers) {
      const triggerEl =
        trigger.trigger === null
          ? this.target
          : document.querySelector(trigger.trigger);

      const triggerConfig = this.triggers[trigger.trigger] || {
        triggerEl: triggerEl,
        events: {},
      };

      for (const event of trigger.events) {
        if (
          event.event in triggerConfig.events ||
          !TRIGGER_EVENTS.includes(event.event) ||
          !TRIGGER_ACTIONS.includes(event.action)
        ) {
          continue;
        }

        triggerConfig.events[event.event] = {
          handleEvent: registerEventHandlers(this, triggerConfig, event),
        };
      }
      this.triggers[trigger.trigger] = triggerConfig;
    }
  },

  /**
   * Removes one or more triggers.
   *
   * @param {trigger?: String, events?: String[]} triggers
   */
  detachTriggers(detail) {
    const triggers = detail.triggers || [];
    for (const trigger of triggers) {
      if (!(trigger.trigger in this.triggers)) continue;

      const attachedTrigger = this.triggers[trigger.trigger];
      const detachEvents =
        trigger.events || Object.keys(attachedTrigger.events);
      for (const event of detachEvents) {
        if (!(event in attachedTrigger.events)) continue;

        removeEventHandler(attachedTrigger, event);
      }

      if (Object.keys(attachedTrigger.events).length === 0) {
        delete this.triggers[trigger.trigger];
      }
    }
  },

  /**
   * Hides or shows the floating ui component whether it is currently active or not.
   */
  toggle(delay = 0) {
    if (this.active) {
      this.hide();
      return;
    }
    this.show({ delay: delay });
  },

  /**
   * Shows the floating ui component.
   */
  show({ delay = 0, animate = true }) {
    this.active = true;

    const enable = () => {
      if (this.cleanupFloatingUI === null) {
        const stopAutoUpdate = this.startComputingPosition();
        this.cleanupFloatingUI = () => {
          stopAutoUpdate();
          this.cleanupFloatingUI = null;
          this.displayTimeout = null;
        };
      }

      this.el.style.display = "block";
      // Lets CSS style around an open floating element; a patch strips it, and `updated` re-shows.
      this.el.dataset.open = "";
      if (animate) {
        const initialProgress =
          !this.interruptShowAnimation && this.opacity > 0
            ? 1 - this.animationProgress
            : 0;
        this.displayTimeout = null;
        this.animate(true, initialProgress);
      } else {
        this.animationProgress = 0;
      }
    };

    if (delay > 0) {
      this.displayTimeout = setTimeout(enable, delay);
    } else {
      enable();
    }
  },

  /**
   * Hides the floating ui component.
   */
  hide() {
    this.active = false;
    delete this.el.dataset.open;
    clearTimeout(this.displayTimeout);

    if (this.opacity > 0) {
      const initialProgress = this.interruptShowAnimation
        ? this.animationProgress
        : 0;

      this.animate(false, initialProgress);
      return;
    }

    this.el.style.display = "none";
    this.setAnimatedProperties(0, INITIAL_SCALE);
    if (this.cleanupFloatingUI !== null) this.cleanupFloatingUI();
  },

  /**
   * Manages transitioning the floating ui component between a shown and hidden state.
   * FloatingUI cleanup occurs once the component is fully hidden for performance benefits.
   *
   * @param {boolean} show
   * @param {number} initialProgress
   */
  animate(show, initialProgress) {
    cancelAnimationFrame(this.currentFrameId);
    const startTime = performance.now();
    this.interruptShowAnimation = show;

    const frame = (currentTime) => {
      const elapsedTime = currentTime - startTime;
      this.animationProgress = Math.min(
        elapsedTime / this.animationDuration + initialProgress,
        1
      );
      const easedProgress = easeOutQuint(this.animationProgress);

      if (show) {
        this.setAnimatedProperties(
          easedProgress,
          INITIAL_SCALE + easedProgress * SCALING_FACTOR
        );
      } else {
        this.setAnimatedProperties(
          1 - easedProgress,
          1 - easedProgress * SCALING_FACTOR
        );
      }

      if (this.animationProgress < 1) {
        this.currentFrameId = requestAnimationFrame(frame);
      }

      if (this.animationProgress == 1) {
        this.animationProgress = 0;
        this.interruptShowAnimation = false;
        if (!show) {
          this.el.style.display = "none";
          this.setAnimatedProperties(0, INITIAL_SCALE);
          if (this.cleanupFloatingUI !== null) this.cleanupFloatingUI();
        }
      }
    };

    this.currentFrameId = requestAnimationFrame(frame);
  },

  /**
   * Apply and track component animation properties.
   *
   * @param {number} opacity
   * @param {number} scale
   */
  setAnimatedProperties(opacity, scale) {
    this.opacity = opacity;
    this.scale = scale;
    this.el.style.opacity = opacity;
    this.el.style.transform = `scale(${scale})`;
  },

  /**
   * Uses FloatingUI to compute component position and dynamically update it based
   * on middleware and screen changes.
   *
   * @returns {() => void} A callback to stop dynamically computing component position.
   */
  startComputingPosition() {
    if (this.cleanupFloatingUI !== null) return this.cleanupFloatingUI;

    // `autoUpdate` runs its callback once straight away and then on every change, layout shifts
    // included (`layoutShift` defaults to true). That makes it the place to notice a trigger that
    // has moved away from the pointer without a LiveView patch behind it — but the immediate call
    // happens while the element is being shown, when the pointer is of course still on the trigger,
    // so skip that one or a tooltip would dismiss itself as it appears.
    let settled = false;

    return autoUpdate(this.target, this.el, () => {
      if (settled && this.active && this.strandedByHover()) {
        this.hide();
        return;
      }

      settled = true;

      computePosition(this.target, this.el, {
        placement: this.placement,
        strategy: this.strategy,
        middleware: this.middleware,
      }).then(({ x, y, placement, middlewareData }) => {
        if (middlewareData.arrow) {
          const { x: arrowX, y: arrowY } = middlewareData.arrow;
          const side = placement.split("-")[0];
          const opposedSide = {
            top: "bottom",
            bottom: "top",
            left: "right",
            right: "left",
          }[side];

          // `right` and `bottom` are cleared so a flip doesn't leave the previous side's offset set.
          // The rotation turns the arrow's bordered corner (right and bottom) to point at the target.
          Object.assign(this.arrow.style, {
            left: arrowX != null ? `${arrowX}px` : "",
            top: arrowY != null ? `${arrowY}px` : "",
            right: "",
            bottom: "",
            [opposedSide]: "-6px",
            rotate: {
              top: "45deg",
              bottom: "225deg",
              left: "-45deg",
              right: "135deg",
            }[side],
          });
        }
        Object.assign(this.el.style, { left: `${x}px`, top: `${y}px` });
      });
    });
  },
};

/**
 * https://easings.net/#easeOutQuint
 */
function easeOutQuint(t) {
  return 1 - Math.pow(1 - t, 5);
}

function constructMiddleware(hook, middleware) {
  const middlewareConfigs = {
    offset(config) {
      return offset(config);
    },
    shift(config) {
      if (config === true) return shift();
      return shift(config);
    },
    flip(config) {
      if (config === true) return flip();
      return flip(config);
    },
    arrow(config) {
      hook.arrow = document.querySelector(`#${hook.el.id}-arrow`);
      return arrow(
        config.padding
          ? { element: hook.arrow, padding: config.padding }
          : { element: hook.arrow }
      );
    },
  };
  return middleware.order.map((name) =>
    middlewareConfigs[name](middleware.data[name])
  );
}

function performAction(hook, event) {
  switch (event.action) {
    case "show":
      hook.show({ delay: event.delay });
      break;
    case "hide":
      hook.hide();
      break;
    case "toggle":
      hook.toggle(event.delay);
      break;
  }
}

function registerEventHandlers(hook, triggerConfig, triggerEvent) {
  const commonHandler = () => {
    const handler = () => performAction(hook, triggerEvent);
    triggerConfig.triggerEl.addEventListener(
      DOM_EVENTS[triggerEvent.event],
      handler
    );
    return handler;
  };

  const registerEvent = {
    click() {
      const handler = (event) => {
        event.preventDefault();
        if (event.button !== 0) return;

        const mouseDownTarget = event.target;
        const handleMouseUp = (event) => {
          if (event.target.isSameNode(mouseDownTarget)) {
            performAction(hook, triggerEvent);

            if ("focus" in triggerConfig.events) {
              triggerConfig.triggerEl.removeEventListener(
                "focus",
                triggerConfig.events.focus.handleEvent
              );
              triggerConfig.triggerEl.focus();
              triggerConfig.triggerEl.addEventListener(
                "focus",
                triggerConfig.events.focus.handleEvent
              );
            }
          }

          triggerConfig.triggerEl.removeEventListener("mouseup", handleMouseUp);
        };

        triggerConfig.triggerEl.addEventListener("mouseup", handleMouseUp);
      };

      triggerConfig.triggerEl.addEventListener(DOM_EVENTS.click, handler);
      return handler;
    },
    clickaway() {
      const handler = (event) => {
        if (!triggerConfig.triggerEl.contains(event.target)) {
          performAction(hook, triggerEvent);
        }
      };
      document.addEventListener(DOM_EVENTS.clickaway, handler);
      return handler;
    },
    enter: commonHandler,
    leave: commonHandler,
    focus: commonHandler,
    blur: commonHandler,
  };

  return registerEvent[triggerEvent.event]();
}

/**
 * Undoes one `registerEventHandlers` registration and forgets it.
 *
 * @param {{triggerEl: Element | null, events: Object}} triggerConfig
 * @param {string} event A trigger event name — a key of `DOM_EVENTS`.
 */
function removeEventHandler(triggerConfig, event) {
  const { handleEvent } = triggerConfig.events[event];

  eventTarget(triggerConfig, event)?.removeEventListener(
    DOM_EVENTS[event],
    handleEvent
  );

  delete triggerConfig.events[event];
}

export default { FloatingUI: FloatingUIHook };
