(function () {
  const root = document.documentElement;
  const syntaxLight = document.getElementById("syntax-light");
  const syntaxDark = document.getElementById("syntax-dark");
  const systemDark = window.matchMedia("(prefers-color-scheme: dark)");

  function readTheme() {
    try {
      return localStorage.getItem("theme");
    } catch {
      return null;
    }
  }

  function saveTheme(theme) {
    try {
      localStorage.setItem("theme", theme);
    } catch {
      // Ignore storage failures in restricted contexts.
    }
  }

  function activeTheme() {
    return root.dataset.theme || (systemDark.matches ? "dark" : "light");
  }

  function syncButtons() {
    const dark = activeTheme() === "dark";
    const label = dark ? "Switch to light theme" : "Switch to dark theme";
    for (const button of document.querySelectorAll(".theme-toggle")) {
      button.setAttribute("aria-pressed", String(dark));
      button.setAttribute("aria-label", label);
      button.title = label;
    }
  }

  function applyTheme(theme) {
    root.dataset.theme = theme;
    if (syntaxLight) syntaxLight.media = theme === "light" ? "all" : "not all";
    if (syntaxDark) syntaxDark.media = theme === "dark" ? "all" : "not all";
    syncButtons();
  }

  const saved = readTheme();
  if (saved === "light" || saved === "dark") applyTheme(saved);

  document.addEventListener("DOMContentLoaded", () => {
    syncButtons();
    for (const button of document.querySelectorAll(".theme-toggle")) {
      button.addEventListener("click", () => {
        const next = activeTheme() === "dark" ? "light" : "dark";
        applyTheme(next);
        saveTheme(next);
      });
    }
  });

  systemDark.addEventListener("change", syncButtons);
})();
