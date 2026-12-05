const { getMapTile } = require('../services/map-tile.service');

async function showMapTile(request, response, next) {
  try {
    const tile = await getMapTile(
      request.params.z,
      request.params.x,
      request.params.y,
    );
    response.set({
      'Content-Type': tile.contentType,
      'Cache-Control': 'public, max-age=604800, stale-while-revalidate=604800',
    });
    response.status(200).send(tile.body);
  } catch (error) {
    next(error);
  }
}

module.exports = { showMapTile };
