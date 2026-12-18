(function () {
  const POINTS_KEYS = [
    "halalmate_live_points",
    "halalmate_points",
    "halalmate_wallet_points",
    "halalmate_profile_points"
  ];

  const USER_KEYS = ["halalmate_user", "currentUser", "user"];
  let isDispatchingUpdate = false;

  function parseNonNegInt(val) {
    if (val === null || val === undefined || val === "") return null;
    const num = Number(val);
    if (!Number.isFinite(num) || num < 0) return null;
    return Math.floor(num);
  }

  function getApiBase() {
    const raw =
      window.HALALMATE_API_URL ||
      window.HALALMATE_API_BASE ||
      (window.location.hostname === "localhost" || window.location.hostname === "127.0.0.1"
        ? "http://localhost:5000"
        : "https://ayax-halallink-backend.onrender.com");
    return String(raw).replace(/\/+$/, "");
  }

  function getAuthToken() {
    const keys = [
      "halalmate_token",
      "authToken",
      "token",
      "halalmate_auth_token"
    ];
    for (const k of keys) {
      try {
        const val = localStorage.getItem(k);
        if (val && String(val).trim()) return String(val).trim();
      } catch (_) {}
    }
    return "";
  }

  function getCurrentUserMeta() {
    let email = "";
    let userId = "";
    try {
      email = String(localStorage.getItem("halalmate_email") || "").trim();
    } catch (_) {}

    for (const uk of USER_KEYS) {
      try {
        const raw = localStorage.getItem(uk);
        if (!raw) continue;
        const obj = JSON.parse(raw);
        if (obj && typeof obj === "object") {
          if (!email && obj.email) email = String(obj.email).trim();
          if (!userId && (obj.id || obj._id || obj.userId)) {
            userId = String(obj.id || obj._id || obj.userId).trim();
          }
        }
      } catch (_) {}
    }
    return { email, userId };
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
      try {
        const p = parseNonNegInt(localStorage.getItem(k));
        if (p !== null) return p;
      } catch (_) {}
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

    if (!options.silent && !isDispatchingUpdate) {
      isDispatchingUpdate = true;
      try {
        window.dispatchEvent(
          new CustomEvent("halalmate:points-updated", { detail: { points: clean } })
        );
      } finally {
        isDispatchingUpdate = false;
      }
    }

    return clean;
  }

  function addPoints(delta, options = {}) {
    const amt = Math.max(0, Math.floor(Number(delta) || 0));
    return setRealPointsBalance(getRealPointsBalance() + amt, options);
  }

  function deductPoints(delta, options = {}) {
    const amt = Math.max(0, Math.floor(Number(delta) || 0));
    const current = getRealPointsBalance();
    if (current < amt) return { ok: false, balance: current };
    const next = setRealPointsBalance(current - amt, options);
    return { ok: true, balance: next };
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

  async function syncFromBackend() {
    const { email, userId } = getCurrentUserMeta();
    const token = getAuthToken();
    if (!email && !userId && !token) {
      return getRealPointsBalance();
    }

    const params = new URLSearchParams();
    if (email) params.set("email", email);
    if (userId) params.set("userId", userId);

    const headers = { "Content-Type": "application/json" };
    if (token) headers.Authorization = `Bearer ${token}`;

    const endpoints = [
      `${getApiBase()}/api/points/balance?${params.toString()}`,
      `${getApiBase()}/api/wallet/balance?${params.toString()}`
    ];

    for (const url of endpoints) {
      try {
        const res = await fetch(url, { headers });
        if (!res.ok) continue;
        const data = await res.json();
        const remotePts = parseNonNegInt(
          data?.points ?? data?.points_balance ?? data?.balance ?? data?.data?.points
        );
        if (remotePts !== null) {
          setRealPointsBalance(remotePts, { silent: false });
          return remotePts;
        }
      } catch (_) {}
    }

    return getRealPointsBalance();
  }

  async function verifyReference(reference, fallbackPoints = 0) {
    const cleanRef = String(reference || "").trim();
    if (!cleanRef) return getRealPointsBalance();

    try {
      const res = await fetch(`${getApiBase()}/api/paystack/verify/${encodeURIComponent(cleanRef)}`);
      if (res.ok) {
        const data = await res.json();
        const serverPts = parseNonNegInt(
          data?.points ?? data?.points_balance ?? data?.balance ?? data?.data?.points
        );
        if (serverPts !== null) {
          return setRealPointsBalance(serverPts, { silent: false });
        }
        const credited = parseNonNegInt(data?.creditedPoints ?? data?.credited_points);
        if (credited !== null && credited > 0) {
          return addPoints(credited, { silent: false });
        }
      }
    } catch (_) {}

    if (fallbackPoints > 0) {
      return addPoints(fallbackPoints, { silent: false });
    }
    return getRealPointsBalance();
  }

  async function buyPoints(payload = {}) {
    const { email, userId } = getCurrentUserMeta();
    const finalEmail = String(payload.email || email || "").trim();
    if (!finalEmail || !finalEmail.includes("@")) {
      throw new Error("Valid email address is required.");
    }

    const res = await fetch(`${getApiBase()}/api/paystack/initialize`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: finalEmail,
        userId: payload.userId || userId || undefined,
        points: payload.points,
        amountNgn: payload.amountNgn,
        amount: payload.amount,
        currency: payload.currency || "NGN",
        brand: "HalalMate"
      })
    });

    const data = await res.json();
    if (!res.ok || !data.authorization_url) {
      throw new Error(data.error || "Unable to initialize payment session.");
    }

    window.location.href = data.authorization_url;
    return data;
  }

  const existing = window.HalalMatePoints || {};
  window.HalalMatePoints = Object.assign({}, existing, {
    get: existing.get || getRealPointsBalance,
    set: existing.set || setRealPointsBalance,
    add: existing.add || addPoints,
    deduct: existing.deduct || deductPoints,
    refresh: refreshAllPointsUI,
    sync: existing.sync || syncFromBackend,
    verifyReference: existing.verifyReference || verifyReference,
    buy: existing.buy || buyPoints
  });

  document.addEventListener("DOMContentLoaded", () => {
    const real = window.HalalMatePoints.get();
    refreshAllPointsUI(real);
    syncFromBackend().catch(() => {});
  });

  window.addEventListener("halalmate:points-updated", (e) => {
    if (isDispatchingUpdate) return;
    const val = e && e.detail && typeof e.detail.points === "number"
      ? e.detail.points
      : window.HalalMatePoints.get();
    refreshAllPointsUI(val);
  });

  window.addEventListener("storage", (e) => {
    if (!e || !e.key) return;
    if (
      POINTS_KEYS.includes(e.key) ||
      USER_KEYS.includes(e.key) ||
      e.key.toLowerCase().includes("point")
    ) {
      refreshAllPointsUI(window.HalalMatePoints.get());
    }
  });
})();