import { test } from 'node:test';
import assert from 'node:assert/strict';

process.env.JWT_SECRET = 'test-secret-'.repeat(4);
const { cleanAnswer } = await import('../src/provider.js');

test('removes links that were not found by the search', () => {
  const known = 'URL: https://real.org/a\nhttps://en.wikipedia.org/wiki/Join_(SQL)';
  assert.equal(cleanAnswer('[Real](https://real.org/a/) and [Fake](https://fake.org/b)', known), '[Real](https://real.org/a/) and Fake');
  assert.equal(cleanAnswer('See https://real.org/a. Or https://fake.org', known), 'See https://real.org/a. Or (unverified link removed)');
  assert.equal(cleanAnswer('[Join](https://en.wikipedia.org/wiki/Join_(SQL))【1†x】', known), '[Join](https://en.wikipedia.org/wiki/Join_(SQL))');
});
