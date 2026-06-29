// Initialises a single shared Supabase client for the whole app.
//
// Loads the Supabase JS library from the CDN (see index.html) and the public
// config from config.js, then exposes `window.supabaseClient`.
(function initSupabase() {
  const cfg = window.WHEELWISE_CONFIG;

  if (!cfg || !cfg.SUPABASE_URL || !cfg.SUPABASE_ANON_KEY) {
    console.error("Wheel Wise: missing Supabase config. Check public/js/config.js");
    return;
  }

  if (!window.supabase || typeof window.supabase.createClient !== "function") {
    console.error("Wheel Wise: Supabase JS library not loaded. Check the CDN script tag.");
    return;
  }

  window.supabaseClient = window.supabase.createClient(
    cfg.SUPABASE_URL,
    cfg.SUPABASE_ANON_KEY,
    {
      auth: {
        persistSession: true,
        autoRefreshToken: true,
        detectSessionInUrl: true,
      },
    }
  );
})();
