import unittest
from baseline import compare

def make(vulns, version="13.8"):
    return {"SchemaVersion":2,"ArtifactType":"container_image","Metadata":{"OS":{"Family":"debian","Name":version}},"Results":[{"Class":"os-pkgs","Type":"debian","Vulnerabilities":vulns}]}

def finding(pkg="libxml2", version="1.2-2", severity="HIGH", fix=""):
    return {"VulnerabilityID":"CVE-test","PkgName":pkg,"InstalledVersion":version,"Severity":severity,"FixedVersion":fix}

class BaselineTests(unittest.TestCase):
    def counts(self,c,b):
        return tuple(map(len,compare(make(c),make(b),c)))

    def test_inherited_high(self):
        self.assertEqual(self.counts([finding()],[finding()]),(0,1,0))

    def test_new_package(self):
        self.assertEqual(self.counts([finding("new")],[finding()]),(1,0,0))

    def test_inherited_critical(self):
        self.assertEqual(self.counts([finding(severity="CRITICAL")],[finding(severity="CRITICAL")]),(0,0,1))

    def test_exact_owner_acceptance(self):
        from unittest.mock import patch
        import datetime as dt
        v = finding(version="2.12.7+dfsg+really2.9.14-2.1+deb13u3", severity="CRITICAL")
        v["VulnerabilityID"] = "CVE-2026-6653"
        real_datetime = dt.datetime
        with patch("baseline.dt.datetime") as clock:
            clock.now.return_value = real_datetime(2026, 12, 16, tzinfo=dt.timezone.utc)
            self.assertEqual(self.counts([v], [dict(v)]), (0,1,0))
            self.assertEqual(self.counts([v], []), (1,0,0))
            fixed = dict(v, FixedVersion="2.13")
            self.assertEqual(self.counts([fixed], [dict(v)]), (1,0,0))
            other = dict(v, VulnerabilityID="CVE-other")
            self.assertEqual(self.counts([other], [dict(other)]), (0,0,1))
            changed = dict(v, InstalledVersion="2.13")
            self.assertEqual(self.counts([changed], [dict(changed)]), (0,0,1))
            clock.now.return_value = real_datetime(2027, 1, 16, tzinfo=dt.timezone.utc)
            self.assertEqual(self.counts([v], [dict(v)]), (0,0,1))

    def test_fixable(self):
        self.assertEqual(self.counts([finding(fix="1.3")],[finding()]),(1,0,0))
        self.assertEqual(self.counts([finding()],[finding(fix="1.3")]),(1,0,0))

    def test_downgrade(self):
        self.assertEqual(self.counts([finding(version="1.1")],[finding()]),(1,0,0))

    def test_upgrade(self):
        self.assertEqual(self.counts([finding(version="1.3")],[finding()]),(0,1,0))

    def test_severity_increase(self):
        self.assertEqual(self.counts([finding(severity="CRITICAL")],[finding()]),(1,0,0))

    def test_duplicate_not_inherited(self):
        self.assertEqual(self.counts([finding(),finding()],[finding()]),(1,1,0))

    def test_invalid_baseline(self):
        v=finding()
        with self.assertRaises(ValueError):
            compare(make([v]),{},[v])
        with self.assertRaises(ValueError):
            compare(make([v]),make([v],"12"),[v])

    def test_reviewed_exception_not_counted(self):
        v=finding()
        self.assertEqual(tuple(map(len,compare(make([v]),make([]),[]))),(0,0,0))

if __name__=="__main__":
    unittest.main()
