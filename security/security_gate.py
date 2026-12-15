#!/usr/bin/env python3
"""Fail-closed release gate; never hide findings in the original scanner report."""
import argparse
import datetime as dt
import json
import sys
from pathlib import Path

def evaluate(report, exceptions, architecture, gawk_arch, today, tpm2daemon_absent=False, homed_absent=False, libxml2_python_absent=False, curl_fixed_backport=False, archive_tar_absent=False, infocmp_absent=False):
    if not isinstance(report, dict) or report.get("SchemaVersion") != 2:
        raise ValueError("Unexpected Trivy report schema")
    if report.get("ArtifactType") != "container_image":
        raise ValueError("Expected a container image report")
    os_info = report.get("Metadata", {}).get("OS", {})
    results = report.get("Results")
    if not isinstance(results, list) or not any(
        r.get("Class") == "os-pkgs" and r.get("Type") == "debian" for r in results
    ):
        raise ValueError("Missing Debian OS package scan")
    if not isinstance(exceptions, list):
        raise ValueError("Expected an exception list")
    blocked, accepted = [], []
    for r in results:
        for v in r.get("Vulnerabilities") or []:
            if v.get("Severity") not in {"HIGH", "CRITICAL"}:
                continue
            if not all(v.get(k) for k in ("VulnerabilityID", "PkgName", "InstalledVersion")):
                raise ValueError("Incomplete vulnerability entry")
            matches = []
            for e in exceptions:
                if (
                    r.get("Class") == "os-pkgs" and r.get("Type") == "debian"
                    and os_info.get("Family") == "debian"
                    and str(os_info.get("Name", "")).split(".")[0] == e["debian_major"]
                    and architecture == e["architecture"] == "amd64"
                    and v["PkgName"] == e["package"]
                    and (
                        (e.get("condition") == "gawk-amd64" and gawk_arch == "amd64"
                         and v["PkgName"] == "gawk" and v["VulnerabilityID"] == "CVE-2026-40469")
                        or (e.get("condition") == "tpm2daemon-absent" and tpm2daemon_absent is True
                            and v["VulnerabilityID"] == "CVE-2026-24882"
                            and v["PkgName"] in {"dirmngr", "gnupg", "gnupg-l10n", "gnupg-utils", "gpg", "gpg-agent", "gpg-wks-client", "gpgconf", "gpgsm", "gpgv"})
                        or (e.get("condition") == "homed-absent" and homed_absent is True
                            and v["VulnerabilityID"] == "CVE-2026-16742"
                            and v["PkgName"] in {"libsystemd-shared", "libsystemd0", "libudev1", "systemd"})
                        or (e.get("condition") == "libxml2-python-absent" and libxml2_python_absent is True
                            and v["VulnerabilityID"] == "CVE-2026-74860" and v["PkgName"] == "libxml2")
                        or (e.get("condition") == "curl-fixed-backport" and curl_fixed_backport is True
                            and v["VulnerabilityID"] in {"CVE-2026-12064", "CVE-2026-8458"}
                            and v["PkgName"] in {"curl", "libcurl4t64"})
                        or (e.get("condition") == "archive-tar-absent" and archive_tar_absent is True
                            and v["VulnerabilityID"] == "CVE-2026-9538"
                            and v["PkgName"] in {"libperl5.40", "perl", "perl-modules-5.40", "perl-base"})
                        or (e.get("condition") == "infocmp-absent" and infocmp_absent is True
                            and v["VulnerabilityID"] == "CVE-2025-69720"
                            and v["PkgName"] in {"libncurses6", "libncursesw6", "libtinfo6", "ncurses-base", "ncurses-bin"})
                    )
                    and v["VulnerabilityID"] == e["cve"]
                    and v["InstalledVersion"] == e["installed_version"]
                    and not v.get("FixedVersion")
                    and dt.date.fromisoformat(e["reviewed"]) <= today <= dt.date.fromisoformat(e["expires"])
                    and e.get("evidence", "").startswith("https://")
                    and e.get("reason")
                ):
                    matches.append(e)
            if len(matches) == 1:
                accepted.append((v, matches[0]))
            else:
                blocked.append(v)
    return blocked, accepted

def main():
    p = argparse.ArgumentParser()
    p.add_argument("report", type=Path)
    p.add_argument("--exceptions", type=Path, required=True)
    p.add_argument("--architecture", required=True)
    p.add_argument("--gawk-architecture", required=True)
    p.add_argument("--tpm2daemon-absent", action="store_true", help="CI verified no TPM daemon executable or installed package")
    p.add_argument("--homed-absent", action="store_true")
    p.add_argument("--libxml2-python-absent", action="store_true")
    p.add_argument("--curl-fixed-backport", action="store_true")
    p.add_argument("--archive-tar-absent", action="store_true")
    p.add_argument("--infocmp-absent", action="store_true")
    p.add_argument("--baseline", type=Path, help="Report of exact upstream image used for the build")
    p.add_argument("--decision-output", type=Path, help="Write release decision for CI; scanner/policy errors still fail CI")
    args = p.parse_args()
    if args.decision_output and not args.baseline:
        p.error("--decision-output requires --baseline")
    report = json.loads(args.report.read_text())
    blocked, accepted = evaluate(
        report,
        json.loads(args.exceptions.read_text()),
        args.architecture, args.gawk_architecture,
        dt.datetime.now(dt.timezone.utc).date(), args.tpm2daemon_absent,
        args.homed_absent, args.libxml2_python_absent, args.curl_fixed_backport,
        args.archive_tar_absent, args.infocmp_absent,
    )
    if args.baseline:
        from baseline import compare
        new, inherited, review = compare(report, json.loads(args.baseline.read_text()), blocked)
        print("## Security comparison with official Passbolt image")
        print(f"New/changed or fixable blockers: {len(new)}; inherited critical requiring review: {len(review)}; inherited high (no fix listed): {len(inherited)}; verified exceptions: {len(accepted)}.")
        for group, label in ((new, "BLOCK"), (review, "REVIEW"), (inherited, "INHERITED")):
            for v, reason in group:
                print(f"- {label}: {v['Severity']} {v['PkgName']} {v['VulnerabilityID']} ({v['InstalledVersion']}; {reason})")
        for v, e in accepted:
            print(f"- VERIFIED EXCEPTION: {v['PkgName']} {v['VulnerabilityID']} ({e['reason']}; expires {e['expires']})")
        allowed = not new and not review
        print("**Publication eligible (other release requirements still apply).**" if allowed else "**Publication BLOCKED by security policy. Build and smoke-test results are independent.**")
        if args.decision_output:
            with args.decision_output.open("a", encoding="utf-8") as f:
                f.write("release_allowed=" + str(allowed).lower() + "\n")
                # This separate decision authorizes only an offline VM experiment.
                # It never grants registry publication or native Unraid installation.
                isolated = not new and all(
                    v["PkgName"] == "libxml2" and v["VulnerabilityID"] == "CVE-2026-6653"
                    and v["InstalledVersion"] == "2.12.7+dfsg+really2.9.14-2.1+deb13u3+aio1"
                    for v, _ in review
                )
                f.write("isolated_allowed=" + str(isolated).lower() + "\n")
            if not allowed:
                print("::warning title=Publication blocked::Security findings require remediation or review; no registry image will be published.")
            return 0
        return 0 if allowed else 1
    print("## Release security gate")
    print(f"Blocking findings: {len(blocked)}; reviewed non-applicable findings: {len(accepted)}.")
    for v, e in accepted:
        print(f"- Non-applicable: {v['PkgName']} {v['VulnerabilityID']} ({e['reason']}; expires {e['expires']}; evidence: {e['evidence']})")
    for v in blocked:
        print(f"- BLOCK: {v['Severity']} {v['PkgName']} {v['VulnerabilityID']} (installed: {v['InstalledVersion']}; fix: {v.get('FixedVersion') or 'not listed'})")
    return 1 if blocked else 0

if __name__ == "__main__":
    sys.exit(main())
