import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("model_setup", Path(__file__).resolve().parents[1] / "packaging/model_setup.py")
setup = importlib.util.module_from_spec(spec)
spec.loader.exec_module(setup)


class SetupTests(unittest.TestCase):
    def test_verified_download_reuse_and_duplicate_registration(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            item = dict(file='fixture.gguf', size=4, revision='rev', repo='test', digest=hashlib.sha256(b'GGUF').hexdigest())
            with patch.dict(setup.CATALOG, {"test": item}), patch.object(setup.subprocess, "run") as run:
                run.side_effect = lambda args, **kw: Path(args[-2]).write_bytes(b"GGUF")
                model = setup.download(root, "test")
                self.assertEqual(setup.download(root, "test"), model)
                run.assert_called_once()
                model.write_bytes(b"oops")
                with self.assertRaises(ValueError):
                    setup.download(root, "test")
            config = root / "config.json"
            config.write_text('{"models":[{"name":"old"}],"memory_budget_bytes":42}')
            setup.register(config, model)
            setup.register(config, model)
            data = json.loads(config.read_text())
            self.assertEqual(data["memory_budget_bytes"], 42)
            self.assertEqual([x["name"] for x in data["models"]], ["old", model.stem])

    def test_corrupt_download_is_removed(self):
        with tempfile.TemporaryDirectory() as folder, patch.object(setup.subprocess, "run") as run:
            run.side_effect = lambda args, **kw: Path(args[-2]).write_bytes(b"bad")
            with self.assertRaises(ValueError):
                setup.download(Path(folder), next(iter(setup.CATALOG)))
            self.assertFalse(list(Path(folder).iterdir()))

    def test_save_and_handoff_preserve_settings_and_deduplicate_roles(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            settings = root / "settings.json"
            settings.write_text('{"context": 4096}')
            role = next(iter(setup.CATALOG))
            request = dict(root=folder, roles={"chat":role, "agent":role, "coding":""},
                           speed=850, pipeline=False)
            with patch.object(setup, "SETTINGS", settings), patch.object(setup, "INBOX", root / "imports"):
                setup.execute(dict(request, action="save"))
                saved = json.loads(settings.read_text())
                self.assertEqual(saved["context"], 4096)
                self.assertEqual(saved["root"], folder)
                self.assertEqual(saved["model_read_mbps"], 850)
                transfer = Path(setup.execute(dict(request, action="handoff"))["path"])
                manifest = json.loads(transfer.read_text())
                self.assertEqual(manifest["roles"], saved["mode_models"])
                self.assertEqual(len(manifest["models"]), 1)
                self.assertEqual(set(manifest["roles"]), {"agent", "chat"})
                self.assertEqual(transfer.stat().st_mode & 0o777, 0o600)
                self.assertFalse(manifest["gpuPipeline"])

    def test_catalog_pins(self):
        for row in setup.CATALOG.values():
            self.assertRegex(row["digest"], r"^[a-f0-9]{64}$")
            self.assertRegex(row["revision"], r"^[a-f0-9]{40}$")
            self.assertEqual(Path(row["file"]).name, row["file"])
            self.assertTrue(setup.url(row).startswith("https://huggingface.co/"))

    @unittest.skipUnless(setup.sys.platform == "darwin", "F_NOCACHE requires macOS")
    def test_probe_cleanup(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            self.assertGreater(setup.measure(root, 4 * 1024**2)["speed"], 0)
            self.assertEqual(list(root.iterdir()), [])

    def test_skip_pipeline_never_registers(self):
        with tempfile.TemporaryDirectory() as folder:
            role = next(iter(setup.CATALOG))
            with patch.object(setup, "download"), patch.object(setup, "register") as register:
                setup.execute(dict(action="download", root=folder, roles={"chat":role}, pipeline=False, name=role))
                register.assert_not_called()
