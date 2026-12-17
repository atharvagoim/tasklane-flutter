import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { rateLimit } from 'express-rate-limit';
import { z } from 'zod';
import { User } from '../models.js';
import { HttpError, parse, startSession, endSession, requireAuth, publicUser } from '../http.js';

const email = z.string().trim().toLowerCase().email().max(200);
// bcrypt only reads the first 72 bytes, so longer passwords are rejected.
export const password = z.string().min(8, 'at least 8 characters').refine((p) => Buffer.byteLength(p) <= 72, 'too long');

// A real day in the past, as "1999-04-23". Empty means not given.
const birthDate = z.string().refine((value) => {
  if (value === '') return true;
  const date = new Date(`${value}T00:00:00Z`);
  return /^\d{4}-\d{2}-\d{2}$/.test(value) && !Number.isNaN(date.getTime()) && date.toISOString().startsWith(value)
    && date < new Date() && date.getUTCFullYear() >= new Date().getUTCFullYear() - 121;
}, 'must be a real date in the past');

const registerSchema = z.object({ name: z.string().trim().min(1).max(80), email, password, birthDate: birthDate.default('') });
const loginSchema = z.object({ email, password: z.string().max(200) });
const profileSchema = z.object({
  name: z.string().trim().min(1).max(80),
  email,
  currentPassword: z.string().max(200).optional(),
  birthDate: birthDate.optional(), // left as it is when missing
});
const avatarSchema = z.object({ image: z.string().max(48_000).regex(/^[A-Za-z0-9+/]+={0,2}$/, 'must be base64') });
const passwordSchema = z.object({ currentPassword: z.string().max(200), newPassword: password });

const duplicateEmail = (err) => {
  if (err.code === 11000) throw new HttpError(409, 'That email is already registered');
  throw err;
};

export function authRoutes() {
  const router = Router();
  const limiter = rateLimit({ windowMs: 15 * 60 * 1000, limit: 30, standardHeaders: true, legacyHeaders: false });

  router.post('/register', limiter, async (req, res) => {
    const data = parse(registerSchema, req.body);
    const passwordHash = await bcrypt.hash(data.password, 12);
    const user = await User.create({ name: data.name, email: data.email, birthDate: data.birthDate, passwordHash }).catch(duplicateEmail);
    startSession(res, user);
    res.status(201).json({ user: publicUser(user) });
  });

  router.post('/login', limiter, async (req, res) => {
    const data = parse(loginSchema, req.body);
    const user = await User.findOne({ email: data.email }).select('+passwordHash');
    if (!user || !(await bcrypt.compare(data.password, user.passwordHash))) {
      throw new HttpError(401, 'Wrong email or password');
    }
    startSession(res, user);
    res.json({ user: publicUser(user) });
  });

  router.post('/logout', (_req, res) => {
    endSession(res);
    res.status(204).end();
  });

  router.get('/me', requireAuth, (req, res) => res.json({ user: publicUser(req.user) }));

  // The email is what you log in with, so changing it needs the password. A taken email is refused.
  router.patch('/me', requireAuth, limiter, async (req, res) => {
    const { name, email: newEmail, currentPassword, birthDate: born } = parse(profileSchema, req.body);
    if (newEmail !== req.user.email) {
      if (!currentPassword) throw new HttpError(400, 'Enter your current password to change your email');
      const { passwordHash } = await User.findById(req.user._id).select('+passwordHash');
      if (!(await bcrypt.compare(currentPassword, passwordHash))) throw new HttpError(400, 'Current password is wrong');
    }
    req.user.set({ name, email: newEmail, ...(born !== undefined && { birthDate: born }) });
    await req.user.save().catch(duplicateEmail);
    res.json({ user: publicUser(req.user) });
  });

  // Pictures are always served as JPEG, so anything else is refused.
  router.put('/me/avatar', requireAuth, async (req, res) => {
    const avatar = Buffer.from(parse(avatarSchema, req.body).image, 'base64');
    if (avatar.length < 100 || avatar.readUIntBE(0, 3) !== 0xffd8ff) throw new HttpError(400, 'The picture must be a JPEG');
    const user = await User.findByIdAndUpdate(req.user._id, { avatar, avatarAt: new Date() }, { returnDocument: 'after' });
    res.json({ user: publicUser(user) });
  });

  router.delete('/me/avatar', requireAuth, async (req, res) => {
    const user = await User.findByIdAndUpdate(req.user._id, { $unset: { avatar: 1 }, avatarAt: null }, { returnDocument: 'after' });
    res.json({ user: publicUser(user) });
  });

  router.get('/me/avatar', requireAuth, async (req, res) => {
    const user = await User.findById(req.user._id).select('+avatar');
    if (!user.avatar) throw new HttpError(404, 'No picture');
    res.set('Cache-Control', 'private, max-age=86400').type('jpeg').send(user.avatar);
  });

  router.put('/password', requireAuth, limiter, async (req, res) => {
    const data = parse(passwordSchema, req.body);
    const user = await User.findById(req.user._id).select('+passwordHash');
    if (!(await bcrypt.compare(data.currentPassword, user.passwordHash))) {
      throw new HttpError(400, 'Current password is wrong');
    }
    user.passwordHash = await bcrypt.hash(data.newPassword, 12);
    user.tokenVersion += 1;
    await user.save();
    startSession(res, user);
    res.status(204).end();
  });

  return router;
}
