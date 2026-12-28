# The results page. Two stages: the first installs the Node.js packages,
# the second holds only what the running application needs.
FROM node:24-slim AS builder
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

FROM node:24-slim
ARG APP_VERSION=v1
ENV APP_VERSION=${APP_VERSION} \
    PORT=8080
WORKDIR /app
COPY --from=builder /app/node_modules ./node_modules
COPY --chown=node:node server.js package.json ./
COPY --chown=node:node public/ public/
# The node image already has an unprivileged user "node" with uid 1000.
USER node
EXPOSE 8080
CMD ["node", "server.js"]
