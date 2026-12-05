(function () {
  function normalizeLang(raw) {
    const val = String(raw || "").toLowerCase().trim();
    if (val.startsWith("en")) return "en";
    if (val.startsWith("ar")) return "ar";
    if (val.startsWith("fr")) return "fr";
    if (val.startsWith("ha")) return "ha";
    return "ha";
  }

  window.getHalalMateUserLang = function () {
    try {
      const direct =
        localStorage.getItem("halalmate_lang") ||
        sessionStorage.getItem("halalmate_lang") ||
        localStorage.getItem("lang") ||
        localStorage.getItem("language");
      if (direct) return normalizeLang(direct);

      const rawUser = localStorage.getItem("halalmate_user") || sessionStorage.getItem("halalmate_user");
      if (rawUser) {
        const parsed = JSON.parse(rawUser);
        if (parsed && (parsed.language || parsed.lang)) {
          return normalizeLang(parsed.language || parsed.lang);
        }
      }
    } catch (_) {}

    const htmlLang = document.documentElement && document.documentElement.getAttribute("lang");
    return normalizeLang(htmlLang || "ha");
  };

  window.setHalalMateUserLang = function (langCode) {
    const normalized = normalizeLang(langCode);
    try {
      localStorage.setItem("halalmate_lang", normalized);
      localStorage.setItem("lang", normalized);
      sessionStorage.setItem("halalmate_lang", normalized);

      const rawUser = localStorage.getItem("halalmate_user");
      if (rawUser) {
        const userObj = JSON.parse(rawUser);
        userObj.lang = normalized;
        userObj.language = normalized;
        localStorage.setItem("halalmate_user", JSON.stringify(userObj));
      }
    } catch (_) {}

    if (document.documentElement) {
      document.documentElement.setAttribute("lang", normalized);
      document.documentElement.setAttribute("dir", normalized === "ar" ? "rtl" : "ltr");
    }
    return normalized;
  };

  // Helper don aikawa da request (login, post, comment, message) tare da X-Lang da lang a body
  window.sendWithHalalMateLang = async function (url, options = {}) {
    const lang = window.getHalalMateUserLang();
    const token =
      localStorage.getItem("halalmate_token") ||
      sessionStorage.getItem("halalmate_token") ||
      localStorage.getItem("token") ||
      "";

    const headers = Object.assign(
      {
        "X-Lang": lang,
        "Accept-Language": lang
      },
      options.headers || {}
    );

    if (token && !headers.Authorization) {
      headers.Authorization = `Bearer ${token}`;
    }

    let body = options.body;
    if (body && typeof body === "object" && !(body instanceof FormData)) {
      headers["Content-Type"] = headers["Content-Type"] || "application/json";
      body = JSON.stringify(Object.assign({ lang }, body));
    } else if (typeof body === "string") {
      try {
        const parsed = JSON.parse(body);
        if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
          if (!parsed.lang) parsed.lang = lang;
          body = JSON.stringify(parsed);
        }
      } catch (_) {}
    }

    return fetch(url, Object.assign({}, options, { headers, body }));
  };
})();
