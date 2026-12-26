// Runs the Firestore rules against the local emulator. No packages needed:
//   firebase emulators:exec --only firestore --project demo-parwarish "node tool/rules_test.mjs"
const PROJECT = 'demo-parwarish';
const HOST = process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080';
const ROOT = `http://${HOST}/v1/projects/${PROJECT}/databases/(default)/documents`;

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
  : { stringValue: v };
const fields = (o) => ({ fields: Object.fromEntries(Object.entries(o).map(([k, v]) => [k, value(v)])) });

async function call(token, method, url, body) {
  const res = await fetch(url, {
    method,
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body),
  });
  return { status: res.status, text: await res.text() };
}

const get = (t, path) => call(t, 'GET', `${ROOT}/${path}`);
const set = (t, path, data) => call(t, 'PATCH', `${ROOT}/${path}`, fields(data));
const merge = (t, path, data) =>
  call(t, 'PATCH', `${ROOT}/${path}?${Object.keys(data).map((k) => `updateMask.fieldPaths=${k}`).join('&')}`, fields(data));
const del = (t, path) => call(t, 'DELETE', `${ROOT}/${path}`);
function list(t, path, where = {}, contains) {
  const cut = path.lastIndexOf('/');
  const filters = Object.entries(where).map(([k, v]) => ({ fieldFilter: { field: { fieldPath: k }, op: 'EQUAL', value: value(v) } }));
  if (contains) filters.push({ fieldFilter: { field: { fieldPath: contains[0] }, op: 'ARRAY_CONTAINS', value: value(contains[1]) } });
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

const [admin, doc, doc2, mum, nurse, faker] = ['admin', 'doc', 'doc2', 'mum', 'nurse', 'faker'].map((u) => person(u));
const user = (uid, role, extra = {}) => ({ role, name: uid, phone: '03001234567', email: `${uid}@test.pk`, status: 'active', createdAt: 'now', ...extra });

// The admin is created by hand in the console, so seed it past the rules.
await set('owner', 'users/admin', user('admin', 'admin'));

// Sign-up
await allow('parent reads own missing profile', get(mum, 'users/mum'));
await allow('parent signs up', set(mum, 'users/mum', user('mum', 'parent')));
await allow('therapist signs up', set(doc, 'users/doc', user('doc', 'therapist')));
await allow('second therapist signs up', set(doc2, 'users/doc2', user('doc2', 'therapist')));
await deny('nobody can sign up as admin', set(faker, 'users/faker', user('faker', 'admin')));
await deny('staff without an invitation', set(faker, 'users/faker', user('faker', 'staff', { centreId: 'doc' })));
await deny('parent cannot attach itself to a centre', set(faker, 'users/faker', user('faker', 'parent', { centreId: 'doc' })));
await deny('parent cannot turn into therapist', merge(mum, 'users/mum', { role: 'therapist' }));
await allow('parent looks for an invitation', get(mum, 'staffInvites/mum@test.pk'));

// Therapist approval
const centre = { name: 'Centre', city: 'Rawalpindi', therapistName: 'doc', status: 'pending', reason: '' };
await allow('therapist sees no centre yet', get(doc, 'centres/doc'));
await allow('therapist sends verification', set(doc, 'verifications/doc', { status: 'pending', regNo: 'A1234' }));
await allow('therapist creates pending centre', set(doc, 'centres/doc', centre));
await deny('therapist cannot approve itself', merge(doc, 'centres/doc', { status: 'approved' }));
const child = { centreId: 'doc', name: 'Kid', parentUid: '', staffIds: [], inviteCode: 'ABCD2345', level: 'Mild', buddy: '', streak: 0, lastDay: '' };
await deny('unapproved therapist cannot add a child', set(doc, 'children/early', child));
await deny('unapproved therapist cannot invite staff', set(doc, 'staffInvites/nurse@test.pk', { centreId: 'doc' }));
await deny('unapproved therapist cannot probe invitations', get(doc, 'staffInvites/nurse@test.pk'));
await allow('admin lists users', list(admin, 'users'));
await allow('admin lists verifications', list(admin, 'verifications'));
await allow('admin lists children', list(admin, 'children'));
await allow('admin approves centre', merge(admin, 'centres/doc', { status: 'approved', reason: '' }));
await allow('admin approves verification', merge(admin, 'verifications/doc', { status: 'approved', reason: '' }));
await deny('approved details cannot be rewritten', set(doc, 'verifications/doc', { status: 'pending', regNo: 'B9999' }));

// Parent request
await allow('parent lists approved centres', list(mum, 'centres', { status: 'approved' }));
await allow('parent lists own children', list(mum, 'children', { parentUid: 'mum' }));
await allow('parent lists own requests', list(mum, 'requests', { parentUid: 'mum' }));
await allow('parent sends request', set(mum, 'requests/r1', { parentUid: 'mum', centreId: 'doc', status: 'pending', childName: 'Kid' }));
await allow('therapist lists requests', list(doc, 'requests', { centreId: 'doc' }));
await deny('other therapist cannot read them', list(doc2, 'requests', { centreId: 'doc' }));
await allow('therapist lists children', list(doc, 'children', { centreId: 'doc' }));
await allow('therapist creates enrolled child', set(doc, 'children/k1', { ...child, parentUid: 'mum', inviteCode: '' }));
await allow('therapist approves request', merge(doc, 'requests/r1', { status: 'approved', childId: 'k1' }));
await allow('therapist notifies parent', set(doc, 'users/mum/notes/n1', { title: 't', body: 'b', read: false, at: 'now' }));
await allow('parent reads notifications', list(mum, 'users/mum/notes'));

// Link code
await allow('therapist enrols a family', set(doc, 'children/k2', child));
await allow('therapist saves link code', set(doc, 'childInvites/ABCD2345', { childId: 'k2' }));
await allow('parent reads the code', get(mum, 'childInvites/ABCD2345'));
await allow('parent links the child', merge(mum, 'children/k2', { parentUid: 'mum', claimCode: 'ABCD2345' }));
await allow('parent uses up the code', del(mum, 'childInvites/ABCD2345'));

// Staff invitation
await allow('therapist checks for an invitation', get(doc, 'staffInvites/nurse@test.pk'));
await allow('therapist invites staff', set(doc, 'staffInvites/nurse@test.pk', { centreId: 'doc', name: 'nurse', title: 'Aide', phone: '', email: 'nurse@test.pk' }));
await allow('therapist lists invitations', list(doc, 'staffInvites', { centreId: 'doc' }));
await allow('invitee signs up', set(nurse, 'users/nurse', user('nurse', 'parent')));
await deny('unverified email cannot accept', set(person('nurse', { verified: false }), 'users/nurse', user('nurse', 'staff', { centreId: 'doc' })));
await deny('cannot accept into another centre', set(nurse, 'users/nurse', user('nurse', 'staff', { centreId: 'doc2' })));
await allow('invitee becomes staff', set(nurse, 'users/nurse', user('nurse', 'staff', { centreId: 'doc' })));
await allow('staff joins the centre', set(nurse, 'centres/doc/staff/nurse', { name: 'nurse', active: true }));
await allow('invitation is removed', del(nurse, 'staffInvites/nurse@test.pk'));
await allow('staff reads centre', get(nurse, 'centres/doc'));
await allow('staff lists team', list(nurse, 'centres/doc/staff'));
await deny('staff cannot see unassigned children', get(nurse, 'children/k1'));
await allow('therapist assigns staff', merge(doc, 'children/k1', { staffIds: ['nurse'] }));
await allow('staff lists assigned children', list(nurse, 'children', { centreId: 'doc' }, ['staffIds', 'nurse']));
await deny('staff cannot create a child', set(nurse, 'children/k3', child));

// Daily work
const task = { date: '2026-01-01', status: 'assigned', assignedBy: 'doc', durationSec: 0, struggles: 0 };
await allow('therapist saves an activity', set(doc, 'centres/doc/activities/a1', { title: 't' }));
await allow('therapist adds a session', set(doc, 'centres/doc/shifts/s1', { staffId: 'nurse', weekday: 1 }));
await allow('staff lists schedule', list(nurse, 'centres/doc/shifts'));
await allow('therapist assigns a task', set(doc, 'children/k1/tasks/t1', task));
await allow('parent lists tasks', list(mum, 'children/k1/tasks', { date: '2026-01-01' }));
await allow('default task from child space', set(mum, 'children/k1/tasks/d1', { ...task, assignedBy: 'default' }));
await allow('child space completes task', merge(mum, 'children/k1/tasks/t1', { status: 'done', durationSec: 30, struggles: 0, completedAt: 'now' }));
await allow('child space saves streak', merge(mum, 'children/k1', { streak: 1, lastDay: '2026-01-01' }));
await deny('parent cannot change support level', merge(mum, 'children/k1', { level: 'Severe' }));
await allow('therapist checks today’s review', get(doc, 'children/k1/reviews/2026-01-01'));
await allow('staff saves a draft', set(nurse, 'children/k1/reviews/2026-01-01', { published: false }));
await deny('staff cannot publish', set(nurse, 'children/k1/reviews/2026-01-01', { published: true }));
await allow('therapist publishes', set(doc, 'children/k1/reviews/2026-01-01', { published: true }));
await allow('parent reads published reviews', list(mum, 'children/k1/reviews', { published: true }));
await deny('stranger cannot read a child', get(doc2, 'children/k1'));

console.log(`\n${passed} passed, ${failed.length} failed`);
for (const f of failed) console.log(`FAIL ${f}`);
process.exit(failed.length ? 1 : 0);
