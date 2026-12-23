FROM node:24-alpine
WORKDIR /app
COPY app/ ./
USER node
CMD ["node", "server.js"]
