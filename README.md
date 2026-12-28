# IMPERIUM.GAME

**Rule. Build. Strategise. Empower.**

IMPERIUM.GAME is an independent multiplayer strategy simulation about governing fictional nations in shared, persistent worlds.

## Current status

The frontend is migrating from Supabase to Firebase. The Firebase foundation includes email/password authentication, persistent profiles, world creation, invitation-code joining, nation claiming, shared world reads, realtime listeners and policy-proposal records.

This is an early playable foundation, not a completed or production-ready game. Players can submit one policy each turn; the world creator resolves the turn and applies its simulation effects.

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
- One policy proposal per player per turn.
- Host-resolved turns with treasury costs, recurring national income and policy effects.
- National indicators for confidence, economy, infrastructure, research, diplomacy, stability, education, technology, resources and civic security.
- Tax-rate decisions and resource/civic/electoral policy options.

## Important security and Spark-plan limitations

Firestore rules prevent ordinary clients from directly editing national statistics or another player's nation. Nation claims are checked against the current unclaimed state. Policy proposals are stored as per-player, per-turn records and resolved by the world creator. The current simulation applies policy effects to national indicators, updates treasury income and advances the world turn. A turn can also advance when nobody submits a policy, allowing the treasury income cycle to continue.

The current free-plan implementation uses the world creator as the turn host. The host's browser processes submitted policies, applies deterministic rules and writes the next turn. Firestore rules restrict which documents and fields can change, but this is not equivalent to a trusted server: a malicious world creator could manipulate outcomes. Fully authoritative processing, reliable scheduled turns while every player is offline, automated AI events and robust anti-cheat require a trusted server-side service. Firebase Cloud Functions generally require the Blaze plan. Do not upgrade billing unless you explicitly choose to.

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


## Expanded leadership simulation

The national dashboard includes additional indicators for health, employment, environment, housing, happiness and governance. The policy agenda includes healthcare, housing, jobs and skills, clean energy, environmental protection, welfare, culture, institutional integrity, tourism and migration/integration alongside the original policy areas.

**Firebase deployment note:** GitHub Pages deploys the frontend only. After changing `firestore.rules`, copy the complete file into Firebase Console → Firestore Database → Rules and publish it separately. The new policy actions and national indicators will be denied until those rules are published.
