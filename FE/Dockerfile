FROM node:22-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .

# Override .env cho Docker: dùng nginx proxy nội bộ thay vì URL tuyệt đối
RUN printf 'VITE_BE_URL=/api\nVITE_BE_URL_NODE=/api\nVITE_SIGNALR_URL=/hub/notifications\nVITE_SOCKETIO_URL=/\n' > .env.local

RUN npm run build

FROM nginx:alpine
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/nginx.conf
EXPOSE 80
