(function () {
  const API_BASE = window.HALALMATE_API_BASE || window.API_BASE_URL || "";
  const SEEN_NOTIF_KEY = "halalmate_seen_notif_ids";
  const SEEN_MSG_KEY = "halalmate_seen_msg_ids";

  function getCurrentUser() {
    try {
      const raw = localStorage.getItem("halalmate_user") || sessionStorage.getItem("halalmate_user");
      return raw ? JSON.parse(raw) : null;
    } catch (_) {
      return null;
    }
  }

  function getAuthToken() {
    return (
      localStorage.getItem("halalmate_token") ||
      sessionStorage.getItem("halalmate_token") ||
      localStorage.getItem("token") ||
      ""
    );
  }

  // Kararrawar notification ba tare da bukatar fayil din MP3 na waje ba
  window.playHalalMateNotificationChime = function () {
    try {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (!AudioCtx) return;
      const ctx = new AudioCtx();
      const now = ctx.currentTime;

      const notes = [587.33, 880]; // D5 -> A5 chime
      notes.forEach((freq, idx) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = "sine";
        osc.frequency.setValueAtTime(freq, now + idx * 0.11);

        gain.gain.setValueAtTime(0.0001, now + idx * 0.11);
        gain.gain.exponentialRampToValueAtTime(0.14, now + idx * 0.11 + 0.02);
        gain.gain.exponentialRampToValueAtTime(0.0001, now + idx * 0.11 + 0.28);

        osc.connect(gain);
        gain.connect(ctx.destination);
        osc.start(now + idx * 0.11);
        osc.stop(now + idx * 0.11 + 0.3);
      });
    } catch (_) {}
  };

  function showToastBanner(title, body, targetUrl) {
    let container = document.getElementById("halalmate-toast-container");
    if (!container) {
      container = document.createElement("div");
      container.id = "halalmate-toast-container";
      container.style.cssText =
        "position:fixed;top:16px;right:16px;z-index:99999;display:flex;flex-direction:column;gap:10px;max-width:340px;";
      document.body.appendChild(container);
    }

    const toast = document.createElement("div");
    toast.style.cssText =
      "background:#111827;color:#fff;padding:12px 14px;border-radius:12px;box-shadow:0 10px 25px rgba(0,0,0,0.25);border-left:4px solid #16a34a;cursor:pointer;font-family:system-ui,sans-serif;";
    toast.innerHTML = `<div style="font-weight:700;font-size:13px;margin-bottom:2px;">${escapeHtml(title)}</div><div style="font-size:12px;color:#e5e7eb;">${escapeHtml(body)}</div>`;
    toast.addEventListener("click", () => {
      if (targetUrl) window.location.href = targetUrl;
    });

    container.appendChild(toast);
    setTimeout(() => {
      toast.style.opacity = "0";
      toast.style.transition = "opacity 0.3s ease";
      setTimeout(() => toast.remove(), 320);
    }, 4500);
  }

  function escapeHtml(str) {
    return String(str || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function updateBadges(unreadNotifs, unreadMsgs) {
    document.querySelectorAll("[data-notif-badge], .notif-badge, #notifBadge").forEach((el) => {
      el.textContent = unreadNotifs > 99 ? "99+" : String(unreadNotifs);
      el.style.display = unreadNotifs > 0 ? "inline-flex" : "none";
    });

    document.querySelectorAll("[data-msg-badge], .msg-badge, #msgBadge, #inboxBadge").forEach((el) => {
      el.textContent = unreadMsgs > 99 ? "99+" : String(unreadMsgs);
      el.style.display = unreadMsgs > 0 ? "inline-flex" : "none";
    });
  }

  function getSeenSet(key) {
    try {
      return new Set(JSON.parse(sessionStorage.getItem(key) || "[]"));
    } catch (_) {
      return new Set();
    }
  }

  function saveSeenSet(key, setObj) {
    try {
      sessionStorage.setItem(key, JSON.stringify(Array.from(setObj).slice(-200)));
    } catch (_) {}
  }

  async function pollNotificationsAndMessages() {
    const user = getCurrentUser();
    const token = getAuthToken();
    if (!user || !API_BASE) return;

    const headers = token ? { Authorization: `Bearer ${token}` } : {};

    try {
      const res = await fetch(`${API_BASE}/api/notifications?userId=${encodeURIComponent(user.id || user.email || "")}`, {
        headers
      });
      if (res.ok) {
        const data = await res.json();
        const items = Array.isArray(data) ? data : data.notifications || [];
        const unread = items.filter((n) => !n.is_read && !n.read);
        const unreadMsgs = unread.filter((n) => n.type === "message").length;

        updateBadges(unread.length, unreadMsgs);

        const seenNotifs = getSeenSet(SEEN_NOTIF_KEY);
        let hasNewAlert = false;

        unread.forEach((n) => {
          const id = String(n.id);
          if (!seenNotifs.has(id)) {
            seenNotifs.add(id);
            hasNewAlert = true;
            const dest = n.type === "message" ? "chat.html" : "feed.html";
            showToastBanner(n.title || "Sabon Notification", n.message || "", dest);
          }
        });

        saveSeenSet(SEEN_NOTIF_KEY, seenNotifs);
        if (hasNewAlert) {
          window.playHalalMateNotificationChime();
        }
      }
    } catch (_) {}
  }

  // Bayar da dama a kira sanarwa a local/client ma idan ana bukata
  window.triggerLocalNotification = function ({ title, message, type = "info", targetUrl = "" }) {
    const id = `${Date.now()}_${Math.random().toString(36).slice(2, 7)}`;
    const seenMsgs = getSeenSet(SEEN_MSG_KEY);
    if (type === "message") {
      seenMsgs.add(id);
      saveSeenSet(SEEN_MSG_KEY, seenMsgs);
      const currentBadge = document.querySelector("[data-msg-badge], .msg-badge, #msgBadge, #inboxBadge");
      const nextCount = (parseInt(currentBadge?.textContent || "0", 10) || 0) + 1;
      updateBadges(nextCount, nextCount);
    }
    showToastBanner(title, message, targetUrl);
    window.playHalalMateNotificationChime();
  };

  document.addEventListener("DOMContentLoaded", () => {
    pollNotificationsAndMessages();
    setInterval(pollNotificationsAndMessages, 8000);
  });
})();
