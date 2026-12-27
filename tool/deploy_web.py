#!/usr/bin/env python3
"""Publishes to Firebase without the Firebase CLI.

  python3 tool/deploy_web.py ~/parwarish-key.json          therapist/admin portal, live site
  python3 tool/deploy_web.py ~/parwarish-key.json iphone   parent/child app, 7-day preview link
  python3 tool/deploy_web.py ~/parwarish-key.json rules    database rules (firestore.rules)
  python3 tool/deploy_web.py ~/parwarish-key.json all      rules, then portal, then the iPhone link
"""
import base64, gzip, hashlib, json, os, pathlib, subprocess, sys, tempfile, time
import urllib.error, urllib.parse, urllib.request

SITE = 'parwarish-ai'
API = os.environ.get('HOSTING_API', 'https://firebasehosting.googleapis.com/v1beta1')
RULES_API = os.environ.get('RULES_API', 'https://firebaserules.googleapis.com/v1')
ROOT = pathlib.Path(__file__).resolve().parent.parent

# Sent with every page. Same list as firebase.json and vercel.json.
SECURITY_HEADERS = {
    'X-Frame-Options': 'SAMEORIGIN',
    'Content-Security-Policy': "frame-ancestors 'self'; object-src 'none'; base-uri 'self'",
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'strict-origin-when-cross-origin',
    'Permissions-Policy': 'camera=(self), microphone=(self), geolocation=(), payment=(), usb=()',
}
# Everything except /__/..., where Firebase serves its own sign-in pages.
OWN_PAGES = r'^/($|[^_].*|_$|_[^_].*)'


def send(method, url, token=None, body=None, raw=None, kind='application/json'):
    data = raw if raw is not None else None if body is None else json.dumps(body).encode()
    headers = {'Content-Type': kind}
    if token:
        headers['Authorization'] = f'Bearer {token}'
    request = urllib.request.Request(url, data=data, method=method, headers=headers)
    for attempt in (1, 2, 3):
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                text = response.read()
                return json.loads(text) if text.strip() else {}
        except urllib.error.HTTPError as e:
            if e.code == 409:
                return None  # already exists
            sys.exit(f'{method} {url.split("?")[0]} failed: HTTP {e.code}\n{e.read().decode()[:600]}')
        except (urllib.error.URLError, TimeoutError, ConnectionError) as e:
            if attempt == 3:
                sys.exit(f'Could not reach {urllib.parse.urlsplit(url).netloc}: {e}')
            time.sleep(3)


def access_token(key_file):
    key = json.loads(pathlib.Path(key_file).expanduser().read_text())
    part = lambda o: base64.urlsafe_b64encode(json.dumps(o).encode()).rstrip(b'=')
    now = int(time.time())
    unsigned = part({'alg': 'RS256', 'typ': 'JWT'}) + b'.' + part({
        'iss': key['client_email'], 'aud': key['token_uri'], 'iat': now, 'exp': now + 3600,
        'scope': 'https://www.googleapis.com/auth/cloud-platform'})
    with tempfile.TemporaryDirectory() as tmp:  # readable by this user only
        pem = pathlib.Path(tmp, 'k.pem')
        pem.write_text(key['private_key'])
        signature = subprocess.run(['openssl', 'dgst', '-sha256', '-sign', str(pem)],
                                   input=unsigned, capture_output=True, check=True).stdout
    assertion = unsigned + b'.' + base64.urlsafe_b64encode(signature).rstrip(b'=')
    form = urllib.parse.urlencode({'grant_type': 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                                   'assertion': assertion.decode()}).encode()
    return send('POST', key['token_uri'], raw=form, kind='application/x-www-form-urlencoded')['access_token']


def publish_rules(token):
    """Firebase checks the file first; a mistake in it leaves the live rules as they are."""
    source = {'files': [{'name': 'firestore.rules', 'content': (ROOT / 'firestore.rules').read_text()}]}
    ruleset = send('POST', f'{RULES_API}/projects/{SITE}/rulesets', token, {'source': source})['name']
    release = f'projects/{SITE}/releases/cloud.firestore'
    send('PATCH', f'{RULES_API}/{release}', token, {'release': {'name': release, 'rulesetName': ruleset}})
    live = send('GET', f'{RULES_API}/{release}', token)['rulesetName']
    if live != ruleset:
        sys.exit('The rules were uploaded but are not live. Paste firestore.rules in the Firebase console.')
    print('Database rules are live. They can take a minute to reach everyone.')


def publish_site(token, preview):
    target = 'lib/main_phone_web.dart' if preview else 'lib/main_web.dart'
    if not os.environ.get('SKIP_BUILD'):
        subprocess.run(['flutter', 'build', 'web', '--release', '--no-wasm-dry-run', '-t', target], cwd=ROOT, check=True)

    out = ROOT / 'build' / 'web'
    files, blobs = {}, {}
    for f in sorted(out.rglob('*')):
        rel = f.relative_to(out)
        if f.is_file() and not any(p.startswith('.') for p in rel.parts):
            packed = gzip.compress(f.read_bytes(), mtime=0)
            digest = hashlib.sha256(packed).hexdigest()
            files['/' + rel.as_posix()] = digest
            blobs[digest] = packed
    if '/index.html' not in files:
        sys.exit('build/web has no index.html, so nothing was published.')

    site = f'{API}/sites/{SITE}'
    version = send('POST', f'{site}/versions', token, {'config': {
        'rewrites': [{'glob': '**', 'path': '/index.html'}],
        # Hosting's default lets browsers keep old files for an hour.
        'headers': [{'glob': '**', 'headers': {'Cache-Control': 'no-cache'}},
                    {'regex': OWN_PAGES, 'headers': SECURITY_HEADERS}]}})['name']
    wanted = send('POST', f'{API}/{version}:populateFiles', token, {'files': files})
    missing = wanted.get('uploadRequiredHashes', [])
    for n, digest in enumerate(missing, 1):
        print(f'\rUploading {n}/{len(missing)}', end='', flush=True)
        send('POST', f'{wanted["uploadUrl"]}/{digest}', token, raw=blobs[digest], kind='application/octet-stream')
    print()
    send('PATCH', f'{API}/{version}?update_mask=status', token, {'status': 'FINALIZED'})

    release = site
    address = f'https://{SITE}.web.app'
    if preview:
        release = f'{site}/channels/iphone'
        send('POST', f'{site}/channels?channelId=iphone', token, {'ttl': '604800s'})
        address = send('GET', release, token)['url']
    send('POST', f'{release}/releases?versionName={urllib.parse.quote(version, safe="")}', token, {})
    print(f'Published: {address}')


def main():
    mode = sys.argv[2] if len(sys.argv) == 3 else 'portal'
    if len(sys.argv) not in (2, 3) or mode not in ('portal', 'iphone', 'rules', 'all'):
        sys.exit(__doc__)
    token = access_token(sys.argv[1])  # fail on a bad key before the slow build
    print('Signed in with the key file.')
    # The new app needs the new rules, so they always go first.
    if mode in ('rules', 'all'):
        publish_rules(token)
    if mode in ('portal', 'all'):
        publish_site(token, preview=False)
    if mode in ('iphone', 'all'):
        publish_site(token, preview=True)


if __name__ == '__main__':
    main()
