const app = require('./app');
const env = require('./config/env');
const { closePool } = require('./database/pool');

const server = app.listen(env.port, env.host, () => {
  console.log(`Sarthi API running at http://${env.host}:${env.port}`);
});

async function shutdown() {
  server.close();
  await closePool();
  process.exit(0);
}

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
