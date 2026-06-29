// Shared authentication + profile helpers built on the Supabase client.
// Exposes window.WheelWiseAuth. Requires supabaseClient.js to have loaded first.
(function () {
  "use strict";

  function client() {
    if (!window.supabaseClient) {
      throw new Error("Supabase client not initialised.");
    }
    return window.supabaseClient;
  }

  // ---- Validation helpers (mirror Requirements 1 & 2) ----
  var EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  var INDIAN_PHONE_RE = /^[6-9][0-9]{9}$/;

  function validateEmail(email) {
    if (!email || email.length > 254 || !EMAIL_RE.test(email)) {
      return "Please enter a valid email address.";
    }
    return null;
  }

  function validatePassword(password) {
    if (!password || password.length < 8 || password.length > 128) {
      return "Password must be between 8 and 128 characters.";
    }
    return null;
  }

  function validateDisplayName(name) {
    if (!name || name.trim().length < 2 || name.trim().length > 50) {
      return "Display name must be between 2 and 50 characters.";
    }
    return null;
  }

  function validatePhone(phone) {
    if (!INDIAN_PHONE_RE.test(phone || "")) {
      return "Enter a valid 10-digit Indian mobile number (starting 6-9).";
    }
    return null;
  }

  // ---- Auth actions ----
  async function signUp(email, password, displayName) {
    var err = validateEmail(email) || validatePassword(password) || validateDisplayName(displayName);
    if (err) return { error: err };

    var res = await client().auth.signUp({
      email: email,
      password: password,
      options: { data: { display_name: displayName.trim() } },
    });
    if (res.error) return { error: res.error.message };
    return { data: res.data };
  }

  async function signIn(email, password) {
    if (!email || !password) return { error: "Email and password are required." };
    var res = await client().auth.signInWithPassword({ email: email, password: password });
    if (res.error) return { error: "The email or password is incorrect." };
    return { data: res.data };
  }

  async function signOut() {
    await client().auth.signOut();
  }

  async function getUser() {
    var res = await client().auth.getUser();
    return res.data ? res.data.user : null;
  }

  // Redirect to login if not authenticated. Returns the user when present.
  async function requireAuth(redirectTo) {
    var user = await getUser();
    if (!user) {
      window.location.href = redirectTo || "login.html";
      return null;
    }
    return user;
  }

  // ---- Profile ----
  async function getProfile(userId) {
    var res = await client().from("profiles").select("*").eq("id", userId).single();
    if (res.error) return { error: res.error.message };
    return { data: res.data };
  }

  async function updateProfile(userId, fields) {
    var res = await client().from("profiles").update(fields).eq("id", userId).select().single();
    if (res.error) return { error: res.error.message };
    return { data: res.data };
  }

  window.WheelWiseAuth = {
    validateEmail: validateEmail,
    validatePassword: validatePassword,
    validateDisplayName: validateDisplayName,
    validatePhone: validatePhone,
    signUp: signUp,
    signIn: signIn,
    signOut: signOut,
    getUser: getUser,
    requireAuth: requireAuth,
    getProfile: getProfile,
    updateProfile: updateProfile,
  };
})();
