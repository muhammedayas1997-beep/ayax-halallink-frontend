const API_BASE_URL =
  window.HALALMATE_API_URL ||
  (window.location.hostname === "localhost" || window.location.hostname === "127.0.0.1"
    ? "http://localhost:5000"
    : "https://ayax-halallink-backend.onrender.com");

window.resolveAuthApiBaseUrl = function resolveAuthApiBaseUrl() {
  const globalUrl =
    window.HALALMATE_API_URL ||
    window.API_BASE_URL ||
    localStorage.getItem("halalmate_api_url") ||
    API_BASE_URL ||
    "";
  return String(globalUrl).trim().replace(/\/+$/, "");
};

let halalmateSocket = null;
let resetCodeSentMode = false;

function setLiveStatus(state, message) {
  const dot = document.getElementById("statusDot");
  const text = document.getElementById("statusText");
  if (!dot || !text) return;
  dot.className = `status-dot ${state}`;
  text.textContent = message;
}

function showAlert(type, message) {
  const box = document.getElementById("alertBox");
  if (!box) return;
  box.className = `alert show alert-${type}`;
  box.textContent = message;
}

function clearAlert() {
  const box = document.getElementById("alertBox");
  if (!box) return;
  box.className = "alert";
  box.textContent = "";
}

function switchTab(tabName) {
  clearAlert();
  const isLogin = tabName === "login";

  const tabLogin = document.getElementById("tabLogin");
  const tabRegister = document.getElementById("tabRegister");
  const loginForm = document.getElementById("loginForm");
  const registerForm = document.getElementById("registerForm");

  if (tabLogin && tabRegister) {
    tabLogin.classList.toggle("active", isLogin);
    tabLogin.setAttribute("aria-selected", String(isLogin));
    tabRegister.classList.toggle("active", !isLogin);
    tabRegister.setAttribute("aria-selected", String(!isLogin));
  }

  if (loginForm && registerForm) {
    loginForm.classList.toggle("active", isLogin);
    registerForm.classList.toggle("active", !isLogin);
  }
}

function togglePasswordVisibility(inputId, btn) {
  const input = document.getElementById(inputId);
  if (!input) return;
  const isHidden = input.type === "password";
  input.type = isHidden ? "text" : "password";
  if (btn) btn.textContent = isHidden ? "Hide" : "Show";
}

function openTermsModal() {
  const modal = document.getElementById("termsModal");
  if (modal) modal.classList.add("open");
}

function closeTermsModal() {
  const modal = document.getElementById("termsModal");
  if (modal) modal.classList.remove("open");
}

function closeModalOnBackdrop(event) {
  if (event.target && event.target.id === "termsModal") {
    closeTermsModal();
  }
}

function acceptTermsAndClose() {
  const checkbox = document.getElementById("agreeTerms");
  if (checkbox) checkbox.checked = true;
  closeTermsModal();
}

function setForgotModalStepUi(isResetStep) {
  resetCodeSentMode = Boolean(isResetStep);
  const title = document.getElementById("forgotModalTitle");
  const subtitle = document.getElementById("forgotModalSubtitle");
  const resetFields = document.getElementById("resetStepFields");
  const resendBtn = document.getElementById("resendResetCodeBtn");
  const submitBtn = document.getElementById("submitForgotPasswordBtn");

  if (title) title.textContent = resetCodeSentMode ? "Reset Password" : "Forgot Password";
  if (subtitle) {
    subtitle.textContent = resetCodeSentMode
      ? "Enter the reset code from your email and choose a new password"
      : "We will send password reset instructions to your email";
  }
  if (resetFields) resetFields.style.display = resetCodeSentMode ? "block" : "none";
  if (resendBtn) resendBtn.style.display = resetCodeSentMode ? "inline-block" : "none";
  if (submitBtn) submitBtn.textContent = resetCodeSentMode ? "Save New Password" : "Send Reset Link";
}

function setForgotFeedback(msg, isSuccess) {
  const feedback = document.getElementById("forgotPasswordFeedback");
  if (!feedback) return;
  feedback.textContent = msg;
  feedback.className = "forgot-feedback show " + (isSuccess ? "success" : "error");
}

function openForgotPasswordModal() {
  clearAlert();
  const modal = document.getElementById("forgotPasswordModal");
  const forgotInput = document.getElementById("forgotEmailInput");
  const loginEmailInput = document.getElementById("loginEmail");
  const feedback = document.getElementById("forgotPasswordFeedback");
  const codeInput = document.getElementById("resetCodeInput");
  const newPassInput = document.getElementById("newResetPasswordInput");

  setForgotModalStepUi(false);
  if (codeInput) codeInput.value = "";
  if (newPassInput) newPassInput.value = "";
  if (feedback) {
    feedback.textContent = "";
    feedback.className = "forgot-feedback";
  }
  if (forgotInput && loginEmailInput && loginEmailInput.value.trim()) {
    forgotInput.value = loginEmailInput.value.trim();
  }
  if (modal) {
    modal.classList.add("active", "open");
    modal.style.display = "flex";
  }
  setTimeout(() => forgotInput?.focus(), 60);
}

function closeForgotPasswordModal() {
  const modal = document.getElementById("forgotPasswordModal");
  if (modal) {
    modal.classList.remove("active", "open");
    modal.style.display = "none";
  }
}

function closeForgotPasswordOnBackdrop(event) {
  if (event && event.target && event.target.id === "forgotPasswordModal") {
    closeForgotPasswordModal();
  }
}

function resendResetCodeStep() {
  setForgotModalStepUi(false);
  const feedback = document.getElementById("forgotPasswordFeedback");
  if (feedback) {
    feedback.textContent = "";
    feedback.className = "forgot-feedback";
  }
  submitForgotPasswordRequest();
}

async function fetchWithTimeout(url, options = {}, timeoutMs = 20000) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const response = await fetch(url, {
      ...options,
      signal: controller.signal,
      headers: {
        "Content-Type": "application/json",
        ...(options.headers || {}),
      },
    });
    return response;
  } finally {
    clearTimeout(timer);
  }
}

async function postToFirstAvailableEndpoint(paths, payload) {
  const baseUrl = window.resolveAuthApiBaseUrl();
  let lastErrorText = "";
  const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

  for (const path of paths) {
    for (let attempt = 0; attempt < 2; attempt++) {
      try {
        const res = await fetchWithTimeout(`${baseUrl}${path}`, {
          method: "POST",
          body: JSON.stringify(payload),
        });

        const contentType = res.headers.get("content-type") || "";
        const data = contentType.includes("application/json")
          ? await res.json().catch(() => ({}))
          : { message: await res.text().catch(() => "") };

        if (res.status === 404 && paths.length > 1) {
          lastErrorText = data.message || `Route ${path} not found`;
          break;
        }

        if ((res.status === 502 || res.status === 503 || res.status === 504) && attempt === 0) {
          await sleep(2500);
          continue;
        }

        if (!res.ok) {
          const errMsg =
            data.message ||
            data.error ||
            `Request failed (${res.status}). Please check your details and try again.`;
          return { ok: false, status: res.status, message: errMsg, data };
        }

        return { ok: true, status: res.status, data };
      } catch (err) {
        if (attempt === 0) {
          await sleep(2500);
          continue;
        }

        if (err && err.name === "AbortError") {
          return {
            ok: false,
            status: 408,
            message:
              "Server is waking up on Render (cold start). Please wait 15-20 seconds and try again.",
          };
        }

        return {
          ok: false,
          status: 0,
          message:
            "Unable to reach HalalMate server right now. Please check your connection or try again in a moment.",
        };
      }
    }
  }

  return {
    ok: false,
    status: 404,
    message: lastErrorText || "Authentication endpoint not found on backend.",
  };
}

async function confirmResetPasswordRequest() {
  const email = (document.getElementById("forgotEmailInput")?.value || "").trim().toLowerCase();
  const code = (document.getElementById("resetCodeInput")?.value || "").trim();
  const newPassword = document.getElementById("newResetPasswordInput")?.value || "";
  const btn = document.getElementById("submitForgotPasswordBtn");

  if (!email || !email.includes("@") || !email.includes(".")) {
    setForgotFeedback("Please enter a valid email address.", false);
    return;
  }
  if (!code) {
    setForgotFeedback("Please enter the reset code sent to your email.", false);
    return;
  }
  if (newPassword.length < 6) {
    setForgotFeedback("New password must be at least 6 characters.", false);
    return;
  }

  if (btn) {
    btn.disabled = true;
    btn.textContent = "Saving...";
  }

  const result = await postToFirstAvailableEndpoint(
    ["/api/auth/reset-password", "/api/reset-password"],
    { email, code, token: code, newPassword }
  );

  if (btn) {
    btn.disabled = false;
    btn.textContent = "Save New Password";
  }

  if (!result.ok) {
    setForgotFeedback(result.message || "Invalid or expired reset code.", false);
    return;
  }

  setForgotFeedback(
    result.data?.message || "Password reset successfully! You can now sign in.",
    true
  );

  const loginEmail = document.getElementById("loginEmail");
  const loginPass = document.getElementById("loginPassword");
  if (loginEmail) loginEmail.value = email;
  if (loginPass) loginPass.value = newPassword;
}

async function submitForgotPasswordRequest() {
  if (resetCodeSentMode) {
    return confirmResetPasswordRequest();
  }

  const input = document.getElementById("forgotEmailInput");
  const btn = document.getElementById("submitForgotPasswordBtn");
  const email = (input?.value || "").trim().toLowerCase();

  if (!email || !email.includes("@") || !email.includes(".")) {
    setForgotFeedback("Please enter a valid email address.", false);
    return;
  }

  if (btn) {
    btn.disabled = true;
    btn.textContent = "Sending...";
  }

  const result = await postToFirstAvailableEndpoint(
    ["/api/auth/forgot-password", "/api/forgot-password"],
    { email }
  );

  if (btn) {
    btn.disabled = false;
    btn.textContent = resetCodeSentMode ? "Save New Password" : "Send Reset Link";
  }

  if (!result.ok) {
    setForgotFeedback(result.message || "Unable to process reset request.", false);
    return;
  }

  setForgotModalStepUi(true);
  setForgotFeedback(
    result.data?.message ||
      `Reset code sent to ${email}. Enter the code and your new password below.`,
    true
  );
  setTimeout(() => document.getElementById("resetCodeInput")?.focus(), 60);
}

function getRedirectTarget(userObj = {}) {
  const role = String(userObj.role || userObj.userRole || "").toLowerCase();
  const isAdmin = role === "admin" || role === "super_admin" || userObj.isAdmin === true;

  if (isAdmin) {
    return "dashboard.html";
  }

  return "feed.html";
}

function saveSessionAndRedirect(authData, fallbackUser = {}) {
  const token = authData.token || authData.accessToken || authData.jwt || "";
  const rawUser = authData.user || authData.data?.user || authData.data || {};

  const userObj = {
    id: rawUser.id || rawUser._id || fallbackUser.id || "",
    name: rawUser.name || rawUser.fullName || fallbackUser.name || "",
    email: rawUser.email || fallbackUser.email || "",
    gender: rawUser.gender || fallbackUser.gender || "",
    role: rawUser.role || authData.role || "user",
    isAdmin: Boolean(rawUser.isAdmin || authData.isAdmin || false),
    points: rawUser.points ?? authData.points ?? 100,
  };

  if (token) localStorage.setItem("halalmate_token", token);
  localStorage.setItem("halalmate_user", JSON.stringify(userObj));

  if (halalmateSocket && userObj.id) {
    halalmateSocket.emit("user_online", { userId: userObj.id, email: userObj.email });
  }

  const targetPage = getRedirectTarget(userObj);

  setTimeout(() => {
    window.location.href = targetPage;
  }, 900);
}

function setButtonLoading(btn, isLoading, loadingText, defaultText) {
  if (!btn) return;
  btn.disabled = isLoading;
  btn.textContent = isLoading ? loadingText : defaultText;
}

async function handleRegisterSubmit(event) {
  event.preventDefault();
  clearAlert();

  const name = (document.getElementById("regName")?.value || "").trim();
  const email = (document.getElementById("regEmail")?.value || "").trim().toLowerCase();
  const gender = (document.getElementById("regGender")?.value || "").trim();
  const password = document.getElementById("regPassword")?.value || "";
  const agreed = Boolean(document.getElementById("agreeTerms")?.checked);

  if (!name) {
    showAlert("error", "Please enter your full name.");
    return;
  }
  if (!email || !email.includes("@")) {
    showAlert("error", "Please enter a valid email address.");
    return;
  }
  if (!gender) {
    showAlert("error", "Please select your gender (Brother or Sister).");
    return;
  }
  if (password.length < 6) {
    showAlert("error", "Password must be at least 6 characters long.");
    return;
  }
  if (!agreed) {
    showAlert("error", "Please accept the Terms & Conditions before creating an account.");
    return;
  }

  const btn = document.getElementById("registerBtn");
  const defaultBtnText = "Create Account (+100 Bonus Points)";
  setButtonLoading(btn, true, "Creating Live Account...", defaultBtnText);

  const payload = {
    name,
    fullName: name,
    email,
    gender,
    password,
    role: "user",
    acceptedTerms: true,
  };

  const result = await postToFirstAvailableEndpoint(
    ["/api/auth/register", "/api/register", "/api/users/register"],
    payload
  );

  setButtonLoading(btn, false, "Creating Live Account...", defaultBtnText);

  if (!result.ok) {
    showAlert("error", result.message);
    return;
  }

  showAlert(
    "success",
    "Account created successfully! +100 Bonus Points added. Redirecting to your feed..."
  );
  saveSessionAndRedirect(result.data, { name, email, gender, role: "user" });
}

async function handleLoginSubmit(event) {
  event.preventDefault();
  clearAlert();

  const email = (document.getElementById("loginEmail")?.value || "").trim().toLowerCase();
  const password = document.getElementById("loginPassword")?.value || "";

  if (!email || !password) {
    showAlert("error", "Please enter both email address and password.");
    return;
  }

  const btn = document.getElementById("loginBtn");
  const defaultBtnText = "Sign In";
  setButtonLoading(btn, true, "Signing In...", defaultBtnText);

  const result = await postToFirstAvailableEndpoint(
    ["/api/auth/login", "/api/login"],
    { email, password }
  );

  setButtonLoading(btn, false, "Signing In...", defaultBtnText);

  if (!result.ok) {
    showAlert("error", result.message);
    return;
  }

  showAlert("success", "Signed in successfully! Entering HalalMate...");
  saveSessionAndRedirect(result.data, { email });
}

function triggerDeviceEmailLogin() {
  clearAlert();
  const savedUser = JSON.parse(localStorage.getItem("halalmate_user") || "null");
  const loginEmailInput = document.getElementById("loginEmail");

  if (savedUser?.email) {
    switchTab("login");
    if (loginEmailInput) {
      loginEmailInput.value = savedUser.email;
      loginEmailInput.focus();
    }
    const sub = document.getElementById("detectedEmailSub");
    if (sub) sub.textContent = `Detected: ${savedUser.email} — Enter password to continue`;
    showAlert("info", `Found saved email (${savedUser.email}). Enter your password to sign in.`);
    return;
  }

  switchTab("register");
  const regEmailInput = document.getElementById("regEmail");
  if (regEmailInput) regEmailInput.focus();
  showAlert("info", "Enter your email in Create Account or Sign In to continue.");
}

async function checkBackendHealthAndConnectSocket() {
  const baseUrl = window.resolveAuthApiBaseUrl();
  try {
    const res = await fetchWithTimeout(`${baseUrl}/`, { method: "GET" }, 12000);
    if (res.ok) {
      setLiveStatus("online", "Live • Connected to HalalMate Server");
    } else {
      setLiveStatus("waking", "Server Responding • Ready for Requests");
    }
  } catch (err) {
    setLiveStatus("waking", "Connecting securely to HalalMate...");
  }

  if (typeof window.io === "function") {
    try {
      halalmateSocket = window.io(baseUrl, {
        transports: ["websocket", "polling"],
        reconnection: true,
      });

      halalmateSocket.on("connect", () => {
        setLiveStatus("online", "Real-Time Live • Socket & API Connected");
      });

      halalmateSocket.on("disconnect", () => {
        setLiveStatus("waking", "Reconnecting Live Socket...");
      });
    } catch (e) {
      // Ignore socket init errors if endpoint uses HTTP only
    }
  }
}

document.addEventListener("DOMContentLoaded", () => {
  const loginForm = document.getElementById("loginForm");
  const registerForm = document.getElementById("registerForm");

  if (loginForm) loginForm.addEventListener("submit", handleLoginSubmit);
  if (registerForm) registerForm.addEventListener("submit", handleRegisterSubmit);

  const savedUser = JSON.parse(localStorage.getItem("halalmate_user") || "null");
  if (savedUser?.email) {
    const sub = document.getElementById("detectedEmailSub");
    if (sub) sub.textContent = `Saved on device: ${savedUser.email}`;
  }

  checkBackendHealthAndConnectSocket();
});