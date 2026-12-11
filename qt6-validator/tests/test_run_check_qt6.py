"""Tests for the Qt6 check task. They need pyqt5_to_pyqt6.py, which
PYQT5_TO_PYQT6 points at, and run without a broker because send_task is mocked.
"""

import os
import tempfile
import unittest
import zipfile
from unittest import mock

from plugins.tasks.run_check_qt6 import run_qgis_script

SAVE_TASK = "plugins.tasks.save_qt6_result.save_qt6_result"


def _zip_plugin(folder: str, source: str) -> str:
    """Write a one-file plugin into a zip, as an upload would store it."""
    path = os.path.join(folder, "plugin.zip")
    with zipfile.ZipFile(path, "w") as archive:
        archive.writestr("my_plugin/__init__.py", source)
    return path


class RunQgisScriptTest(unittest.TestCase):
    def setUp(self) -> None:
        self.folder = tempfile.mkdtemp()

    @mock.patch("plugins.tasks.run_check_qt6.app.send_task")
    def test_missing_package_reports_a_failure(self, send_task: mock.Mock) -> None:
        missing = os.path.join(self.folder, "missing.zip")

        run_qgis_script(7, missing)

        send_task.assert_called_once_with(
            SAVE_TASK, args=[7, False, f"Package not found : {missing}"]
        )

    @mock.patch("plugins.tasks.run_check_qt6.app.send_task")
    def test_pyqt5_code_is_reported_in_the_logs(self, send_task: mock.Mock) -> None:
        package = _zip_plugin(
            self.folder,
            "from qgis.PyQt.QtCore import Qt\nALIGNMENT = Qt.AlignLeft\n",
        )

        run_qgis_script(7, package)

        name, kwargs = send_task.call_args.args[0], send_task.call_args.kwargs
        pk, passed, logs = kwargs["args"]
        self.assertEqual(name, SAVE_TASK)
        self.assertEqual(pk, 7)
        # A dry run exits with 0 even when it finds something to change.
        self.assertTrue(passed)
        self.assertIn("add 'AlignmentFlag' before 'AlignLeft'", logs)


if __name__ == "__main__":
    unittest.main()
