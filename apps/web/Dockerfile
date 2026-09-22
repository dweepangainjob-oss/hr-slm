FROM node:20-alpine AS base
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .

FROM base AS development
USER 1000:1000
EXPOSE 3000
CMD ["npx", "next", "dev", "-p", "3000"]

FROM base AS build
RUN npm run build

FROM node:20-alpine AS production
WORKDIR /app
ENV NODE_ENV=production
COPY --from=build /app/.next ./.next
COPY --from=build /app/public ./public
COPY --from=build /app/package*.json ./
RUN npm ci --omit=dev
RUN chown -R node:node /app
USER 1000:1000
EXPOSE 3000
CMD ["npx", "next", "start", "-p", "3000"]
