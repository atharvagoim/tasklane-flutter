import { Router } from 'express';
import mongoose from 'mongoose';
import { z } from 'zod';
import { Chat, Task } from '../models.js';
import { HttpError, parse, requireAuth } from '../http.js';

const fields = {
  title: z.string().trim().min(1).max(150),
  description: z.string().trim().max(2000),
  priority: z.enum(['low', 'medium', 'high']),
  dueAt: z.string().datetime({ offset: true }).pipe(z.coerce.date()),
  subtasks: z.array(z.object({ title: z.string().trim().min(1).max(150), done: z.boolean().default(false) })).max(20),
};
const optional = Object.fromEntries(Object.entries(fields).map(([k, v]) => [k, v.optional()]));
// Unknown keys (such as "owner") are stripped by zod.
const createSchema = z.object({ ...optional, title: fields.title, dueAt: fields.dueAt });
const updateSchema = z.object({ ...optional, completed: z.boolean().optional() });

const instant = z.string().datetime({ offset: true }).pipe(z.coerce.date());
const listSchema = z.object({
  status: z.enum(['all', 'pending', 'completed', 'overdue', 'upcoming']).default('all'),
  priority: z.enum(['low', 'medium', 'high']).optional(),
  q: z.string().trim().max(100).optional(),
  from: instant.optional(),
  to: instant.optional(),
  sort: z.enum(['due', 'newest']).default('due'),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

const rangeSchema = z
  .object({ from: instant, to: instant })
  .refine(({ from, to }) => to > from && to - from <= 45 * 86_400_000, 'Choose a range of up to 45 days');

const statusFilter = (status, now) =>
  ({
    all: {},
    pending: { completed: false },
    completed: { completed: true },
    overdue: { completed: false, dueAt: { $lt: now } },
    upcoming: { completed: false, dueAt: { $gte: now } },
  })[status];

const escapeRegex = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

// Every single-task lookup goes through here: the owner is part of the query itself.
// Someone else's task gets the same 404 as a task that does not exist.
export async function findOwnTask(req, id) {
  const task = mongoose.isValidObjectId(id) ? await Task.findOne({ _id: id, owner: req.user._id }) : null;
  if (!task) throw new HttpError(404, 'Task not found');
  return task;
}

export function taskRoutes() {
  const router = Router();
  router.use(requireAuth);

  router.get('/', async (req, res) => {
    const query = parse(listSchema, req.query);
    const filter = { owner: req.user._id, ...statusFilter(query.status, new Date()) };
    if (query.priority) filter.priority = query.priority;
    // Kept apart from the status filter, which may limit dueAt as well.
    const range = [query.from && { dueAt: { $gte: query.from } }, query.to && { dueAt: { $lt: query.to } }].filter(Boolean);
    if (range.length) filter.$and = range;
    if (query.q) {
      const regex = new RegExp(escapeRegex(query.q), 'i');
      filter.$or = [{ title: regex }, { description: regex }];
    }
    const sort = query.sort === 'newest' ? { createdAt: -1 } : { completed: 1, dueAt: 1 };
    const [tasks, total] = await Promise.all([
      Task.find(filter).sort({ ...sort, _id: 1 }).skip((query.page - 1) * query.limit).limit(query.limit),
      Task.countDocuments(filter),
    ]);
    res.json({ tasks, total, page: query.page, pages: Math.max(1, Math.ceil(total / query.limit)) });
  });

  router.get('/overview', async (req, res) => {
    const owner = req.user._id;
    const now = new Date();
    const count = (status) => Task.countDocuments({ owner, ...statusFilter(status, now) });
    const [pending, completed, overdue, upcoming, deadlines] = await Promise.all([
      count('pending'),
      count('completed'),
      count('overdue'),
      count('upcoming'),
      // Overdue, or due within a day.
      Task.find({ owner, completed: false, dueAt: { $lt: new Date(now.getTime() + 86_400_000) } })
        .select('title dueAt')
        .sort({ dueAt: -1 })
        .limit(50),
    ]);
    res.json({ counts: { pending, completed, overdue, upcoming }, deadlines: deadlines.reverse() });
  });

  // Short task summaries for the calendar.
  router.get('/calendar', async (req, res) => {
    const { from, to } = parse(rangeSchema, req.query);
    const tasks = await Task.find({ owner: req.user._id, dueAt: { $gte: from, $lt: to } })
      .select('title dueAt priority completed')
      .sort({ dueAt: 1 })
      .limit(1000);
    res.json({ tasks });
  });

  router.post('/', async (req, res) => {
    const data = parse(createSchema, req.body);
    const task = await Task.create({ ...data, owner: req.user._id });
    res.status(201).json({ task });
  });

  router.get('/:id', async (req, res) => {
    res.json({ task: await findOwnTask(req, req.params.id) });
  });

  router.patch('/:id', async (req, res) => {
    const task = await findOwnTask(req, req.params.id);
    const data = parse(updateSchema, req.body);
    // Moving an unfinished task's deadline later counts as postponing it.
    if (data.dueAt && !task.completed && data.dueAt > task.dueAt) task.postponeCount += 1;
    if (data.completed !== undefined && data.completed !== task.completed) {
      task.completedAt = data.completed ? new Date() : null;
    }
    task.set(data);
    await task.save();
    res.json({ task });
  });

  router.delete('/:id', async (req, res) => {
    const task = await findOwnTask(req, req.params.id);
    await Chat.deleteOne({ task: task._id, owner: req.user._id });
    await task.deleteOne();
    res.status(204).end();
  });

  return router;
}
