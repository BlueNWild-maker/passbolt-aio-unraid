import datetime as dt
import unittest
from published_monitor import alerts

class PublishedMonitorTests(unittest.TestCase):
    def report(self, **kw):
        v = {"Severity":"CRITICAL","PkgName":"libxml2","VulnerabilityID":"CVE-2026-6653",
             "InstalledVersion":"2.12.7+dfsg+really2.9.14-2.1+deb13u3", **kw}
        return {"SchemaVersion":2,"ArtifactType":"container_image","Results":[
            {"Class":"os-pkgs","Type":"debian","Vulnerabilities":[v]}]}
    def test_exact_risk_time_limited(self):
        self.assertFalse(alerts(self.report(), [], dt.date(2026,12,16))[0])
        self.assertTrue(alerts(self.report(), [], dt.date(2027,1,10))[0])
        self.assertTrue(alerts(self.report(), [], dt.date(2027,1,16))[0])
    def test_fix_or_changed_version_needs_review(self):
        self.assertTrue(alerts(self.report(FixedVersion="3.0"), [], dt.date(2026,12,16))[0])
        self.assertTrue(alerts(self.report(InstalledVersion="2.12.8"), [], dt.date(2026,12,16))[0])
    def test_new_critical_and_fixable_high(self):
        self.assertTrue(alerts(self.report(VulnerabilityID="CVE-test"), [], dt.date(2026,12,16))[0])
        self.assertTrue(alerts(self.report(Severity="HIGH",FixedVersion="3.0"), [], dt.date(2026,12,16))[0])
    def test_bad_report(self):
        with self.assertRaises(ValueError):
            alerts({}, [], dt.date(2026,12,16))
