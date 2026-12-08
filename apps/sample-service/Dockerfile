FROM golang:1.23-alpine3.21 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/sample-service .

FROM alpine:3.21
RUN adduser -D -u 10001 app
COPY --from=build /out/sample-service /usr/local/bin/sample-service
USER 10001
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/sample-service"]
