---
name: security-audit
description: Use for security audits. Covers vulnerability scanning, dependency analysis, secrets detection, and OWASP Top 10.
allowed-tools: Read, Grep, Glob, Bash, WebSearch, WebFetch
---

# Security Audit

## Purpose
Systematic security review to identify vulnerabilities, misconfigurations, and security debt before they become incidents.

## When to Use
Activate this skill when the user:
- Asks for "security audit" or "security review"
- Wants to check a project for vulnerabilities
- Is deploying a service to production
- Is handling user data or PII
- Wants to implement authentication/authorization
- Asks "is this project secure?"
- Is reviewing a PR with security implications

## Audit Scope Levels

### Level 1: Quick Scan (pre-merge / CI)
Runs in minutes. Catches obvious issues.

### Level 2: Standard Audit (pre-deploy / sprint review)
Thorough review. Most audits should be this level.

### Level 3: Deep Audit (annual / compliance)
Full penetration testing mindset. For high-value or sensitive systems.

## Level 1: Quick Scan

Run these checks for any change going to production:

```bash
# Hardcoded secrets
rg -n "(?:password|secret|api[_-]?key|token|credential)\s*[=:]\s*['\"](?!\*)" \
  --include="*.{ts,js,py,rb,go,java,rs,env,yml,yaml,json}" \
  --glob '!node_modules' --glob '!vendor' --glob '!*.test.*' --glob '!*lock*' \
  2>/dev/null | rg -iv "example|placeholder|your-" || echo "No secrets found"

# COMMIT_EDITMSG in results = previous commit message contains a leaked value
```

```bash
# Unsafe HTML rendering
rg -n "innerHTML\|dangerouslySetInnerHTML\|v-html\|rawHtml" \
  --include="*.{tsx,jsx,vue,js}" --glob '!node_modules' --glob '!*.test.*'
```

```bash
# SQL injection risk
rg -n "execute\s*\(\s*['\"]\s*SELECT\|query\s*\(\s*['\"]\s*SELECT\|exec\s*\(\s*['\"]" \
  --include="*.{ts,js,py,rb,go,java,rs,php}" --glob '!node_modules'
```

```bash
# Command injection risk
rg -n "exec\s*\([$`]\|execSync\|spawn\s*\([$`]\|shell:\s*true\|child_process\.exec" \
  --include="*.{ts,js,py,rb}" --glob '!node_modules'
```

```bash
# Path traversal risk
rg -n "readFileSync\|readFile\|writeFileSync\|writeFile\|existsSync\|unlinkSync\|readdirSync" \
  -A 1 --include="*.{ts,js,py,rb,go}" --glob '!node_modules' --glob '!*.test.*' \
  | rg -B 1 "user\|req\.\|params\|body\|query\|input\|filename" || echo "No obvious path traversal"
```

## Level 2: Standard Audit

### Phase 1: Dependency Audit

```bash
# Check for known vulnerabilities
# Node/TS
npm audit --json 2>/dev/null || yarn audit --json 2>/dev/null

# Python
pip-audit --requirement requirements.txt 2>/dev/null

# Check for outdated critical deps
npm outdated --long 2>/dev/null | head -30 || true
```

Manually review:
- High/Critical vulnerabilities from audit output
- Dependencies that are unmaintained (no commits in 2+ years)
- Permissive dependency ranges (^x.y.z vs x.y.z — lockfile discipline)
- Native modules (node-gyp, C extensions — supply chain risk)

### Phase 2: Authentication & Authorization

Check every protected operation for:

- [ ] Authentication verified on every request (not just at route registration)
- [ ] Authorization checked per-resource (not just "logged in" — "CAN this user access THIS resource?")
- [ ] Session management secure (httpOnly, secure, sameSite cookies; token expiry)
- [ ] No hardcoded API keys, service accounts, or shared secrets
- [ ] Password policies enforced (minimum length, hashing algorithm — bcrypt/argon2/scrypt, not SHA/MD5)
- [ ] Rate limiting on auth endpoints (login, registration, password reset)
- [ ] Account lockout after failed attempts
- [ ] JWT: verify signature algorithm, expiry, audience, issuer; no `none` algorithm

### Phase 3: Input Validation

- [ ] Every user-supplied input validated (type, length, format, range, allowed values)
- [ ] SQL/query parameters use parameterized queries or ORM (no string concatenation)
- [ ] File uploads: type validation (MIME magic bytes, not just extension), size limits, path sanitization
- [ ] Redirects not based on user input (open redirect vulnerability)
- [ ] CORS configured restrictively (specific origins, not `*`)
- [ ] Request size limits (body parser, file upload limits)

### Phase 4: Data Protection

- [ ] PII encrypted at rest
- [ ] Data in transit: HTTPS enforced (HSTS headers, TLS 1.2+)
- [ ] No sensitive data in logs, error messages, or URLs
- [ ] Database: least-privilege database user (read/write per table, no DDL in app user)
- [ ] Environment variables used for secrets (not config files committed to git)
- [ ] Secrets rotated periodically

### Phase 5: Infrastructure & Deployment

- [ ] No debug mode in production (stack traces, verbose error messages)
- [ ] Container: non-root user, read-only filesystem where possible
- [ ] Network: least-privilege firewall rules
- [ ] CI/CD: no secrets in CI logs, build artifacts scanned
- [ ] Backup strategy: encrypted, tested restoration process

### Phase 6: Security Headers (Web Apps)

Check for these response headers:

```bash
# Quick check against production URL
curl -sI https://example.com | rg -i "strict-transport-security\|x-content-type-options\|x-frame-options\|content-security-policy\|x-xss-protection\|referrer-policy\|permissions-policy"
```

- `Strict-Transport-Security` (HSTS)
- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: DENY` (or SAMEORIGIN)
- `Content-Security-Policy` (CSP)
- `Referrer-Policy`
- `Permissions-Policy`

## Level 3: Deep Audit

In addition to Levels 1-2:

- **Business logic flaws**: Can a user do something they shouldn't by exploiting the intended workflow? (e.g., ordering negative quantities, applying discount codes in wrong order, bypassing approval flows)
- **Race conditions**: Time-of-check/time-of-use in financial operations, inventory, account management
- **Cryptography review**: Custom encryption implementations (red flag — use standard libraries), key management, random number generation
- **Authentication bypass**: Can you access authenticated endpoints without authentication? Session fixation? Weak remember-me tokens?
- **Privilege escalation**: Can a low-privilege user access admin functionality or data?
- **SSRF (Server-Side Request Forgery)**: Can the server be tricked into making requests to internal services?
- **Mass assignment**: Can a user set fields they shouldn't be able to (e.g., `isAdmin: true`) by adding extra fields in a POST body?
- **OWASP Top 10 (2021)**: Systematic check against all 10 categories

## Output Format

```markdown
# Security Audit: [Project Name]

## Executive Summary
[3-5 sentence overview]

## Risk Overview
| Severity | Count | Examples |
|----------|-------|----------|
| Critical | [N] | [brief] |
| High | [N] | [brief] |
| Medium | [N] | [brief] |
| Low | [N] | [brief] |
| Info | [N] | [brief] |

## Findings

### [CRITICAL] [Finding Name]
- **Location**: [file:line or system area]
- **Description**: [what, why it matters]
- **Impact**: [what an attacker could do]
- **Exploitability**: [Easy/Medium/Hard]
- **Recommendation**: [specific fix]
- **CWE**: [CWE-ID if applicable]

### [HIGH] [Finding Name]
[repeat structure]

## Security Posture Summary
- **Authentication**: [🟢/🟡/🔴 + note]
- **Authorization**: [🟢/🟡/🔴 + note]
- **Input Validation**: [🟢/🟡/🔴 + note]
- **Data Protection**: [🟢/🟡/🔴 + note]
- **Dependency Health**: [🟢/🟡/🔴 + note]
- **Infrastructure**: [🟢/🟡/🔴 + note]

## Quick Wins (can fix in <1 hour)
1. [Fix] — [Risk reduced]
2. [Fix] — [Risk reduced]

## Action Items
| Priority | Action | Effort | Owner |
|----------|--------|--------|-------|
| P0 | [fix] | [S/M/L] | [who] |
```

## Best Practices

1. **Assume compromise** — Design for when (not if) a vulnerability is exploited. Limit blast radius.
2. **Defense in depth** — Multiple layers: if one check fails, another catches it.
3. **Least privilege** — Every component, user, and process should have the minimum access needed.
4. **Fail securely** — On error, default to denying access, not granting it.
5. **Don't roll your own crypto** — Use standard, audited libraries. Custom crypto is almost always wrong.
6. **Security is not a feature** — It's a property of the entire system. A secure auth system doesn't matter if you have SQL injection.
7. **Evidence over assertion** — Show the vulnerability, don't just claim it exists. Provide reproduction steps.
8. **Calibrate to risk** — A hobby project needs different depth than a fintech app. Be proportionate.

## Common Vulnerability Patterns

| Pattern | What to Check |
|---------|--------------|
| String concatenation for SQL | Parameterized queries everywhere? |
| User-controlled filenames | Path traversal sanitization? |
| Direct object references (IDOR) | Authorization check on every object access? |
| Mass assignment | Allowed fields whitelist? |
| Missing rate limiting | Auth endpoints, public APIs? |
| Open redirect | `redirect` parameter validated? |
| Verbose errors | Production error handler configured? |
| Missing CSP | Content-Security-Policy header set? |
| Insecure deserialization | `eval`, `JSON.parse` on user input? |
| Prototype pollution | Object merge/assign with user input? |


