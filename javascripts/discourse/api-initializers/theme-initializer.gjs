import { apiInitializer } from "discourse/lib/api";

export default apiInitializer("1.8.0", (api) => {
  const colors = ["bulb-red", "bulb-green", "bulb-blue", "bulb-yellow"];
  const hexMap = {
    "bulb-red": "#ff3b3b",
    "bulb-green": "#2ecc71",
    "bulb-blue": "#3498db",
    "bulb-yellow": "#f1c40f"
  };

  let audioCtx = null;
  let hasClicked = false;

  function markClicked() {
    hasClicked = true;
  }

  window.addEventListener("pointerdown", markClicked, { passive: true });
  window.addEventListener("click", markClicked, { passive: true });

  function ensureAudio() {
    const AudioContextClass = window.AudioContext || window.webkitAudioContext;
    if (!AudioContextClass) return null;

    if (!audioCtx) {
      audioCtx = new AudioContextClass();
    }
    if (audioCtx.state === "suspended" && typeof audioCtx.resume === "function") {
      try {
        audioCtx.resume();
      } catch (e) {}
    }
    return audioCtx;
  }

  function playSmashSound() {
    const ctx = ensureAudio();
    if (!ctx || ctx.state !== "running") return;

    const bufferSize = Math.floor(ctx.sampleRate * 0.12);
    const buffer = ctx.createBuffer(1, bufferSize, ctx.sampleRate);
    const data = buffer.getChannelData(0);

    for (let i = 0; i < bufferSize; i++) {
      data[i] = (Math.random() * 2 - 1) * Math.exp(-i / (ctx.sampleRate * 0.02));
    }

    const noise = ctx.createBufferSource();
    noise.buffer = buffer;

    const filter = ctx.createBiquadFilter();
    filter.type = "highpass";
    filter.frequency.value = 1800;

    noise.connect(filter);
    filter.connect(ctx.destination);
    noise.start();
  }

  function spawnShards(x, y, colorClass) {
    const hex = hexMap[colorClass] || "#ffffff";

    for (let i = 0; i < 8; i++) {
      const shard = document.createElement("div");
      shard.className = "glass-shard";
      shard.style.backgroundColor = hex;
      shard.style.left = `${x}px`;
      shard.style.top = `${y}px`;
      document.body.appendChild(shard);

      const angle = Math.random() * Math.PI * 2;
      const velocity = 2 + Math.random() * 4;
      let vx = Math.cos(angle) * velocity;
      let vy = Math.sin(angle) * velocity - 2;
      let posX = x;
      let posY = y;
      let opacity = 1;

      function animateShard() {
        vy += 0.35;
        posX += vx;
        posY += vy;
        opacity -= 0.03;

        shard.style.transform = `translate(${posX - x}px, ${posY - y}px) rotate(${posX * 3}deg)`;
        shard.style.opacity = Math.max(0, opacity);

        if (opacity > 0) {
          requestAnimationFrame(animateShard);
        } else {
          shard.remove();
        }
      }

      requestAnimationFrame(animateShard);
    }
  }

  function spawnImpactEffects(x, y) {
    const spark = document.createElement("div");
    spark.className = "bulb-spark";
    spark.style.left = `${x}px`;
    spark.style.top = `${y}px`;
    document.body.appendChild(spark);
    setTimeout(() => spark.remove(), 220);

    for (let i = 0; i < 2; i++) {
      const smoke = document.createElement("div");
      const drift = (Math.random() * 24 - 12).toFixed(1);
      smoke.className = "bulb-smoke";
      smoke.style.left = `${x + (i === 0 ? -3 : 3)}px`;
      smoke.style.top = `${y - 2}px`;
      smoke.style.setProperty("--smoke-drift", `${drift}px`);
      document.body.appendChild(smoke);
      setTimeout(() => smoke.remove(), 900);
    }
  }

  function addBulbs() {
    const container = document.getElementById("xmas-lights-container");
    if (!container || container.querySelector(".xmas-bulb")) return;

    const spacing = 42;
    const count = Math.max(1, Math.floor(window.innerWidth / spacing));

    for (let i = 0; i < count; i++) {
      const bulb = document.createElement("div");
      const colorClass = colors[i % colors.length];
      bulb.className = `xmas-bulb ${colorClass}`;
      bulb.style.left = `${i * spacing + 15}px`;

      bulb.style.left = `${i * spacing + 15}px`;
      bulb.style.animationDelay = `${(Math.random() * 2).toFixed(2)}s`;
      bulb.style.animationDuration = `${(1.4 + Math.random() * 1.2).toFixed(2)}s`;

      let armed = false;
      setTimeout(() => {
        armed = true;
      }, 250);

      let repairTimer = null;

      function repairBulb() {
        clearTimeout(repairTimer);
        repairTimer = null;
        bulb.classList.remove("broken");
      }

      function smashBulb() {
        if (bulb.classList.contains("broken")) return;
        bulb.classList.add("broken");

        clearTimeout(repairTimer);
        repairTimer = setTimeout(repairBulb, 30000);

        const rect = bulb.getBoundingClientRect();
        const centerX = rect.left + rect.width / 2;
        const centerY = rect.top + rect.height / 2;
        playSmashSound();
        spawnImpactEffects(centerX, centerY);
        spawnShards(centerX, centerY, colorClass);
      }

      bulb.addEventListener("click", () => {
        hasClicked = true;
        smashBulb();
      });
      bulb.addEventListener("pointerenter", (e) => {
        if (armed && hasClicked && e.pointerType === "mouse") smashBulb();
      });

      container.appendChild(bulb);
    }
  }

  addBulbs();
  setTimeout(addBulbs, 500);

  api.onPageChange(() => {
    addBulbs();
    setTimeout(addBulbs, 150);
  });
});
