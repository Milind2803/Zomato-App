# ---------- Build Stage ----------
FROM node:16-alpine AS builder

WORKDIR /app

# Copy dependency files
COPY package*.json ./

# Install dependencies
RUN npm install

# Copy project source
COPY . .

# Ignore CRA dependency checks
ENV SKIP_PREFLIGHT_CHECK=true

# Build React app
RUN npm run build


# ---------- Production Stage ----------
FROM node:16-alpine

WORKDIR /app

# Install static file server
RUN npm install -g serve

# Copy built files only
COPY --from=builder /app/build ./build

EXPOSE 3000

CMD ["serve","-s","build","-l","3000"]
