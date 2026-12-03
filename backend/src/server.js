const app = require('./app');
const { host, port } = require('./config/env');

const server = app.listen(port, host);

server.on('listening', () => {
  const displayHost = host.includes(':') ? `[${host}]` : host;
  console.log(`Sarthi API listening at http://${displayHost}:${port}`);
});

server.on('error', (error) => {
  if (error.code === 'EADDRINUSE') {
    console.error(`Sarthi API could not start: port ${port} is already in use.`);
  } else {
    console.error(`Sarthi API could not start: ${error.message}`);
  }
  process.exitCode = 1;
});
