const express = require('express');
const { showMapTile } = require('../controllers/map-tile.controller');

const router = express.Router();

router.get('/map-tiles/:z/:x/:y', showMapTile);

module.exports = router;
