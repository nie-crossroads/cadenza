FROM node:22-alpine AS web

WORKDIR /src/web
COPY web/package.json web/package-lock.json ./
ARG NPM_REGISTRY=https://mirrors.cloud.tencent.com/npm/
RUN npm config set registry "$NPM_REGISTRY" \
    && npm ci
COPY web/ ./
RUN npm run build

FROM golang:1.27-alpine AS build

WORKDIR /src
ARG GOPROXY=https://goproxy.cn,direct
ENV GOPROXY=$GOPROXY
COPY go.mod go.sum ./
RUN go mod download
COPY . .
COPY --from=web /src/web/dist ./web/dist
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build -trimpath -ldflags="-s -w" -o /out/cadenza ./cmd/cadenza

FROM alpine:3.22

RUN apk add --no-cache ca-certificates tzdata \
    && cp /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo Asia/Shanghai > /etc/timezone \
    && addgroup -S cadenza \
    && adduser -S -G cadenza cadenza
WORKDIR /app
COPY --from=build /out/cadenza ./cadenza
USER cadenza

ENV PORT=8080
ENV CADENZA_ENV=production
ENV CADENZA_BLOG_URL_PROD=https://crossroads.net.cn
EXPOSE 8080
ENTRYPOINT ["/app/cadenza"]
