(function () {
  if (window.HalalMatePoints) return;

  const API_BASE = (
    window.HALALMATE_API_URL ||
    window.HALALMATE_API_BASE ||
    (location.hostname === "localhost" || location.hostname === "127.0.0.1"
      ? "http://localhost:5000"
      : "https://ayax-halallink-backend.onrender.com")
  ).replace(/\/+$/, "");

  const KEYS = [
    "halalmate_live_points",
    "halalmate_points",
    "halalmate_wallet_points",
    "halalmate_profile_points"
  ];

  function toPts(v) {
    const n = Number(v);
    return Number.isFinite(n) && n >= 0 ? Math.floor(n) : null;
  }

  function getUser() {
    for (const k of ["halalmate_user", "currentUser", "user"]) {
      try {
        const raw = localStorage.getItem(k) || sessionStorage.getItem(k);
        if (!raw) continue;
        const u = JSON.parse(raw);
        if (u && typeof u === "object") return u;
      } catch (_) {}
    }
    return {};
  }

  function getToken() {
    return (
      localStorage.getItem("halalmate_token") ||
      sessionStorage.getItem("halalmate_token") ||
      localStorage.getItem("token") ||
      ""
    );
  }

  function readLocal() {
    for (const k of KEYS) {
      const n = toPts(localStorage.getItem(k));
      if (n !== null) return n;
    }
    const u = getUser();
    for (const f of [u.points_balance, u.pointsBalance, u.points, u.balance]) {
      const n = toPts(f);
      if (n !== null) return n;
    }
    return 100;
  }

  function paint(pts) {
    const clean = Math.max(0, Math.floor(Number(pts) || 0));
    const formatted = clean.toLocaleString();
    const sidebar = document.getElementById("sidebarUserPoints");
    if (sidebar) sidebar.textContent = formatted;
    const modalBal = document.getElementById("feedPaystackBalanceDisplay");
    if (modalBal) modalBal.textContent = `${formatted} Pts`;
    document.querySelectorAll("[data-points-balance], #livePointsBalance, #pointsBalance").forEach((el) => {
      el.textContent = formatted;
    });
  }

  function writeLocal(pts, emit = true) {
    const clean = Math.max(0, Math.floor(Number(pts) || 0));
    KEYS.forEach((k) => { try { localStorage.setItem(k, String(clean)); } catch (_) {} });
    for (const k of ["halalmate_user", "currentUser", "user"]) {
      try {
        const raw = localStorage.getItem(k);
        if (!raw) continue;
        const u = JSON.parse(raw);
        if (u && typeof u === "object") {
          u.points = clean;
          u.points_balance = clean;
          localStorage.setItem(k, JSON.stringify(u));
        }
      } catch (_) {}
    }
    paint(clean);
    if (emit) window.dispatchEvent(new CustomEvent("halalmate:points-updated", { detail: { points: clean } }));
  }

  async function syncFromBackend() {
    const u = getUser();
    const token = getToken();
    const headers = token ? { Authorization: `Bearer ${token}` } : {};
    const q = u.email ? `?email=${encodeURIComponent(u.email)}` : (u.id ? `?userId=${encodeURIComponent(u.id)}` : "");
    for (const url of [`${API_BASE}/api/wallet${q}`, `${API_BASE}/api/profile${q}`]) {
      try {
        const res = await fetch(url, { headers });
        if (!res.ok) continue;
        const data = await res.json().catch(() => null);
        const bal = toPts(data?.points_balance ?? data?.pointsBalance ?? data?.points ?? data?.balance ?? data?.user?.points_balance ?? data?.user?.points);
        if (bal !== null) { writeLocal(bal, true); return bal; }
      } catch (_) {}
    }
    return readLocal();
  }

  async function verifyReference(reference, fallbackPoints = 0) {
    const cleanRef = String(reference || "").trim();
    if (!cleanRef) return null;
    try {
      const res = await fetch(`${API_BASE}/api/paystack/verify/${encodeURIComponent(cleanRef)}`);
      const data = await res.json().catch(() => null);
      if (res.ok && data && data.verified) {
        const serverBal = toPts(data.newBalance ?? data.points_balance ?? data.balance);
        if (serverBal !== null) writeLocal(serverBal, true);
        else {
          const cred = toPts(data.pointsCredited ?? data.points ?? fallbackPoints) || 0;
          if (cred > 0) writeLocal(readLocal() + cred, true);
        }
        return data;
      }
    } catch (_) {}
    if (fallbackPoints > 0) writeLocal(readLocal() + Number(fallbackPoints), true);
    return null;
  }

  async function startBuyPoints({ email, points, amountNgn, currency = "NGN", amount }) {
    const u = getUser();
    const cleanEmail = String(email || u.email || "").trim();
    if (!cleanEmail) throw new Error("Email is required for Paystack.");
    const res = await fetch(`${API_BASE}/api/paystack/initialize`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: cleanEmail,
        userId: u.id || u._id || u.userId || null,
        points: Number(points) || undefined,
        amountNgn: currency === "NGN" ? Number(amountNgn || amount) : undefined,
        amount: Number(amount || amountNgn),
        currency,
        brand: "HalalMate"
      })
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(data.error || "Failed to initialize Paystack.");
    if (data.authorization_url) window.location.href = data.authorization_url;
    return data;
  }

  function openModal() {
    paint(readLocal());
    document.getElementById("feedBuyPointsModal")?.classList.add("open");
  }

  window.HalalMatePoints = { get: readLocal, set: (v) => writeLocal(v, true), paint: () => paint(readLocal()), sync: syncFromBackend, verifyReference, buy: startBuyPoints, openModal };
  if (!window.openFeedBuyPointsModal) window.openFeedBuyPointsModal = openModal;

  document.addEventListener("DOMContentLoaded", async () => {
    paint(readLocal());
    const ref = new URLSearchParams(location.search || "").get("reference") || new URLSearchParams(location.search || "").get("trxref");
    if (ref) await verifyReference(ref);
    else await syncFromBackend();
  });

  window.addEventListener("storage", (e) => {
    if (e.key && (KEYS.includes(e.key) || e.key === "halalmate_user")) paint(readLocal());
  });
})();