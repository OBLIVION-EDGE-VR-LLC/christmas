---
name: auth-testing
description: Use when the app has login, sessions, tokens (JWT/cookies), roles, or object references (IDOR). A methodology for broken authentication and broken access control — weak session handling, JWT flaws, privilege escalation, and insecure direct object references — tested with provided/registered test accounts, non-destructively.
---
# Authentication & access-control testing

The most impactful web bugs are usually **authorization**, not exotic payloads. Use the task's
**test accounts** (or register your own low-priv account if the task allows) — do not brute-force
real users, do not lock accounts, do not change other users' data. Prove access you shouldn't have,
then stop.

## 1. Understand the auth model
Log in with a test account and capture: how the session is carried (cookie? `Authorization:
Bearer`?), the cookie flags (`HttpOnly`, `Secure`, `SameSite`), token lifetime, and whether a
user id/role is encoded anywhere client-visible. Decode any JWT (`echo <token> | cut -d. -f2 |
base64 -d`) and read the header (`alg`) and claims (`sub`, `role`, `exp`).

## 2. Session / token weaknesses
- **JWT `alg`:** is `alg:none` accepted? Is it HS256 with a guessable secret? Confirm by forging a
  token the server accepts (prove acceptance — do not use it to damage anything).
- **Session fixation / no rotation:** does the session id change on login? Does logout actually
  invalidate it server-side (replay the old token after logout)?
- **Token in URL / logs, predictable tokens, missing expiry.**

## 3. Broken access control (the big one)
With two accounts (low-priv A, and B or admin), look for:
- **IDOR:** take a request that references an object (`/api/orders/1042`, `?userId=7`,
  `/profile/1`) as account A, then swap the identifier to B's object. If A sees/edits B's data,
  that's a finding — capture both the request and the response proving cross-account access.
- **Vertical escalation:** call admin-only endpoints (found in recon) with account A's session. A
  200 where you expect 401/403 is privilege escalation.
- **Forced browsing / missing function-level checks:** the UI hides a button but the endpoint still
  works for A.
- **Mass assignment:** add `"role":"admin"` / `"isAdmin":true` to a profile-update body and see if
  it sticks.

## 4. Login logic (careful, non-destructive)
- Default/weak credentials **only** if the task scope invites it (labs, documented defaults) — never
  a spray against real users.
- Username enumeration via differing error messages or response timing.
- Password reset flaws (token predictability, host-header poisoning of reset links) — observe, don't
  hijack real accounts.

## 5. Record the finding
Needs: the account(s) used, the exact request that demonstrates unauthorized access or a forged
token, and the response proving it (B's data returned to A, admin action succeeding as a low-priv
user, a forged JWT accepted). Meet the task's evidence requirement. Access-control findings are
proven by **showing the boundary cross**, not by theory.
