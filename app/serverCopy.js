//const http = require('node:http');
// const fs = require('node:fs');

// const welcome = fs.readFileSync(__dirname + '/welcome.html');

// http.createServer((request, response) => {
//   if (request.url.split('?')[0] !== '/') {
//     response.writeHead(404);
//     return response.end('Not found');
//   }

//   if (!['GET', 'HEAD'].includes(request.method)) {
//     response.writeHead(405, { Allow: 'GET, HEAD' });
//     return response.end();
//   }

//   response.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
//   response.end(welcome);
// }).listen(3000, '0.0.0.0', () => {
//   console.log('Camagru listening on port 3000');
// });
