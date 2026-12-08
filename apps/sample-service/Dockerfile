FROM golang:1.27-alpine3.23 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/sample-service .

# No OS packages in the runtime image: nothing for the scanner to find except our own binary.
FROM scratch
COPY --from=build /out/sample-service /sample-service
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["/sample-service"]
