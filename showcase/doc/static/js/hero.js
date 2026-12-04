(function () {
  const example = document.querySelector(".hero-example");
  if (!example) return;

  const controls = example.querySelector(".hero-controls");
  const playback = example.querySelector(".hero-playback");
  const next = example.querySelector(".hero-next");
  const slides = example.querySelector(".hero-slides");
  const drawing = example.querySelector(".hero-preview");
  const code = example.querySelector(".hero-code");
  if (!controls || !playback || !next || !slides || !drawing || !code) return;

  const motion = window.matchMedia("(prefers-reduced-motion: no-preference)");
  const delays = { both: 5000, code: 9750, drawing: 3750 };
  let timer;

  const showingCode = () => example.dataset.view === "code";
  const isPlaying = () => example.dataset.playing === "true";

  function showView(showCode) {
    example.dataset.view = showCode ? "code" : "drawing";
    drawing.inert = showCode;
    code.inert = !showCode;
    if (showCode) {
      code.scrollTop = 0;
    }
    next.setAttribute("aria-label", showCode ? "Show drawing" : "Show Ruby code");
  }

  function showOtherView() {
    showView(!showingCode());
  }

  function schedule() {
    window.clearTimeout(timer);
    if (!isPlaying() || document.hidden) return;

    timer = window.setTimeout(() => {
      showOtherView();
      schedule();
    }, delays[example.dataset.view]);
  }

  function setPlaying(playing) {
    example.dataset.playing = String(playing);
    playback.setAttribute("aria-label", playing ? "Pause slideshow" : "Play slideshow");
    schedule();
  }

  playback.addEventListener("click", () => setPlaying(!isPlaying()));
  next.addEventListener("click", () => {
    setPlaying(false);
    showOtherView();
  });
  slides.addEventListener("pointerdown", () => setPlaying(false));
  slides.addEventListener("focusin", () => setPlaying(false));
  document.addEventListener("visibilitychange", schedule);
  motion.addEventListener("change", () => {
    if (!motion.matches) {
      setPlaying(false);
      if (example.dataset.view === "both") showView(false);
    }
  });

  controls.hidden = false;
  if (!motion.matches) showView(false);
  setPlaying(motion.matches);
})();
