import 'dotenv/config';

export const config = {
  port: Number(process.env.PORT) || 5000,
  mongoUri: process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/tasklane',
  jwtSecret: process.env.JWT_SECRET,
  production: process.env.NODE_ENV === 'production',
  ai: {
    key: process.env.AI_API_KEY || '',
    baseUrl: process.env.AI_BASE_URL || 'https://api.openai.com/v1',
    model: process.env.AI_MODEL || '',
  },
};

if (!config.jwtSecret || config.jwtSecret.length < 32 || config.jwtSecret.startsWith('replace-')) {
  throw new Error('Set JWT_SECRET to a random string of at least 32 characters (see .env.example).');
}
