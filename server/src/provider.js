// The only file that talks to the AI provider. Works with any OpenAI-compatible API.
import { config } from './config.js';

async function complete(body, timeout = 30_000) {
  const response = await fetch(`${config.ai.baseUrl.replace(/\/$/, '')}/chat/completions`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${config.ai.key}` },
    body: JSON.stringify({ model: config.ai.model, ...body }),
    signal: AbortSignal.timeout(timeout),
  });
  if (!response.ok) {
    throw Object.assign(new Error(`provider returned ${response.status}`), {
      providerStatus: response.status,
      retryAfter: Math.ceil(Number(response.headers.get('retry-after'))) || null,
    });
  }
  return (await response.json()).choices[0].message;
}

export async function callModel(messages) {
  const { content } = await complete({ messages });
  return JSON.parse(content.replace(/^```(?:json)?\s*|\s*```$/g, ''));
}

// Web search is a Groq feature of the gpt-oss models. Other providers answer without it.
const canSearch = () => /(^|\.)groq\.com$/.test(new URL(config.ai.baseUrl).hostname) && config.ai.model.startsWith('openai/gpt-oss');

const URLS = /https?:\/\/[^\s<>"'`|\\\])】]+/g;
const tidy = (url) => url.replace(/[.,;:!?/]+$/, '');
const urlsIn = (text) => (text.match(URLS) ?? []).map(tidy);

// Models invent links, so keep only those that appear in the search output or the user's own text.
export function cleanAnswer(text, known) {
  const allowed = new Set(urlsIn(known));
  return text
    .replace(/【[^】]*】/g, '')
    .replace(/\[([^\]]+)\]\((https?:\/\/(?:[^\s()]|\([^\s()]*\))+)\)/g, (link, label, url) => {
      if (allowed.has(tidy(url)) || allowed.has(urlsIn(url)[0])) return link;
      return /^https?:/.test(label) ? '(unverified link removed)' : label;
    })
    .replace(/(?<!\]\()(?<!\[)https?:\/\/[^\s<>"'`|\\\])】]+/g, (url) => (allowed.has(tidy(url)) ? url : '(unverified link removed)'))
    .trim();
}

// Answers in plain text. The model decides for itself whether the question needs a web search.
// Returns { answer, sources, searched }.
export async function askModel(messages) {
  const own = messages.filter((m) => m.role === 'user').map((m) => m.content).join('\n');
  if (canSearch()) {
    // Groq sometimes rejects the model's own tool call with a 400, and a retry usually works.
    for (let attempt = 0; attempt < 2; attempt += 1) {
      try {
        const message = await complete({ messages, tools: [{ type: 'browser_search' }], reasoning_effort: 'medium' }, 60_000);
        if (!message.content) continue;
        const tools = message.executed_tools ?? [];
        const found = tools.flatMap((t) => t.search_results?.results ?? []).filter((r) => /^https?:\/\//.test(r.url));
        const sources = [...new Map(found.map((r) => [r.url, { title: r.title || r.url, url: r.url }])).values()].slice(0, 6);
        const seen = [own, ...found.map((r) => r.url), ...tools.map((t) => t.output ?? '')].join('\n');
        return { answer: cleanAnswer(message.content, seen), sources, searched: tools.length > 0 };
      } catch (err) {
        if (err.providerStatus !== 400) throw err;
      }
    }
  }
  const { content } = await complete({ messages });
  if (!content) throw new Error('empty answer');
  return { answer: cleanAnswer(content, own), sources: [], searched: false };
}
