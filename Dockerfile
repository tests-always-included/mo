FROM alpine:3.25

RUN apk add --no-cache bash
ADD mo /usr/local/bin/mo
RUN chmod +x /usr/local/bin/mo

# The exec form passes the arguments of "docker run IMAGE ..." to mo.
ENTRYPOINT ["/usr/local/bin/mo"]
