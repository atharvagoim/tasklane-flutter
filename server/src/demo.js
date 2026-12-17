// The demo account and its sample tasks. Due dates are set around the moment this runs.
import bcrypt from 'bcryptjs';
import { Chat, Task, User } from './models.js';

export const DEMO = { name: 'Riya Sharma', email: 'demo@example.com', password: 'tasklane-demo' };

// [title, description, priority, days from today, hour, extra fields]
const done = { completed: true };
const TASKS = [
  ['Pay the electricity bill', 'Use the UPI app and save the receipt.', 'high', -1, 18],
  ['Return library books', 'Two books: Operating Systems and Computer Networks.', 'medium', -2, 17],
  ['Finish DBMS assignment', 'Draw the ER diagram, normalise the tables to 3NF and export everything as one PDF.', 'high', 1, 17],
  ['Prepare slides for the project demo', 'Five slides: problem, idea, live demo, what I learned, next steps.', 'high', 2, 11],
  ['Update resume', 'Add the Tasklane project and the latest internship. Keep it to one page.', 'medium', 2, 18, { postponeCount: 3 }],
  ['Practise two graph problems', 'One BFS and one shortest path problem.', 'medium', 3, 20],
  ['Book train tickets home', 'Window seat if possible. Check the Friday evening trains first.', 'medium', 4, 10],
  ['Call the dentist', '', 'low', 4, 12],
  ['Plan the study group', 'Pick a topic, a room and a time that works for everyone.', 'medium', 6, 16],
  ['Read chapter 5 of Clean Code', 'Note down three ideas to use in the project.', 'low', 7, 21],
  ['Mock interview with Arjun', 'One hour on JavaScript and React basics.', 'high', 9, 19],
  ['Renew the gym membership', '', 'low', 12, 9],
  ['Buy groceries', 'Milk, eggs, rice, tomatoes and coffee.', 'medium', -1, 11, done],
  ['Submit the internship form', 'Attach the college ID and the signed letter.', 'high', -2, 15, done],
  ['Back up laptop photos', '', 'low', -3, 20, done],
  ['Fix the login page bug', 'The error message stayed on screen after a correct login.', 'high', -4, 16, done],
  ['Morning run', '3 km around the park.', 'low', -5, 7, done],
  ['Send notes to Meera', 'The last two networking lectures.', 'medium', -6, 13, done],
];

const CHAT = {
  task: 'Finish DBMS assignment',
  question: 'How should I start?',
  answer: [
    'Work in three short steps:',
    '- **ER diagram:** list the entities first, then add how they are related.',
    '- **Tables:** turn each entity into a table and check it against 1NF, 2NF and 3NF in order.',
    '- **PDF:** export the diagram and the tables together, and read it once before you submit.',
  ].join('\n'),
};

// Creates the demo account, or puts it back to how it started. No other account is touched.
export async function seedDemo(now = new Date()) {
  const passwordHash = await bcrypt.hash(DEMO.password, 12);
  const user = await User.findOneAndUpdate(
    { email: DEMO.email },
    { $set: { name: DEMO.name, passwordHash, birthDate: '', avatarAt: null }, $unset: { avatar: 1 }, $inc: { tokenVersion: 1 } },
    { upsert: true, returnDocument: 'after', setDefaultsOnInsert: true },
  );
  const owner = user._id;
  await Promise.all([Task.deleteMany({ owner }), Chat.deleteMany({ owner })]);

  const tasks = await Task.insertMany(TASKS.map(([title, description, priority, days, hour, extra]) => {
    const dueAt = new Date(now.getFullYear(), now.getMonth(), now.getDate() + days, hour);
    return { owner, title, description, priority, dueAt, ...extra, completedAt: extra?.completed ? dueAt : null };
  }));
  const task = tasks.find((t) => t.title === CHAT.task);
  await Chat.create({ owner, task: task._id, turns: [{ question: CHAT.question, answer: CHAT.answer, sources: [] }] });
  return tasks.length;
}
