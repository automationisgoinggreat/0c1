ARG ALPINE_VERSION=3.21
FROM alpine:${ALPINE_VERSION}
LABEL maintainer="contentreich"
# The following should associate the image with the repo. Better do it from ci directly 
# LABEL org.opencontainers.image.source=https://github.com/deas/0c1
RUN apk add --no-cache curl
CMD ["echo", "hello from example image"]
