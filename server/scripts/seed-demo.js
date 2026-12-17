// Creates or resets the demo account in the database from server/.env.
import mongoose from 'mongoose';
import { config } from '../src/config.js';
import { DEMO, seedDemo } from '../src/demo.js';

await mongoose.connect(config.mongoUri);
try {
  const count = await seedDemo();
  console.log(`Demo account ready with ${count} tasks.\nEmail:    ${DEMO.email}\nPassword: ${DEMO.password}`);
} finally {
  await mongoose.disconnect();
}
