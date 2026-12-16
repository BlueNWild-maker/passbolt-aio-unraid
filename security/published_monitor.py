#!/usr/bin/env python3
"""Alert-only monitor of the published image; never modifies or suppresses scan findings."""
import datetime as dt
import json
import sys
from pathlib import Path

def alerts(report, exceptions, today):
    if report.get("SchemaVersion") != 2 or report.get("ArtifactType") != "container_image":
        raise ValueError("Invalid container scan")
    results = report.get("Results")
    if not isinstance(results, list) or not any(r.get("Class") == "os-pkgs" and r.get("Type") == "debian" for r in results):
        raise ValueError("Missing Debian OS scan")
    problems, notices = [], []
    for r in results:
        for v in r.get("Vulnerabilities") or []:
            if v.get("Severity") not in {"HIGH", "CRITICAL"}:
                continue
            if not all(v.get(k) for k in ("VulnerabilityID", "PkgName", "InstalledVersion")):
                raise ValueError("Incomplete vulnerability row")
            text = f"{v['Severity']} {v['PkgName']} {v['VulnerabilityID']} ({v['InstalledVersion']})"
            if v.get("FixedVersion") or v.get("Status") == "fixed":
                problems.append(text + ": fix listed")
                continue
            known_libxml = (r.get("Class") == "os-pkgs" and r.get("Type") == "debian"
                and v["VulnerabilityID"] == "CVE-2026-6653" and v["PkgName"] == "libxml2"
                and v["InstalledVersion"] == "2.12.7+dfsg+really2.9.14-2.1+deb13u3")
            if known_libxml and today <= dt.date(2027, 1, 15):
                notices.append(text + ": documented residual risk; expires 2027-01-15")
                if (dt.date(2027, 1, 15)-today).days <= 7:
                    problems.append(text + ": risk acceptance expires within seven days")
            elif v["Severity"] == "CRITICAL":
                # A matching exception record alone is not proof of absence.
                # Alert for review; the release gate still requires runtime evidence.
                problems.append(text + ": critical finding requires review")
    for e in exceptions:
        expiry = dt.date.fromisoformat(e["expires"])
        if 0 <= (expiry-today).days <= 7:
            notices.append(f"{e['package']} {e['cve']}: exception expires {expiry}")
    return problems, notices

if __name__ == "__main__":
    report, exceptions = (json.loads(Path(p).read_text()) for p in sys.argv[1:3])
    problems, notices = alerts(report, exceptions, dt.datetime.now(dt.timezone.utc).date())
    print("## Published stable security monitor")
    for n in notices:
        print("- NOTICE: " + n)
    for p in problems:
        print("- REVIEW: " + p)
    print(f"{len(problems)} actionable review items; full raw scan retained.")
    sys.exit(1 if problems else 0)
