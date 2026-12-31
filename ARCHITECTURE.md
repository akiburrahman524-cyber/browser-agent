# Architecture — AI browser agent (working name NEXUS, name not cleared)

Stage 1 deliverable. This document records what exists, what it is built on, and why. It is written to be
corrected, not admired.

## 1. The claim we are engineering

Not "fastest browser" (Chrome, Edge and Safari win on rendering, battery and correctness, and we cannot
prove otherwise). The claim is narrower and defensible: **the browser that does the work and does not
watch you.** Everything below serves that sentence.

## 2. What exists today, and what does not

| Surface | State | Evidence |
|---|---|---|
| Chrome/Edge extension (automation engine) | **Working, verified** | Ran a Bangla command that read 3 pages of books.toscrape.com and returned 3 correct prices; money gate and stop button exercised (`shots/`) |
| Web preview (phone-width UI + server-side browser) | **Working, verified** | Same command end to end from a 390 px viewport; measured 320–2560 px, both themes (`design/MEASUREMENTS.md`) |
| Electron desktop shell | **Not built** | — |
| Android / iOS native | **Not started** | — |
| Cloud model routing | Written, **not run** (no key, and nothing may cost money) | `lib/llm.js` |
| On-device model (Gemini Nano) | Written, **not run** (not available in the test build) | `lib/llm.js` |

A feature is not "done" because its UI exists. Everything in the Not built / Not run rows stays out of
any claim to him.

## 3. Layers (his three-tier diagram, as the reference model)

Top — user experience: command box, live view, step transcript, approval card, result table with CSV.
Middle — orchestration: intent recognition (informational vs transactional), skill routing, plan-act-observe
loop with a hard step limit, approval gate, audit trail.
Bottom — execution: a real Chromium. In the extension it is the user's own browser tab; in the web preview
it is a server-side Chromium driven over Playwright with the *same* content-script reader/actor injected.

Two parts of his diagram directly shape the design and are adopted:
- **The informational/transactional split** is where the approval gate sits. A transactional step (pay,
  send, submit an obligation, delete) cannot be executed by the engine; it becomes a user decision.
- **Local models** are the way the privacy promise survives without a paid API. The engine's built-in
  skills run with no model at all; a model is an optional layer, never a dependency.

Correction recorded, per main: the multi-agent diagram is the target, not the build. **One agent is
enabled.** The rest are registered and disabled in `AGENTS.md` until each can finish its job.

## 4. Modules (M01–M12) and their real state

| Module | Responsibility | State |
|---|---|---|
| M01 browser core | navigation, tabs, history, downloads | web preview: address bar + driven page. Electron: not built |
| M02 AI core | model gateway, provider fallback | adapter written, unrun |
| M03 voice | speech in / speech out | browser SpeechRecognition wired (bn-BD, en-US); **not verified** (no microphone in test) |
| M04 vision | read images/screenshots | not started (live frame capture exists) |
| M05 agent | planning, execution, cancellation | **working**: plan-act-observe, step limit, abort |
| M06 automation | page reading + acting | **working**: snapshot, click, type, select, scroll, press, extract, find-by-name |
| M07 memory | workspace, knowledge | not started |
| M08 privacy | local-first, no telemetry, wipe | **working** in the extension (no network unless a model is chosen, wipe button) |
| M09 identity | accounts, passkeys | not started; nothing requires an account |
| M10 workspace | infinite canvas | not started |
| M11 integration | third-party systems | not started |
| M12 device | OS/browser device control | not started |

## 5. The agent loop

1. **Observe** — the content script turns the page into a compact structure: interactive elements with
   stable ids, headings, visible text, and signals (cookie banner, next-page control, dialog, captcha).
2. **Decide** — either a deterministic skill (no model) or one model step that returns exactly one action.
3. **Act** — one action, with a risk classification before it runs.
4. **Verify** — wait for the page to settle, re-observe, log the outcome.
5. **Repeat** with a hard limit (14 steps in the model loop; 8 pages in the extraction skill).

Every step is emitted to the UI as it happens, in Bangla, with a stop control that is checked between
steps and aborts the run.

## 6. Approval gate (the part that must never be softened)

Classified before execution, not after:

| Risk | Trigger examples | Behaviour |
|---|---|---|
| money | pay, place order, checkout, buy, subscribe, donate, অর্ডার দিন | pause, ask |
| send | send, post, publish, share, reply, invite, পাঠাও | pause, ask |
| delete | delete, remove, unsubscribe, deactivate | pause, ask |
| submit | any form submit that is not a search box | pause, ask |

The user sees the exact element name being acted on and three choices: allow once, skip, stop. The
decision is recorded in the step transcript. There is no "remember this" that silently widens scope.

## 7. Privacy model

- No analytics, no telemetry, no third-party scripts, no account.
- Built-in skills run entirely on the device (extension) or on our own process (web preview).
- Any egress is explicit: choosing a cloud model prints a warning in the transcript before the first call.
- Page data is not stored. The extension stores only optional model keys, locally, with a wipe button.
- Web preview: the driven browser is a separate session on the server, with no access to the user's own
  logins. That is stated in the UI footer, not buried.

## 8. Security notes

- Prompt injection: page content is data. The model receives a snapshot and may only return one of a fixed
  action set; element ids are re-validated against the live page; risky actions are gated outside the
  model's control, so a page that says "click Pay now" still hits the approval gate.
- Origin validation: the extension only acts on the tab the user selected.
- Secrets: none in code. Keys, if any, live in local storage entered by the user.
- Electron (when built): context isolation on, nodeIntegration off for remote content, preload with an
  allow-listed IPC surface.

## 9. Why these technical choices

- **Extension first, not a Chromium fork.** A fork is a team and months; an extension installs today, is
  free, and runs inside sessions the user is already signed in to.
- **Web preview with a server-side browser.** A browser extension cannot run on a phone; he has no laptop
  today. A server-side Chromium gives him the same experience in his hands now, at the cost of not having
  his own logins. Said plainly in the UI.
- **One engine, three shells.** `lib/agent.js` talks to a *transport*: chrome tab messaging for the
  extension, Playwright for the web preview, and a future Electron IPC transport. `lib/skills.js` and
  `lib/engine.js` are shared unchanged. The React UI and the token file are shared by web preview and the
  future Electron renderer.
- **No paid anything.** No paid API, no store fee, no server fee assumed.

## 10. Repository layout

```
browser-agent/
  manifest.json, background.js, sidepanel.*      # Chrome/Edge extension
  content/agent.js                               # page reader + actor (shared by all shells)
  lib/agent.js                                   # transport-agnostic agent core + approval gate
  lib/skills.js                                  # deterministic skills (no model needed)
  lib/engine.js                                  # command router + plan-act-observe loop
  lib/llm.js                                     # optional model adapters
  web/server.mjs                                 # web preview server (Playwright transport)
  web/ui/app.jsx                                 # React UI (shared with future Electron renderer)
  web/public/tokens.css                          # design system tokens (single source of truth)
  design/MEASUREMENTS.md                         # measured layout + contrast results
  test/site/                                     # local test shop (cookie banner, pagination, form)
  e2e/                                           # automated tests (run against real Chromium)
  notes/INSTALL-BN.md, INSTALL-EN.md             # install notes
```

## 11. Stage plan and where we are

1. Repository and architecture — **this document** (done)
2. Browser shell that runs — web preview **done and verified**; Electron **next**
3. Design system — tokens exist and are measured; component library still inline
4. Core browsing — address bar + driven page exist in the preview; tabs/bookmarks/history/downloads next
5. AI assistant panel — command box and step transcript exist; model routes unrun
6. Voice input — wired, unverified
7. AI research — not started
8. Agent orchestration — one agent working
9. Automation — skills working
10. Security hardening — gate and privacy model in place; formal review pending
11. Android — not started
12. iOS — not started
13. Beta — not started

## 12. Known limits (carried honestly)

- Voice unverified; no microphone in the test environment.
- Cloud and on-device model routes unrun.
- No iframes, captchas or login walls.
- The web preview drives a server browser, not the user's own session.
- Electron not built, so no desktop window has been seen running.
- Name NEXUS is a working name only; trademark and domain clearance is a separate research task.
