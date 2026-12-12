// Optional Redis cache.
// Enabled only when REDIS_URL or REDIS_HOST is set; otherwise a no-op cache is
// exported so routes keep working (cache miss → database) without a Redis server.
const redisUrl = process.env.REDIS_URL;
const redisHost = process.env.REDIS_HOST;

const noopCache = {
  enabled: false,
  async get() { return null; },
  async setex() { return null; },
  async del() { return 0; }
};

let cache = noopCache;

if (redisUrl || redisHost) {
  const Redis = require('ioredis');
  const options = {
    retryStrategy: (times) => Math.min(times * 50, 2000),
    maxRetriesPerRequest: 3
  };
  const client = redisUrl
    ? new Redis(redisUrl, options)
    : new Redis({
      host: redisHost,
      port: process.env.REDIS_PORT || 6379,
      password: process.env.REDIS_PASSWORD,
      ...options
    });

  client.on('connect', () => console.log('[Redis] Connected to Redis server'));
  client.on('error', (err) => console.error('[Redis] Connection error:', err.message));

  // Never let a cache failure break a request.
  cache = {
    enabled: true,
    async get(key) {
      try { return await client.get(key); } catch { return null; }
    },
    async setex(key, ttl, value) {
      try { return await client.setex(key, ttl, value); } catch { return null; }
    },
    async del(key) {
      try { return await client.del(key); } catch { return 0; }
    }
  };
} else {
  console.log('[Redis] REDIS_URL/REDIS_HOST not set: cache disabled');
}

module.exports = cache;
