# 生产镜像。在 backend 目录执行：
#   docker build -f Dockerfile -t <产品>-api:prod .
# 生成时把 APP 改成实际 Nest 工程名：all-in-one / web / sys。
# 入口约定：dist/<APP>/src/main.js（nest-cli root=apps，tsconfig rootDir=apps，outDir=dist）。
# 密钥不打进镜像。运行时注入 DATABASE_URL、REDIS_*，以及该项目实际使用的 JWT 等。

FROM node:24-alpine AS build
WORKDIR /app
RUN apk add --no-cache openssl libc6-compat \
  && corepack enable \
  && corepack prepare pnpm@9 --activate
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile
COPY . .
RUN pnpm exec prisma generate && pnpm build

FROM node:24-alpine
WORKDIR /app
ENV TZ=Asia/Shanghai \
    NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=3000 \
    APP=all-in-one
RUN apk add --no-cache openssl libc6-compat
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY --from=build /app/prisma ./prisma
COPY --from=build /app/package.json ./package.json
COPY docker/entrypoint.sh /entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh && chmod +x /entrypoint.sh
EXPOSE 3000
ENTRYPOINT ["/entrypoint.sh"]
