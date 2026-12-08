FROM golang:1.27-alpine3.23 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/sample-service .

FROM alpine:3.23
RUN adduser -D -u 10001 app
COPY --from=build /out/sample-service /usr/local/bin/sample-service
USER 10001
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/sample-service"]
