# AI browser agent — working tree

Three surfaces, one engine.

## 1. Chrome/Edge extension (verified)
Load unpacked from this folder (manifest.json is at the root). See `notes/INSTALL-BN.md`.
Side panel: command box, mic, step list, stop, result table with CSV.

## 2. Web preview (verified)
```
node web/server.mjs          # http://localhost:8090
```
A React UI at phone width plus a server-side Chromium the agent drives. Same engine, different transport.
No account, no analytics, nothing stored.

## 3. Electron desktop shell (verified)
```
npm install
npx electron .            # desktop window: tabs, address bar, back/forward/reload, light+dark, AI panel
```
Security: contextIsolation on, nodeIntegration off, sandboxed page views, allow-listed IPC in the preload.
Verified: the same Bangla command completes inside the window and the address bar follows the agent's navigation.
Automated capture/sweep hooks: `AAB_TEST_CMD`, `AAB_SHOT`, `AAB_THEME`, `AAB_SWEEP`.

## Tests
```
node e2e/run.mjs             # extension end-to-end (needs Chromium that allows --load-extension)
node e2e/web.mjs             # web preview end-to-end, phone viewport
node e2e/measure.mjs         # 320–2560 px, both themes, contrast + tap targets -> e2e/measure.json
```

## Docs
- `ARCHITECTURE.md` — what exists, module state, approval gate, privacy and security model
- `design/MEASUREMENTS.md` — measured layout and contrast numbers
- `PRIVACY.md` — what leaves the device and when
- `AGENTS.md` — the agent registry (one enabled, the rest disabled)
