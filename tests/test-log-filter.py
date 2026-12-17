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

    def test_nonerror_and_incomplete(self):
        for raw in ('<html>ok</html>\n', '<head>\nunfinished\n', 'error: database unavailable\n', '<html>' + 'x' * 140000 + '\n'):
            self.assertEqual(self.run_filter(raw), raw)

if __name__ == "__main__":
    unittest.main()
