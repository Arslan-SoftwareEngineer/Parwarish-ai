#!/usr/bin/env python3
"""Builds the web app and publishes it to Firebase Hosting without the Firebase CLI.

  python3 tool/deploy_web.py ~/parwarish-key.json          therapist/admin portal, live site
  python3 tool/deploy_web.py ~/parwarish-key.json iphone   parent/child app, 7-day preview link
"""
import base64, gzip, hashlib, json, os, pathlib, subprocess, sys, tempfile, time
import urllib.error, urllib.parse, urllib.request

SITE = 'parwarish-ai'
API = os.environ.get('HOSTING_API', 'https://firebasehosting.googleapis.com/v1beta1')
ROOT = pathlib.Path(__file__).resolve().parent.parent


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


def main():
    if len(sys.argv) not in (2, 3) or (len(sys.argv) == 3 and sys.argv[2] != 'iphone'):
        sys.exit(__doc__)
    preview = len(sys.argv) == 3
    token = access_token(sys.argv[1])  # fail on a bad key before the slow build
    print('Signed in with the key file.')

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
        'headers': [{'glob': '**', 'headers': {'Cache-Control': 'no-cache'}}]}})['name']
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


if __name__ == '__main__':
    main()
