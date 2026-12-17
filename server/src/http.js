import jwt from 'jsonwebtoken';
import { config } from './config.js';
import { User } from './models.js';

export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export const parse = (schema, data) => {
  const result = schema.safeParse(data);
  if (!result.success) {
    const issue = result.error.issues[0];
    throw new HttpError(400, `${issue.path.join('.') || 'request'}: ${issue.message}`);
  }
  return result.data;
};

const cookieOptions = { httpOnly: true, sameSite: 'lax', secure: config.production, path: '/' };
const WEEK = 7 * 24 * 60 * 60 * 1000;

export const startSession = (res, user) => {
  const token = jwt.sign({ sub: String(user._id), v: user.tokenVersion }, config.jwtSecret, { expiresIn: '7d' });
  res.cookie('session', token, { ...cookieOptions, maxAge: WEEK });
};

export const endSession = (res) => res.clearCookie('session', cookieOptions);

export async function requireAuth(req, _res, next) {
  let payload;
  try {
    payload = jwt.verify(req.cookies.session, config.jwtSecret, { algorithms: ['HS256'] });
  } catch {
    throw new HttpError(401, 'Please log in');
  }
  const user = await User.findById(payload.sub);
  if (!user || user.tokenVersion !== payload.v) throw new HttpError(401, 'Please log in');
  req.user = user;
  next();
}

export const publicUser = (u) => ({
  id: String(u._id),
  name: u.name,
  email: u.email,
  birthDate: u.birthDate ?? '',
  avatarAt: u.avatarAt ? u.avatarAt.getTime() : null,
});
