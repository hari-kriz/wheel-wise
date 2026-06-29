// Landing page logic: footer year, Supabase connection check, and
// session-aware navigation.
(function () {
  "use strict";

  // Footer year.
  var yearEl = document.getElementById("year");
  if (yearEl) yearEl.textContent = String(new Date().getFullYear());

  // Connection status indicator.
  var statusEl = document.getElementById("connection-status");

  function setStatus(message, state) {
    if (!statusEl) return;
    statusEl.textContent = message;
    statusEl.classList.remove("ok", "err");
    if (state) statusEl.classList.add(state);
  }

  if (!window.supabaseClient) {
    setStatus("Supabase client not initialised. Check config.js.", "err");
    return;
  }

  // Reflect auth state in the nav.
  async function renderNav() {
    var nav = document.getElementById("site-nav");
    if (!nav) return;

    var user = null;
    try {
      user = await window.WheelWiseAuth.getUser();
    } catch (e) {
      /* not logged in */
    }

    var loginLink = document.getElementById("nav-login");
    var signupLink = document.getElementById("nav-signup");

    if (user && loginLink && signupLink) {
      loginLink.textContent = "My account";
      loginLink.setAttribute("href", "account.html");
      signupLink.textContent = "Log out";
      signupLink.setAttribute("href", "#");
      signupLink.addEventListener("click", async function (e) {
        e.preventDefault();
        await window.WheelWiseAuth.signOut();
        window.location.reload();
      });
    }
  }

  window.supabaseClient.auth
    .getSession()
    .then(function () {
      setStatus("Connected.", "ok");
      return renderNav();
    })
    .catch(function (err) {
      console.error("Wheel Wise: Supabase connection failed", err);
      setStatus("Could not reach Supabase.", "err");
    });
})();
