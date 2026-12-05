const AppError = require('../utils/app-error');
const fs = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');
const { randomUUID } = require('node:crypto');

const TILE_ORIGIN = 'https://tile.openstreetmap.org';
const TILE_USER_AGENT = 'Sarthi/1.0 (helpdesk.sarthiapp@gmail.com)';
const TILE_TIMEOUT_MS = 8000;
const MAX_TILE_BYTES = 1024 * 1024;
const MAX_CACHE_ENTRIES = 256;
const TILE_MAX_AGE_MS = 7 * 24 * 60 * 60 * 1000;
const CACHE_ROOT = path.join(os.tmpdir(), 'sarthi-map-tiles-v1');
const cache = new Map();

function tileCoordinates(zValue, xValue, yValue) {
  const values = [zValue, xValue, yValue];
  if (values.some((value) => !/^\d+$/.test(String(value)))) {
    throw new AppError(400, 'Invalid map tile coordinates', 'INVALID_MAP_TILE');
  }
  const [z, x, y] = values.map(Number);
  const edge = 2 ** z;
  if (z < 0 || z > 19 || x < 0 || y < 0 || x >= edge || y >= edge) {
    throw new AppError(400, 'Invalid map tile coordinates', 'INVALID_MAP_TILE');
  }
  return { z, x, y };
}

function remember(key, tile) {
  if (cache.size >= MAX_CACHE_ENTRIES) cache.delete(cache.keys().next().value);
  cache.set(key, tile);
}

function cachePath(key) {
  return path.join(CACHE_ROOT, `${key.replaceAll('/', '-')}.png`);
}

async function readPersistentTile(key) {
  const file = cachePath(key);
  try {
    const stat = await fs.stat(file);
    if (Date.now() - stat.mtimeMs > TILE_MAX_AGE_MS) return null;
    const body = await fs.readFile(file);
    if (body.length === 0 || body.length > MAX_TILE_BYTES) return null;
    return Object.freeze({ body, contentType: 'image/png' });
  } catch (_) {
    return null;
  }
}

async function writePersistentTile(key, body) {
  const file = cachePath(key);
  const temporary = `${file}.${process.pid}.${randomUUID()}.tmp`;
  try {
    await fs.mkdir(CACHE_ROOT, { recursive: true });
    await fs.writeFile(temporary, body, { flag: 'wx' });
    await fs.rename(temporary, file);
  } catch (_) {
    await fs.rm(temporary, { force: true }).catch(() => {});
  }
}

async function getMapTile(zValue, xValue, yValue, fetchImpl = global.fetch) {
  const { z, x, y } = tileCoordinates(zValue, xValue, yValue);
  const key = `${z}/${x}/${y}`;
  const existing = cache.get(key);
  if (existing) return existing;
  const usePersistentCache = fetchImpl === global.fetch;
  if (usePersistentCache) {
    const persistent = await readPersistentTile(key);
    if (persistent) {
      remember(key, persistent);
      return persistent;
    }
  }

  let upstream;
  try {
    upstream = await fetchImpl(`${TILE_ORIGIN}/${key}.png`, {
      headers: {
        Accept: 'image/png',
        'User-Agent': TILE_USER_AGENT,
      },
      signal: AbortSignal.timeout(TILE_TIMEOUT_MS),
    });
  } catch (_) {
    throw new AppError(503, 'Map tiles are temporarily unavailable', 'MAP_TILE_UNAVAILABLE');
  }
  const contentType = upstream.headers.get('content-type') ?? '';
  if (!upstream.ok || !contentType.startsWith('image/png')) {
    throw new AppError(503, 'Map tiles are temporarily unavailable', 'MAP_TILE_UNAVAILABLE');
  }
  const body = Buffer.from(await upstream.arrayBuffer());
  if (body.length === 0 || body.length > MAX_TILE_BYTES) {
    throw new AppError(503, 'Map tiles are temporarily unavailable', 'MAP_TILE_UNAVAILABLE');
  }
  const tile = Object.freeze({ body, contentType });
  if (usePersistentCache) await writePersistentTile(key, body);
  remember(key, tile);
  return tile;
}

module.exports = { getMapTile, tileCoordinates };
