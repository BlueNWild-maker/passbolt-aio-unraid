import copy
import datetime as dt
import json
import unittest
from pathlib import Path
from security_gate import evaluate

class GateTests(unittest.TestCase):
    def setUp(self):
        self.e = json.loads((Path(__file__).parent / "exceptions.json").read_text())
        self.v = dict(VulnerabilityID="CVE-2026-40469", PkgName="gawk", InstalledVersion="1:5.2.1-2+b1", Severity="CRITICAL")
        self.r = dict(SchemaVersion=2, ArtifactType="container_image", Metadata={"OS":{"Family":"debian","Name":"13.8"}}, Results=[dict(Class="os-pkgs", Type="debian", Vulnerabilities=[self.v])])
        self.date = dt.date(2026,12,15)

    def test_exact_exception(self):
        b,a = evaluate(self.r,self.e,"amd64","amd64",self.date)
        self.assertEqual((len(b),len(a)),(0,1))

    def test_other_architecture(self):
        for arch,pkg in [("386","i386"),("amd64","i386"),("arm64","arm64")]:
            b,a = evaluate(self.r,self.e,arch,pkg,self.date)
            self.assertEqual((len(b),len(a)),(1,0))

    def test_expiry(self):
        self.assertEqual(len(evaluate(self.r,self.e,"amd64","amd64",dt.date(2027,1,16))[0]),1)

    def test_new_package_version(self):
        self.v["InstalledVersion"]="1:5.2.1-2+b2"
        self.assertEqual(len(evaluate(self.r,self.e,"amd64","amd64",self.date)[0]),1)

    def test_available_fix_blocks(self):
        self.v["FixedVersion"]="1:5.4.1-1"
        self.assertEqual(len(evaluate(self.r,self.e,"amd64","amd64",self.date)[0]),1)

    def test_other_critical_blocks(self):
        self.r["Results"][0]["Vulnerabilities"].append(dict(self.v,VulnerabilityID="CVE-2026-40468"))
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date))),(1,1))

    def test_tpm_split_package_requires_proof(self):
        self.v.update(VulnerabilityID="CVE-2026-24882", PkgName="gpg", InstalledVersion="2.4.7-21+deb13u1+b5", Severity="HIGH")
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date))),(1,0))
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,True))),(0,1))
        self.v["PkgName"]="tpm2daemon"
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,True))),(1,0))

    def test_tpm_exception_cannot_override_available_fix(self):
        self.v.update(VulnerabilityID="CVE-2026-24882", PkgName="gpg", InstalledVersion="2.4.7-21+deb13u1+b5", Severity="HIGH", FixedVersion="2.4.9-4")
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,True))),(1,0))

    def test_homed_exception_requires_proof(self):
        self.v.update(VulnerabilityID="CVE-2026-16742", PkgName="systemd", InstalledVersion="257.13-1~deb13u1", Severity="HIGH")
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date))),(1,0))
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,homed_absent=True))),(0,1))
        self.v["PkgName"]="systemd-homed"
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,homed_absent=True))),(1,0))

    def test_xml_python_exception_does_not_cover_other_xml_findings(self):
        self.v.update(VulnerabilityID="CVE-2026-74860", PkgName="libxml2", InstalledVersion="2.12.7+dfsg+really2.9.14-2.1+deb13u3", Severity="HIGH")
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date))),(1,0))
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,libxml2_python_absent=True))),(0,1))
        self.v["VulnerabilityID"]="CVE-2026-6653"
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,libxml2_python_absent=True))),(1,0))

    def test_curl_fixed_backport_requires_proof(self):
        self.v.update(VulnerabilityID="CVE-2026-12064", PkgName="curl", InstalledVersion="8.23.0-2~bpo13+1", Severity="HIGH")
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date))),(1,0))
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,curl_fixed_backport=True))),(0,1))
        self.v["InstalledVersion"]="8.14.1-2+deb13u7"
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","amd64",self.date,curl_fixed_backport=True))),(1,0))

    def test_archive_tar_absence_required(self):
        self.v.update(VulnerabilityID="CVE-2026-9538", PkgName="perl-modules-5.40", InstalledVersion="5.40.1-6+deb13u1", Severity="HIGH")
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","absent",self.date))),(1,0))
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","absent",self.date,archive_tar_absent=True))),(0,1))
        self.v["FixedVersion"]="5.40.1-6+deb13u2"
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","absent",self.date,archive_tar_absent=True))),(1,0))

    def test_infocmp_absence_required(self):
        self.v.update(VulnerabilityID="CVE-2025-69720", PkgName="libncurses6", InstalledVersion="6.5+20250216-2", Severity="HIGH")
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","absent",self.date))),(1,0))
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","absent",self.date,infocmp_absent=True))),(0,1))
        self.v["VulnerabilityID"]="CVE-other"
        self.assertEqual(tuple(map(len,evaluate(self.r,self.e,"amd64","absent",self.date,infocmp_absent=True))),(1,0))

    def test_missing_scan_fails(self):
        with self.assertRaises(ValueError):
            evaluate({},self.e,"amd64","amd64",self.date)
        with self.assertRaises(ValueError):
            evaluate(dict(self.r,Results=[]),self.e,"amd64","amd64",self.date)

if __name__=="__main__":
    unittest.main()
