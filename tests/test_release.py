import build
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
COLORS = "Amber Amethyst Cobalt Copper Crimson Lagoon Pine Rose Slate".split()

class ReleaseTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.temp.cleanup)
        cls.root = Path(cls.temp.name)
        cls.packages = cls.root / "packages"
        subprocess.run([sys.executable, str(ROOT/"build.py"), "--package", str(cls.packages)], check=True)
        cls.previous = cls.root/"previous"
        cls.previous.mkdir()
        original = cls.root/"original"
        original.mkdir()
        subprocess.run([sys.executable, str(ROOT/"build.py"), "--directory", str(original/"themes")], check=True)
        for mode in ("Helius", "Luna"):
            build.write_archive(cls.previous/f"monoyou-gnome-{mode.lower()}.tar.gz",
                                list((original/"themes").glob(f"MonoYou-{mode}-*")))
        build.write_archive(cls.previous/"workspace-preview-borders.tar.gz",
                            [ROOT/"extensions"/"workspace-preview-borders@monoyou.local"])
        cls.previous_assets = [{"name": p.name, "digest": "sha256:" + hashlib.sha256(p.read_bytes()).hexdigest()}
                               for p in cls.previous.glob("*.tar.gz")]
        (cls.packages/"SHA256SUMS").write_text("".join(f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.name}\n" for p in sorted(cls.packages.glob("*.tar.gz"))))
        cls.assets = [{"name": p.name, "digest": "sha256:" + hashlib.sha256(p.read_bytes()).hexdigest()} for p in cls.packages.glob("*.tar.gz")]
        cls.release = {"tag_name": "v2.0.0", "draft": False, "prerelease": False, "assets": cls.assets}
        cls.bin = cls.root/"bin"
        cls.bin.mkdir()
        curl = cls.bin/"curl"
        curl.write_text("""#!/usr/bin/env python3
import os,sys,shutil
from pathlib import Path
args=sys.argv[1:]
url=next(x for x in args if x.startswith('https://'))
target=args[args.index('-o')+1]
root=Path(os.environ['FIXTURE_ROOT'])
if url.endswith('/releases/latest/download/SHA256SUMS'):
    if (Path(os.environ['PACKAGE_DIR'])/'SHA256SUMS').is_file():
        print('302 https://github.com/edwardzerov2/monoyou-gnome/releases/download/v2.0.0/SHA256SUMS',end='')
    else:
        print('404 ',end='')
    raise SystemExit(0)
elif url.endswith('/releases/latest') or url.endswith('/releases/tags/v2.0.0'):
    if os.environ.get('DENY_API') == '1':
        print('403',end='')
        raise SystemExit(0)
    source=Path(os.environ['RELEASE_JSON'])
elif '/releases/download/v2.0.0/' in url:
    source=Path(os.environ['PACKAGE_DIR'])/url.rsplit('/',1)[-1]
    if source.name.endswith('.tar.gz'):
        with open(os.environ['DOWNLOAD_LOG'], 'a') as log:
            log.write(source.name + '\\n')
    if not source.is_file():
        print('404',end='')
        raise SystemExit(0)
else:
    raise SystemExit('Unexpected URL: '+url)
shutil.copyfile(source,target)
print('200',end='')
""")
        curl.chmod(0o755)

    def setUp(self):
        temp = tempfile.TemporaryDirectory(dir=self.root)
        self.addCleanup(temp.cleanup)
        self.work = Path(temp.name)
        self.meta = self.work/"release.json"
        self.meta.write_text(json.dumps(self.release, indent=2))
        self.data = self.work/"data"
        self.config = self.work/"config"
        self.state = self.work/"state"
        self.env = {**os.environ, "PATH": str(self.bin)+os.pathsep+os.environ["PATH"],
                    "FIXTURE_ROOT": str(self.root), "RELEASE_JSON": str(self.meta),
                    "PACKAGE_DIR": str(self.packages), "DOWNLOAD_LOG": str(self.work/"downloads"),
                    "XDG_DATA_HOME": str(self.data), "XDG_CONFIG_HOME": str(self.config),
                    "XDG_STATE_HOME": str(self.state)}

    def run_install(self, *args, check=True):
        return subprocess.run(["bash", str(ROOT/"install.sh"), *args], env=self.env,
                              check=check, capture_output=True, text=True)

    def test_archives(self):
        self.assertEqual({p.name for p in self.packages.glob("*.tar.gz")},
                         {f"monoyou-gnome-{c.lower()}.tar.gz" for c in COLORS})
        for c in COLORS:
            with tarfile.open(self.packages/f"monoyou-gnome-{c.lower()}.tar.gz") as tar:
                names = tar.getnames()
                self.assertEqual(len(set(names)), len(names))
                self.assertEqual({n.split("/")[0] for n in names}, {f"MonoYou-{mode}-{c}" for mode in ("Helius","Luna")})
                for mode in ("Helius","Luna"):
                    theme=f"MonoYou-{mode}-{c}"
                    for name in ("gtk-3.0/gtk.css", "gtk-4.0/gtk.css", "gnome-shell/gnome-shell.css"):
                        contents=tar.extractfile(theme+"/"+name).read().decode()
                        self.assertNotRegex(contents, r"\{\{[a-z0-9_]+\}\}")
        second=self.work/"second"
        subprocess.run([sys.executable,str(ROOT/"build.py"),"--package",str(second)],check=True)
        for p in self.packages.glob("*.tar.gz"):
            self.assertEqual(p.read_bytes(), (second/p.name).read_bytes())

    def test_selected_gtk_and_shell_and_inventory(self):
        self.run_install("-t","Luna","-c","Cobalt","--gtk-only")
        theme=self.data/"themes"/"MonoYou-Luna-Cobalt"
        self.assertTrue((theme/"gtk-4.0/gtk.css").is_file())
        self.assertFalse((theme/"gnome-shell").exists())
        self.run_install("-t","luna","-c","cobalt","--shell-only")
        self.assertTrue((theme/"gnome-shell/gnome-shell.css").is_file())
        self.assertIn("gtk-luna-cobalt",self.run_install("--inventory").stdout)
        self.assertIn("shell-luna-cobalt",self.run_install("--inventory").stdout)
        self.run_install("--operate","uninstall","gtk-luna-cobalt")
        self.assertFalse((theme/"gtk-4.0").exists())
        self.assertTrue((theme/"gnome-shell").exists())

    def test_override_and_restore(self):
        self.config.mkdir()
        target=self.config/"gtk-4.0"
        target.mkdir()
        (target/"gtk.css").write_text("original")
        self.run_install("-t","luna","-c","cobalt","--gtk-only","-l")
        self.assertNotEqual((target/"gtk.css").read_text(),"original")
        self.run_install("--override","restore")
        self.assertEqual((target/"gtk.css").read_text(),"original")

    def test_default_all_skips_override(self):
        self.run_install("-l")
        self.assertEqual(len(list((self.data/"themes").glob("MonoYou-*"))),18)
        self.assertEqual(len(list((self.data/"themes").glob("*/gnome-shell/gnome-shell.css"))),18)
        self.assertFalse(self.config.exists())

    def use_previous_release(self):
        self.env["PACKAGE_DIR"] = str(self.previous)
        self.meta.write_text(json.dumps({**self.release, "assets":self.previous_assets}, indent=2))

    def test_previous_mode_release(self):
        self.use_previous_release()
        self.run_install("-c","cobalt")
        self.assertEqual({p.name for p in (self.data/"themes").iterdir()}, {"MonoYou-Helius-Cobalt", "MonoYou-Luna-Cobalt"})
        self.assertEqual((self.work/"downloads").read_text().splitlines(), [
            "monoyou-gnome-helius.tar.gz", "monoyou-gnome-luna.tar.gz"])

    def test_single_pair_download(self):
        self.env["DENY_API"] = "1"
        self.run_install("-c","cobalt")
        self.assertEqual({p.name for p in (self.data/"themes").iterdir()}, {"MonoYou-Helius-Cobalt", "MonoYou-Luna-Cobalt"})
        self.assertEqual((self.work/"downloads").read_text().splitlines(), ["monoyou-gnome-cobalt.tar.gz"])

    def test_extension(self):
        self.use_previous_release()
        self.run_install("--operate","install","borders")
        self.assertTrue((self.data/"gnome-shell/extensions/workspace-preview-borders@monoyou.local/schemas/gschemas.compiled").is_file())

    def test_checksum_failure(self):
        import shutil
        broken = self.work/"packages"
        shutil.copytree(self.packages, broken)
        manifest = broken/"SHA256SUMS"
        lines = manifest.read_text().splitlines()
        manifest.write_text("\n".join("0"*64 + line[64:] if "slate" in line else line for line in lines)+"\n")
        self.env["PACKAGE_DIR"] = str(broken)
        result=self.run_install(check=False)
        self.assertNotEqual(result.returncode,0)
        self.assertIn("Checksum mismatch",result.stderr)
        self.assertFalse((self.data/"themes").exists())

    def test_incomplete_manifest(self):
        import shutil
        broken = self.work/"packages"
        shutil.copytree(self.packages, broken)
        manifest = broken/"SHA256SUMS"
        manifest.write_text(manifest.read_text().splitlines()[0]+"\n")
        self.env["PACKAGE_DIR"] = str(broken)
        result = self.run_install(check=False)
        self.assertNotEqual(result.returncode,0)
        self.assertFalse((self.data/"themes").exists())

if __name__ == "__main__":
    unittest.main()
