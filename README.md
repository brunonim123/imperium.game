# IMPERIUM.GAME

**Rule. Build. Strategise. Empower.**

IMPERIUM.GAME is an independent multiplayer strategy simulation about governing fictional nations in shared, persistent worlds.

## Current status

The frontend is migrating from Supabase to Firebase. The Firebase foundation includes email/password authentication, persistent profiles, world creation, invitation-code joining, nation claiming, shared world reads, realtime listeners and policy-proposal records.

This is an early development foundation, not a completed or production-ready game. Policy proposals are recorded but do not yet change national statistics.

## Architecture

- Client: Vite, HTML, CSS and JavaScript.
- Accounts: Firebase Authentication.
- Persistent data: Cloud Firestore.
- Live updates: Firestore realtime listeners.
- Access control: Firestore Security Rules in `firestore.rules`.
- Hosting: GitHub Pages through GitHub Actions.
- Firebase project: `imperiumgame-c45a6`.

The Firebase Web configuration in `src/firebase.js` is public client configuration. Never place service-account credentials or private server keys in this repository.

## Firebase setup

1. Register the Firebase Web App named `IMPERIUM.GAME`.
2. In Authentication → Settings → Authorized domains, add `brunonim123.github.io`.
3. Ensure Email/Password sign-in is enabled.
4. Open Firestore Database → Rules.
5. Review and publish the rules in `firestore.rules`.
6. Keep the project on Spark unless you explicitly decide otherwise.

Do not use Firebase App Hosting. GitHub Pages remains the website host.

## Current game foundation

- Email/password registration and sign-in.
- Password reset.
- Persistent user profiles.
- Create a world with an eight-character invitation code.
- Join a lobby using an invitation code.
- Four fictional nations per new world.
- Claim an available nation.
- World creator can start the world.
- Persistent world, nation, membership and event documents.
- Realtime listeners for world, nation, event and action changes.
- Policy proposals recorded in the shared world.

## Important security and Spark-plan limitations

Firestore rules prevent ordinary clients from directly editing national statistics or another player's nation. Nation claims are checked against the current unclaimed state. Policy proposals are stored as immutable records.

A browser-only application cannot securely calculate and apply competitive game outcomes. Fully authoritative economic processing, scheduled turns, automated events and robust anti-cheat require trusted server-side processing. Firebase Cloud Functions generally require the Blaze plan. Do not assume client-side code or Firestore rules can replace that server.

The current implementation therefore records policy proposals without applying their economic effects. This is deliberate until a trusted processing architecture is available.

## GitHub Pages

The GitHub Actions workflow builds the Vite app and deploys `dist` to GitHub Pages. No Supabase repository secret is required.

## Future milestones

- Trusted policy-action processing.
- Turn scheduler and world calendar.
- Economic model and public finance.
- Diplomacy, treaties, alliances and trade.
- Elections and government institutions.
- World events and historical records.
- Moderation, reporting, automated tests, backup and monitoring.

Features listed as future milestones are not currently implemented.

---

An independent BRUNO AERO software project.
