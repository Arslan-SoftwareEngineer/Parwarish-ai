#!/usr/bin/env python3
"""Deletes every user except the admins, one therapist and one parent.

  python3 tool/clean_users.py ~/parwarish-key.json "Dr. Aamir"

Keeps the therapist with that name, the parent of the demo children and every
admin. It first shows who stays and who goes. Nothing is deleted until you type
DELETE, and a backup file of the deleted records is saved before that happens.
"""
import datetime, json, os, pathlib, re, sys
from deploy_web import access_token, send
from demo_data import ACCOUNTS, CHILDREN, DB, FIRESTORE, commit, gone, plain, value

LIMIT = 400  # Firestore takes up to 500 changes at a time.


def rows(token, path):
    """Every document in a collection, with its raw form kept for the backup."""
    out, page = [], ''
    while True:
        reply = send('GET', f'{FIRESTORE}/{DB}/{path}?pageSize=300{page}', token)
        out += [{**plain(d), 'raw': d} for d in reply.get('documents', [])]
        if not reply.get('nextPageToken'):
            return out
        page = '&pageToken=' + reply['nextPageToken']


def sign_ins(token):
    out, page = [], ''
    while True:
        reply = send('GET', f'{ACCOUNTS}/accounts:batchGet?maxResults=500{page}', token)
        out += reply.get('users', [])
        if not reply.get('nextPageToken') or not reply.get('users'):
            return out
        page = '&nextPageToken=' + reply['nextPageToken']


def staff_ids(child):
    return [v.get('stringValue') for v in child['raw'].get('fields', {}).get('staffIds', {}).get('arrayValue', {}).get('values', [])]


def label(user):
    return f'{user.get("role", "no role"):<10} {user.get("name", "No name")} ({user.get("email", "no email")})'


def choose(question, options):
    for n, u in enumerate(options, 1):
        print(f'  {n}. {label(u)}')
    while True:
        n = input(f'{question} Number: ').strip()
        if n.isdigit() and 1 <= int(n) <= len(options):
            return options[int(n) - 1]


def find_therapist(users, name):
    everyone = [u for u in users if u.get('role') == 'therapist']
    words = [w for w in re.findall(r'\w+', name.lower()) if w not in ('dr', 'doctor')]
    found = [u for u in everyone if words and all(w in u.get('name', '').lower() for w in words)]
    if len(found) == 1:
        return found[0]
    if not everyone:
        sys.exit('There are no therapist accounts, so nothing was deleted.')
    print(f'{"Several therapists match" if found else "No therapist is called"} “{name}”.')
    return choose('Which therapist stays?', found or everyone)


def find_parent(users, children):
    demo = {c.get('parentUid') for c in children if c['id'] in CHILDREN}
    found = [u for u in users if u['id'] in demo and u.get('role') == 'parent']
    if len(found) == 1:
        return found[0]
    parents = [u for u in users if u.get('role') == 'parent']
    if not parents:
        sys.exit('There are no parent accounts, so nothing was deleted. Run tool/demo_data.py first.')
    print('The demo children were not found.')
    return choose('Which parent stays?', parents)


def plan(token, name):
    users, children = rows(token, 'users'), rows(token, 'children')
    admins = [u for u in users if u.get('role') == 'admin']
    if not admins:
        sys.exit('No admin account was found, so nothing was deleted.')
    therapist, parent = find_therapist(users, name), find_parent(users, children)
    cid = therapist['id']
    kept = {u['id'] for u in admins} | {cid, parent['id']}
    centre = next((c for c in rows(token, 'centres') if c['id'] == cid), None)
    if not centre:
        sys.exit(f'{therapist["name"]} has not set up a centre yet, so the children would have nowhere to go. Nothing was deleted.')

    drop, writes = [], []
    # The parent's children stay, and move over if their centre is going. A
    # child still waiting for a parent at the therapist's centre stays too.
    stay = [c for c in children if c.get('parentUid') == parent['id'] or (c['centreId'] == cid and not c.get('parentUid'))]
    leave = [c for c in children if c not in stay]
    moved = [c for c in stay if c['centreId'] != cid]
    for c in leave:
        drop += [c] + rows(token, f'children/{c["id"]}/tasks') + rows(token, f'children/{c["id"]}/reviews')
    for c in stay:
        change = {}
        if c in moved:
            change = {'centreId': cid, 'centreName': centre['name']}
        if set(staff_ids(c)) - kept:
            change['staffIds'] = [s for s in staff_ids(c) if s in kept]
        if change:
            writes.append({'update': {'name': f'{DB}/children/{c["id"]}', 'fields': {k: value(v) for k, v in change.items()}}, 'updateMask': {'fieldPaths': list(change)}})

    gone_children = {c['id'] for c in leave}
    for c in rows(token, 'centres'):
        for part in ('staff', 'activities', 'shifts'):
            for r in rows(token, f'centres/{c["id"]}/{part}'):
                if c['id'] != cid or (part == 'staff' and r['id'] not in kept) or (part == 'shifts' and (r.get('staffId') not in kept or r.get('childId') in gone_children)):
                    drop.append(r)
        if c['id'] != cid: drop.append(c)
    drop += [v for v in rows(token, 'verifications') if v['id'] != cid]
    drop += [r for r in rows(token, 'requests') if r.get('parentUid') not in kept or r.get('centreId') != cid]
    drop += [i for i in rows(token, 'staffInvites') if i.get('centreId') != cid]
    drop += rows(token, 'childInvites')  # link codes, which the app no longer uses
    leaving = [u for u in users if u['id'] not in kept]
    for u in leaving:
        drop += rows(token, f'users/{u["id"]}/notes') + [u]  # the profile goes last
    logins = [a for a in sign_ins(token) if a['localId'] not in kept]
    return admins, therapist, parent, centre, stay, moved, leave, leaving, drop, writes, logins


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    if not os.path.exists(os.path.expanduser(sys.argv[1])):
        sys.exit(f'{sys.argv[1]} was not found. Make a new key in the Firebase console: Project settings, Service accounts, Generate new private key.')
    token = access_token(sys.argv[1])
    admins, therapist, parent, centre, stay, moved, leave, leaving, drop, writes, logins = plan(token, sys.argv[2])

    print('\nSTAYS')
    for u in [*admins, therapist, parent]: print('  ' + label(u))
    print(f'  children   {", ".join(c["name"] for c in stay) or "none"}')
    if moved: print(f'  {" and ".join(c["name"] for c in moved)} will move to {centre["name"]}, {therapist["name"]}’s centre.')
    if centre.get('status') != 'approved': print(f'  Note: {centre["name"]} is not approved yet. Approve it as admin.')
    print('\nDELETED FOR GOOD')
    for u in leaving: print('  ' + label(u))
    if leave: print(f'  children   {", ".join(c["name"] for c in leave)}')
    profiles = {u['id'] for u in leaving}
    extra = [a for a in logins if a['localId'] not in profiles]
    for a in extra: print(f'  sign-in only, no profile: {a.get("email", a["localId"])}')
    if not drop and not writes and not logins:
        return print('  Nothing. Only these accounts exist already.')
    print(f'  {len(drop)} records in total, counting tasks, reviews, requests and messages.')
    print(f'  {len(logins)} sign-ins, so those emails can no longer log in. They can sign up again.')
    if input('\nType DELETE to go ahead, or press Enter to stop: ').strip() != 'DELETE':
        return print('Stopped. Nothing was changed.')

    if drop:
        stamp = datetime.datetime.now().strftime('%Y-%m-%d-%H%M%S')
        backup = pathlib.Path.home() / f'parwarish-deleted-{stamp}.json'
        with open(os.open(backup, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'w', encoding='utf8') as f:
            json.dump([r['raw'] for r in drop], f, ensure_ascii=False)
        print(f'Backup saved: {backup}. It holds personal details, so do not share it.')
    changes = writes + [gone(r['path']) for r in drop]
    for i in range(0, len(changes), LIMIT):
        commit(token, changes[i:i + LIMIT])
    if logins:
        reply = send('POST', f'{ACCOUNTS}/accounts:batchDelete', token, {'localIds': [a['localId'] for a in logins], 'force': True})
        for e in reply.get('errors', []): print('This sign-in could not be deleted:', e)
    left = rows(token, 'users')
    print('\nDone. Accounts that exist now:')
    for u in left: print('  ' + label(u))


if __name__ == '__main__':
    try:
        main()
    except (KeyboardInterrupt, EOFError):
        sys.exit('\nStopped.')
