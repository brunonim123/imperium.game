# IMPERIUM.GAME

**Rule. Build. Strategise. Empower.**

IMPERIUM.GAME is an independent multiplayer strategy simulation about governing fictional nations in a shared, persistent world.

## Current development status

**Multiplayer foundation in development.** The repository now contains a Supabase-backed browser client, an initial PostgreSQL migration, account flows, world creation/joining, nation claiming, policy-action RPCs and realtime subscriptions. It is not yet a completed or production-ready game.

## Architecture

- **Client:** Vite, HTML, CSS and JavaScript.
- **Accounts:** Supabase Auth.
- **Persistent data:** Supabase PostgreSQL.
- **Authoritative game actions:** PostgreSQL RPC functions with server-side validation and row locking.
- **Live world updates:** Supabase Realtime.
- **Hosting:** GitHub Pages through GitHub Actions.

## Setup from scratch

### 1. Supabase database

Open your Supabase project and go to **SQL Editor → New query**. Copy and run the complete migration:

`supabase/migrations/202612280001_initial_multiplayer_foundation.sql`

It creates:
- Player profiles linked to Supabase Auth
- Shared worlds and invitation codes
- World membership and player roles
- Fictional nations and ownership
- Policy action history and world news
- Row-level security policies
- Validated functions for creating worlds, joining worlds, claiming nations, starting worlds and submitting policy actions
- Realtime publication entries for shared world data

The migration is intended for a fresh Supabase project. Review it before running it if you have existing tables or policies in this project.

### 2. GitHub Actions secrets

In the GitHub repository, open **Settings → Secrets and variables → Actions**. Keep the existing secret named `AAAAAAAAAAAAAAA`. Edit its value and paste one JSON object containing your Supabase Project URL and publishable/anon key:

```json
{
  "url": "https://YOUR-PROJECT-REF.supabase.co",
  "anonKey": "YOUR-SUPABASE-PUBLISHABLE-OR-LEGACY-ANON-KEY"
}
```

Replace both example values with the real values from your Supabase project. Do not include a service-role or secret key.

Never add a Supabase secret/service-role key to the browser or repository.

### 3. Deploy

A push to `main` installs dependencies, builds the Vite client and deploys the `dist` folder to GitHub Pages. The repository Pages source should be set to **GitHub Actions**.

### 4. Local development

Install Node.js 22 or later, then run:

```bash
npm install
cp .env.example .env.local
npm run dev
```

Fill in the two public Supabase values in `.env.local`. For Windows PowerShell, copy the file with `Copy-Item .env.example .env.local`.

## Current game systems

- Email/password registration and sign-in
- Create a persistent world with an invitation code
- Join an existing world by code
- Four fictional nations per new world
- Claim an ungoverned nation
- Start a world as its creator
- Six abstract policy choices with server-validated costs and effects
- Persistent nation statistics and action history
- World event/news feed
- Realtime subscriptions for nation, world and event changes

## Not implemented yet

- A complete turn scheduler or world calendar
- Diplomacy, trade agreements and alliances between players
- Elections, parties, laws and detailed government institutions
- Full economic model, population, resources and infrastructure chains
- AI-generated events and moderation controls
- Admin dashboard, reporting and player moderation
- Automated integration tests, load tests, backups and production monitoring

These are future milestones, not features to assume are already working.

## Design principles

- Entirely fictional countries, events and statistics.
- Transparent, understandable strategy mechanics.
- Server-authoritative actions; clients cannot directly write game-state tables.
- Least-privilege database access and row-level security.
- Clearly distinguish implemented features from future plans.

---

An independent BRUNO AERO software project.
