# Node.js Cheat Sheet — Camagru Phase 1

A beginner-friendly reference for writing a native Node.js HTTP server without Express.

## 1. Node.js basics

- JavaScript: a programming language.
- Node.js: a runtime that executes JavaScript outside the browser.
- Express: a framework built for Node.js. We are not using it for Camagru.
- A module: reusable code providing functions or other values.

## 2. Essential JavaScript syntax

| Syntax | Purpose |
| --- | --- |
| `const name = value;` | Declares a variable whose binding cannot be reassigned |
| `"hello"` | A string |
| `{ key: value }` | An object with properties |
| `object.key` | Accesses a property |
| `functionName(argument)` | Calls a function |
| `(a, b) => { ... }` | An arrow function with two parameters |
| `require("module")` | Imports a module using CommonJS |

Example object:

```js
const headers = {
    "Content-Type": "text/plain"
};
```

## 3. Native HTTP server: syntax reference

| Syntax | What it does |
| --- | --- |
| `const http = require("node:http");` | Imports the built-in HTTP module |
| `http.createServer(callback)` | Creates a server object |
| `(req, res) => { ... }` | Handles each incoming HTTP request |
| `req.method` | Reads the incoming request method |
| `req.url` | Reads the request URL, which may include a query string |
| `req.headers` | Reads incoming HTTP headers |
| `res.writeHead(status, headers)` | Sets the response status code and headers |
| `res.end(content)` | Sends optional content and finishes the response |
| `server.listen(port)` | Starts listening for incoming connections |

### Example: server.js

```js
const http = require("node:http");

const server = http.createServer((req, res) => {
    res.writeHead(200, {
        "Content-Type": "text/plain"
    });

    res.end("Welcome to Camagru!");
});

server.listen(4000);
```

The sequence is: import → create server → define request handler → listen.

The callback executes when a request arrives, not just when the server starts.

### How to run it locally

```bash
node server.js
```

Open http://localhost:4000 in your browser, or use:

```bash
curl -i http://localhost:4000/
```

Press Ctrl+C in the terminal to stop the server.

In the actual Camagru Docker setup, Node listens on port 3000 internally and Nginx publishes port 8080 on the host.

## 4. HTTP messages

### Request (browser → server)

```http
GET /gallery HTTP/1.1
Host: localhost:4000
Accept: text/html
```

- Method: the requested action (e.g. GET).
- URL: the requested resource (e.g. /gallery).
- Headers: metadata about the request.
- Body: submitted content, when present.

### Response (server → browser)

```http
HTTP/1.1 200 OK
Content-Type: text/plain

Welcome to Camagru!
```

- Status code: the result of the request.
- Headers: metadata about the response.
- Body: the actual content.

### Common HTTP methods

| Method | Typical purpose |
| --- | --- |
| GET | Retrieve a resource |
| HEAD | Retrieve headers without a response body |
| POST | Submit data or request an action |

### Common status codes

| Code | Meaning |
| --- | --- |
| 200 | OK |
| 201 | Created |
| 400 | Bad Request |
| 401 | Authentication required |
| 403 | Forbidden |
| 404 | Not Found |
| 405 | Method Not Allowed |
| 500 | Internal Server Error |

### Content types

| Content-Type | Meaning |
| --- | --- |
| `text/plain` | Plain text |
| `text/html` | HTML |
| `application/json` | JSON |
| `text/css` | CSS |
| `image/png` | PNG image |

## 5. Reading an HTML file (Camagru)

```js
const fs = require("node:fs");

const welcome = fs.readFileSync(__dirname + "/welcome.html");
```

- `node:fs`: built-in filesystem module.
- `__dirname`: the directory containing the current CommonJS file.
- `readFileSync()`: reads a file synchronously and returns a Buffer by default.

To send this existing HTML in an HTTP response:

```js
res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
res.end(welcome);
```

In Phase 1, the file is read once at startup instead of being reread for every request.

## 6. Environment variables

```js
const password = process.env.DB_PASSWORD;
```

The value must be injected or loaded before it can be accessed. Docker Compose can inject variables from the local environment configuration.

- `.env`: local configuration and secrets.
- `.env.example`: documents required variable names with safe placeholders.
- `.gitignore`: excludes untracked files from Git's normal tracking process.
- `.dockerignore`: excludes files from Docker's build context.

Neither ignore file encrypts secrets. Never hardcode or print real passwords.

## 7. Static HTML, SSR and CSR

| Type | Where the content comes from |
| --- | --- |
| Static HTML | An existing HTML file |
| Dynamic SSR | HTML generated on the server from application data |
| CSR | HTML/DOM generated or updated by JavaScript in the browser |

Camagru currently serves a fixed welcome page. Later, Node.js will retrieve data from PostgreSQL and generate HTML dynamically.

## 8. Common mistakes

### Wrong module name

```js
// Wrong
require("node::http");

// Correct
require("node:http");
```

### Wrong header syntax

```js
// Wrong: text/plain is not a string or a headers object.
res.writeHead(200, text/plain);

// Correct
res.writeHead(200, {
    "Content-Type": "text/plain"
});
```

Without quotation marks, JavaScript interprets the slash as division.

### Creating a server without starting it

`http.createServer()` creates the server object. You still need to call `server.listen(port)`.

### Confusing localhost in Docker

Inside Nginx, `localhost` refers to the Nginx container's own network environment. To reach Node.js, our Nginx configuration uses `app:3000`. Node.js will reach PostgreSQL using `db:5432`.

## 9. Practice checklist

Before a coding interview or Camagru evaluation, practice writing a server from an empty file:

- [ ] Import the HTTP module.
- [ ] Create the request handler.
- [ ] Set the status code.
- [ ] Set the Content-Type header.
- [ ] Send the response body.
- [ ] Start listening on a port.
- [ ] Run and test it.
- [ ] Explain what each line does.

Focus on understanding and writing the code yourself, not memorizing a complete solution.
