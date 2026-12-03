const express = require('express');
const { getReadiness } = require('../controllers/readiness.controller');

const router = express.Router();

router.get('/ready', getReadiness);

module.exports = router;
