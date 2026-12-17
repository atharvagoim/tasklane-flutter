import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose from 'mongoose';
import request from 'supertest';

process.env.JWT_SECRET = 'test-secret-'.repeat(4);

let db;
before(async () => {
  db = await MongoMemoryServer.create();
  await mongoose.connect(db.getUri());
});
after(async () => {
  await mongoose.disconnect();
  await db.stop();
});

test('the demo account can log in, resets cleanly, and leaves other accounts alone', async () => {
  const { createApp } = await import('../src/create-app.js');
  const { DEMO, seedDemo } = await import('../src/demo.js');
  const { Chat, Task, User } = await import('../src/models.js');
  const other = await User.create({ name: 'Other', email: 'other@example.com', passwordHash: 'x' });
  await Task.create({ owner: other._id, title: 'Mine', dueAt: new Date() });

  const count = await seedDemo();
  const demo = await User.findOne({ email: DEMO.email });
  await Task.create({ owner: demo._id, title: 'Added by a visitor', dueAt: new Date() });
  assert.equal(await seedDemo(), count);

  assert.equal(await User.countDocuments(), 2);
  assert.equal(await Task.countDocuments({ owner: demo._id }), count);
  assert.equal(await Chat.countDocuments({ owner: demo._id }), 1);
  assert.equal(await Task.countDocuments({ owner: other._id }), 1);

  const agent = request.agent(createApp());
  const { email, password } = DEMO;
  await agent.post('/api/auth/login').set('X-Requested-With', 'tasklane').send({ email, password }).expect(200);
  const { body } = await agent.get('/api/tasks/overview').expect(200);
  assert.ok(body.counts.overdue >= 2 && body.counts.completed >= 6 && body.deadlines.length >= 2);
});
