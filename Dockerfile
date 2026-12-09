# Builds the `catalog` service of minipc-shop at a pinned ref (upstream deploy/Dockerfile only builds `monolith`).
ARG MINIPC_SHOP_REF=fb4a39affdd3da4e7e6b82d58cdfba4deff117c0

FROM golang:1.25.5-alpine3.21 AS build
ARG MINIPC_SHOP_REF
WORKDIR /src
ADD https://github.com/voduybaokhanh/minipc-shop/archive/${MINIPC_SHOP_REF}.tar.gz /tmp/src.tar.gz
RUN tar -xzf /tmp/src.tar.gz --strip-components=1 -C /src
RUN go mod download
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/catalog ./cmd/catalog

FROM alpine:3.21.3
RUN adduser -D -u 10001 app
COPY --from=build /out/catalog /app/catalog
USER app
EXPOSE 8080
# The binary probes its own /healthz; no curl needed in the image.
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 CMD ["/app/catalog", "-healthcheck"]
ENTRYPOINT ["/app/catalog"]
