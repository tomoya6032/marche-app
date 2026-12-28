import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["viewport", "track", "slide"];
  static values = { interval: { type: Number, default: 3500 } };

  connect() {
    this.hovering = false;
    this.touching = false;
    this.start();
  }

  disconnect() {
    this.stop();
  }

  pointerEnter(event) {
    if (event.pointerType !== "mouse") return;
    this.hovering = true;
    this.stop();
  }

  pointerLeave(event) {
    if (event.pointerType !== "mouse") return;
    this.hovering = false;
    this.start();
  }

  touchStart() {
    this.touching = true;
    this.stop();
  }

  touchEnd(event) {
    this.touching = event.touches.length > 0;
    this.start();
  }

  handleResize() {
    if (!this.hasScrollableContent) {
      this.stop();
    } else {
      this.start();
    }
  }

  next() {
    const maxScroll = this.maxScroll;
    if (maxScroll <= 1) {
      this.stop();
      return;
    }

    const nextPosition = this.viewportTarget.scrollLeft + this.scrollStep;
    this.viewportTarget.scrollTo({
      left: nextPosition > maxScroll + 1 ? 0 : Math.min(nextPosition, maxScroll),
      behavior: this.scrollBehavior
    });
  }

  previous() {
    const maxScroll = this.maxScroll;
    if (maxScroll <= 1) return;

    const currentPosition = this.viewportTarget.scrollLeft;
    this.viewportTarget.scrollTo({
      left: currentPosition <= 1 ? maxScroll : Math.max(0, currentPosition - this.scrollStep),
      behavior: this.scrollBehavior
    });
  }

  start() {
    if (this.timer || this.hovering || this.touching || this.prefersReducedMotion || !this.hasScrollableContent) return;

    this.timer = window.setInterval(() => this.next(), this.intervalValue);
  }

  stop() {
    if (!this.timer) return;

    window.clearInterval(this.timer);
    this.timer = null;
  }

  get hasScrollableContent() {
    return this.hasViewportTarget && this.maxScroll > 1;
  }

  get maxScroll() {
    return this.hasViewportTarget
      ? this.viewportTarget.scrollWidth - this.viewportTarget.clientWidth
      : 0;
  }

  get scrollStep() {
    const firstSlide = this.slideTargets[0];
    if (!firstSlide) return this.viewportTarget.clientWidth;

    const gap = parseFloat(window.getComputedStyle(this.trackTarget).gap) || 0;
    return firstSlide.getBoundingClientRect().width + gap;
  }

  get prefersReducedMotion() {
    return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  }

  get scrollBehavior() {
    return this.prefersReducedMotion ? "auto" : "smooth";
  }
}
