(() => {
  const root = document.documentElement;
  const modifiers = new Set(["Alt", "Control", "Meta", "Shift"]);
  document.addEventListener("pointerdown", () => root.setAttribute("data-pointer-focus", ""), {
    capture: true,
    passive: true,
  });
  document.addEventListener(
    "keydown",
    (event) => {
      if (!modifiers.has(event.key)) root.removeAttribute("data-pointer-focus");
    },
    true,
  );
})();
