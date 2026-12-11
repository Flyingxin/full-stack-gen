# 生产镜像。在该前端目录执行：
#   docker build -f Dockerfile -t <产品>-<端>:prod .
# 测试镜像用 Dockerfile_test。运行时可 -e API_UPSTREAM=http://<后端主机>:3000

FROM node:24-alpine AS build
WORKDIR /app
RUN corepack enable && corepack prepare pnpm@9 --activate
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile
COPY . .
RUN pnpm build

FROM nginx:1.27-alpine
ENV TZ=Asia/Shanghai
ENV API_UPSTREAM=http://backend:3000
ENV NGINX_ENVSUBST_FILTER=^API_UPSTREAM$
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
