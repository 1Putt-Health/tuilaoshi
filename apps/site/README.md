# tuilaoshi.app

The game's website: the home page, `/support` and `/privacy` (the App Store asks for the last two). A static Next.js app with no database, no cookies and no analytics. The game's server is a separate app, in [`apps/web`](../web/README.md).

```bash
npm ci                                  # once, at the repo root
npx turbo run dev --filter=tuilaoshi-site
npx turbo run lint typecheck test build --filter=tuilaoshi-site
```

- **Privacy policy.** `/privacy` is made from `ios/AppStore/privacy-policy.md` at build time. Edit that file, not the page.
- **Support address.** `lib/support.ts`.
- **Chinese text.** The brush-style font holds only the characters in use. After adding Chinese, run `scripts/font.py` (its first lines say how); a test fails until you do.
- **Pictures.** `images/` are the game's own: the app icon's painting, the chapter map's pictures and four screens from chapters 2 and 4.
- **Fonts.** Alegreya and LXGW WenKai Screen, both SIL Open Font License; the licences are in `fonts/`.

## Going live (Vercel and Cloudflare)

1. In Vercel, add a **new** project from this repository with Root Directory `apps/site`. Leave the server's project (1putt/tuilaoshi) as it is. No environment variables are needed. Only master deploys (`vercel.json`).
2. In that project's Domains settings, add `tuilaoshi.app` and `www.tuilaoshi.app`, then add the DNS records Vercel shows to the domain's zone in Cloudflare, with the proxy off (DNS only).
3. In Cloudflare, under Email Routing, forward `support@tuilaoshi.app` to a mailbox someone reads, and send it a test.
