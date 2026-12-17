// Runs the API with a temporary in-memory MongoDB. Data is lost when it stops.
import { randomBytes } from 'node:crypto';
import { MongoMemoryServer } from 'mongodb-memory-server';

const db = await MongoMemoryServer.create();
process.env.MONGODB_URI = db.getUri('tasklane');
process.env.JWT_SECRET ||= randomBytes(48).toString('hex');
await import('../src/index.js');

const { DEMO, seedDemo } = await import('../src/demo.js');
await seedDemo();
console.log(`Demo login: ${DEMO.email} / ${DEMO.password}`);
