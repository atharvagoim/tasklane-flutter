import express from 'express';
import cookieParser from 'cookie-parser';
import helmet from 'helmet';
import { authRoutes } from './routes/auth.js';
import { taskRoutes } from './routes/tasks.js';
import { aiRoutes } from './routes/ai.js';

export function createApp(options = {}) {
  const app = express();
  app.set('trust proxy', 1);
  app.use(helmet());
  app.use(express.json({ limit: '50kb' }));
  app.use(cookieParser());

  // CSRF guard on top of SameSite cookies: other sites cannot add this header without CORS.
  app.use('/api', (req, res, next) => {
    if (req.method !== 'GET' && req.get('X-Requested-With') !== 'tasklane') {
      return res.status(403).json({ error: 'Missing request header' });
    }
    next();
  });

  app.use('/api/auth', authRoutes());
  app.use('/api/tasks', taskRoutes());
  app.use('/api/ai', aiRoutes(options.ai));
  app.use('/api', (_req, res) => res.status(404).json({ error: 'Not found' }));

  app.use((err, _req, res, _next) => {
    const status = err.status || 500;
    if (status === 500) console.error(err);
    res.status(status).json({ error: status === 500 ? 'Something went wrong' : err.message });
  });

  return app;
}
