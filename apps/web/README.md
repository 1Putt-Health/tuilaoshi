# TuiLaoShi website and server

One Next.js app with two parts, deployed as one Vercel project at www.tuilaoshi.app:

- **The website:** the home page, `/support` and `/privacy` (the App Store asks for the last two). Static pages, no cookies, no analytics. The home page has three.js scenes behind it.
- **The game's server:** route handlers under `app/api`. It signs people in, syncs progress between their devices, serves the course content the phone downloads, and forwards the game's Claude calls so the API key stays on the server.

## Website

- **Privacy policy.** `content/privacy-policy.md` is a copy of `ios/AppStore/privacy-policy.md`; a test keeps the two the same.
- **Support address.** `lib/support.ts`. Cloudflare's Email Routing forwards it.
- **Chinese text.** The brush-style font holds only the characters in use. After adding Chinese, run `scripts/font.py` (its first lines say how); a test fails until you do.
- **Pictures.** `images/` are the game's own: the app icon's painting, the chapter map's pictures and screens from the chapters.
- **3D scenes.** `app/scene/`. One canvas is fixed behind the home page and `engine.ts` draws each `data-scene` section's scene where that section is: the Monkey King (`hero.ts`), the word you write (`Pad.tsx`) and the walk through the chapters. The paintings are cut into a place, its figures and a small map of how near each part is (`images/scene/`, listed in `lib/layers.ts`); a new chapter needs all three. The place and the figures also have a `-large` copy at twice the size for large screens; those were enlarged from the 1500-pixel paintings with Real-ESRGAN (`realesr-general-x4v3`), and the smaller ones made from them. With less motion asked for, no WebGL, no scripts, or 3D turned off by the button, the page is the plain one, and nothing in `images/scene/` is downloaded.
- **Stroke order.** `lib/strokes.ts` comes from hanzi-writer-data, under the Arphic Public License in `fonts/`.
- **Fonts.** Alegreya and LXGW WenKai Screen, both SIL Open Font License; the licences are in `fonts/`.

## Routes

| Route | Request | Response |
|---|---|---|
| `POST /api/auth/apple` | `{identityToken, device}` | `{token, user, device, expiresAt, claude}` |
| `POST /api/pair` (Bearer) | none | `{code, expiresAt}`: 6 digits, 10 minutes, one use |
| `POST /api/pair/claim` | `{code, device}` | `{token, user, device, expiresAt, claude}` |
| `PUT /api/sync/:device` (Bearer) | `{files: {path: contents}}` | `{device, updated, files}` |
| `GET /api/sync/:device` (Bearer) | none | `{device, updated, files}`, the caller's own export only |
| `GET /api/sync` (Bearer) | none | `{devices: [{device, updated, files}], mine}`: the other devices' exports, and when the caller's own was last written (or null) |
| `POST /api/claude` (Bearer) | `{system?, messages, max_tokens}` | `text/event-stream` |
| `GET /api/content/manifest` (Bearer, allow-listed) | none | `{files: [{path, sha256, size, contentType, updated}]}` |
| `GET /api/content/:path` (Bearer, allow-listed) | none | the file's bytes, `X-Content-SHA256` |
| `PUT /api/content/:path` (Bearer, allow-listed) | raw bytes, `X-Content-SHA256` | `{path, sha256, size, contentType, updated}` |
| `DELETE /api/content/:path` (Bearer, allow-listed) | none | `{path, deleted}` |
| `DELETE /api/account` (Bearer) | none | 204, no body |

Errors are `{error}` with the status code. Tokens last a year.

**Who may use what.** Any Apple account may sign in, sync and pair a Mac. Claude is for invited accounts: those `ALLOW_LIST` names by Apple id (`sub`) or by verified email. `/api/claude` checks the list on every request (`lib/invite.ts`), so taking someone off it revokes Claude at once; anyone else gets 403 `Claude features are for invited accounts`. A paired device's token names only the user, so sign-in records the verified email in `accounts`, but only when the list names it. `claude` in the sign-in and claim replies says whether the account was invited at that moment, for the app to show.

**Limits per account.** Sync requests (every `GET` and `PUT`) are capped at `SYNC_PER_HOUR` (120), exports at `SYNC_MAX_DEVICES` devices (10; a new device beyond that gets 409), and pairing codes at `PAIR_PER_HOUR` (10). Claims are capped at 20 an hour per address, and Claude at `CLAUDE_DAILY_CAP` calls a day.

**Deleting an account.** `DELETE /api/account` removes the user's exports from every device, their pairing codes, their recorded email and their counters. Each token carries the user's token version (`ver`, 0 until the first deletion); deletion moves the version on in `token_versions`, so every token issued before is refused with 401, while signing in again starts a fresh, empty account. The version row is kept so the old tokens stay refused. Progress on the devices themselves is untouched.

**Sync payload.** `files` is one device's export folder as written by `Store.Export` (internal/wiki/backup.go): `schedules.yaml`, `updated.yaml`, `reviews.csv` and each doc under its own name (`journey.yaml`, `saves/<id>.yaml`, ...). Paths are relative, `.yaml` or the root `reviews.csv`, with no `..` or hidden parts. To sync, a device writes each other device's `files` to `<root>/<device>/<path>` and runs `Store.Sync(root, name)`, which merges them and exports its own folder to `<root>/<name>`. It then uploads that folder with `PUT /api/sync/<name>`, remembering the `updated` in the reply. When `mine` isn't the one it remembers, another install wrote the export under its name (a reinstalled phone, or a second one), so it merges that in first, read with `GET /api/sync/<name>`.

**Course content.** The files of `wiki/private/courses` (written by `cmd/ingest`), by their path there with the course's folder first, e.g. `integrated-chinese/vocabulary/<page>.md`. The course is the learner's own copyrighted library, so every content route needs a session token **and** an account on `ALLOW_LIST` (by Apple id, or by the verified email it last signed in with, kept in `accounts`), checked on every request: no or a bad token is 401, any other account 403. Text (`.md`, `.srt`, `.txt`, ...) is kept in Postgres (`content_files.body`); binary (audio, pictures) goes to Vercel Blob under `content/<sha256>.<ext>` and is streamed back through the route, never linked to. Until a Blob store is linked (it sets `BLOB_READ_WRITE_TOKEN`), binary uploads and reads answer 503 "blob store not linked". The Mac publishes with `go run ./cmd/ingest -publish` (only files whose hash changed); the phone downloads with the manifest. `/api/sync` still refuses anything under `private/`: sync carries progress only.

**Claude stream.** Each Anthropic stream event is passed through as `event: <type>` / `data: <json>`. A failure partway through ends the stream with an `error` event. The `X-Claude-Calls-Left` header counts what's left today. When the cap is reached the route answers 429 with `Retry-After`.

## Workspace

This folder is an npm workspace run by Turborepo from the repo root; `npm ci` there installs it. `apps/site` is the website's old home, and goes away next. To add or change a package, use npm 11 (`npx npm@11 install ... -w tuilaoshi-web`): npm 10 installs from the lockfile but crashes when it has to work one out for vitest 5.

## Run

```bash
npm ci            # at the repo root
cp .env.example .env.local   # fill in values; leave DATABASE_URL empty for an in-memory store
npm run dev
```

## Test

```bash
npm test          # vitest: routes against the in-memory store, Apple keys and the Anthropic SDK mocked
npm run lint
npm run build
```

To run the store tests against Postgres as well, give them a throwaway database that `npm run migrate` has prepared: `TEST_DATABASE_URL=postgres://... npm test`.

## Deploy (Vercel + Neon)

1. The Vercel project is 1putt/tuilaoshi.app, with Root Directory `apps/web` and a Neon Postgres database, which sets `DATABASE_URL`; use the pooled URL. Its domains are www.tuilaoshi.app and tuilaoshi.app, which redirects there. The app has tuilaoshi.vercel.app built in up to build 835, so the project needs that address too.
2. Set the variables in `.env.example` in the project's environment settings. `SESSION_SECRET` should be 32+ random characters, for example from `openssl rand -base64 48`.
3. Migrations run on every Vercel build (`vercel-build`), so the database is ready when the server is; they are safe to repeat. To run them by hand: `DATABASE_URL=... npm run migrate`.
4. A push to master deploys it. Other branches get no preview deployment (`vercel.json`), since the variables are set for Production only.
5. After each merge the Live workflow runs `scripts/check-live.sh` against the server and the website. Run it by hand to see whether the server, its `SESSION_SECRET` and its database all work.

If a merge to master starts no deployment here (GitHub shows no Vercel status for it), check that the project is still connected to the repository (it had stopped deploying on 2026-12-29). The connection is under Settings > Git. Connecting deploys nothing by itself: merge something, or create a deployment of `master` on the Deployments page.

Vercel caps request bodies at 4.5 MB, so `SYNC_MAX_BYTES` defaults to 4,000,000.
