(() => {
  const example = document.querySelector(".hero-example");
  if (!example) return;
  const motion = window.matchMedia("(prefers-reduced-motion: no-preference)");
  const sync = () => {
    const paused = !motion.matches || example.hasAttribute("data-paused");
    example.setAttribute("aria-pressed", String(motion.matches && paused));
  };
  const toggle = () => {
    if (!motion.matches) return;
    example.toggleAttribute("data-paused");
    sync();
  };
  const reset = () => {
    if (!motion.matches) return;
    example.setAttribute("data-paused", "");
    void example.offsetWidth;
    for (const host of example.querySelectorAll(".hero-overlay")) {
      const layers = host.shadowRoot?.querySelectorAll("#overlay-artwork, #overlay-source") || [];
      for (const layer of layers) {
        const animations = typeof layer.getAnimations === "function" ? layer.getAnimations() : [];
        if (animations.length) {
          animations.forEach((animation) => {
            animation.currentTime = 0;
          });
        } else {
          layer.style.animation = "none";
          void layer.getBoundingClientRect();
          layer.style.animation = "";
        }
      }
    }
    sync();
  };
  example.addEventListener("click", (event) => {
    if (event.detail > 1) return;
    toggle();
  });
  example.addEventListener("dblclick", reset);
  example.addEventListener("keydown", (event) => {
    if (event.key === " " || event.key === "Enter") {
      event.preventDefault();
      toggle();
    }
  });
  motion.addEventListener("change", sync);
  sync();
})();
