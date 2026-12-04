// Adapted from Adidoks for Zola's elasticlunr search index.
(function () {
  const suggestions = document.getElementById("suggestions");
  const userinput = document.getElementById("userinput");
  if (!suggestions || !userinput || typeof elasticlunr === "undefined" || !window.searchIndex) {
    return;
  }

  const index = elasticlunr.Index.load(window.searchIndex);
  const dslAnchors = new Map(window.sumiDslAnchors || []);
  const namedEntities = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: " " };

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

  function setExpanded(open) {
    suggestions.style.display = open ? "block" : "none";
    userinput.setAttribute("aria-expanded", String(open));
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
    const query = userinput.value.trim();
    if (!query) {
      suggestions.replaceChildren();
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
      empty.setAttribute("role", "status");
      empty.textContent = "No matching pages";
      suggestions.replaceChildren(empty);
      setExpanded(true);
      return;
    }

    suggestions.replaceChildren(
      ...results.map(page => {
        const entry = document.createElement("a");
        entry.href = resultHref(page.ref, query);
        entry.className = "search-result";
        entry.setAttribute("role", "option");

        const title = document.createElement("span");
        title.className = "search-title";
        title.textContent = decodeEntities(page.doc.title);
        entry.append(title, makeTeaser(page.doc.body, terms));
        return entry;
      }),
    );
    setExpanded(true);
  }

  userinput.addEventListener("input", renderResults);
  userinput.addEventListener("focus", () => {
    if (userinput.value.trim()) renderResults();
  });

  document.addEventListener("keydown", event => {
    const active = document.activeElement;
    if (
      event.key === "/" &&
      !event.ctrlKey &&
      !event.metaKey &&
      !event.altKey &&
      userinput.getClientRects().length &&
      !active?.matches("input, textarea, select") &&
      !active?.isContentEditable
    ) {
      event.preventDefault();
      userinput.focus();
    }
    if (active !== userinput && !suggestions.contains(active)) return;

    if (event.key === "Escape") {
      userinput.blur();
      setExpanded(false);
    }
    if (suggestions.style.display === "none" || !["ArrowUp", "ArrowDown"].includes(event.key)) {
      return;
    }

    const entries = Array.from(suggestions.querySelectorAll("a"));
    if (!entries.length) return;

    event.preventDefault();
    const current = entries.indexOf(active);
    if (event.key === "ArrowDown") {
      entries[Math.min(entries.length - 1, current + 1)].focus();
    } else if (current <= 0) {
      if (current === 0) {
        userinput.focus();
      } else {
        entries[entries.length - 1].focus();
      }
    } else {
      entries[current - 1].focus();
    }
  });

  document.addEventListener("click", event => {
    if (event.target !== userinput && !suggestions.contains(event.target)) {
      setExpanded(false);
    }
  });

  suggestions.addEventListener("click", event => {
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
