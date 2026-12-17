import express from 'express';
import mongoose from 'mongoose';
import { existsSync } from 'node:fs';
import { join } from 'node:path';
import { config } from './config.js';
import { createApp } from './create-app.js';

await mongoose.connect(config.mongoUri);
const app = createApp();

// Vercel calls the exported app and serves the React app by itself.
// Everywhere else this listens on a port, and also serves the React app once it is built.
if (!process.env.VERCEL) {
  const dist = join(import.meta.dirname, '../../client/dist');
  if (existsSync(dist)) {
    app.use(express.static(dist));
    app.get('/{*path}', (_req, res) => res.sendFile('index.html', { root: dist }));
  }
  app.listen(config.port, () => console.log(`API running on http://localhost:${config.port}`));
}

export default app;
