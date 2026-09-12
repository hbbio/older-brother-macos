"""Exercise queue discovery and preservation with CUPS commands replaced by stubs."""
import os
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]
URI = 'usb://Brother/HL-1210W%20series?serial=OTHER-MAC-123'
SECOND_URI = 'usb://Brother/HL-1210W%20series?serial=SECOND-456'


class SetupTests(unittest.TestCase):
    def run_setup(self, devices='', queues='', args=('--auto',), scan_status=0,
                  queue_status=0, scheduler_status=0, add_status=0):
        env = dict(os.environ, TEST_DEVICES=devices, TEST_QUEUES=queues,
                   SCAN_STATUS=str(scan_status), QUEUE_STATUS=str(queue_status),
                   SCHEDULER_STATUS=str(scheduler_status), ADD_STATUS=str(add_status))
        return subprocess.run(['/bin/bash', '-c', '''
source "$1"
shift
usb_devices() { printf '%s\\n' "$TEST_DEVICES"; return "$SCAN_STATUS"; }
queue_devices() { printf '%s\\n' "$TEST_QUEUES"; return "$QUEUE_STATUS"; }
scheduler_running() { return "$SCHEDULER_STATUS"; }
add_queue() { printf 'CREATED:%s\\n' "$1"; return "$ADD_STATUS"; }
setup_printer "$@"
''', 'setup-test', str(ROOT / 'packaging/setup-printer.sh'), *args],
            env=env, text=True, capture_output=True)

    def test_new_mac_uses_its_own_serial(self):
        result = self.run_setup(devices=f'direct {URI} "Brother HL-1210W"')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn(f'CREATED:{URI}', result.stdout)

    def test_install_without_printer(self):
        result = self.run_setup()
        self.assertEqual(result.returncode, 0)
        self.assertNotIn('CREATED:', result.stdout)
        self.assertIn('Found 0', result.stdout)

    def test_manual_setup_without_printer_fails(self):
        self.assertNotEqual(self.run_setup(args=()).returncode, 0)

    def test_two_printers_need_explicit_selection(self):
        result = self.run_setup(devices=f'direct {URI}\ndirect {SECOND_URI}')
        self.assertEqual(result.returncode, 0)
        self.assertIn('Found 2', result.stdout)
        self.assertNotIn('CREATED:', result.stdout)

    def test_unrelated_printer_is_ignored(self):
        result = self.run_setup(devices='direct usb://Brother/HL-L2350DW?serial=OTHER')
        self.assertNotIn('CREATED:', result.stdout)

    def test_existing_custom_named_queue_is_preserved(self):
        result = self.run_setup(devices=f'direct {URI}',
                                queues=f'device for My_Printer: {URI}')
        self.assertEqual(result.returncode, 0)
        self.assertIn('My_Printer', result.stdout)
        self.assertNotIn('CREATED:', result.stdout)

    def test_queue_name_collision_is_preserved(self):
        result = self.run_setup(devices=f'direct {URI}',
                                queues=f'device for Brother_HL_1210W: {SECOND_URI}')
        self.assertEqual(result.returncode, 0)
        self.assertIn('belongs to another device', result.stderr)
        self.assertNotIn('CREATED:', result.stdout)

    def test_reinstall_does_not_reset_options(self):
        result = self.run_setup(devices=f'direct {URI}',
                                queues=f'device for Brother_HL_1210W: {URI}')
        self.assertEqual(result.returncode, 0)
        self.assertNotIn('CREATED:', result.stdout)

    def test_explicit_uri_does_not_use_discovery(self):
        result = self.run_setup(args=(URI,), scan_status=1)
        self.assertEqual(result.returncode, 0)
        self.assertIn(f'CREATED:{URI}', result.stdout)

    def test_invalid_uri_is_rejected(self):
        for uri in ['socket://printer:9100', URI + '\n', 'usb://Brother/HL-1210W%20series?serial=']:
            with self.subTest(uri=uri):
                result = self.run_setup(args=(uri,))
                self.assertNotEqual(result.returncode, 0)
                self.assertNotIn('CREATED:', result.stdout)

    def test_discovery_failure_is_not_success(self):
        self.assertNotEqual(self.run_setup(scan_status=1).returncode, 0)

    def test_scheduler_failure_cannot_create_a_duplicate_queue(self):
        result = self.run_setup(devices=f'direct {URI}', scheduler_status=1)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn('CREATED:', result.stdout)

    def test_add_queue_failure_is_reported(self):
        self.assertNotEqual(self.run_setup(args=(URI,), add_status=1).returncode, 0)

    def test_empty_queue_list_on_first_install(self):
        result = self.run_setup(args=(URI,), queue_status=1)
        self.assertEqual(result.returncode, 0)
        self.assertIn('CREATED:', result.stdout)


if __name__ == '__main__':
    unittest.main()
