import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose from 'mongoose';
import request from 'supertest';

process.env.JWT_SECRET = 'test-secret-'.repeat(4);

let db;
let app;
const sent = [];

before(async () => {
  db = await MongoMemoryServer.create();
  await mongoose.connect(db.getUri());
  const { createApp } = await import('../src/create-app.js');
  const model = async (messages) => {
    sent.push(messages);
    return { title: 'Report', dueLocal: '2030-01-02T18:00', priority: 'high', description: 'For DBMS' };
  };
  const ask = async (messages) => {
    sent.push(messages);
    return { answer: 'ok', sources: [], searched: false };
  };
  app = createApp({ ai: { model, ask, enabled: () => true } });
  await mongoose.model('User').init();
});

after(async () => {
  await mongoose.disconnect();
  await db.stop();
});

// Each test user gets an own address, so that the sign-up limit does not stop the tests.
let address = 0;
const client = () => {
  address += 1;
  const ip = `10.0.0.${address}`;
  const agent = request.agent(app);
  const send = (method) => (url, body) => agent[method](url).set('X-Requested-With', 'tasklane').set('X-Forwarded-For', ip).send(body);
  return { get: (url) => agent.get(url), post: send('post'), patch: send('patch'), put: send('put'), del: send('delete') };
};

const signUp = async (email) => {
  const user = client();
  const res = await user.post('/api/auth/register', { name: 'Test', email, password: 'password123' });
  assert.equal(res.status, 201);
  return user;
};

const tomorrow = () => new Date(Date.now() + 86_400_000).toISOString();

test('another user cannot view, edit, complete, delete, list or send a task to AI', async () => {
  const alice = await signUp('alice@example.com');
  const bob = await signUp('bob@example.com');
  const { body } = await alice.post('/api/tasks', { title: 'Alice secret', dueAt: tomorrow() });
  const url = `/api/tasks/${body.task._id}`;

  assert.equal((await bob.get(url)).status, 404);
  assert.equal((await bob.patch(url, { title: 'hacked' })).status, 404);
  assert.equal((await bob.patch(url, { completed: true })).status, 404);
  assert.equal((await bob.del(url)).status, 404);
  assert.equal((await bob.get('/api/tasks?q=secret')).body.total, 0);
  assert.equal((await bob.get('/api/tasks/overview')).body.counts.pending, 0);
  assert.equal((await bob.post('/api/ai/ask', { taskId: body.task._id, question: 'What is this?' })).status, 404);

  const still = (await alice.get(url)).body.task;
  assert.equal(still.title, 'Alice secret');
  assert.equal(still.completed, false);
});

test('owner cannot be set or changed from the request body', async () => {
  const carol = await signUp('carol@example.com');
  const dave = await signUp('dave@example.com');
  const daveId = (await dave.get('/api/auth/me')).body.user.id;
  const created = await carol.post('/api/tasks', { title: 'Mine', dueAt: tomorrow(), owner: daveId });
  await carol.patch(`/api/tasks/${created.body.task._id}`, { owner: daveId });
  assert.equal((await dave.get('/api/tasks')).body.total, 0);
  assert.equal((await carol.get('/api/tasks')).body.total, 1);
});

test('requests without a session or CSRF header are refused', async () => {
  assert.equal((await request(app).get('/api/tasks')).status, 401);
  assert.equal((await request(app).post('/api/auth/login').send({})).status, 403);
});

test('complete, reopen, postpone, filter and search', async () => {
  const user = await signUp('erin@example.com');
  const past = new Date(Date.now() - 3_600_000).toISOString();
  const { body } = await user.post('/api/tasks', { title: 'Old (draft)', dueAt: past, priority: 'high' });
  const url = `/api/tasks/${body.task._id}`;
  assert.equal((await user.get('/api/tasks?status=overdue')).body.total, 1);
  assert.equal((await user.get('/api/tasks?q=(draft')).body.total, 1);
  assert.equal((await user.patch(url, { dueAt: tomorrow() })).body.task.postponeCount, 1);
  assert.equal((await user.patch(url, { completed: true })).body.task.completed, true);
  assert.equal((await user.get('/api/tasks?status=completed')).body.total, 1);
  assert.equal((await user.patch(url, { completed: false })).body.task.completedAt, null);
  assert.equal((await user.get('/api/tasks?status=upcoming')).body.total, 1);
});

test('priority can be changed on its own and a task can be deleted', async () => {
  const user = await signUp('jaya@example.com');
  const { body } = await user.post('/api/tasks', { title: 'Essay', dueAt: tomorrow(), priority: 'low' });
  const url = `/api/tasks/${body.task._id}`;
  const { task } = (await user.patch(url, { priority: 'high' })).body;
  assert.equal(task.priority, 'high');
  assert.equal(task.title, 'Essay');
  assert.equal(task.dueAt, body.task.dueAt);
  assert.equal((await user.del(url)).status, 204);
  assert.equal((await user.get(url)).status, 404);
});

test('changing the password ends other sessions', async () => {
  const first = await signUp('frank@example.com');
  const second = client();
  await second.post('/api/auth/login', { email: 'frank@example.com', password: 'password123' });
  const res = await first.put('/api/auth/password', { currentPassword: 'password123', newPassword: 'newpassword456' });
  assert.equal(res.status, 204);
  assert.equal((await first.get('/api/auth/me')).status, 200);
  assert.equal((await second.get('/api/auth/me')).status, 401);
});

test('AI quick add sends only the note, and needs a session', async () => {
  const user = await signUp('gina@example.com');
  await user.post('/api/tasks', { title: 'Very private', dueAt: tomorrow() });
  const note = { text: 'report friday', localNow: 'now' };
  assert.equal((await client().post('/api/ai/quick-add', note)).status, 401);
  assert.equal((await user.post('/api/ai/quick-add', note)).status, 200);
  assert.equal(sent.at(-1).at(-1).content, 'Current local time: now\nNote: report friday');
  assert.ok(!JSON.stringify(sent.at(-1)).includes('Very private'));
});

test('AI quick add returns the details of the task', async () => {
  const user = await signUp('ivan@example.com');
  const { body } = await user.post('/api/ai/quick-add', { text: 'report friday', localNow: 'now' });
  assert.deepEqual(body.result, {
    title: 'Report', dueLocal: '2030-01-02T18:00', priority: 'high', description: 'For DBMS',
  });
});

test('asking about a task works only for the owner', async () => {
  const user = await signUp('kiran@example.com');
  const other = await signUp('leela@example.com');
  const open = (await user.post('/api/tasks', { title: 'Learn SQL joins', dueAt: tomorrow() })).body.task;
  const body = { taskId: open._id, question: 'Where do I start?' };
  assert.equal((await user.post('/api/ai/ask', body)).body.answer, 'ok');
  assert.ok(sent.at(-1)[1].content.includes('Learn SQL joins'));
  assert.equal(sent.at(-1).at(-1).content, 'Where do I start?');
  const calls = sent.length;
  assert.equal((await other.post('/api/ai/ask', body)).status, 404);
  assert.equal(sent.length, calls);
});

test('calendar lists only your own tasks inside the range', async () => {
  const user = await signUp('mira@example.com');
  const other = await signUp('nikhil@example.com');
  await user.post('/api/tasks', { title: 'In range', dueAt: '2026-12-10T10:00:00Z' });
  await user.post('/api/tasks', { title: 'Too late', dueAt: '2026-12-20T00:00:00Z' });
  const url = (to) => `/api/tasks/calendar?from=2026-12-01T00:00:00Z&to=${to}`;
  assert.deepEqual((await user.get(url('2026-12-20T00:00:00Z'))).body.tasks.map((t) => t.title), ['In range']);
  assert.equal((await other.get(url('2026-12-20T00:00:00Z'))).body.tasks.length, 0);
  assert.equal((await user.get(url('2028-12-20T00:00:00Z'))).status, 400);
});

test('the list can be limited to one day, together with a status', async () => {
  const user = await signUp('omkar@example.com');
  for (const [title, dueAt] of [['Before', '2030-01-01T23:59:00Z'], ['On the day', '2030-01-02T09:00:00Z'], ['After', '2030-01-03T00:00:00Z']]) {
    await user.post('/api/tasks', { title, dueAt });
  }
  const day = 'from=2030-01-02T00:00:00Z&to=2030-01-03T00:00:00Z';
  assert.deepEqual((await user.get(`/api/tasks?${day}`)).body.tasks.map((t) => t.title), ['On the day']);
  assert.equal((await user.get(`/api/tasks?status=upcoming&${day}`)).body.total, 1);
  assert.equal((await user.get(`/api/tasks?status=overdue&${day}`)).body.total, 0);
});

test('a profile picture can be added, seen only by its owner, and removed', async () => {
  const user = await signUp('pooja@example.com');
  const other = await signUp('qadir@example.com');
  const jpeg = Buffer.concat([Buffer.from([0xff, 0xd8, 0xff, 0xe0]), Buffer.alloc(200, 1)]);
  const saved = await user.put('/api/auth/me/avatar', { image: jpeg.toString('base64') });
  assert.equal(saved.status, 200);
  assert.ok(saved.body.user.avatarAt);
  assert.equal(saved.body.user.avatar, undefined);
  const shown = await user.get('/api/auth/me/avatar');
  assert.equal(shown.headers['content-type'], 'image/jpeg');
  assert.deepEqual(shown.body, jpeg);
  assert.equal((await other.get('/api/auth/me/avatar')).status, 404);
  assert.equal((await client().get('/api/auth/me/avatar')).status, 401);
  const html = Buffer.from('<script>alert(1)</script>'.repeat(10)).toString('base64');
  assert.equal((await user.put('/api/auth/me/avatar', { image: html })).status, 400);
  // Editing the name keeps the picture.
  const renamed = await user.patch('/api/auth/me', { name: 'Pooja', email: 'pooja@example.com' });
  assert.equal(renamed.body.user.avatarAt, saved.body.user.avatarAt);
  assert.equal((await user.del('/api/auth/me/avatar')).body.user.avatarAt, null);
  assert.equal((await user.get('/api/auth/me/avatar')).status, 404);
});

test('a chat continues where it stopped, stays private, and goes away with its task', async () => {
  const user = await signUp('rhea@example.com');
  const other = await signUp('sam@example.com');
  const { task } = (await user.post('/api/tasks', { title: 'Essay', dueAt: tomorrow() })).body;
  const url = `/api/ai/chat/${task._id}`;
  assert.deepEqual((await user.get(url)).body.turns, []);
  await user.post('/api/ai/ask', { taskId: task._id, question: 'First?' });
  await user.post('/api/ai/ask', { taskId: task._id, question: 'Second?' });
  assert.deepEqual((await user.get(url)).body.turns.map((t) => t.question), ['First?', 'Second?']);
  assert.deepEqual(sent.at(-1).slice(2).map((m) => m.content), ['First?', 'ok', 'Second?']);
  assert.equal((await other.get(url)).status, 404);
  assert.equal((await other.del(url)).status, 404);
  assert.equal((await user.del(url)).status, 204);
  assert.deepEqual((await user.get(url)).body.turns, []);
  await user.post('/api/ai/ask', { taskId: task._id, question: 'Third?' });
  await user.del(`/api/tasks/${task._id}`);
  assert.equal(await mongoose.model('Chat').countDocuments({ task: task._id }), 0);
});

test('changing the email needs the password and refuses a taken one', async () => {
  const user = await signUp('tara@example.com');
  await signUp('uma@example.com');
  const change = (body) => user.patch('/api/auth/me', { name: 'Tara', ...body });
  assert.equal((await change({ email: 'tara@example.com' })).status, 200); // name only
  assert.equal((await change({ email: 'tara2@example.com' })).status, 400);
  assert.equal((await change({ email: 'tara2@example.com', currentPassword: 'wrong-password' })).status, 400);
  assert.equal((await change({ email: 'UMA@example.com', currentPassword: 'password123' })).status, 409);
  assert.equal((await user.get('/api/auth/me')).body.user.email, 'tara@example.com');
  const done = await change({ email: 'tara2@example.com', currentPassword: 'password123' });
  assert.equal(done.body.user.email, 'tara2@example.com');
  const login = (email) => client().post('/api/auth/login', { email, password: 'password123' });
  assert.equal((await login('tara2@example.com')).status, 200);
  assert.equal((await login('tara@example.com')).status, 401);
});

test('AI writes a description from only the title and notes in the form', async () => {
  const user = await signUp('vera@example.com');
  const res = await user.post('/api/ai/describe', { title: 'DBMS report', description: 'needs ER diagrams' });
  assert.equal(res.status, 200);
  assert.deepEqual(res.body, { description: 'For DBMS' });
  assert.equal(sent.at(-1).at(-1).content, 'Title: DBMS report\nNotes: needs ER diagrams');
  assert.equal((await user.post('/api/ai/describe', { title: ' ' })).status, 400);
  assert.equal((await client().post('/api/ai/describe', { title: 'x' })).status, 401);
});

test('overview lists your own overdue tasks and those due within a day', async () => {
  const user = await signUp('wahid@example.com');
  const other = await signUp('xena@example.com');
  const hours = (n) => new Date(Date.now() + n * 3_600_000).toISOString();
  for (const [title, dueAt] of [['Later', hours(30)], ['Soon', hours(5)], ['Late', hours(-5)], ['Done', hours(2)]]) {
    const { task } = (await user.post('/api/tasks', { title, dueAt })).body;
    if (title === 'Done') await user.patch(`/api/tasks/${task._id}`, { completed: true });
  }
  assert.deepEqual((await user.get('/api/tasks/overview')).body.deadlines.map((t) => t.title), ['Late', 'Soon']);
  assert.deepEqual((await other.get('/api/tasks/overview')).body.deadlines, []);
});

test('a birth date is optional, must be real, and can be changed later', async () => {
  const register = (email, birthDate) => client().post('/api/auth/register', { name: 'Test', email, password: 'password123', birthDate });
  assert.equal((await register('yuvi@example.com', undefined)).body.user.birthDate, '');
  assert.equal((await register('zara@example.com', '')).status, 201);
  for (const bad of ['2999-01-01', '2001-02-30', '1800-01-01', '23/04/1999']) {
    assert.equal((await register('bad@example.com', bad)).status, 400, bad);
  }
  const user = client();
  const made = await user.post('/api/auth/register', { name: 'Abe', email: 'abe@example.com', password: 'password123', birthDate: '2000-02-29' });
  assert.equal(made.body.user.birthDate, '2000-02-29');
  const change = async (body) => (await user.patch('/api/auth/me', { name: 'Abe', email: 'abe@example.com', ...body })).body.user.birthDate;
  assert.equal(await change({}), '2000-02-29');
  assert.equal(await change({ birthDate: '1999-04-23' }), '1999-04-23');
  assert.equal(await change({ birthDate: '' }), '');
});
