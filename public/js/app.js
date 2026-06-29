// Landing page logic. Confirms the Supabase client is reachable and wires up
// placeholder navigation. Real auth/listing pages come in later build steps.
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

  function checkConnection() {
    if (!window.supabaseClient) {
      setStatus("Supabase client not initialised. Check config.js.", "err");
      return;
    }

    // A lightweight call that succeeds as soon as auth is reachable.
    window.supabaseClient.auth
      .getSession()
      .then(function () {
        setStatus("Connected to Supabase.", "ok");
      })
      .catch(function (err) {
        console.error("Wheel Wise: Supabase connection failed", err);
        setStatus("Could not reach Supabase.", "err");
      });
  }

  checkConnection();

  // Placeholder handlers until the auth and listing pages exist.
  var pending = [
    ["nav-login", "Log in"],
    ["nav-signup", "Sign up"],
    ["cta-explore", "Find a vehicle"],
    ["cta-list", "List your vehicle"],
  ];

  pending.forEach(function (pair) {
    var el = document.getElementById(pair[0]);
    if (!el) return;
    el.addEventListener("click", function (e) {
      e.preventDefault();
      console.log("Wheel Wise: '" + pair[1] + "' is not built yet.");
    });
  });
})();
