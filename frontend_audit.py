from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent
FRONTEND = ROOT / "frontend"
JS = FRONTEND / "js" / "app.js"

errors = []
warnings = []

if not FRONTEND.exists():
    print("ERROR: frontend folder not found.")
    sys.exit(1)

html_files = list(FRONTEND.rglob("*.html"))
if not html_files:
    errors.append("No HTML files found under frontend/.")

# Collect IDs declared in HTML.
declared_ids = set()
for path in html_files:
    text = path.read_text(encoding="utf-8-sig", errors="replace")
    declared_ids.update(re.findall(r'\bid=["\']([^"\']+)["\']', text))

# Check JS references to IDs that are not declared in any page.
if JS.exists():
    js = JS.read_text(encoding="utf-8-sig", errors="replace")
    referenced_ids = set(re.findall(r'\$\(["\']#([^"\']+)["\']\)', js))
    # IDs may be page-specific; report only as warnings because pages share one JS bundle.
    missing_ids = sorted(referenced_ids - declared_ids)
    if missing_ids:
        warnings.append("JS references IDs not found in any HTML page: " + ", ".join(missing_ids))

    # Check API paths have a matching known backend route string.
    route_files = list((ROOT / "backend" / "routes").glob("*_routes.py"))
    route_text = "\n".join(p.read_text(encoding="utf-8-sig", errors="replace") for p in route_files if p.exists())
    api_paths = sorted(set(re.findall(r'api\(["`]\s*(/[^"`$]+)', js)))
    for path in api_paths:
        normalized = path.split("?")[0]
        if normalized and normalized not in route_text and normalized not in ("/csrf-token",):
            warnings.append(f"Frontend API path may need manual route verification: {normalized}")
else:
    errors.append("frontend/js/app.js is missing.")

# Check local href/src paths.
for path in html_files:
    text = path.read_text(encoding="utf-8-sig", errors="replace")
    for ref in re.findall(r'(?:href|src)=["\'](/[^"\']+)["\']', text):
        if ref.startswith(("/api/", "http://", "https://", "//")):
            continue
        target = FRONTEND / ref.lstrip("/")
        if not target.exists():
            errors.append(f"{path.relative_to(ROOT)} references missing file: {ref}")

nginx = FRONTEND / "nginx.conf"
if nginx.exists():
    nginx_text = nginx.read_text(encoding="utf-8-sig", errors="replace")
    if "proxy_pass" not in nginx_text or "backend:5000" not in nginx_text:
        errors.append("Nginx config does not appear to proxy API requests to backend:5000.")
else:
    errors.append("frontend/nginx.conf is missing.")

print(f"HTML pages scanned: {len(html_files)}")
print(f"HTML IDs found: {len(declared_ids)}")
print(f"JavaScript present: {JS.exists()}")
print(f"Nginx config present: {nginx.exists()}")

for item in warnings:
    print("WARNING:", item)
for item in errors:
    print("ERROR:", item)

if errors:
    print(f"\nFrontend static audit FAILED: {len(errors)} error(s), {len(warnings)} warning(s).")
    sys.exit(1)

print(f"\nFrontend static audit PASSED structural checks with {len(warnings)} warning(s).")
print("This does not prove API behaviour or browser workflows; those require runtime tests.")
