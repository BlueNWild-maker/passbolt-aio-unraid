#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
import importlib.util
import io
import pathlib
import unittest

spec = importlib.util.spec_from_file_location("log_filter", pathlib.Path(__file__).resolve().parents[1] / "docker/log-filter.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

class FilterTest(unittest.TestCase):
    def run_filter(self, value):
        out = io.StringIO()
        module.filter_lines(io.StringIO(value), out)
        return out.getvalue()

    def test_error_page(self):
        raw = 'before\n<head>\n<title>Passbolt | Error</title>\n</head>\n2026-12-17 14:50:00 error: diagnostic\n<body><div class="error page error-500">An Internal Error Has Occurred</div></body>\n</html>\nafter\n'
        result = self.run_filter(raw)
        self.assertIn("HTTP 500", result)
        self.assertIn("before\n", result)
        self.assertIn("error: diagnostic\n", result)
        self.assertIn("after\n", result)
        self.assertNotIn("<head>", result)

    def test_unrelated_error_not_hidden(self):
        raw = '<html>\n<title>Passbolt | Error</title>\n<body>different failure</body>\n</html>\n'
        self.assertEqual(self.run_filter(raw), raw)

    def test_unraid_candidate_port_mapping(self):
        import xml.etree.ElementTree as ET
        root = ET.parse(pathlib.Path(__file__).resolve().parents[1] / "release/1.3.2/template.xml.txt").getroot()
        self.assertEqual(root.findtext("Name"), "Passbolt-AIO")
        configs = {c.attrib["Target"]: c for c in root.findall("Config")}
        self.assertEqual(configs["AIO_TRANSPORT"].text, "proxy-standard")
        self.assertEqual(configs["AIO_TRUSTED_PROXY_IP"].attrib["Display"], "advanced")
        ports = {c.attrib["Target"]: c for c in root.findall("Config") if c.attrib.get("Type") == "Port"}
        for port in ("8080", "8446"):
            self.assertEqual(ports[port].attrib["Display"], "always")
            self.assertEqual(ports[port].attrib["Mode"], "tcp")
            self.assertEqual(ports[port].text, port)
        self.assertEqual(root.findtext("WebUI"), "http://[IP]:[PORT:8080]/aio-webui")

    def test_key_progress(self):
        self.assertEqual(self.run_filter('..+*' * 40 + '\nerror: key creation failed\n'), 'error: key creation failed\n')

    def test_nonerror_and_incomplete(self):
        for raw in ('<html>ok</html>\n', '<head>\nunfinished\n', 'error: database unavailable\n', '<html>' + 'x' * 140000 + '\n'):
            self.assertEqual(self.run_filter(raw), raw)

if __name__ == "__main__":
    unittest.main()
