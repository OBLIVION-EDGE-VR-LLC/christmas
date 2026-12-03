---
name: xss-testing
description: Use when user input is reflected into a page, stored and shown to others, or written into the DOM by client-side JS (search results, profile fields, comments, error messages, URL fragments). A methodology for reflected, stored, and DOM XSS — find the sink, use a uniquely identifiable probe, confirm execution context, then prove with a benign payload (never a real credential stealer).
---
# XSS testing

Test only in-scope, approved assets. **Prove, do not weaponize:** confirm script execution with a
harmless, self-evident payload (e.g. `alert(document.domain)` or a `console.log` of a unique token).
Never exfiltrate real cookies/sessions, never target other users' live sessions, never plant a
persistent payload you can't remove.

## 1. Find reflection/sink points
From recon, list every place input comes back out: query params echoed in HTML, stored fields
(names, comments, reviews), headers reflected in error pages, and JS that reads
`location`/`document.referrer`/`postMessage` and writes to `innerHTML`/`document.write`/`eval`.

## 2. Mark the input with a unique canary
Send a harmless, searchable token first so you can see **where and how** it lands:
```
canary:  sntk9173x
```
Request the page and grep the response for `sntk9173x`. Note the **context** it appears in — that
decides the payload:
- in HTML text  → `<svg onload=...>` / `<img src=x onerror=...>`
- in an attribute → break out: `" onmouseover=... x="`
- inside `<script>` → `';alert(1)//`
- in a URL/href → `javascript:` scheme
- in JSON later DOM-inserted → DOM XSS (see §4)

## 3. Reflected / stored confirmation
Replace the canary with the context-appropriate benign payload and confirm execution:
```
"><img src=x onerror=alert(document.domain)>
```
For **stored** XSS, submit it in the persisted field, then load the page **as the victim would**
(the listing/profile where it renders) and confirm it fires there. Capture the request that stored
it and the response/render that executes it.

Automated help (Kali worker): `dalfox url "http://<host>/page?q=FUZZ"` or
`dalfox file urls.txt` — triage its hits, then reproduce each by hand before recording.

## 4. DOM XSS
Source → sink entirely in the browser (no server reflection). Read the JS for sinks
(`innerHTML`, `outerHTML`, `document.write`, `eval`, `setAttribute('on*')`,
`location = ...`) fed by sources (`location.hash`, `location.search`, `name`, `postMessage`).
Confirm by crafting a URL whose fragment/param reaches the sink, e.g.
`http://<host>/#<img src=x onerror=alert(1)>`, and observing execution. A browser tool (playwright)
is the reliable way to confirm DOM execution.

## 5. Record the finding
Needs: the sink/location, the exact request (or URL) carrying the payload, the response or DOM state
proving execution, the context/type (reflected/stored/DOM), and whether it needs victim interaction.
Satisfy the task's evidence requirement. One clean `alert(document.domain)` in the right context is
the proof — do not escalate to real session theft.
