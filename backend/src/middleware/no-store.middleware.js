function noStore(_request, response, next) {
  response.set('Cache-Control', 'no-store');
  response.set('Pragma', 'no-cache');
  next();
}

module.exports = noStore;
