from pathlib import Path
import ast
import re
import sys

ROOT = Path(__file__).resolve().parent
BACKEND = ROOT / "backend"
ROUTES = BACKEND / "routes"
MODULES = BACKEND / "modules"

if not BACKEND.exists():
    print("ERROR: backend/ folder not found. Run this from the 3-Tier-Project root.")
    sys.exit(1)

errors = []
warnings = []
python_files = list(BACKEND.rglob("*.py"))
module_defs = {}
route_imports = []

for path in python_files:
    source = path.read_text(encoding="utf-8-sig", errors="replace")
    try:
        tree = ast.parse(source, filename=str(path))
    except SyntaxError as exc:
        errors.append(f"Syntax error in {path.relative_to(ROOT)}:{exc.lineno}: {exc.msg}")
        continue

    defs = set()
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            defs.add(node.name)
    module_defs[path.stem] = defs

    if path.parent == ROUTES:
        for node in ast.walk(tree):
            if isinstance(node, ast.ImportFrom) and node.module and node.module.startswith("modules."):
                imported_names = [alias.name for alias in node.names]
                module_name = node.module.split(".")[-1]
                route_imports.append((path, module_name, imported_names))

    if path.parent == MODULES and re.search(r'execute\s*\(\s*["\'][^"\']*\?', source, re.I):
        warnings.append(f"Possible SQLite '?' placeholder in {path.relative_to(ROOT)}")

for route_path, module_name, names in route_imports:
    available = module_defs.get(module_name, set())
    for name in names:
        if name not in available:
            errors.append(
                f"{route_path.relative_to(ROOT)} imports missing function '{name}' "
                f"from modules/{module_name}.py"
            )

print(f"Python files scanned: {len(python_files)}")
print(f"Route import groups checked: {len(route_imports)}")

for item in warnings:
    print("WARNING:", item)
for item in errors:
    print("ERROR:", item)

if errors:
    print(f"\nBackend static audit FAILED: {len(errors)} error(s), {len(warnings)} warning(s).")
    sys.exit(1)

print(f"\nBackend static audit PASSED syntax/import-name checks with {len(warnings)} warning(s).")
print("This does not prove SQL correctness, database connectivity, or runtime API behaviour.")
