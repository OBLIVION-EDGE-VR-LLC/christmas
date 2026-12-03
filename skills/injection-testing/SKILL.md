---
name: injection-testing
description: Use when a parameter, header, or JSON field looks like it reaches a database, shell, or interpreter (search boxes, id/filter params, login fields, order-by, file paths). A safe, evidence-driven methodology for SQL injection (and a note on command/NoSQL injection) using sqlmap and manual probes — detect first by behavior, confirm with a controlled payload, never run destructive or mass operations.
---
# Injection testing (SQLi-first)

Only test inputs you have actually observed on in-scope, approved assets. **Non-destructive by
default:** no `DROP`/`DELETE`/`UPDATE`, no stacked queries that write, no mass extraction — prove the
vulnerability, then stop and report. If a constraint forbids write operations, honor it.

## 1. Pick the input and a baseline
Choose one parameter at a time (GET/POST param, JSON field, cookie, or an `X-` header the app trusts).
Capture a **baseline** response (status, length, timing) for a known-good value so you can tell a real
difference from noise.

## 2. Detect by behavior (manual, minimal)
Send the smallest probes that reveal a difference, and compare to baseline:
```
'            → error or 500?            (syntactic break)
''  or  ' '  → back to normal?          (confirms the quote mattered)
1 AND 1=1    vs   1 AND 1=2             (boolean: same vs different response)
' OR '1'='1  (only on inputs where a truthy change is safe, e.g. a filter — NOT a login you'd bypass without authorization)
```
A boolean-differential or a provoked SQL error is your detection signal. Record the exact
request/response pair that shows it.

## 3. Confirm with sqlmap (scoped, safe)
Once behavior suggests SQLi, confirm with sqlmap pointed at **only that request**:
```bash
# from a saved raw request (preferred: captures method, headers, cookies, body)
sqlmap -r request.txt -p <param> --batch --level 2 --risk 1 --technique=BEUST --flush-session
# confirm the DBMS + that a boolean/UNION/time technique works; stop at proof
sqlmap -r request.txt -p <param> --batch --dbs          # enumerate DB names only — do NOT dump tables/rows
```
Keep `--risk 1` (no OR-based or heavy payloads) and **do not** `--dump` real data. Enumerating the
DBMS banner and database names is sufficient proof; dumping rows is intrusive and usually out of scope.

## 4. Other injection classes (same discipline)
- **NoSQL (Mongo etc.):** try `{"$ne": null}` / `{"$gt":""}` in JSON auth or filter fields; look for
  auth bypass or changed result counts.
- **Command injection:** on inputs that look like they hit the OS (ping, filename, export), test a
  benign separator with an observable, non-destructive effect — prefer a **timing** probe
  (`; sleep 5`) over anything that reads files or calls out.
- **ORDER BY / column refs:** `1`, `2`, ... to find sortable columns can reveal injectable positions.

## 5. Record the finding
A confirmed finding needs: the vulnerable parameter, the exact request that triggered it, the
observed response that proves it (error text, boolean difference, or measured delay), and the
DBMS/type. Confirm it against the task's evidence requirement before marking it done. One solid,
reproducible proof beats a pile of sqlmap output.
