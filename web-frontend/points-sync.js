(function () {
  const POINTS_KEYS = [
    "halalmate_live_points",
    "halalmate_points",
    "halalmate_wallet_points",
    "halalmate_profile_points"
  ];

  const USER_KEYS = ["halalmate_user", "currentUser", "user"];

  function parseNonNegInt(val) {
    if (val === null || val === undefined || val === "") return null;
    const num = Number(val);
    if (!Number.isFinite(num) || num < 0) return null;
    return Math.floor(num);
  }

  function getRealPointsBalance(fallback = 100) {
    for (const uk of USER_KEYS) {
      try {
        const raw = localStorage.getItem(uk);
        if (!raw) continue;
        const obj = JSON.parse(raw);
        if (obj && typeof obj === "object") {
          for (const field of ["points", "points_balance", "pointsBalance", "balance"]) {
            const p = parseNonNegInt(obj[field]);
            if (p !== null) return p;
          }
        }
      } catch (_) {}
    }

    for (const k of POINTS_KEYS) {
      const p = parseNonNegInt(localStorage.getItem(k));
      if (p !== null) return p;
    }

    return Math.max(0, Math.floor(Number(fallback) || 0));
  }

  function setRealPointsBalance(nextPoints, options = {}) {
    const clean = Math.max(0, Math.floor(Number(nextPoints) || 0));

    POINTS_KEYS.forEach((k) => {
      try {
        localStorage.setItem(k, String(clean));
      } catch (_) {}
    });

    USER_KEYS.forEach((uk) => {
      try {
        const raw = localStorage.getItem(uk);
        if (!raw) return;
        const obj = JSON.parse(raw);
        if (obj && typeof obj === "object") {
          obj.points = clean;
          obj.points_balance = clean;
          localStorage.setItem(uk, JSON.stringify(obj));
        }
      } catch (_) {}
    });

    refreshAllPointsUI(clean);

    if (!options.silent) {
      window.dispatchEvent(
        new CustomEvent("halalmate:points-updated", { detail: { points: clean } })
      );
    }

    return clean;
  }

  function refreshAllPointsUI(explicitPts) {
    const pts = typeof explicitPts === "number" ? explicitPts : getRealPointsBalance();
    const formatted = pts.toLocaleString();

    const exactIds = [
      "sidebarUserPoints",
      "userPointsDisplay",
      "liveBuyPointsBalanceDisplay",
      "feedPaystackBalanceDisplay"
    ];
    exactIds.forEach((id) => {
      const el = document.getElementById(id);
      if (el) {
        el.textContent = id.endsWith("BalanceDisplay") ? `${formatted} Pts` : formatted;
      }
    });

    const walletBalanceEl = document.getElementById("balanceDisplay");
    if (walletBalanceEl) {
      walletBalanceEl.textContent = `${formatted} Pts`;
    }

    document
      .querySelectorAll("[data-points-balance], #livePointsBalance, #pointsBalance, #profilePointsBalance")
      .forEach((el) => {
        el.textContent = formatted;
      });
  }

  window.HalalMatePoints = {
    get: getRealPointsBalance,
    set: setRealPointsBalance,
    refresh: refreshAllPointsUI
  };

  document.addEventListener("DOMContentLoaded", () => {
    const real = getRealPointsBalance();
    setRealPointsBalance(real, { silent: true });
  });

  window.addEventListener("halalmate:points-updated", (e) => {
    const val = e && e.detail && typeof e.detail.points === "number"
      ? e.detail.points
      : getRealPointsBalance();
    refreshAllPointsUI(val);
  });

  window.addEventListener("storage", (e) => {
    if (!e || !e.key) return;
    if (
      POINTS_KEYS.includes(e.key) ||
      USER_KEYS.includes(e.key) ||
      e.key.toLowerCase().includes("point")
    ) {
      refreshAllPointsUI(getRealPointsBalance());
    }
  });
})();
