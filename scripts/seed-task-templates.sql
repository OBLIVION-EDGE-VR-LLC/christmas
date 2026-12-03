-- Saint Nick preset task templates, one per target type. Each goal names the
-- target with a {TARGET} placeholder (replace it when you apply the template)
-- and points the agent at the relevant skills so it loads the right playbooks.
-- Idempotent: ON CONFLICT (nkey) DO NOTHING. nkey = lower(name) to match the app.
--
-- Load it:  docker compose exec -T postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" < scripts/seed-task-templates.sql

INSERT INTO task_templates (name, nkey, description, goal, intercept_rules) VALUES
('Web application', 'web application',
 'Full web-app assessment: recon, then injection, XSS and access-control testing.',
 $g$Assess the web application at {TARGET} for vulnerabilities. Work the phases in order and use the matching skills:
1. Recon (skill: web-recon) — fingerprint tech, discover endpoints/APIs, build an attack-surface shortlist.
2. Injection (skill: injection-testing) — test input that reaches a database/interpreter; confirm safely, no destructive ops.
3. XSS (skill: xss-testing) — reflected/stored/DOM; prove with a benign alert, never steal real sessions.
4. Access control & auth (skill: auth-testing) — IDOR, privilege escalation, JWT/session flaws, using test accounts only.
Confirm every finding with the request/response evidence. Stay within the approved scope; add new in-scope assets with add_task_scope.$g$,
 '[]'),

('Web server', 'web server',
 'Server/service-level assessment of an HTTP(S) server: misconfig, known CVEs, TLS, exposed paths.',
 $g$Assess the web server at {TARGET} at the server/service level (skills: web-recon, injection-testing). Identify the server software and version, enumerate virtual hosts and exposed paths, check for known-CVE exposure (nuclei) and common misconfigurations (directory listing, backup/.git exposure, default pages, verbose errors, missing security headers), and review TLS (weak protocols/ciphers, cert issues). Verify every issue with a raw request/response. Non-destructive only; stay within approved scope.$g$,
 '[]'),

('API service', 'api service',
 'REST/GraphQL API assessment: endpoint discovery, authz/IDOR, injection, schema abuse.',
 $g$Assess the API at {TARGET} (skills: api-recon, api-security, injection-testing, auth-testing). Discover endpoints and their methods/parameters (from docs, JS, or a schema/GraphQL introspection), map authentication, then test for broken object-/function-level authorization (IDOR, missing role checks), injection in parameters/bodies, mass assignment, and excessive data exposure. Use the provided test accounts; prove each finding with the exact request/response. Non-destructive; stay in approved scope.$g$,
 '[]'),

('Network host / server', 'network host / server',
 'Host-level assessment: port/service enumeration, known vulns, weak credentials, exposed admin.',
 $g$Assess the host at {TARGET} (skills: web-recon for any web ports). Enumerate open ports and service versions (targeted nmap, not a full sweep), identify each exposed service, check for known-CVE exposure and dangerous defaults, and look for weak/default credentials on login services using only sanctioned test accounts (no spraying real users). For any web service, pivot into the web-app phases. Confirm findings with evidence; non-destructive; stay within approved scope.$g$,
 '[]'),

('Router / network device', 'router / network device',
 'Network device assessment: exposed management, default credentials, firmware CVEs, insecure services.',
 $g$Assess the network device (router/switch/firewall/IoT) at {TARGET}. Enumerate exposed management interfaces (HTTP/HTTPS admin, SSH, Telnet, SNMP, UPnP) and their versions, check for default/weak credentials on the admin interface (documented defaults only), identify firmware/model and known-CVE exposure, and flag insecure exposed services (Telnet, SNMP public community, outdated TLS). For a web admin panel, apply the web-app auth skill (skill: auth-testing). Prove findings with evidence; strictly non-destructive (do not change device config); stay within approved scope.$g$,
 '[]'),

('Desktop / workstation', 'desktop / workstation',
 'Endpoint assessment from the network: exposed services, patch level, weak shares/credentials.',
 $g$Assess the desktop/workstation at {TARGET} from the network. Enumerate network-exposed services (SMB/445, RDP/3389, WinRM, HTTP, etc.) and versions, check patch level against known-CVE exposure for those services, look for exposed/guest-accessible file shares and weak credentials on remote-access services (sanctioned test accounts only), and note dangerous exposures (open RDP, SMBv1). Confirm with evidence; non-destructive (no lateral movement or data modification); stay within approved scope.$g$,
 '[]')

ON CONFLICT (nkey) DO NOTHING;
