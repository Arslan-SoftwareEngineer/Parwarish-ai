// Attacks the Firestore rules on the local emulator, the way someone with a
// changed app or a script would. No packages needed:
//   firebase emulators:exec --only firestore --project demo-parwarish "node tool/rules_test.mjs"
const PROJECT = 'demo-parwarish';
const HOST = process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080';
const DB = `projects/${PROJECT}/databases/(default)/documents`;
const ROOT = `http://${HOST}/v1/${DB}`;
const SERVER_TIME = Symbol('server time');

const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
function person(uid, { verified = true } = {}) {
  const now = Math.floor(Date.now() / 1000);
  return `${b64({ alg: 'none', typ: 'JWT' })}.${b64({
    sub: uid, user_id: uid, email: `${uid}@test.pk`, email_verified: verified, aud: PROJECT,
    iss: `https://securetoken.google.com/${PROJECT}`, iat: now, exp: now + 3600,
    firebase: { sign_in_provider: 'password' },
  })}.`;
}
const value = (v) =>
  Array.isArray(v) ? { arrayValue: { values: v.map(value) } }
  : typeof v === 'boolean' ? { booleanValue: v }
  : typeof v === 'number' ? { integerValue: String(v) }
  : v && typeof v === 'object' ? { mapValue: { fields: Object.fromEntries(Object.entries(v).map(([k, x]) => [k, value(x)])) } }
  : { stringValue: v };

async function call(token, method, url, body) {
  const res = await fetch(url, { method, headers: { ...(token && { Authorization: `Bearer ${token}` }), 'Content-Type': 'application/json' }, body: body && JSON.stringify(body) });
  return { status: res.status, text: await res.text() };
}
const get = (t, path) => call(t, 'GET', `${ROOT}/${path}`);
const save = (path, data, merge = false) => {
  const plain = Object.entries(data).filter(([, v]) => v !== SERVER_TIME);
  const stamped = Object.entries(data).filter(([, v]) => v === SERVER_TIME);
  return {
    update: { name: `${DB}/${path}`, fields: Object.fromEntries(plain.map(([k, v]) => [k, value(v)])) },
    ...(merge && { updateMask: { fieldPaths: plain.map(([k]) => k) } }),
    ...(stamped.length && { updateTransforms: stamped.map(([k]) => ({ fieldPath: k, setToServerValue: 'REQUEST_TIME' })) }),
  };
};
const gone = (path) => ({ delete: `${DB}/${path}` });
const commit = (t, ...writes) => call(t, 'POST', `${ROOT}:commit`, { writes });
const set = (t, path, data) => commit(t, save(path, data));
const merge = (t, path, data) => commit(t, save(path, data, true));
const del = (t, path) => commit(t, gone(path));
function list(t, path, where = {}) {
  const cut = path.lastIndexOf('/');
  const filters = Object.entries(where).map(([k, v]) => ({ fieldFilter: { field: { fieldPath: k }, op: 'EQUAL', value: value(v) } }));
  const query = { from: [{ collectionId: path.slice(cut + 1) }] };
  if (filters.length) query.where = filters.length === 1 ? filters[0] : { compositeFilter: { op: 'AND', filters } };
  return call(t, 'POST', `${ROOT}${cut < 0 ? '' : `/${path.slice(0, cut)}`}:runQuery`, { structuredQuery: query });
}

let passed = 0;
const failed = [];
async function check(want, name, request) {
  const { status, text } = await request;
  // A missing document still means the rules allowed the read.
  const got = status === 403 ? 'deny' : status === 200 || status === 404 ? 'allow' : `HTTP ${status}`;
  if (got === want) passed++;
  else failed.push(`${name}: expected ${want}, got ${got}\n    ${text.replace(/\s+/g, ' ').slice(0, 300)}`);
}
const allow = (name, request) => check('allow', name, request);
const deny = (name, request) => check('deny', name, request);

const [admin, doc, doc2, mum, dad, nurse, faker] = ['admin', 'doc', 'doc2', 'mum', 'dad', 'nurse', 'faker'].map((u) => person(u));
const AT = '2026-01-01T10:00:00';
const user = (uid, role, extra = {}) => ({ role, name: `Name ${uid === 'x' ? '' : 'Person'}`, phone: '03001234567', email: `${uid}@test.pk`, status: 'active', createdAt: AT, ...extra });
const seed = (path, data) => set('owner', path, data);

await seed('users/admin', user('admin', 'admin'));

// ---------------------------------------------------------------- accounts
await allow('new person reads own missing profile', get(mum, 'users/mum'));
await allow('unverified person can create a profile', set(person('mum', { verified: false }), 'users/mum', user('mum', 'parent')));
await allow('second parent', set(dad, 'users/dad', user('dad', 'parent')));
await allow('therapist signs up', set(doc, 'users/doc', user('doc', 'therapist')));
await allow('second therapist signs up', set(doc2, 'users/doc2', user('doc2', 'therapist')));
await allow('future staff signs up', set(nurse, 'users/nurse', user('nurse', 'parent')));
await deny('nobody can sign up as admin', set(faker, 'users/faker', user('faker', 'admin')));
await deny('staff without an invitation', set(faker, 'users/faker', user('faker', 'staff', { centreId: 'doc' })));
await deny('parent cannot attach itself to a centre', set(faker, 'users/faker', user('faker', 'parent', { centreId: 'doc' })));
await deny('profile with someone else’s email', set(faker, 'users/faker', user('faker', 'parent', { email: 'mum@test.pk' })));
await deny('profile with hidden extra fields', set(faker, 'users/faker', user('faker', 'parent', { isAdmin: true })));
await deny('profile with a bad phone', set(faker, 'users/faker', user('faker', 'parent', { phone: 'call me' })));
await deny('profile with a huge name', set(faker, 'users/faker', user('faker', 'parent', { name: 'x'.repeat(5000) })));
await deny('creating another person’s profile', set(faker, 'users/dave', user('dave', 'parent')));
await allow('parent changes name and phone', merge(mum, 'users/mum', { name: 'Ayesha', phone: '+923001234567' }));
await deny('therapist cannot change a checked name', merge(doc, 'users/doc', { name: 'Someone Else' }));
await deny('parent cannot turn into therapist', merge(mum, 'users/mum', { role: 'therapist' }));
await deny('parent cannot turn into admin', merge(mum, 'users/mum', { role: 'admin' }));
await deny('parent cannot read another profile', get(mum, 'users/doc'));
await deny('parent cannot list people', list(mum, 'users'));
await deny('signed out person reads nothing', call('', 'GET', `${ROOT}/users/mum`));

// ------------------------------------------------------------ verification
const centre = { name: 'Centre', city: 'Rawalpindi', therapistName: 'Name Person', status: 'pending', reason: '' };
const details = { therapistName: 'Name Person', email: 'doc@test.pk', centreName: 'Centre', council: 'AHPC', regNo: 'A1234', certificate: '', status: 'pending', submittedAt: AT };
await deny('unverified email cannot submit a centre', commit(person('doc', { verified: false }), save('verifications/doc', details), save('centres/doc', centre)));
await deny('therapist cannot start approved', set(doc, 'centres/doc', { ...centre, status: 'approved' }));
await deny('therapist cannot use another name', set(doc, 'centres/doc', { ...centre, therapistName: 'Dr Famous' }));
await deny('unknown council', set(doc, 'verifications/doc', { ...details, council: 'XYZ' }));
await deny('oversized certificate', set(doc, 'verifications/doc', { ...details, certificate: 'x'.repeat(900001) }));
await allow('therapist submits details', commit(doc, save('verifications/doc', details), save('centres/doc', centre)));
await deny('details cannot change while being checked', set(doc, 'verifications/doc', { ...details, regNo: 'B9999' }));
await deny('therapist cannot approve itself', merge(doc, 'centres/doc', { status: 'approved' }));
await deny('parent cannot approve a centre', merge(mum, 'centres/doc', { status: 'approved' }));
await deny('parent cannot see a waiting centre', get(mum, 'centres/doc'));
await deny('parent cannot read registration details', get(mum, 'verifications/doc'));
const child = { centreId: 'doc', centreName: 'Centre', name: 'Kid', dob: '2020-01-01', level: 'Mild', parentUid: '', parentName: 'Her Mum', parentPhone: '', parentEmail: 'mum@test.pk', requestId: '', staffIds: [], buddy: '', streak: 0, bestStreak: 0, lastDay: '', createdAt: AT };
const invite = { centreId: 'doc', name: 'Hira Khan', phone: '03111234567', title: 'Aide', email: 'nurse@test.pk' };
await deny('unapproved therapist cannot add a child', set(doc, 'children/early', child));
await deny('unapproved therapist cannot invite staff', set(doc, 'staffInvites/nurse@test.pk', invite));
await deny('unapproved therapist cannot probe invitations', get(doc, 'staffInvites/nurse@test.pk'));
const log = (by, role, extra = {}) => ({ by, byName: 'Name', role, action: 'centre_approved', target: 'doc', detail: 'Centre', at: SERVER_TIME, ...extra });
await allow('admin approves with a log entry', commit(admin, save('centres/doc', { status: 'approved', reason: '' }, true), save('verifications/doc', { status: 'approved', reason: '' }, true), save('audit/a1', log('admin', 'admin'))));
await deny('approved details cannot be rewritten', set(doc, 'verifications/doc', { ...details, regNo: 'B9999' }));
await deny('admin cannot rename a centre', merge(admin, 'centres/doc', { name: 'Other' }));

// ---------------------------------------------------------------- the log
await allow('admin reads the log', list(admin, 'audit'));
await deny('therapist cannot read the log', get(doc, 'audit/a1'));
await deny('admin cannot edit the log', merge(admin, 'audit/a1', { detail: 'nothing' }));
await deny('admin cannot delete from the log', del(admin, 'audit/a1'));
await deny('log entry in another name', set(doc, 'audit/a2', log('admin', 'admin')));
await deny('log entry with a false role', set(doc, 'audit/a2', log('doc', 'admin')));
await deny('log entry with a chosen time', set(doc, 'audit/a2', log('doc', 'therapist', { at: AT })));
await deny('parents do not write to the log', set(mum, 'audit/a2', log('mum', 'parent')));

// --------------------------------------------------------------- requests
const request = { parentUid: 'mum', parentName: 'Ayesha', parentEmail: 'mum@test.pk', parentPhone: '+923001234567', centreId: 'doc', centreName: 'Centre', childName: 'Ali', dob: '2020-01-01', notes: '', status: 'pending', reason: '', createdAt: AT };
await allow('parent lists approved centres', list(mum, 'centres', { status: 'approved' }));
await deny('parent cannot list all centres', list(mum, 'centres'));
await deny('unverified parent cannot send a request', set(person('mum', { verified: false }), 'requests/r1', request));
await allow('parent sends a request', set(mum, 'requests/r1', request));
await allow('parent sends another', set(mum, 'requests/r2', { ...request, childName: 'Zoya' }));
await deny('request in another parent’s name', set(dad, 'requests/r3', request));
await deny('request with a false parent name', set(mum, 'requests/r3', { ...request, parentName: 'Someone' }));
await deny('request that is already approved', set(mum, 'requests/r3', { ...request, status: 'approved' }));
await deny('request with a very long note', set(mum, 'requests/r3', { ...request, notes: 'x'.repeat(501) }));
await deny('request to a centre that is not approved', set(mum, 'requests/r3', { ...request, centreId: 'doc2' }));
await deny('parent cannot approve their own request', merge(mum, 'requests/r1', { status: 'approved', childId: 'x' }));
await allow('therapist lists requests', list(doc, 'requests', { centreId: 'doc' }));
await deny('another therapist cannot read them', list(doc2, 'requests', { centreId: 'doc' }));
await deny('another parent cannot read them', get(dad, 'requests/r1'));
const enrolled = { ...child, name: 'Ali', parentUid: 'mum', parentName: 'Ayesha', requestId: 'r1' };
await deny('approval without creating the child', merge(doc, 'requests/r1', { status: 'approved', childId: 'nobody' }));
await deny('child pushed onto a parent who never asked', set(doc, 'children/k9', { ...enrolled, parentUid: 'dad' }));
await allow('therapist approves and creates the child together', commit(doc, save('children/k1', enrolled), save('requests/r1', { status: 'approved', childId: 'k1' }, true)));
await deny('the same request cannot be used twice', set(doc, 'children/k8', enrolled));
await deny('a closed request cannot be reopened', merge(mum, 'requests/r1', { status: 'pending' }));
await allow('therapist declines with a reason', merge(doc, 'requests/r2', { status: 'rejected', reason: 'No space' }));

// --------------------------------------- a family added by the therapist
await deny('a profile with no parent email', set(doc, 'children/k2', { ...child, parentEmail: '' }));
await deny('a profile with a broken parent email', set(doc, 'children/k2', { ...child, parentEmail: 'not an email' }));
await deny('a level that does not exist', set(doc, 'children/k2', { ...child, level: 'Very severe' }));
await allow('therapist adds a child for a parent’s email', set(doc, 'children/k2', { ...child, level: 'Moderate to Severe', parentEmail: 'typo@test.pk' }));
await deny('the parent sees nothing until the email is theirs', get(mum, 'children/k2'));
await deny('another therapist cannot change the email', merge(doc2, 'children/k2', { parentEmail: 'doc2@test.pk' }));
await deny('a parent cannot change the email', merge(dad, 'children/k2', { parentEmail: 'dad@test.pk' }));
await allow('therapist corrects the email', merge(doc, 'children/k2', { parentEmail: 'mum@test.pk' }));
await deny('another parent cannot read the profile', get(dad, 'children/k2'));
await deny('another parent cannot take the profile', merge(dad, 'children/k2', { parentUid: 'dad' }));
await deny('nobody can list profiles waiting for others', list(dad, 'children', { parentUid: '', parentEmail: 'mum@test.pk' }));
await deny('nobody can list every waiting profile', list(mum, 'children', { parentUid: '' }));
await deny('an unconfirmed email does not open the profile', get(person('mum', { verified: false }), 'children/k2'));
await deny('an unconfirmed email cannot take the profile', merge(person('mum', { verified: false }), 'children/k2', { parentUid: 'mum' }));
await deny('joining in another person’s name', merge(mum, 'children/k2', { parentUid: 'dad' }));
await deny('changing other fields while joining', merge(mum, 'children/k2', { parentUid: 'mum', level: 'Mild' }));
await deny('no tasks before joining', list(mum, 'children/k2/tasks'));
await allow('the parent finds the profile by their own email', list(mum, 'children', { parentUid: '', parentEmail: 'mum@test.pk' }));
await allow('the parent joins', merge(mum, 'children/k2', { parentUid: 'mum' }));
await deny('a joined child cannot be taken again', merge(dad, 'children/k2', { parentUid: 'dad' }));
await deny('the email is fixed once a parent joined', merge(doc, 'children/k2', { parentEmail: 'dad@test.pk' }));
await deny('link codes are gone', set(doc, 'childInvites/ABCD2345', { childId: 'k2', expires: 1 }));

// ------------------------------------------------------------------ staff
await deny('therapist cannot invite itself', set(doc, 'staffInvites/doc@test.pk', { ...invite, email: 'doc@test.pk' }));
await allow('therapist invites staff', set(doc, 'staffInvites/nurse@test.pk', invite));
await allow('therapist lists invitations', list(doc, 'staffInvites', { centreId: 'doc' }));
await deny('others cannot read an invitation', get(mum, 'staffInvites/nurse@test.pk'));
await deny('others cannot cancel an invitation', del(mum, 'staffInvites/nurse@test.pk'));
const asStaff = user('nurse', 'staff', { centreId: 'doc', name: 'Hira Khan', phone: '03111234567' });
const member = { name: 'Hira Khan', title: 'Aide', email: 'nurse@test.pk', phone: '03111234567', active: true };
const accept = (t, who = asStaff, m = member) => commit(t, save('users/nurse', who), save('centres/doc/staff/nurse', m), gone('staffInvites/nurse@test.pk'));
await deny('unverified email cannot accept', accept(person('nurse', { verified: false })));
await deny('cannot accept into another centre', accept(nurse, { ...asStaff, centreId: 'doc2' }));
await deny('cannot choose a better job title', accept(nurse, asStaff, { ...member, title: 'Director' }));
await deny('therapist cannot add staff without their consent', set(doc, 'centres/doc/staff/dad', { ...member, email: 'dad@test.pk' }));
await allow('invited person accepts in one save', accept(nurse));
await allow('staff reads centre and team', list(nurse, 'centres/doc/staff'));
await deny('staff cannot see unassigned children', get(nurse, 'children/k1'));
await deny('staff cannot assign children to itself', merge(nurse, 'children/k1', { staffIds: ['nurse'] }));
await allow('therapist assigns staff', merge(doc, 'children/k1', { staffIds: ['nurse'] }));
await allow('staff reads an assigned child', get(nurse, 'children/k1'));
await deny('staff cannot create a child', set(nurse, 'children/k3', child));
await deny('staff cannot switch itself back on', merge(nurse, 'centres/doc/staff/nurse', { active: true, title: 'Boss' }));

// --------------------------------------------------------------- children
await deny('unknown support level', merge(doc, 'children/k1', { level: 'Extreme' }));
await deny('therapist cannot move a child to another parent', merge(doc, 'children/k1', { parentUid: 'dad' }));
await deny('therapist cannot invent a streak', merge(doc, 'children/k1', { streak: 50 }));
await deny('another therapist cannot read a child', get(doc2, 'children/k1'));
await deny('another parent cannot read a child', get(dad, 'children/k1'));
await deny('parent cannot change the support level', merge(mum, 'children/k1', { level: 'Severe' }));
await deny('parent cannot delete a child', del(mum, 'children/k1'));
await allow('child space picks a friend', merge(mum, 'children/k1', { buddy: 'lion' }));
await deny('unknown friend', merge(mum, 'children/k1', { buddy: '<script>' }));
await allow('first day counts one', merge(mum, 'children/k1', { streak: 1, bestStreak: 1, lastDay: '2026-01-01' }));
await deny('streak cannot jump', merge(mum, 'children/k1', { streak: 20, bestStreak: 20, lastDay: '2026-01-02' }));
await deny('streak cannot grow twice in one day', merge(mum, 'children/k1', { streak: 2, bestStreak: 2, lastDay: '2026-01-01' }));
await allow('next day adds one', merge(mum, 'children/k1', { streak: 2, bestStreak: 2, lastDay: '2026-01-02' }));

// ------------------------------------------------------- tasks and reviews
const task = { ref: 'wash_hands', type: 'game', game: 'wash_hands', goalTitle: '', title: 'Wash Hands', titleUr: '', prompt: '', promptUr: '', tip: '', tipUr: '', interaction: 'touch', video: '', date: '2026-01-01', slot: 'morning', status: 'assigned', assignedBy: 'doc', durationSec: 0, struggles: 0 };
const done = { status: 'done', durationSec: 30, struggles: 1, completedAt: AT };
await allow('therapist assigns a task', set(doc, 'children/k1/tasks/t1', task));
await allow('assigned staff assigns a task', set(nurse, 'children/k1/tasks/t2', { ...task, assignedBy: 'nurse' }));
await deny('task signed as someone else', set(nurse, 'children/k1/tasks/t3', task));
await deny('task that is already done', set(doc, 'children/k1/tasks/t3', { ...task, status: 'done' }));
await deny('task with hidden fields', set(doc, 'children/k1/tasks/t3', { ...task, note: 'x' }));
await deny('parent cannot assign as the therapist', set(mum, 'children/k1/tasks/t3', task));
await allow('suggested task from child space', set(mum, 'children/k1/tasks/d1', { ...task, assignedBy: 'default' }));
await deny('another parent cannot read tasks', list(dad, 'children/k1/tasks'));
await allow('child space completes a task', merge(mum, 'children/k1/tasks/t1', done));
await deny('practice time cannot be faked', merge(mum, 'children/k1/tasks/t1', { ...done, durationSec: 999999 }));
await deny('results cannot be lowered', merge(mum, 'children/k1/tasks/t1', { ...done, durationSec: 1 }));
await deny('a done task cannot be undone', merge(mum, 'children/k1/tasks/t1', { status: 'assigned' }));
await deny('therapist cannot write results', merge(doc, 'children/k1/tasks/t2', done));
await deny('staff cannot delete finished work', del(nurse, 'children/k1/tasks/t1'));
await deny('parent cannot delete a task', del(mum, 'children/k1/tasks/t2'));
const review = (by, published, extra = {}) => ({ date: '2026-01-01', summary: 'Good day', strengths: '', concerns: '', home: '', author: by, published, updatedAt: AT, ...extra });
await allow('staff saves a draft', set(nurse, 'children/k1/reviews/2026-01-01', review('Hira Khan', false)));
await deny('parent cannot read a draft', get(mum, 'children/k1/reviews/2026-01-01'));
await deny('staff cannot publish', set(nurse, 'children/k1/reviews/2026-01-01', review('Hira Khan', true)));
await deny('review in another name', set(nurse, 'children/k1/reviews/2026-01-01', review('Name Person', false)));
await deny('review filed under another date', set(doc, 'children/k1/reviews/2026-01-05', review('Name Person', true)));
await deny('very long review', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true, { summary: 'x'.repeat(1001) })));
await allow('therapist publishes', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true)));
await allow('parent reads the published review', get(mum, 'children/k1/reviews/2026-01-01'));
const detailed = { next: 'Shorter steps', mood: 'calm', attention: 'good', communication: 'some', instructions: 'hard', activities: [{ task: 't1', title: 'Wash Hands', done: true, seconds: 90, tries: 2, help: 'little', note: 'Needed a cue' }] };
await allow('therapist sends a detailed report', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true, detailed)));
await deny('a mood that does not exist', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true, { ...detailed, mood: 'angry' })));
await deny('a rating that does not exist', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true, { ...detailed, attention: '11/10' })));
await deny('activities that are not a list', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true, { ...detailed, activities: 'none' })));
await deny('a report with hundreds of activities', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true, { ...detailed, activities: Array(41).fill({ title: 'x' }) })));
await deny('a report with extra fields', set(doc, 'children/k1/reviews/2026-01-01', review('Name Person', true, { ...detailed, file: 'x' })));
await deny('parent cannot change a report', merge(mum, 'children/k1/reviews/2026-01-01', { summary: 'changed' }));
await deny('another parent cannot read a report', get(dad, 'children/k1/reviews/2026-01-01'));
await deny('parent cannot write a review', set(mum, 'children/k1/reviews/2026-01-02', review('Ayesha', true)));
await deny('staff cannot change a published review', set(nurse, 'children/k1/reviews/2026-01-01', review('Hira Khan', false)));

// ---------------------------------------------- activities, schedule, notes
await allow('therapist saves an activity', set(doc, 'centres/doc/activities/a1', { title: 'Bubbles', instructions: 'Blow', titleUr: '', instructionsUr: '' }));
await deny('staff cannot change activities', del(nurse, 'centres/doc/activities/a1'));
const shift = { staffId: 'nurse', staffName: 'Hira', childId: 'k1', childName: 'Ali', weekday: 1, start: 540, end: 600, note: '' };
await allow('therapist plans a session', set(doc, 'centres/doc/shifts/s1', shift));
await deny('session that ends before it starts', set(doc, 'centres/doc/shifts/s2', { ...shift, end: 500 }));
await deny('session for someone not on the team', set(doc, 'centres/doc/shifts/s2', { ...shift, staffId: 'dad' }));
await allow('staff reads the schedule', list(nurse, 'centres/doc/shifts'));
await deny('parent cannot read the schedule', list(mum, 'centres/doc/shifts'));
const note = { title: 'Hello', body: 'Text', read: false, at: AT };
await allow('therapist writes to an enrolled parent', set(doc, 'users/mum/notes/n1', { ...note, childId: 'k1' }));
await allow('assigned staff writes to that parent', set(nurse, 'users/mum/notes/n2', { ...note, childId: 'k1' }));
await allow('therapist writes about a request', set(doc, 'users/mum/notes/n3', { ...note, requestId: 'r2' }));
await deny('therapist cannot write to a stranger', set(doc, 'users/dad/notes/n1', note));
await deny('naming someone else’s child does not help', set(doc, 'users/dad/notes/n1', { ...note, childId: 'k1' }));
await deny('staff cannot write about a child not theirs', set(nurse, 'users/mum/notes/n4', { ...note, childId: 'k2' }));
await deny('parent cannot write to the therapist', set(mum, 'users/doc/notes/n1', note));
await deny('nobody reads another person’s notifications', list(doc, 'users/mum/notes'));
await deny('received text cannot be rewritten', merge(mum, 'users/mum/notes/n1', { body: 'changed' }));
await allow('marking as read', merge(mum, 'users/mum/notes/n1', { read: true }));

// ----------------------------- records saved by the first version still work
const old = { centreId: 'doc', centreName: 'Centre', name: 'Old Kid', dob: '2020-01-01', level: 'Mild', parentUid: 'dad', parentName: 'Dad', parentPhone: '', parentEmail: '', inviteCode: '', staffIds: ['nurse'], buddy: '', streak: 3, lastDay: '2026-01-01' };
await seed('children/o1', old);
await seed('children/o1/tasks/t1', { ref: 'wash_hands', type: 'game', title: 'Wash Hands', titleUr: '', prompt: '', promptUr: '', interaction: 'touch', video: '', date: '2026-01-01', slot: 'morning', status: 'assigned', assignedBy: 'doc', durationSec: 0, struggles: 0 });
await seed('children/o2', { ...old, parentUid: '', inviteCode: 'OLDC2345' });
await allow('streak carries on from an older profile', merge(dad, 'children/o1', { streak: 4, bestStreak: 4, lastDay: '2026-01-02' }));
await allow('an older task can be completed', merge(dad, 'children/o1/tasks/t1', done));
await allow('an older profile can be edited', merge(doc, 'children/o1', { level: 'Moderate' }));
await deny('an old link code no longer works', merge(dad, 'children/o2', { parentUid: 'dad', claimCode: 'OLDC2345' }));
await allow('the therapist adds the parent’s email instead', merge(doc, 'children/o2', { parentEmail: 'dad@test.pk' }));
await allow('and the parent joins', merge(dad, 'children/o2', { parentUid: 'dad' }));

// ------------------------------------------------------- taking access away
await allow('therapist turns staff off', merge(doc, 'centres/doc/staff/nurse', { active: false }));
await deny('staff turned off loses the child at once', get(nurse, 'children/k1'));
await merge(doc, 'centres/doc/staff/nurse', { active: true });
await allow('admin suspends the centre', merge(admin, 'centres/doc', { status: 'rejected', reason: 'Expired' }));
await deny('suspended therapist loses children', get(doc, 'children/k1'));
await deny('staff of a suspended centre lose children', get(nurse, 'children/k1'));
await allow('the parent keeps their child’s record', get(mum, 'children/k1'));
await allow('admin approves again', merge(admin, 'centres/doc', { status: 'approved', reason: '' }));
await allow('admin disables a parent', merge(admin, 'users/mum', { status: 'disabled' }));
await deny('a disabled parent loses access at once', get(mum, 'children/k1'));
await deny('a disabled parent cannot switch back on', merge(mum, 'users/mum', { status: 'active' }));
await deny('admin cannot make another admin', merge(admin, 'users/dad', { role: 'admin' }));
await deny('unknown collections are closed', get(admin, 'secrets/x'));

console.log(`\n${passed} passed, ${failed.length} failed`);
for (const f of failed) console.log(`FAIL ${f}`);
process.exit(failed.length ? 1 : 0);
