# syntax=docker/dockerfile:1

# --- Stage 1: Build static SPA ---
FROM node:22-alpine AS builder

WORKDIR /app

# Enable corepack so the exact pnpm version from packageManager is used
RUN corepack enable

# Copy dependency manifests and patches first for better layer caching
COPY redesigned-portfolio/package.json redesigned-portfolio/pnpm-lock.yaml ./
COPY redesigned-portfolio/patches ./patches

RUN pnpm install --frozen-lockfile

# Copy application source and build the client bundle
COPY redesigned-portfolio/ ./

ENV NODE_ENV=production
RUN pnpm exec vite build

# --- Stage 2: Serve with nginx ---
FROM nginx:alpine AS runtime

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://127.0.0.1/ || exit 1

CMD ["nginx", "-g", "daemon off;"]
