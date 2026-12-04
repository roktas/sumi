document.addEventListener("DOMContentLoaded", () => {
  const copyIcon =
    '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><rect x="9" y="9" width="13" height="13" rx="2"/><path d="M5 15H4a2 2 0 01-2-2V4a2 2 0 012-2h9a2 2 0 012 2v1"/></svg>';
  const copiedIcon =
    '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><polyline points="20 6 9 17 4 12"/></svg>';
  const failedIcon =
    '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>';
  const liveStatus = document.getElementById("live-status");

  function announce(message) {
    if (!liveStatus) return;
    liveStatus.textContent = "";
    requestAnimationFrame(() => {
      liveStatus.textContent = message;
    });
  }

  for (const block of document.querySelectorAll(".content pre")) {
    const wrapper = document.createElement("div");
    wrapper.className = "code-block";
    block.parentNode.insertBefore(wrapper, block);
    wrapper.appendChild(block);

    const button = document.createElement("button");
    button.type = "button";
    button.className = "code-copy-btn";
    button.setAttribute("aria-label", "Copy code");
    button.innerHTML = copyIcon;
    let timer;

    button.addEventListener("click", async () => {
      const code = block.querySelector("code") || block;
      let copied = false;
      try {
        await navigator.clipboard.writeText(code.textContent.trim());
        copied = true;
      } catch {
        button.title = "Copy failed";
      }

      if (copied) button.removeAttribute("title");
      button.setAttribute("aria-label", copied ? "Copied" : "Copy failed");
      button.classList.toggle("copied", copied);
      button.classList.toggle("copy-failed", !copied);
      button.innerHTML = copied ? copiedIcon : failedIcon;
      announce(copied ? "Copied code to clipboard" : "Copy failed");
      clearTimeout(timer);
      timer = setTimeout(() => {
        button.removeAttribute("title");
        button.setAttribute("aria-label", "Copy code");
        button.classList.remove("copied", "copy-failed");
        button.innerHTML = copyIcon;
      }, 2000);
    });

    wrapper.appendChild(button);
  }
});
