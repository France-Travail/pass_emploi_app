"""Contrôles du pilote TalkBack sans appareil connecté."""
from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
SPEC = spec_from_file_location("bot", ROOT / ".agents/skills/recette-accessibilite/scripts/bot.py")
bot = module_from_spec(SPEC)
SPEC.loader.exec_module(bot)


class BotTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.backup = Path(tmp.name) / "settings.json"
        with patch.object(bot.Bot, "adb", return_value="Bot\nOK"):
            self.device = bot.Bot("emulator-5554", "Bot")
        self.device.backup = self.backup
        self.settings = {bot.SERVICES: "null", bot.ENABLED: "0", bot.FONT: "1.0", bot.ROTATION: "0", bot.AUTO: "1"}
        self.device.settings = self.settings.copy
        self.device.write = self.settings.__setitem__

    def test_refuses_real_phone_and_unexpected_emulator(self):
        with patch.object(bot.Bot, "adb", return_value="Other\nOK") as adb:
            with self.assertRaises(ValueError):
                bot.Bot("phone", "Bot")
            adb.assert_not_called()
            with self.assertRaises(ValueError):
                bot.Bot("emulator-5554", "Bot")
            adb.assert_called_once_with("emu", "avd", "name")

    def test_preserves_other_services(self):
        other = "example.app/.Reader"
        enabled, flag = bot.talkback_settings(other, True)
        self.assertEqual(flag, "1")
        self.assertEqual(bot.talkback_settings(enabled, False), (other, "1"))
        self.assertEqual(bot.talkback_settings(bot.SERVICE, False), ("null", "0"))

    @patch("time.sleep")
    def test_session_can_be_recovered_after_interruption(self, _sleep):
        before = self.settings.copy()
        self.device.start()
        self.device.apply({bot.FONT: "2.0", bot.AUTO: "0", bot.ROTATION: "1"})
        with self.assertRaises(FileExistsError):
            self.device.start()
        self.device.restore()
        self.assertEqual(self.settings, before)
        self.assertFalse(self.backup.exists())

    @patch("time.sleep")
    def test_unsuccessful_restore_keeps_backup(self, _sleep):
        self.device.start()
        self.settings[bot.FONT] = "2.0"
        self.device.write = lambda *_: None
        with self.assertRaises(RuntimeError):
            self.device.restore()
        self.assertTrue(self.backup.exists())

    def test_no_touch_without_talkback(self):
        self.device.start()
        with patch.object(self.device, "adb") as adb:
            with self.assertRaises(RuntimeError):
                self.device.gesture("activate")
            adb.assert_not_called()
