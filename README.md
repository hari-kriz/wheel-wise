# Wheel Wise

A peer-to-peer marketplace that connects prospective vehicle buyers (Explorers) with real
vehicle Owners for a paid, in-person meetup, so an Explorer can experience a vehicle before
deciding to buy.

> v1 (MVP). The platform facilitates the introduction only. It does not handle insurance,
> liability, or any arrangements during or after the meetup. Payments are simulated in v1.

## Tech stack

- **Frontend:** static HTML + CSS + vanilla JavaScript (no framework)
- **Backend:** Supabase (Postgres, Auth, Storage, Row Level Security)
- **Hosting:** Netlify (static site), deploys from GitHub

## Project structure

```
WheelWise/
├─ public/                  # static site (Netlify publish directory)
│  ├─ index.html            # landing page
│  ├─ css/styles.css        # global styles
│  └─ js/
│     ├─ config.js          # public Supabase URL + anon key (safe in browser)
│     ├─ supabaseClient.js  # initialises the Supabase JS client
│     └─ app.js             # landing page logic
├─ supabase/
│  └─ migrations/           # SQL schema migrations (run via Supabase CLI)
├─ .kiro/specs/wheel-wise/  # the feature spec (requirements, design, tasks)
├─ netlify.toml             # Netlify build/deploy config
├─ .env                     # local secrets (git-ignored)
└─ .env.example             # env template (safe to commit)
```

## Local development

Serve the static site locally (any static server works). With the project venv active:

```bash
python -m http.server 5500 --directory public
```

Then open http://localhost:5500

## Supabase setup

```bash
supabase login
supabase init
supabase link --project-ref rldtpiqcbqlqkzwkrbbk
supabase db push        # applies migrations in supabase/migrations
```

The public `anon` (publishable) key and project URL live in `public/js/config.js`.
They are safe to expose; Row Level Security protects the data. The `service_role`
key and database password must never be committed.

## Deployment

Netlify is connected to the GitHub repo and deploys `public/` on every push to the
default branch. See `netlify.toml`.
