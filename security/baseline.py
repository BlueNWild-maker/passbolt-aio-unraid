#!/usr/bin/env python3
"""Compare the candidate with the exact upstream image scanned in the same CI job."""
from collections import defaultdict
import subprocess
import datetime as dt

SEVERITY = {"HIGH": 1, "CRITICAL": 2}

def os_info(report):
    if not isinstance(report, dict) or report.get("SchemaVersion") != 2 or report.get("ArtifactType") != "container_image":
        raise ValueError("Invalid container scan")
    os = report.get("Metadata", {}).get("OS", {})
    results = report.get("Results")
    if os.get("Family") != "debian" or not os.get("Name") or not isinstance(results, list):
        raise ValueError("Missing Debian metadata")
    if not any(r.get("Class") == "os-pkgs" and r.get("Type") == "debian" for r in results):
        raise ValueError("Missing Debian package scan")
    return os["Family"], str(os["Name"]).split(".")[0]

def rows(report):
    os_info(report)
    for result in report["Results"]:
        for v in result.get("Vulnerabilities") or []:
            if v.get("Severity") not in SEVERITY:
                continue
            if not all(v.get(k) for k in ("VulnerabilityID", "PkgName", "InstalledVersion")):
                raise ValueError("Incomplete vulnerability entry")
            cls, typ = result.get("Class"), result.get("Type")
            if not cls or not typ:
                raise ValueError("Incomplete result classification")
            # OS package targets include the image tag; language package paths do not.
            target = "" if cls == "os-pkgs" else result.get("Target")
            if target is None:
                raise ValueError("Missing language package target")
            key = (cls, typ, target, v["PkgName"], v["VulnerabilityID"], v.get("PkgPath", ""))
            yield key, v

def version_at_least(candidate, base, debian):
    if candidate == base:
        return True
    if not debian:
        return False
    result = subprocess.run(["dpkg", "--compare-versions", candidate, "ge", base], check=False)
    if result.returncode not in (0, 1):
        raise ValueError("Could not compare Debian package versions")
    return result.returncode == 0

def compare(candidate, baseline, unresolved):
    if os_info(candidate) != os_info(baseline):
        raise ValueError("Candidate and baseline have different Debian releases")
    prior = defaultdict(list)
    for key, v in rows(baseline):
        prior[key].append(v)
    pending = {id(v) for v in unresolved}
    blocked, inherited, review = [], [], []
    for key, v in rows(candidate):
        if id(v) not in pending:
            continue
        pending.remove(id(v))
        # Never waive available fixes or allow newly added packages / CVEs.
        if v.get("FixedVersion") or v.get("Status") == "fixed":
            blocked.append((v, "fix available"))
            continue
        eligible = [
            (i, b) for i, b in enumerate(prior[key])
            if SEVERITY[v["Severity"]] <= SEVERITY[b["Severity"]]
            and not b.get("FixedVersion") and b.get("Status") != "fixed"
            and version_at_least(v["InstalledVersion"], b["InstalledVersion"], key[:2] == ("os-pkgs", "debian"))
        ]
        if not eligible:
            blocked.append((v, "new, changed, downgraded or unverified against upstream"))
            continue
        i, b = eligible[0]
        prior[key].pop(i)
        # Explicit owner risk acceptance, not a claim of remediation or non-reachability.
        # Keep the finding in the raw scan and expire the acceptance automatically.
        if (key[:2] == ("os-pkgs", "debian")
            and os_info(candidate) == ("debian", "13")
            and v["Severity"] == b["Severity"] == "CRITICAL"
            and v["PkgName"] == "libxml2"
            and v["VulnerabilityID"] == "CVE-2026-6653"
            and v["InstalledVersion"] == b["InstalledVersion"] == "2.12.7+dfsg+really2.9.14-2.1+deb13u3"
            and dt.date(2026, 12, 15) <= dt.datetime.now(dt.timezone.utc).date() <= dt.date(2027, 1, 15)):
            inherited.append((v, "EXPLICIT CRITICAL RISK ACCEPTANCE: owner approved exact inherited Debian package for HTTPS deployment; Debian no-dsa (minor issue), remote denial of service from crafted XML if reachable; not fixed; application reachability unverified; VPN optional; expires 2027-01-15; https://security-tracker.debian.org/tracker/CVE-2026-6653"))
        elif v["Severity"] == "CRITICAL":
            review.append((v, "inherited critical finding requires specific review before publication"))
        else:
            inherited.append((v, "also in official upstream image; no fix listed"))
    if pending:
        raise ValueError("Could not classify all unresolved findings")
    return blocked, inherited, review
