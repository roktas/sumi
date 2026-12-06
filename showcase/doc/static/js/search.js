// Adapted from Adidoks for Zola's elasticlunr search index.
(function () {
  const resultsList = document.getElementById("search-results");
  const input = document.getElementById("search-input");
  if (!resultsList || !input || typeof elasticlunr === "undefined" || !window.searchIndex) {
    return;
  }

  const index = elasticlunr.Index.load(window.searchIndex);
  const anchorsElement = document.getElementById("dsl-anchors");
  let parsedAnchors = [];
  if (anchorsElement) {
    try {
      parsedAnchors = JSON.parse(anchorsElement.textContent);
    } catch {
      parsedAnchors = [];
    }
  }
  const dslAnchors = new Map(parsedAnchors);
  const namedEntities = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " " };

  const liveStatus = document.getElementById("live-status");

  function decodeEntities(text) {
    return String(text || "").replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (full, entity) => {
      if (entity[0] === "#") {
        const code =
          entity[1] === "x" || entity[1] === "X"
            ? Number.parseInt(entity.slice(2), 16)
            : Number.parseInt(entity.slice(1), 10);
        return Number.isFinite(code) && code >= 0 && code <= 0x10ffff
          ? String.fromCodePoint(code)
          : full;
      }
      return namedEntities[entity.toLowerCase()] || full;
    });
  }

  function isSearchVisible() {
    if (typeof input.checkVisibility === "function") {
      return input.checkVisibility({ visibilityProperty: true });
    }
    return input.getClientRects().length > 0 && getComputedStyle(input).visibility !== "hidden";
  }

  function clearActiveOption() {
    input.removeAttribute("aria-activedescendant");
    for (const entry of resultsList.querySelectorAll('[role="option"]')) {
      entry.setAttribute("aria-selected", "false");
    }
  }

  function setExpanded(open) {
    resultsList.style.display = open ? "block" : "none";
    input.setAttribute("aria-expanded", String(open));
    if (!open) clearActiveOption();
  }

  function resultHref(href, query) {
    if (!/\/dsl\/?$/.test(href)) return href;

    const exact = dslAnchors.get(query);
    if (exact) return href + "#" + exact;

    const folded = query.toLowerCase();
    const matches = [...dslAnchors].filter(([name]) => name.toLowerCase() === folded);
    return matches.length === 1 ? href + "#" + matches[0][1] : href;
  }

  function makeTeaser(body, terms) {
    const teaser = document.createElement("span");
    teaser.className = "search-excerpt";
    const words = decodeEntities(body).match(/\S+/g) || [];
    const matches = words.map(word => {
      const stem = elasticlunr.stemmer(word.toLowerCase());
      return terms.some(term => stem.startsWith(term));
    });
    const start = Math.max(0, matches.indexOf(true) - 6);
    const end = Math.min(start + 30, words.length);

    if (start > 0) teaser.append("… ");
    for (let i = start; i < end; i++) {
      if (i > start) teaser.append(" ");
      if (matches[i]) {
        const match = document.createElement("b");
        match.textContent = words[i];
        teaser.append(match);
      } else {
        teaser.append(words[i]);
      }
    }
    if (end < words.length) teaser.append(" …");
    return teaser;
  }

  function renderResults() {
    const query = input.value.trim();
    if (!query) {
      resultsList.replaceChildren();
      setExpanded(false);
      return;
    }

    const results = index
      .search(query, {
        bool: "OR",
        expand: true,
        fields: { title: { boost: 2 }, body: { boost: 1 } },
      })
      .filter(page => page.doc.body)
      .slice(0, 8);
    const terms = query
      .toLowerCase()
      .split(/\s+/)
      .map(word => elasticlunr.stemmer(word));

    if (!results.length) {
      const empty = document.createElement("div");
      empty.className = "search-empty";
      empty.setAttribute("role", "presentation");
      empty.textContent = "No matching pages";
      if (liveStatus) liveStatus.textContent = "No matching pages";
      resultsList.replaceChildren(empty);
      setExpanded(true);
      return;
    }

    if (liveStatus) liveStatus.textContent = "";
    resultsList.replaceChildren(
      ...results.map((page, idx) => {
        const entry = document.createElement("a");
        entry.id = `search-option-${idx}`;
        entry.href = resultHref(page.ref, query);
        entry.className = "search-result";
        entry.setAttribute("role", "option");
        entry.setAttribute("aria-selected", "false");

        const title = document.createElement("span");
        title.className = "search-title";
        title.textContent = decodeEntities(page.doc.title);
        entry.append(title, makeTeaser(page.doc.body, terms));
        return entry;
      }),
    );
    setExpanded(true);
  }

  input.addEventListener("input", renderResults);
  input.addEventListener("focus", () => {
    if (input.value.trim()) renderResults();
  });

  document.addEventListener("keydown", event => {
    const active = document.activeElement;
    if (
      event.key === "/" &&
      !event.ctrlKey &&
      !event.metaKey &&
      !event.altKey &&
      isSearchVisible() &&
      !active?.matches("input, textarea, select") &&
      !active?.isContentEditable
    ) {
      event.preventDefault();
      input.focus();
    }
    if (active !== input && !resultsList.contains(active)) return;

    if (event.key === "Escape") {
      input.blur();
      setExpanded(false);
    }
    if (resultsList.style.display === "none" || !["ArrowUp", "ArrowDown"].includes(event.key)) {
      return;
    }

    const entries = Array.from(resultsList.querySelectorAll("a"));
    if (!entries.length) return;

    event.preventDefault();
    const current = entries.indexOf(active);
    let next;
    if (event.key === "ArrowDown") {
      next = entries[Math.min(entries.length - 1, current + 1)];
    } else if (current <= 0) {
      if (current === 0) {
        clearActiveOption();
        input.focus();
        return;
      }
      next = entries[entries.length - 1];
    } else {
      next = entries[current - 1];
    }

    clearActiveOption();
    next.setAttribute("aria-selected", "true");
    input.setAttribute("aria-activedescendant", next.id);
    next.focus();
  });

  document.addEventListener("click", event => {
    if (event.target !== input && !resultsList.contains(event.target)) {
      setExpanded(false);
    }
  });

  resultsList.addEventListener("click", event => {
    const link = event.target.closest("a");
    if (!link) return;
    if (
      event.ctrlKey ||
      event.metaKey ||
      event.shiftKey ||
      (link.origin === location.origin && link.pathname === location.pathname)
    ) {
      setExpanded(false);
    }
  });
})();
