const http = require('http');

const PORT = process.env.PORT || 8080;

const server = http.createServer((req, res) => {
  if (req.url === '/health' || req.url === '/readiness') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ status: 'UP' }));
    return;
  }

  res.writeHead(200, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({
    message: 'Hello World from GKE!',
    timestamp: new Date().toISOString(),
    env: process.env.NODE_ENV || 'production'
  }));
});

server.listen(PORT, () => {
  console.log(`Server listening on port ${PORT}`);
});
