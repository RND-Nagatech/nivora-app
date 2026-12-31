"""Generate and validate the static NIVORA site in legal/dist."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
subprocess.run([sys.executable, str(root / 'scripts/sync.py')], check=True)
flutter_project = root.parent if (root.parent / 'pubspec.yaml').is_file() else root.parent / 'flutter_apk'
subprocess.run(
    [
        'flutter', 'build', 'web', '--release', '--no-wasm-dry-run',
        '--target', 'lib/demo/main_demo.dart', '--base-href', '/flutter-demo/',
    ],
    cwd=flutter_project,
    check=True,
)
output = root / 'dist'
if output.exists():
    shutil.rmtree(output)
output.mkdir()
for name in ('index.html', 'landing.css', 'styles.css', 'site.js'):
    shutil.copy2(root / name, output / name)
for name in ('assets', 'syarat-dan-ketentuan', 'kebijakan-privasi', 'support', 'faq', 'hapus-akun'):
    shutil.copytree(root / name, output / name)
flutter_web = flutter_project / 'build/web'
shutil.copytree(flutter_web, output / 'flutter-demo')
flutter_index = output / 'flutter-demo/index.html'
flutter_index.write_text(
    flutter_index.read_text(encoding='utf-8').replace(
        '<base href="/flutter-demo/">', '<base href="./">'
    ),
    encoding='utf-8',
)


class References(HTMLParser):
    def __init__(self):
        super().__init__()
        self.ids = set()
        self.links = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if attrs.get('id'):
            self.ids.add(attrs['id'])
        for attr in ('href', 'src'):
            if attrs.get(attr):
                self.links.append(attrs[attr])


errors = []
pages = {}
for page in output.rglob('*.html'):
    parser = References()
    parser.feed(page.read_text(encoding='utf-8'))
    pages[page.resolve()] = parser
for page, parser in pages.items():
    for link in parser.links:
        url = urlsplit(link)
        if url.scheme or url.netloc:
            continue
        target = (page.parent / unquote(url.path)).resolve() if url.path else page
        if target.is_dir():
            target /= 'index.html'
        if not target.is_relative_to(output.resolve()) or not target.is_file():
            errors.append(f'{page.relative_to(output.resolve())}: {link}')
        elif url.fragment and target in pages and unquote(url.fragment) not in pages[target].ids:
            errors.append(f'{page.relative_to(output.resolve())}: {link}')
if errors:
    raise SystemExit('Tautan lokal tidak valid:\n' + '\n'.join(errors))
print(f'Build selesai: {len(pages)} halaman di {output}')
