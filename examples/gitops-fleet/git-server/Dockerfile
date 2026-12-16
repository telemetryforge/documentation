# A Git server over HTTP with a password, for this example only. Agents reach it
# through the relay: they cannot send a password from the URL to it directly.
FROM ghcr.io/nginx/nginx-unprivileged:stable-alpine
USER root
RUN apk add --no-cache git git-daemon busybox-extras
COPY --chmod=755 git.cgi /srv/cgi-bin/git
ENTRYPOINT []
CMD ["sh", "-c", "echo \"/:git:$GIT_PASSWORD\" > /tmp/httpd.conf && exec httpd -f -p 8080 -h /srv -c /tmp/httpd.conf"]
