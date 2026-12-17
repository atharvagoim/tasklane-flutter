import mongoose from 'mongoose';

const userSchema = new mongoose.Schema(
  {
    name: { type: String, required: true },
    email: { type: String, required: true, unique: true, lowercase: true },
    birthDate: { type: String, default: '' }, // "1999-04-23", or empty
    // The picture itself is only read when it is shown.
    avatar: { type: Buffer, select: false },
    avatarAt: { type: Date, default: null },
    passwordHash: { type: String, required: true, select: false },
    // Bumped on password change so that older sessions stop working.
    tokenVersion: { type: Number, default: 0 },
  },
  { timestamps: true },
);

const taskSchema = new mongoose.Schema(
  {
    owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    title: { type: String, required: true },
    description: { type: String, default: '' },
    priority: { type: String, enum: ['low', 'medium', 'high'], default: 'medium' },
    dueAt: { type: Date, required: true },
    completed: { type: Boolean, default: false },
    completedAt: { type: Date, default: null },
    postponeCount: { type: Number, default: 0 },
    subtasks: [{ _id: false, title: String, done: { type: Boolean, default: false } }],
  },
  { timestamps: true },
);

taskSchema.index({ owner: 1, completed: 1, dueAt: 1 });

// The Ask AI conversation of one task. Only the latest questions are kept.
const chatSchema = new mongoose.Schema({
  owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  task: { type: mongoose.Schema.Types.ObjectId, ref: 'Task', required: true, unique: true },
  turns: [{ _id: false, question: String, answer: String, sources: [{ _id: false, title: String, url: String }] }],
});

export const User = mongoose.model('User', userSchema);
export const Task = mongoose.model('Task', taskSchema);
export const Chat = mongoose.model('Chat', chatSchema);
