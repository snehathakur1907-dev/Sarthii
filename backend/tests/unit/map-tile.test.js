const AppError = require('../../src/utils/app-error');
const { getMapTile, tileCoordinates } = require('../../src/services/map-tile.service');

test('validates slippy-map tile coordinates', () => {
  expect(tileCoordinates('16', '48292', '27436')).toEqual({
    z: 16,
    x: 48292,
    y: 27436,
  });
  expect(() => tileCoordinates('20', '1', '1')).toThrow(AppError);
  expect(() => tileCoordinates('10', '1024', '1')).toThrow(AppError);
  expect(() => tileCoordinates('x', '1', '1')).toThrow(AppError);
});

test('fetches a tile with an identifiable user agent and caches it', async () => {
  const fetchTile = jest.fn().mockResolvedValue(
    new Response(Uint8Array.from([137, 80, 78, 71]), {
      status: 200,
      headers: { 'Content-Type': 'image/png' },
    }),
  );

  const first = await getMapTile('16', '48290', '27430', fetchTile);
  const second = await getMapTile('16', '48290', '27430', fetchTile);

  expect(first.body).toEqual(Buffer.from([137, 80, 78, 71]));
  expect(second).toBe(first);
  expect(fetchTile).toHaveBeenCalledTimes(1);
  expect(fetchTile.mock.calls[0][1].headers['User-Agent']).toContain('Sarthi/');
});

test('rejects unavailable or non-image upstream responses safely', async () => {
  await expect(
    getMapTile(
      '16',
      '48291',
      '27431',
      jest.fn().mockRejectedValue(new Error('network details')),
    ),
  ).rejects.toMatchObject({ statusCode: 503, code: 'MAP_TILE_UNAVAILABLE' });

  await expect(
    getMapTile(
      '16',
      '48292',
      '27432',
      jest.fn().mockResolvedValue(
        new Response('blocked', {
          status: 200,
          headers: { 'Content-Type': 'text/plain' },
        }),
      ),
    ),
  ).rejects.toMatchObject({ statusCode: 503, code: 'MAP_TILE_UNAVAILABLE' });
});
