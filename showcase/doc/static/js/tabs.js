(function () {
  function onTabKeydown(event, labels, index) {
    let target;
    switch (event.key) {
      case "ArrowDown":
      case "ArrowRight":
        target = labels[(index + 1) % labels.length];
        break;
      case "ArrowLeft":
      case "ArrowUp":
        target = labels[(index + labels.length - 1) % labels.length];
        break;
      case "End":
        target = labels[labels.length - 1];
        break;
      case "Home":
        target = labels[0];
        break;
      case " ":
      case "Enter":
        target = labels[index];
        break;
      default:
        return;
    }

    event.preventDefault();
    if (target.control) target.control.checked = true;
    syncTabs(labels);
    target.focus();
  }

  function syncTabs(labels) {
    for (const label of labels) {
      const panel = document.getElementById(label.getAttribute("aria-controls"));
      const selected = Boolean(label.control?.checked);

      label.setAttribute("aria-selected", String(selected));
      label.tabIndex = selected ? 0 : -1;
      if (panel) panel.hidden = !selected;
    }
  }

  for (const tabs of document.querySelectorAll(".tabs[data-tab-base]")) {
    const labels = Array.from(tabs.querySelectorAll('[role="tab"]'));
    if (!labels.length) continue;
    tabs.addEventListener("change", () => syncTabs(labels));
    labels.forEach((label, index) => {
      label.addEventListener("keydown", event => onTabKeydown(event, labels, index));
    });
    syncTabs(labels);
  }
})();
