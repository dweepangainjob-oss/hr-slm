FROM node:20-alpine
WORKDIR /app
COPY package*.json ./
COPY server.mjs ./
ENV NODE_ENV=development
USER 1000:1000
EXPOSE 8080
CMD ["npm", "run", "dev"]
