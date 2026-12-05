FROM golang:latest AS builder
# apt without a terminal: no debconf front end to try first (a build argument, not in the image).
ARG DEBIAN_FRONTEND=noninteractive

WORKDIR /usr/src/app

RUN apt-get update && apt-get install -y jq

COPY go.mod go.sum ./

RUN go mod download && go mod verify

COPY . .

RUN go generate ./... && \
    gofmt -s -d ./ && \
    go test -v -race ./... && \
    go build \
    -trimpath \
    -ldflags="-s -w -extldflags=-static" \
    -tags="osusergo netgo static_build" \
    -o /server \
    cmd/space-invaders/*.go && \
    mkdir -p /secret && cp /usr/src/app/secret/*.pem /secret/ && \
    rm -rf /usr/src/app

FROM scratch AS final

COPY --from=builder /server /
COPY --from=builder /secret/*.pem /secret/

ENTRYPOINT ["/server"]
CMD ["--rsa-key", "/secret/rsa.pem", "--aes-key", "/secret/aes.pem"]
