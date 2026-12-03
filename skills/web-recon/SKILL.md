---
name: web-recon
description: Use at the start of any web application assessment to map the target before testing. A methodical recon playbook — liveness and tech fingerprint, then content/endpoint discovery, then an attack-surface shortlist — using tools in the Kali worker (nmap, httpx/whatweb, ffuf/gobuster, katana, nuclei). Read it before you start probing for specific vulnerabilities.
---
# Web application recon

Goal: turn a bare target (URL/host/IP) into a concrete, prioritized attack surface **before** you
test any single vulnerability. Record every live asset and endpoint you confirm as a fact; do not
invent endpoints you have not observed.

## 0. Stay in scope
Only touch hosts/IPs that are in the task scope and approved. A single target like
`http://10.0.0.5:3000` means that origin only — do not pivot to other hosts, cloud metadata
(169.254.169.254), or the internet at large. If recon reveals a new in-scope asset, add it with
`add_task_scope` and let the approval gate decide.

## 1. Liveness + surface (fast, low-noise)
```bash
# what ports/services are actually up (keep it targeted, not a full sweep)
nmap -Pn -sT -p 80,443,3000,8080,8443 --open <host>
# follow redirects, grab status/title/tech for each live web port
whatweb -a 3 http://<host>:<port>
curl -sSI http://<host>:<port>/            # headers: server, set-cookie, csp, hsts
```
Note the tech stack (framework, server, language), cookies (session name, flags), and any security
headers that are **missing** — those shape which bugs are plausible.

## 2. Content + endpoint discovery
```bash
# crawl the app for real links/forms/JS endpoints
katana -u http://<host>:<port> -jc -d 3 -silent -o katana.txt
# directory/file brute with a sane wordlist (seclists ships in the Kali worker)
ffuf -u http://<host>:<port>/FUZZ -w /usr/share/seclists/Discovery/Web-Content/raft-small-words.txt \
  -mc 200,204,301,302,307,401,403 -fs 0 -of csv -o ffuf.csv
```
Pull API routes out of the JavaScript (look in `katana.txt` for `/api/`, `.json`, GraphQL,
`/rest/`). For a SPA, the interesting surface is almost always the backend API, not the HTML.

## 3. Low-hanging fruit scan
```bash
# templated checks for known CVEs/misconfig — triage only, verify by hand before reporting
nuclei -u http://<host>:<port> -severity medium,high,critical -silent
```
Treat nuclei hits as **leads**, never as confirmed findings — reproduce each with a raw
request/response before you record it.

## 4. Produce an attack-surface shortlist
Write back, as facts, the concrete things worth testing next, each tied to a URL you actually saw:
- auth endpoints (login, register, password reset, token refresh)
- anything taking an `id`/object reference (IDOR candidates)
- search / filter / query params (injection candidates)
- file upload / import / export
- admin or debug routes that answered 200/401/403

Then hand off to the focused skills: `injection-testing`, `xss-testing`, `auth-testing`,
`api-security`. Do **not** start blasting payloads before this shortlist exists — untargeted
fuzzing burns budget and noise for little signal.
