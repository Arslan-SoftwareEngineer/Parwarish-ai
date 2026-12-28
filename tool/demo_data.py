#!/usr/bin/env python3
"""Fills the live database with one demo family for a presentation.

  python3 tool/demo_data.py ~/parwarish-key.json          add the family, or put it back as it was
  python3 tool/demo_data.py ~/parwarish-key.json remove   delete both children and their records

One parent with two children, Aayan (Mild) and Misaal (Moderate to Severe), who
did their activities on Friday 18 and Saturday 19 December 2026, and a report
from the therapist for each child and day. It asks for the parent's email and
password. The names, results and reports are made up for the presentation.
"""
import getpass, os, re, sys, urllib.parse
from deploy_web import SITE, access_token, send

FIRESTORE = os.environ.get('FIRESTORE_API', 'https://firestore.googleapis.com/v1')
ACCOUNTS = os.environ.get('ACCOUNTS_API', 'https://identitytoolkit.googleapis.com/v1') + f'/projects/{SITE}'
DB = f'projects/{SITE}/databases/(default)/documents'
FRI, SAT = '2026-12-18', '2026-12-19'


def game(ref, title, title_ur, prompt, prompt_ur):
    return {'ref': ref, 'type': 'game', 'game': ref, 'goalId': None, 'goalTitle': '', 'title': title, 'titleUr': title_ur,
            'prompt': prompt, 'promptUr': prompt_ur, 'tip': '', 'tipUr': '', 'interaction': 'touch', 'video': ''}


# Worded exactly as the app saves them (Activity in lib/data/models.dart).
ACTIVITIES = {a['ref']: a for a in [
    game('pack_bag', 'Pack Backpack Routine', 'سکول بیگ پیک کرنا', 'Sort essential school supplies and zip up your backpack!', 'سکول کا سامان درست طریقے سے بیگ میں پیک کریں!'),
    game('wh_questions_story', 'Story & Questions', 'کہانی اور سوالات', 'Order 3-step picture stories and answer Who, Where, When & Which questions!', 'کہانی کے کارڈز ترتیب سے لگائیں اور کون، کہاں، کب کے جواب دیں!'),
    game('brush_teeth', 'Brush Teeth Routine', 'دانت صاف کرنا', 'Scrub teeth quadrants clean until every tooth sparkles bright!', 'ٹوتھ برش سے دانتوں کو موتیوں کی طرح چمکائیں!'),
    game('fruit_merge', 'Fruit Merge', 'پھلوں کا ملاپ', 'Drag identical fruits together to merge them into bigger fruit!', 'ایک جیسے پھل ملا کر نیا مزیدار پھل بنائیں!'),
    game('wash_hands', 'Wash Hands Routine', 'ہاتھ دھونے کی روٹین', 'Wet, soap, scrub, rinse and dry your hands, one step at a time.', 'ہاتھ گیلے کریں، صابن لگائیں، رگڑیں، دھوئیں اور خشک کریں!'),
    game('pop_bubbles', 'Pop Bubbles', 'بلبلے پھوڑیں', 'Pop floating ocean bubbles with gentle musical chimes!', 'خوبصورت بلبلے پھوڑیں اور سریلی آوازیں سنیں!'),
    game('breathing_flower', 'Breathing Flower', 'کھلتا پھول', 'Follow the blooming lotus flower to breathe calmly and deeply!', 'پھول کے ساتھ لمبی اور پرسکون سانس لیں اور چھوڑیں!'),
    {'ref': 'g_06_03', 'type': 'goal', 'game': None, 'goalId': 'g_06_03', 'goalTitle': 'Self-Emotion Labeling', 'title': 'How do I feel?', 'titleUr': 'میں کیسا محسوس کر رہا ہوں؟',
     'prompt': 'How do you feel right now? Tell or show your grown-up.', 'promptUr': 'آپ ابھی کیسا محسوس کر رہے ہیں؟ اپنے بڑے کو بتائیں یا دکھائیں۔',
     'tip': 'Offer two choices, such as “happy or tired?”. Pointing or a gesture counts as an answer.', 'tipUr': 'دو انتخاب دیں، جیسے ”خوش یا تھکے ہوئے؟“۔ اشارہ بھی جواب ہے۔', 'interaction': 'practise', 'video': ''},
    {'ref': 'g_11_02', 'type': 'goal', 'game': None, 'goalId': 'g_11_02', 'goalTitle': 'Cup Drinking Without Spillage', 'title': 'Drink from my cup', 'titleUr': 'میرا کپ',
     'prompt': 'Hold the cup with two hands. Take a small sip.', 'promptUr': 'کپ دونوں ہاتھوں سے پکڑیں۔ ایک چھوٹا گھونٹ لیں۔',
     'tip': 'Fill the cup only a little so a spill is not a problem.', 'tipUr': 'کپ تھوڑا سا بھریں تاکہ گرنے سے مسئلہ نہ ہو۔', 'interaction': 'practise', 'video': ''},
]}

# (day, time of day, activity, finished at or None, seconds, extra tries)
CHILDREN = {
    'demo-aayan': ('Aayan', '2020-04-10', 'Mild', 'rocket', [
        (FRI, 'morning', 'brush_teeth', '09:20', 145, 1),
        (FRI, 'afternoon', 'wh_questions_story', '16:05', 230, 3),
        (SAT, 'morning', 'pack_bag', '10:10', 180, 0),
        (SAT, 'afternoon', 'g_06_03', '15:40', 120, 0),
        (SAT, 'evening', 'fruit_merge', None, 0, 0),
    ]),
    'demo-misaal': ('Misaal', '2021-08-22', 'Moderate to Severe', 'star', [
        (FRI, 'morning', 'wash_hands', '09:45', 260, 5),
        (FRI, 'afternoon', 'pop_bubbles', '16:30', 150, 0),
        (SAT, 'morning', 'g_11_02', '10:35', 190, 2),
        (SAT, 'evening', 'breathing_flower', None, 0, 0),
    ]),
}

# (child, day): sent at, mood, attention, communication, instructions, words to
# the parent, and for each activity the help needed and what the therapist saw.
REPORTS = {
    ('demo-aayan', FRI): ('17:20', 'happy', 'good', 'some', 'good', {
        'summary': 'Aayan finished both of his activities today. He was cheerful and stayed with each one until the end.',
        'strengths': 'He brushed every part of the teeth in order after one reminder. He put the story pictures in the right order by himself.',
        'concerns': 'Questions that start with "when" and "which" are still hard for him. He answered them after hearing the choices again.',
        'home': 'After a bedtime story, ask one "who" question and one "where" question. Give him time to think before you help.',
        'next': 'Story questions again, with a new story and only two choices for each "when" question.'},
        {'brush_teeth': ('little', 'He missed the back teeth at first. One spoken reminder was enough and he went back to them.'),
         'wh_questions_story': ('little', 'He told the story in his own words. He needed the "when" question read to him three times.')}),
    ('demo-aayan', SAT): ('17:45', 'calm', 'good', 'good', 'good', {
        'summary': 'Aayan did two of his three activities. He packed the school bag on his own for the first time this week.',
        'strengths': 'He checked the bag himself before closing it. He used the word "tired" to say how he felt.',
        'concerns': 'Fruit Merge was left for the evening and he did not get to it. Evenings may be too late for him.',
        'home': 'Let him pack his own school bag each night. Name each item with him and let him zip it up.',
        'next': 'Move the last game to the afternoon. Practise naming two feelings, happy and worried.'},
        {'pack_bag': ('alone', 'He picked every item without help and left the toys out.'),
         'g_06_03': ('little', 'He pointed to the tired face first, then said the word when asked again.'),
         'fruit_merge': ('', 'It was planned for the evening and he was already sleepy.')}),
    # Written without "he" or "she", so it is right for a boy or a girl.
    ('demo-misaal', FRI): ('17:35', 'calm', 'some', 'hard', 'some', {
        'summary': 'Misaal did both activities today with an adult close by. Hand washing needed a lot of help, and the bubbles were a favourite.',
        'strengths': 'Misaal kept popping bubbles until the end and looked up when called by name. The running water was not a problem this time.',
        'concerns': 'After the soap step Misaal stops and waits. Each next step has to be shown.',
        'home': 'Wash hands together before lunch. Do each step first, then let Misaal copy you. Use the same words every time.',
        'next': 'Hand washing again, with a picture for each step beside the sink.'},
        {'wash_hands': ('lots', 'Turned the tap on without help. Scrubbing and rinsing needed hand over hand help.'),
         'pop_bubbles': ('alone', 'Reached for the bubbles with both hands and smiled at the sound.')}),
    ('demo-misaal', SAT): ('18:05', 'tired', 'hard', 'some', 'some', {
        'summary': 'A shorter day for Misaal. We practised drinking from a cup and stopped before the breathing activity because Misaal was tired.',
        'strengths': 'Misaal held the cup with two hands, took four small sips, and gently pushed the cup away when finished.',
        'concerns': 'Some water spilled when the cup was more than half full. Sitting down for a second activity is still hard.',
        'home': 'Fill the cup only a little. Praise each sip. Stop while it is still fun.',
        'next': 'One short activity at a time, with a rest between them. Try the breathing flower in the morning.'},
        {'g_11_02': ('lots', 'Needed help to tip the cup slowly. Two of the sips were without help.'),
         'breathing_flower': ('', 'Misaal was tired and covered both eyes, so it was left for another day.')}),
}


def value(v):
    if isinstance(v, dict): return {'mapValue': {'fields': {k: value(x) for k, x in v.items()}}}
    if v is None: return {'nullValue': None}
    if isinstance(v, bool): return {'booleanValue': v}
    if isinstance(v, int): return {'integerValue': str(v)}
    if isinstance(v, list): return {'arrayValue': {'values': [value(x) for x in v]}}
    return {'stringValue': v}


def plain(doc):
    row = {k: next(iter(v.values())) for k, v in doc.get('fields', {}).items()}
    return {**row, 'path': doc['name'].split('/documents/')[1], 'id': doc['name'].split('/')[-1]}


def save(path, data):
    return {'update': {'name': f'{DB}/{path}', 'fields': {k: value(v) for k, v in data.items()}}}


def gone(path):
    return {'delete': f'{DB}/{path}'}


def commit(token, writes):
    if writes: send('POST', f'{FIRESTORE}/{DB}:commit', token, {'writes': writes})


def find(token, collection, field, wanted, parent=''):
    query = {'from': [{'collectionId': collection}], 'where': {'fieldFilter': {'field': {'fieldPath': field}, 'op': 'EQUAL', 'value': value(wanted)}}}
    rows = send('POST', f'{FIRESTORE}/{DB}{parent}:runQuery', token, {'structuredQuery': query})
    return [plain(r['document']) for r in rows if 'document' in r]


def records(token, child_id):
    """Everything saved under one child."""
    paths = []
    for sub in ('tasks', 'reviews'):
        reply = send('GET', f'{FIRESTORE}/{DB}/children/{child_id}/{sub}?pageSize=300', token)
        paths += [plain(d)['path'] for d in reply.get('documents', [])]
    return paths


def ask(question, default=''):
    answer = input(f'{question}{f" [{default}]" if default else ""}: ').strip() or default
    return answer or ask(question, default)


def pick_centre(token):
    centres = find(token, 'centres', 'status', 'approved')
    if not centres:
        sys.exit('There is no approved centre yet. Register a therapist on the website, approve the centre as admin, then run this again.')
    if len(centres) == 1:
        return centres[0]
    for n, c in enumerate(centres, 1):
        print(f'  {n}. {c["name"]}, {c.get("city", "")} ({c.get("therapistName", "")})')
    while True:
        n = ask('Which therapist will show these children? Number')
        if n.isdigit() and 1 <= int(n) <= len(centres):
            return centres[int(n) - 1]


def new_password(email):
    """The same basics as the sign-up screen."""
    while True:
        first = getpass.getpass('Choose a password for the parent (hidden while you type): ')
        if len(first) < 8 or not re.search('[A-Za-z]', first) or not re.search(r'\d', first):
            print('Use at least 8 characters, with a letter and a number.')
        elif first != getpass.getpass('Type it again: '):
            print('They do not match.')
        else:
            return first


def report(child_id, day, author):
    """A sent report, in the shape saveReview() in review_ops.dart gives it."""
    sent, mood, attention, communication, instructions, words, notes = REPORTS[child_id, day]
    rows = []
    for task_day, slot, ref, finished, seconds, tries in CHILDREN[child_id][4]:
        if task_day != day: continue
        a, (help_needed, note) = ACTIVITIES[ref], notes[ref]
        rows.append({'task': f'{day}_{slot}_{ref}', 'title': a['title'], 'titleUr': a['titleUr'], 'game': a['game'] or '', 'slot': slot, 'done': bool(finished),
                     'finishedAt': f'{day}T{finished}:00.000' if finished else '', 'seconds': seconds, 'tries': tries, 'help': help_needed, 'note': note})
    return {'date': day, **words, 'mood': mood, 'attention': attention, 'communication': communication, 'instructions': instructions,
            'activities': rows, 'author': author, 'published': True, 'updatedAt': f'{day}T{sent}:00.000'}


def pick_parent(token):
    while True:
        email = ask('Parent’s email (a new one, or a parent who already signed up)').lower()
        if re.fullmatch(r'[^@\s]+@[^@\s]+\.[^@\s]{2,}', email): break
        print('That is not an email address.')
    found = send('POST', f'{ACCOUNTS}/accounts:lookup', token, {'email': [email]}).get('users', [])
    if found:
        uid = found[0]['localId']
        if not found[0].get('emailVerified'):
            sys.exit('That account has not confirmed its email yet. Open the link in the email first, then run this again.')
        reply = send('POST', f'{FIRESTORE}/{DB}:batchGet', token, {'documents': [f'{DB}/users/{uid}']})
        old = next((plain(r['found']) for r in reply if 'found' in r), None)
        if old:
            if old['role'] != 'parent':
                sys.exit(f'{email} is a {old["role"]} account. Use a different email for the parent.')
            print(f'Using the existing parent {old["name"]}. Their password stays the same.')
            return uid, email, old['name'], old.get('phone', '')
        name = ask('Parent’s name')
    else:
        name = ask('Parent’s name')
        uid = send('POST', f'{ACCOUNTS}/accounts', token, {'email': email, 'password': new_password(email), 'displayName': name, 'emailVerified': True})['localId']
    phone = '03000000000'
    commit(token, [save(f'users/{uid}', {'role': 'parent', 'name': name, 'phone': phone, 'email': email, 'status': 'active', 'createdAt': '2026-12-17T10:00:00.000'})])
    return uid, email, name, phone


def add(token):
    centre = pick_centre(token)
    author = centre.get('therapistName') or 'Therapist'
    print(f'Centre: {centre["name"]}, reports from {author}')
    uid, email, name, phone = pick_parent(token)
    names = {c[0].lower() for c in CHILDREN.values()}
    same = [c['name'] for c in find(token, 'children', 'parentUid', uid) if c['id'] not in CHILDREN and c['name'].strip().lower() in names]
    if same:
        sys.exit(f'This parent already has {" and ".join(same)}. Remove that profile in the therapist portal first, or use another parent email.')
    for child_id, (child, dob, level, buddy, tasks) in CHILDREN.items():
        writes = [gone(p) for p in records(token, child_id)]
        writes.append(save(f'children/{child_id}', {
            'centreId': centre['id'], 'centreName': centre['name'], 'name': child, 'dob': dob, 'level': level,
            'parentUid': uid, 'parentName': name, 'parentPhone': phone, 'parentEmail': email, 'requestId': '', 'staffIds': [],
            'buddy': buddy, 'streak': 2, 'bestStreak': 2, 'lastDay': SAT, 'createdAt': '2026-12-17T10:30:00.000'}))
        for day, slot, ref, finished, seconds, tries in tasks:
            task = {**ACTIVITIES[ref], 'date': day, 'slot': slot, 'status': 'done' if finished else 'assigned', 'assignedBy': centre['id'], 'durationSec': seconds, 'struggles': tries}
            if finished: task['completedAt'] = f'{day}T{finished}:00.000'
            writes.append(save(f'children/{child_id}/tasks/{day}_{slot}_{ref}', task))
        reports = [day for owner, day in REPORTS if owner == child_id]
        writes += [save(f'children/{child_id}/reviews/{day}', report(child_id, day, author)) for day in reports]
        commit(token, writes)
        done = [t for t in tasks if t[3]]
        games = sum(ACTIVITIES[t[2]]['type'] == 'game' for t in done)
        print(f'{child} ({level}): {len(done)} of {len(tasks)} tasks done, {games} of them games, {len(reports)} reports sent.')
    print(f'Ready. Sign in as {email} in the app and open Analytics and Reports.')


def remove(token):
    centres = {c['centreId'] for i in CHILDREN for c in find(token, 'children', 'name', CHILDREN[i][0]) if c['id'] == i}
    for child_id in CHILDREN:
        shifts = [s['path'] for cid in centres for s in find(token, 'shifts', 'childId', child_id, f'/centres/{urllib.parse.quote(cid)}')]
        commit(token, [gone(p) for p in records(token, child_id) + shifts] + [gone(f'children/{child_id}')])
    print('Aayan and Misaal were removed. The parent account is still there.')


def main():
    if len(sys.argv) not in (2, 3) or (len(sys.argv) == 3 and sys.argv[2] != 'remove'):
        sys.exit(__doc__)
    if not os.path.exists(os.path.expanduser(sys.argv[1])):
        sys.exit(f'{sys.argv[1]} was not found. Make a new key in the Firebase console: Project settings, Service accounts, Generate new private key.')
    token = access_token(sys.argv[1])
    remove(token) if len(sys.argv) == 3 else add(token)


if __name__ == '__main__':
    try:
        main()
    except (KeyboardInterrupt, EOFError):
        sys.exit('\nStopped.')
