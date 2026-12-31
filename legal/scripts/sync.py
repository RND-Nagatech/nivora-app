"""Generate the legal website and bundled Flutter content from documents.json."""
import hashlib
import json
from html import escape
from pathlib import Path

root = Path(__file__).resolve().parents[1]
flutter_project = root.parent if (root.parent / 'pubspec.yaml').is_file() else root.parent / 'flutter_apk'
backend_project = flutter_project.parent / 'backend'
data = json.loads((root / 'documents.json').read_text())

# Cache-busting: query versi mengikuti isi file agar browser/CDN memuat
# ulang CSS/JS hanya ketika file berubah, bukan selamanya memakai versi lama.
def bust(path):
    return hashlib.sha256((root / path).read_bytes()).hexdigest()[:8]

styles_bust = bust('styles.css')
descriptions = {
    'syarat-dan-ketentuan': 'Ketentuan penggunaan layanan dan tanggung jawab pengguna.',
    'kebijakan-privasi': 'Pelajari bagaimana data Anda diproses dan pilihan yang tersedia.',
    'support': 'Temukan bantuan untuk akun dan penggunaan NIVORA.',
    'faq': 'Pertanyaan umum dan langkah penyelesaian penggunaan NIVORA.',
    'hapus-akun': 'Panduan menghapus akun dan data usaha Anda.',
}


def link(doc, prefix, current=None):
    active = ' aria-current="page"' if doc['slug'] == current else ''
    return f'<a href="{prefix}{doc["slug"]}/"{active}>{escape(doc["title"])}</a>'


def page(title, body, prefix, current=None):
    nav = ''.join(link(d, prefix, current) for d in data['documents'])
    home = '../' if current else './'
    return f'''<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#e3f2e9">
<title>{escape(title)} · NIVORA</title>
<link rel="icon" type="image/png" sizes="32x32" href="{prefix}assets/favicon-32.png">
<link rel="icon" type="image/png" sizes="64x64" href="{prefix}assets/favicon-64.png">
<link rel="stylesheet" href="{prefix}styles.css?v={styles_bust}">
</head>
<body id="top">
<a class="skip" href="#content">Lewati ke konten</a>
<header class="site-header"><div class="nav-inner">
<a class="brand" href="{home}"><img src="{prefix}assets/logo.png" alt=""><strong>NIVORA</strong></a>
<nav aria-label="Dokumen legal">{nav}</nav>
</div></header>
<main id="content">{body}</main>
<footer><div class="footer-inner"><span>NIVORA · Dokumen {escape(data['version'])}</span><a href="#top">Kembali ke atas ↑</a></div></footer>
</body></html>
'''


def hero(title, description, prefix):
    return f'''<section class="hero">
<div><p class="eyebrow">Pusat legal &amp; bantuan</p><h1>{escape(title)}</h1>
<p class="lead">{escape(description)}</p><span class="version">Dokumen {escape(data['version'])}</span></div>
<div class="emblem" aria-hidden="true"><img src="{prefix}assets/logo.png" alt=""></div>
</section>'''


for doc in data['documents']:
    slug = doc['slug']
    is_faq = slug == 'faq'
    sections = ''.join(
        (f'<section id="bagian-{i}" class="faq-q"><span class="number">Q</span>'
         if is_faq else
         f'<section id="bagian-{i}"><span class="number">{i:02}</span>') +
        f'<h2>{escape(section["title"])}</h2><p>{escape(section["body"])}</p></section>'
        for i, section in enumerate(doc['sections'], 1)
    )
    toc = ''.join(
        f'<a href="#bagian-{i}">{escape(section["title"])}</a>'
        for i, section in enumerate(doc['sections'], 1)
    )
    contact = ''
    if slug in ('support', 'faq', 'hapus-akun'):
        c = data['contact']
        heading = 'Masih butuh bantuan?' if is_faq else 'Kontak dukungan'
        contact = (f'<section><h2>{heading}</h2><p>'
                   f'<a href="mailto:{escape(c["email"])}">{escape(c["email"])}</a><br>'
                   f'<a href="tel:{escape(c["phone"].replace(" ", ""))}">{escape(c["phone"])}</a><br>'
                   f'{escape(c["address"])}</p></section>')
    related = ''.join(link(d, '../') for d in data['documents'] if d['slug'] != slug)
    body = (hero(doc['title'], descriptions[slug], '../') +
            f'<div class="layout"><aside><h2>Dalam halaman ini</h2><nav aria-label="Daftar isi">{toc}</nav></aside>'
            f'<article>{sections}{contact}<div class="related"><h2>Dokumen lainnya</h2>'
            f'<div class="links">{related}</div></div></article></div>')
    (root / slug / 'index.html').write_text(page(doc['title'], body, '../', slug))

# The marketing homepage is maintained separately from the generated legal pages.
home = (root / 'templates/home.html').read_text()
home = home.replace('{{SUPPORT_EMAIL}}', escape(data['contact']['email'], quote=True))
home = home.replace('href="landing.css"', f'href="landing.css?v={bust("landing.css")}"')
home = home.replace('src="site.js"', f'src="site.js?v={bust("site.js")}"')
(root / 'index.html').write_text(home)
(flutter_project / 'assets/legal/documents.json').write_text((root / 'documents.json').read_text())

version = data['version']
if not isinstance(version, str) or not version.isalnum() or len(version) > 32:
    raise ValueError('Versi legal harus alfanumerik, maksimal 32 karakter')
(backend_project / 'src/modules/auth/legal-version.ts').write_text(
    f"// Generated by legal/scripts/sync.py\nexport const LEGAL_VERSION = '{version}';\n")
(flutter_project / 'lib/utils/legal_version.dart').write_text(
    f"// Generated by legal/scripts/sync.py\nconst legalVersion = '{version}';\n")
